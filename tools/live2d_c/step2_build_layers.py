# -*- coding: utf-8 -*-
"""Live2D 路线 C · 第 2 步：在 864 原图上切部件 mask，并切出 2048 分层 PNG + PSD 草稿。

输入： art/live2d_src/base/linshuang_<u>_2048.png（step1 超分结果）
      art/cut/char/linshuang_<u>_fg.png（864 原图，用于坐标与 SAM）
输出： art/live2d_src/linshuang_<u>/layers/01_body.png ... 12_hand_R.png（2048x2806 RGBA）
      art/live2d_src/linshuang_<u>/linshuang_<u>_live2d.psd（同顺序图层）
      art/live2d_src/linshuang_<u>/_preview.jpg 与 _layers_sheet.jpg

方法：
  · SAM(vit_b) 按 landmark prompt 取 眼 / 脸 / 前发 / 后发 / 剑 / 双手
  · 唇色（R-G 阈值）取嘴；眉用 face 内暗线 + 连通块（刘海遮挡部分不追）
  · 脸层：SAM face 减掉五官后，用 cv2.inpaint 补出眼窝/嘴底（草稿级，正式美术要手绘）
  · body：fg 全集减去以上所有层（衣物 / 饰物 / 未被 SAM 覆盖的碎发）
用法：python tools/live2d_c/step2_build_layers.py [0 1 2 3] | --dry-run | --help
环境变量：HHZ_ROOT（工程根，默认按本脚本位置向上三级）、COMFYUI_ROOT（默认 D:/ComfyUI）、HHZ_SAM_CKPT（可选，覆盖权重路径）
"""
import os
import sys

import cv2
import numpy as np
import torch
from PIL import Image, ImageDraw
from psd_tools import PSDImage
from psd_tools.api.layers import PixelLayer
from segment_anything import SamPredictor, sam_model_registry

ROOT = os.environ.get("HHZ_ROOT") or os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
COMFYUI_ROOT = os.environ.get("COMFYUI_ROOT", "D:/ComfyUI")
SRC = os.path.join(ROOT, "art", "cut", "char")
BASE = os.path.join(ROOT, "art", "live2d_src", "base")
OUT = os.path.join(ROOT, "art", "live2d_src")
CKPT = os.environ.get("HHZ_SAM_CKPT") or os.path.join(
    COMFYUI_ROOT, "models", "sams", "sam_vit_b_01ec64.pth")
BG = (24, 24, 40)
W0, H0 = 864, 1184
W1, H1 = 2048, 2806

# ---------- SAM prompts（864 坐标，0 号正装实测）----------
SAM_PARTS = {
    "eye_L": ([(430, 302), (424, 301)], [(430, 285)], [408, 290, 453, 316]),
    "eye_R": ([(501, 306), (495, 305)], [(501, 289)], [480, 293, 526, 320]),
    "face": ([(455, 322), (432, 330), (485, 345), (447, 380), (470, 270)],
             [(430, 302), (501, 306), (462, 369), (437, 283), (510, 289)],
             [396, 250, 548, 404]),
    "hair_front": ([(455, 240), (413, 255), (523, 250), (398, 320), (540, 330)],
                   [(450, 330)], None),
    "hair_back": ([(330, 262), (278, 350), (315, 300)],
                  [(430, 600), (350, 780), (455, 90), (462, 369)], None),
    "hair_addL": ([(200, 430), (140, 560), (110, 650)],
                  [(300, 500), (250, 700), (430, 600)], [40, 330, 330, 780]),
    "hair_addR": ([(590, 450), (620, 540), (640, 620)],
                  [(480, 500), (560, 800)], [500, 330, 700, 760]),
    "sword": ([(760, 640), (700, 800), (808, 880)], [], None),
    "hand_L": ([(195, 1050), (200, 1080)], [], None),
    "hand_R": ([(703, 790), (715, 775)], [], [670, 726, 752, 834]),
}
# 眉/嘴区域（864 坐标，由标定线图量得）
BROW_REG = {"brow_L": (408, 272, 462, 298), "brow_R": (492, 278, 538, 302)}
MOUTH_REG = (438, 356, 488, 384)

# 逐衣装覆盖（und1-3 手位 / 剑位与正装不同；其余部件复用正装 prompt）
UND_OVERRIDE = {
    # 实测：剑位 / 右手 / 左手 / 头发在四套衣装里位置一致（同一底图改衣），可复用正装 prompt；
    # 仅 und3 的左臂垂手被纱衣遮住、改为胸前抓衣的手 → 单独 prompt
    2: {
        # und2 左臂垂手紧贴裙摆、右手握剑更靠下：复用正装 prompt 会把手并进胳膊/漏检
        "hand_L": ([(205, 990), (210, 1055), (200, 1110)], [], [165, 925, 245, 1184]),
        "hand_R": ([(665, 825), (675, 850)], [], [625, 780, 705, 880]),
    },
    3: {
        "hand_L": ([(585, 665), (610, 680)], [], [520, 610, 660, 748]),
    },
}

LAYER_ORDER = [
    ("01_body", "body"),
    ("02_sword", "sword"),
    ("03_hair_back", "hair_back"),
    ("04_face", "face"),
    ("05_brow_L", "brow_L"),
    ("06_brow_R", "brow_R"),
    ("07_eye_L", "eye_L"),
    ("08_eye_R", "eye_R"),
    ("09_mouth", "mouth"),
    ("10_hair_front", "hair_front"),
    ("11_hand_L", "hand_L"),
    ("12_hand_R", "hand_R"),
]


def build_img(u):
    im = Image.open(f"{SRC}/linshuang_{u}_fg.png").convert("RGBA")
    bg = Image.new("RGBA", im.size, BG + (255,))
    bg.alpha_composite(im)
    return np.asarray(bg.convert("RGB")), np.asarray(im)[..., 3].astype(np.float32) / 255.0


def largest_cc(m, min_area=20):
    n, lab, st, _ = cv2.connectedComponentsWithStats(m.astype(np.uint8), 8)
    if n <= 1:
        return np.zeros_like(m, dtype=bool)
    idx = 1 + int(np.argmax(st[1:, 4]))
    return lab == idx


def build_masks(rgb, alpha, pred, und=0):
    H, W, _ = rgb.shape
    pred.set_image(rgb)
    masks = {}
    parts = dict(SAM_PARTS)
    parts.update(UND_OVERRIDE.get(und, {}))
    for name, (pos, neg, box) in parts.items():
        lab = [1] * len(pos) + [0] * len(neg)
        mm, sc, _ = pred.predict(
            point_coords=np.array(pos + neg, dtype=np.float32),
            point_labels=np.array(lab, dtype=np.int32),
            box=np.array(box, dtype=np.float32) if box else None,
            multimask_output=True,
        )
        k = int(np.argmax(sc))
        masks[name] = mm[k].astype(bool)
        print(f"  SAM {name}: score={float(sc[k]):.3f} area={int(mm[k].sum())}", flush=True)

    rgbf = rgb.astype(np.float32)
    R, G, B = rgbf[..., 0], rgbf[..., 1], rgbf[..., 2]
    gray = 0.299 * R + 0.587 * G + 0.114 * B

    def reg(x0, y0, x1, y1):
        m = np.zeros((H, W), bool)
        m[y0:y1, x0:x1] = True
        return m

    # 嘴：唇部偏红（上唇较淡 → 阈值 12），限制在嘴区并取最大连通块，略闭合并羽化
    mreg = reg(*MOUTH_REG)
    lip = (R - G > 12) & (R - B > 10) & (R > 110) & mreg & masks["face"]
    lip = largest_cc(lip, 30)
    lip = cv2.morphologyEx(lip.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((3, 3), np.uint8)).astype(bool)
    lip &= reg(MOUTH_REG[0] - 4, MOUTH_REG[1] - 4, MOUTH_REG[2] + 4, MOUTH_REG[3] + 4)
    masks["mouth"] = lip

    # 眉：在眉区里取 face 内比周围暗的线（gray<165），最大连通块（允许 2 段），膨胀 1px
    for nm, r in BROW_REG.items():
        rm = reg(*r)
        cand = (gray < 165) & rm & masks["face"]
        cand = cv2.morphologyEx(cand.astype(np.uint8), cv2.MORPH_OPEN, np.ones((2, 2), np.uint8)).astype(bool)
        # 取最大连通块
        cc = largest_cc(cand, 20)
        cc = cv2.dilate(cc.astype(np.uint8), np.ones((3, 2), np.uint8)).astype(bool)
        masks[nm] = cc

    # 组成互斥的最终层（优先级从高到低裁切）
    eyeL = masks["eye_L"] & ~masks["hair_front"]
    eyeR = masks["eye_R"] & ~masks["hair_front"]
    mouth = masks["mouth"] & ~masks["hair_front"]
    browL = masks["brow_L"] & ~(eyeL | eyeR | masks["hair_front"])
    browR = masks["brow_R"] & ~(eyeL | eyeR | masks["hair_front"])
    hair_front = masks["hair_front"]
    hair_back = (masks["hair_back"] | masks["hair_addL"] | masks["hair_addR"]) & ~hair_front & ~masks["face"]
    # 脸层保留五官位置（alpha 不挖洞），洞内 RGB 用 inpaint 底图，由上面的眼/嘴/眉层盖住
    face = masks["face"] & ~hair_front
    hand_R = masks["hand_R"]
    hand_L = masks["hand_L"]
    sword = masks["sword"] & ~(hand_R | hand_L)
    used = eyeL | eyeR | mouth | browL | browR | hair_front | hair_back | face | hand_L | hand_R | sword
    body = (alpha > 0.5) & ~used
    return {
        "eye_L": eyeL, "eye_R": eyeR, "mouth": mouth, "brow_L": browL, "brow_R": browR,
        "hair_front": hair_front, "hair_back": hair_back, "face": face,
        "hand_L": hand_L, "hand_R": hand_R, "sword": sword, "body": body,
    }


def soft_mask_up(m864):
    """864 bool mask -> 2048x2806 float [0,1]（双线性 + 轻微 smoothstep）"""
    m = cv2.resize(m864.astype(np.float32), (W1, H1), interpolation=cv2.INTER_LINEAR)
    m = np.clip((m - 0.25) / 0.5, 0.0, 1.0)
    return m * m * (3.0 - 2.0 * m)


def inpaint_face(rgb864, masks):
    """脸层：把五官洞和刘海边缘用 cv2.inpaint 填出基础肤色（草稿级底图）"""
    holes = masks["eye_L"] | masks["eye_R"] | masks["mouth"] | masks["brow_L"] | masks["brow_R"]
    holes = cv2.dilate(holes.astype(np.uint8), np.ones((3, 3), np.uint8))
    fill = cv2.inpaint(rgb864, holes * 255, 5, cv2.INPAINT_TELEA)
    return fill


def main():
    argv = sys.argv[1:]
    if "-h" in argv or "--help" in argv:
        print(__doc__)
        return
    if "--dry-run" in argv:
        _print_paths()
        return
    us = [int(x) for x in argv] or [0, 1, 2, 3]
    if not os.path.exists(CKPT):
        sys.exit("[错误] 找不到 SAM 权重: %s。请设置环境变量 HHZ_SAM_CKPT 指向 .pth，"
                 "或 COMFYUI_ROOT 指向 ComfyUI 根目录（当前 %s）。" % (CKPT, COMFYUI_ROOT))
    need = ([os.path.join(SRC, "linshuang_%d_fg.png" % u) for u in us]
            + [os.path.join(BASE, "linshuang_%d_2048.png" % u) for u in us])
    missing = [p for p in need if not os.path.exists(p)]
    if missing:
        sys.exit("[错误] 缺少输入文件（2048 底图需先跑 step1_upscale.py）:\n  " + "\n  ".join(missing))
    sam = sam_model_registry["vit_b"](checkpoint=CKPT)
    sam.to("cuda" if torch.cuda.is_available() else "cpu")
    pred = SamPredictor(sam)
    for u in us:
        print(f"=== und {u} ===", flush=True)
        rgb864, alpha864 = build_img(u)
        base = Image.open(f"{BASE}/linshuang_{u}_2048.png").convert("RGBA")
        bs = np.asarray(base)
        base_rgb = bs[..., :3].copy()
        base_a = bs[..., 3].astype(np.float32) / 255.0

        masks = build_masks(rgb864, alpha864, pred, u)
        face_fill = inpaint_face(rgb864, masks)
        face_fill_up = cv2.resize(face_fill, (W1, H1), interpolation=cv2.INTER_CUBIC)

        outd = f"{OUT}/linshuang_{u}"
        ldir = outd + "/layers"
        os.makedirs(ldir, exist_ok=True)

        layers = {}
        for fname, key in LAYER_ORDER:
            a_m = soft_mask_up(masks[key])
            a = np.clip(a_m * base_a, 0.0, 1.0)
            rgb = base_rgb.copy()
            if key == "face":
                # 洞内（五官/刘海位置）用 inpaint 底图，洞外仍用原像素
                hole_dil = cv2.resize(
                    cv2.dilate((masks["eye_L"] | masks["eye_R"] | masks["mouth"] | masks["brow_L"]
                                | masks["brow_R"]).astype(np.uint8),
                               np.ones((3, 3), np.uint8)).astype(np.float32),
                    (W1, H1), interpolation=cv2.INTER_LINEAR)
                w_hole = np.clip((hole_dil - 0.1) / 0.6, 0.0, 1.0)
                rgb = (base_rgb.astype(np.float32) * (1 - w_hole[..., None])
                       + face_fill_up.astype(np.float32) * w_hole[..., None]).astype(np.uint8)
            rgba = np.dstack([rgb, (a * 255.0 + 0.5).astype(np.uint8)])
            im = Image.fromarray(rgba, "RGBA")
            im.save(f"{ldir}/{fname}.png")
            layers[fname] = im
            print(f"  layer {fname}: area864={int(masks[key].sum())}", flush=True)

        # PSD
        psd = PSDImage.new("RGBA", (W1, H1))
        for fname, _ in LAYER_ORDER:
            lay = PixelLayer.frompil(layers[fname], psd, name=fname)
            psd.append(lay)
        psd.save(f"{outd}/linshuang_{u}_live2d.psd")

        # 预览（按顺序合成）
        prev = Image.new("RGBA", (W1, H1), BG + (255,))
        for fname, _ in LAYER_ORDER:
            prev.alpha_composite(layers[fname])
        prev.convert("RGB").save(f"{outd}/_preview.jpg", quality=88)
        prev.convert("RGB").resize((W1 // 2, H1 // 2), Image.LANCZOS).save(f"{outd}/_preview_small.jpg", quality=88)

        # 12 层联系表
        tw, th = 240, 329
        sheet = Image.new("RGB", (tw * 4, th * 3), BG)
        for i, (fname, _) in enumerate(LAYER_ORDER):
            t = Image.new("RGBA", (W1, H1), (18, 18, 30, 255))
            t.alpha_composite(layers[fname])
            t = t.convert("RGB").resize((tw, th), Image.LANCZOS)
            d = ImageDraw.Draw(t)
            d.rectangle((0, 0, 96, 14), fill=(0, 0, 0))
            d.text((2, 1), fname, fill=(255, 255, 0))
            sheet.paste(t, ((i % 4) * tw, (i // 4) * th))
        sheet.save(f"{outd}/_layers_sheet.jpg", quality=86)
        print(f"[{u}] PSD + layers + preview saved -> {outd}", flush=True)


def _print_paths():
    print("ROOT         =", ROOT)
    print("SRC          =", SRC, "(存在)" if os.path.isdir(SRC) else "(缺失)")
    print("BASE         =", BASE, "(存在)" if os.path.isdir(BASE) else "(缺失)")
    print("OUT          =", OUT)
    print("COMFYUI_ROOT =", COMFYUI_ROOT, "(存在)" if os.path.isdir(COMFYUI_ROOT) else "(缺失)")
    print("CKPT         =", CKPT, "(存在)" if os.path.exists(CKPT) else "(缺失)")


if __name__ == "__main__":
    main()
