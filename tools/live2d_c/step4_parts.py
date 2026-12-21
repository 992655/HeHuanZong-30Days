# -*- coding: utf-8 -*-
"""路线 C · 第 4 步：把 2048 分层 PNG 转成 Godot 可用的 1024×1403 部件层（RGB 边缘外扩防黑边）。

为什么不能直接 resize 后存：step3_pack 把 alpha=0 处的 RGB 清零了；Godot 贴图线性过滤 + 缩小采样时，
透明像素的黑色 RGB 会被混进边缘 → 部件接缝出现黑线/黑斑。这里先把颜色按 alpha 预乘做面积缩小，
再用距离变换把最近的有效颜色填满 alpha=0 区域（RGB bleed），alpha 单独缩小后合成。
用法：python tools/live2d_c/step4_parts.py | --dry-run | --help
环境变量：HHZ_ROOT（工程根，默认按本脚本位置向上三级）
产出：art/live2d_parts/linshuang_{0..3}/{01_body..12_hand_R}.png  (1024×1403 RGBA)
"""
import os
import sys

import cv2
import numpy as np
from PIL import Image

ROOT = os.environ.get("HHZ_ROOT") or os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, "art", "live2d_src")
DST = os.path.join(ROOT, "art", "live2d_parts")
NAMES = ["01_body", "02_sword", "03_hair_back", "04_face", "05_brow_L", "06_brow_R",
         "07_eye_L", "08_eye_R", "09_mouth", "10_hair_front", "11_hand_L", "12_hand_R"]
W, H = 1024, 1403

# 需要向外扩 alpha 的层（让相邻层重叠 ~2px，避免两层各带半透明羽化边叠出黑缝）。
# 五官小件（眉/眼/嘴）下面压着不透明的 04_face，不需要扩，扩了反而会把睫毛涂粗。
DILATE = {"02_sword", "03_hair_back", "04_face", "10_hair_front", "11_hand_L", "12_hand_R"}


def bleed(rgb: np.ndarray, alpha: np.ndarray) -> np.ndarray:
    """alpha≈0 的像素取最近有效像素的 RGB（保持 alpha 不变）。"""
    valid = alpha > 0.004
    if valid.all() or not valid.any():
        return rgb
    # distanceTransformWithLabels 给每个像素找最近的 0 值像素（这里 0 = 无 alpha 的反面）
    inv = (~valid).astype(np.uint8)
    _, labels = cv2.distanceTransformWithLabels(inv, cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
    ys, xs = np.where(valid)
    lut_y = np.zeros(int(labels.max()) + 1, np.int32)
    lut_x = np.zeros(int(labels.max()) + 1, np.int32)
    lab = labels[ys, xs]
    lut_y[lab] = ys
    lut_x[lab] = xs
    yy = lut_y[labels]
    xx = lut_x[labels]
    out = rgb.copy()
    bad = ~valid
    out[bad] = rgb[yy[bad], xx[bad]]
    return out


def convert(u: int, name: str) -> None:
    im = Image.open(f"{SRC}/linshuang_{u}/layers/{name}.png").convert("RGBA")
    a = np.asarray(im, dtype=np.float32)
    al = a[..., 3] / 255.0
    pm = a[..., :3] * al[..., None]
    pm_s = cv2.resize(pm, (W, H), interpolation=cv2.INTER_AREA)
    al_s = cv2.resize(al, (W, H), interpolation=cv2.INTER_AREA)
    rgb = pm_s / np.maximum(al_s, 1e-4)[..., None]
    rgb = np.clip(rgb, 0, 255)
    rgb = bleed(rgb, al_s)
    if name in DILATE:
        k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))
        al_s = cv2.dilate(al_s, k)
        al_s = cv2.GaussianBlur(al_s, (3, 3), 0.55)
    out = np.dstack([rgb, al_s * 255.0]).round().clip(0, 255).astype(np.uint8)
    od = f"{DST}/linshuang_{u}"
    os.makedirs(od, exist_ok=True)
    Image.fromarray(out, "RGBA").save(f"{od}/{name}.png", optimize=True)


def main() -> None:
    argv = sys.argv[1:]
    if "-h" in argv or "--help" in argv:
        print(__doc__)
        return
    if "--dry-run" in argv:
        print("ROOT =", ROOT)
        print("SRC  =", SRC, "(存在)" if os.path.isdir(SRC) else "(缺失)")
        print("DST  =", DST)
        return
    missing = [os.path.join(SRC, "linshuang_%d" % u, "layers", n + ".png")
               for u in range(4) for n in NAMES
               if not os.path.exists(os.path.join(SRC, "linshuang_%d" % u, "layers", n + ".png"))]
    if missing:
        sys.exit("[错误] 缺少 %d 个分层输入（先跑 step2/step3）: %s%s"
                 % (len(missing), ", ".join(missing[:3]), " ..." if len(missing) > 3 else ""))
    tot = 0
    for u in range(4):
        for n in NAMES:
            convert(u, n)
            tot += os.path.getsize(os.path.join(DST, "linshuang_%d" % u, n + ".png"))
        print(f"[{u}] done", flush=True)
    print(f"total {tot / 1e6:.2f} MB")


if __name__ == "__main__":
    main()
