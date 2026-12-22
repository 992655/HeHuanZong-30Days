# -*- coding: utf-8 -*-
"""Live2D 路线 C · 第 2 步：在 864 原图上切部件 mask，并切出 2048 分层 PNG + PSD 草稿。

输入： art/live2d_src/base/<char>_<u>_2048.png（step1 超分结果）
      art/cut/char/<char>_<u>_fg.png（864 原图，用于坐标与 SAM）
输出： art/live2d_src/<char>_<u>/layers/...（2048x2806 RGBA）
      art/live2d_src/<char>_<u>/<char>_<u>_live2d.psd（同顺序图层）
      art/live2d_src/<char>_<u>/_preview.jpg 与 _layers_sheet.jpg

方法：
  · SAM(vit_b) 按 landmark prompt 取 眼 / 脸 / 前发 / 后发 / 手（凌霜另有剑；白芷是狐耳 ear_L/ear_R）
  · 唇色（R-G/R-B 阈值，可逐角色覆盖 cfg["mouth_rule"]）取嘴；眉用 face 内暗线 + 连通块
  · 脸层：SAM face 减掉五官后，用 cv2.inpaint 补出眼窝/嘴底（草稿级，正式美术要手绘）
  · body：fg 全集减去以上所有层
角色图层顺序、SAM 点位、眉嘴区、逐衣装覆盖全部在 `tools/live2d_c/chars.py`。
用法：python tools/live2d_c/step2_build_layers.py [--char linshuang|baizhi] [0 1 2 3] | --dry-run | --help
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

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import chars  # noqa: E402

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
DEFAULT_MOUTH_RULE = {"rg": 12, "rb": 10, "rmin": 110}


def largest_cc(m, min_area=20):
    n, lab, st, _ = cv2.connectedComponentsWithStats(m.astype(np.uint8), 8)
    if n <= 1:
        return np.zeros_like(m, dtype=bool)
    idx = 1 + int(np.argmax(st[1:, 4]))
    return lab == idx


def build_img(char_id, u):
    im = Image.open(f"{SRC}/{char_id}_{u}_fg.png").convert("RGBA")
    bg = Image.new("RGBA", im.size, BG + (255,))
    bg.alpha_composite(im)
    return np.asarray(bg.convert("RGB")), np.asarray(im)[..., 3].astype(np.float32) / 255.0


def build_masks(rgb, alpha, pred, und, cfg):
    H, W, _ = rgb.shape
    pred.set_image(rgb)
    masks = {}
    parts = dict(cfg["sam_parts"])
    parts.update(cfg.get("und_override", {}).get(und, {}))
    for name, spec in parts.items():
        if spec is None:
            # 覆盖项为 None = 该衣装禁用此部件（置全零 mask → 层级保留透明占位，白芷 und1-3 的 hair_add* / hair_back）
            masks[name] = np.zeros((H, W), bool)
            print(f"  SAM {name}: disabled by override (空掩码)", flush=True)
            continue
        pos, neg, box = spec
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

    # 嘴：唇部偏红（逐角色阈值），限制在嘴区并取最大连通块，略闭合并羽化
    rule = cfg.get("mouth_rule", DEFAULT_MOUTH_RULE)
    mouth_reg = cfg["mouth_reg"]
    mreg = reg(*mouth_reg)
    lip = (R - G > rule["rg"]) & (R - B > rule["rb"]) & (R > rule["rmin"]) & mreg & masks["face"]
    lip = largest_cc(lip, 30)
    lip = cv2.morphologyEx(lip.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((3, 3), np.uint8)).astype(bool)
    lip &= reg(mouth_reg[0] - 4, mouth_reg[1] - 4, mouth_reg[2] + 4, mouth_reg[3] + 4)
    masks["mouth"] = lip

    # 眉：在眉区里取 face 内比周围暗的线（gray<165），取最大连通块，膨胀
    for nm, r in cfg["brow_reg"].items():
        rm = reg(*r)
        cand = (gray < 165) & rm & masks["face"]
        cand = cv2.morphologyEx(cand.astype(np.uint8), cv2.MORPH_OPEN, np.ones((2, 2), np.uint8)).astype(bool)
        cc = largest_cc(cand, 20)
        cc = cv2.dilate(cc.astype(np.uint8), np.ones((3, 2), np.uint8)).astype(bool)
        masks[nm] = cc

    # 组成互斥的最终层（优先级从高到低裁切）
    z = np.zeros((H, W), bool)
    hair_front = masks["hair_front"]
    eyeL = masks["eye_L"] & ~hair_front
    eyeR = masks["eye_R"] & ~hair_front
    mouth = masks["mouth"] & ~hair_front
    browL = masks["brow_L"] & ~(eyeL | eyeR | hair_front)
    browR = masks["brow_R"] & ~(eyeL | eyeR | hair_front)
    # 脸层保留五官位置（alpha 不挖洞），洞内 RGB 用 inpaint 底图，由上面的眼/嘴/眉层盖住
    face = masks["face"] & ~hair_front
    # 额外层（白芷狐耳）：画在脸与前发之间，不压脸也不被前发重复占住
    earL = (masks["ear_L"] & ~face & ~hair_front) if "ear_L" in masks else z
    earR = (masks["ear_R"] & ~face & ~hair_front) if "ear_R" in masks else z
    hair_back = (masks["hair_back"] | masks.get("hair_addL", z) | masks.get("hair_addR", z)) & ~hair_front & ~face & ~earL & ~earR
    hand_R = masks["hand_R"]
    hand_L = masks["hand_L"]
    sword = (masks["sword"] & ~(hand_R | hand_L)) if "sword" in masks else z
    used = eyeL | eyeR | mouth | browL | browR | hair_front | hair_back | face | earL | earR | hand_L | hand_R | sword
    body = (alpha > 0.5) & ~used
    return {
        "eye_L": eyeL, "eye_R": eyeR, "mouth": mouth, "brow_L": browL, "brow_R": browR,
        "hair_front": hair_front, "hair_back": hair_back, "face": face,
        "ear_L": earL, "ear_R": earR, "hand_L": hand_L, "hand_R": hand_R, "sword": sword, "body": body,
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


def _print_paths(char_id):
    print("ROOT         =", ROOT)
    print("CHAR         =", char_id)
    print("SRC          =", SRC, "(存在)" if os.path.isdir(SRC) else "(缺失)")
    print("BASE         =", BASE, "(存在)" if os.path.isdir(BASE) else "(缺失)")
    print("OUT          =", OUT)
    print("COMFYUI_ROOT =", COMFYUI_ROOT, "(存在)" if os.path.isdir(COMFYUI_ROOT) else "(缺失)")
    print("CKPT         =", CKPT, "(存在)" if os.path.exists(CKPT) else "(缺失)")
    print("LAYERS       =", ", ".join(chars.layer_names(char_id)))


def main():
    argv = sys.argv[1:]
    if "-h" in argv or "--help" in argv:
        print(__doc__)
        return
    char_id = "linshuang"
    rest = []
    i = 0
    while i < len(argv):
        a = argv[i]
        if a == "--char":
            char_id = argv[i + 1]
            i += 2
            continue
        if a.startswith("--char="):
            char_id = a.split("=", 1)[1]
            i += 1
            continue
        rest.append(a)
        i += 1
    cfg = chars.get(char_id)
    layer_order = cfg["layers"]
    if "--dry-run" in rest:
        _print_paths(char_id)
        return
    rest = [x for x in rest if not x.startswith("--")]
    us = [int(x) for x in rest] or [0, 1, 2, 3]
    if not os.path.exists(CKPT):
        sys.exit("[错误] 找不到 SAM 权重: %s。请设置环境变量 HHZ_SAM_CKPT 指向 .pth，"
                 "或 COMFYUI_ROOT 指向 ComfyUI 根目录（当前 %s）。" % (CKPT, COMFYUI_ROOT))
    need = ([os.path.join(SRC, "%s_%d_fg.png" % (char_id, u)) for u in us]
            + [os.path.join(BASE, "%s_%d_2048.png" % (char_id, u)) for u in us])
    missing = [p for p in need if not os.path.exists(p)]
    if missing:
        sys.exit("[错误] 缺少输入文件（2048 底图需先跑 step1_upscale.py --char %s）:\n  " % char_id + "\n  ".join(missing))
    sam = sam_model_registry["vit_b"](checkpoint=CKPT)
    sam.to("cuda" if torch.cuda.is_available() else "cpu")
    pred = SamPredictor(sam)
    for u in us:
        print(f"=== {char_id} und {u} ===", flush=True)
        rgb864, alpha864 = build_img(char_id, u)
        base = Image.open(f"{BASE}/{char_id}_{u}_2048.png").convert("RGBA")
        bs = np.asarray(base)
        base_rgb = bs[..., :3].copy()
        base_a = bs[..., 3].astype(np.float32) / 255.0

        masks = build_masks(rgb864, alpha864, pred, u, cfg)
        face_fill = inpaint_face(rgb864, masks)
        face_fill_up = cv2.resize(face_fill, (W1, H1), interpolation=cv2.INTER_CUBIC)

        outd = f"{OUT}/{char_id}_{u}"
        ldir = outd + "/layers"
        os.makedirs(ldir, exist_ok=True)

        layers = {}
        for fname, key in layer_order:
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
        for fname, _ in layer_order:
            lay = PixelLayer.frompil(layers[fname], psd, name=fname)
            psd.append(lay)
        psd.save(f"{outd}/{char_id}_{u}_live2d.psd")

        # 预览（按顺序合成）
        prev = Image.new("RGBA", (W1, H1), BG + (255,))
        for fname, _ in layer_order:
            prev.alpha_composite(layers[fname])
        prev.convert("RGB").save(f"{outd}/_preview.jpg", quality=88)
        prev.convert("RGB").resize((W1 // 2, H1 // 2), Image.LANCZOS).save(f"{outd}/_preview_small.jpg", quality=88)

        # 联系表
        n = len(layer_order)
        cols = 4
        rows = (n + cols - 1) // cols
        tw, th = 240, 329
        sheet = Image.new("RGB", (tw * cols, th * rows), BG)
        for i, (fname, _) in enumerate(layer_order):
            t = Image.new("RGBA", (W1, H1), (18, 18, 30, 255))
            t.alpha_composite(layers[fname])
            t = t.convert("RGB").resize((tw, th), Image.LANCZOS)
            d = ImageDraw.Draw(t)
            d.rectangle((0, 0, 110, 14), fill=(0, 0, 0))
            d.text((2, 1), fname, fill=(255, 255, 0))
            sheet.paste(t, ((i % cols) * tw, (i // cols) * th))
        sheet.save(f"{outd}/_layers_sheet.jpg", quality=86)
        print(f"[{char_id} {u}] PSD + layers + preview saved -> {outd}", flush=True)


if __name__ == "__main__":
    main()
