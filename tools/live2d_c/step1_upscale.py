# -*- coding: utf-8 -*-
"""Live2D 路线 C · 第 1 步：把角色四套衣装 fg 超分到 2048x2806（含 alpha）。

- 模型：spandrel 加载 ComfyUI 的 4x-AnimeSharp.pth（RRDBNet ESRGAN，动漫厚涂向）
- 透明区 RGB 先做最近邻填充，避免黑底渗边
- alpha 与 RGB 都过模型，再 Lanczos 缩到 TARGET
- 分块推理（tile=384, overlap=24），适配 10GB 显存
用法：python tools/live2d_c/step1_upscale.py [--char linshuang|baizhi] [0 1 2 3] | --dry-run | --help
环境变量：HHZ_ROOT（工程根，默认按本脚本位置向上三级）、COMFYUI_ROOT（默认 D:/ComfyUI）、HHZ_UPSCALE_MODEL（可选，覆盖模型路径）
"""
import os
import sys
import time

import cv2
import numpy as np
import torch
from PIL import Image
from scipy import ndimage
from spandrel import ModelLoader

ROOT = os.environ.get("HHZ_ROOT") or os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
COMFYUI_ROOT = os.environ.get("COMFYUI_ROOT", "D:/ComfyUI")
SRC = os.path.join(ROOT, "art", "cut", "char")
OUT = os.path.join(ROOT, "art", "live2d_src", "base")
MODEL_PATH = os.environ.get("HHZ_UPSCALE_MODEL") or os.path.join(
    COMFYUI_ROOT, "models", "upscale_models", "4x-AnimeSharp.pth")
FALLBACK = os.path.join(COMFYUI_ROOT, "models", "upscale_models", "RealESRGAN_x4plus.pth")
TARGET = (2048, 2806)


def load_desc(path):
    d = ModelLoader().load_from_file(path)
    d.eval()
    if torch.cuda.is_available():
        d.to("cuda")
    return d


def upscale_tile(d, img, tile=384, ov=24):
    """img: float32 HxWx3 [0,1] -> float32 (H*s)x(W*s)x3"""
    s = int(d.scale)
    H, W, _ = img.shape
    dev = torch.device("cuda:0" if torch.cuda.is_available() else "cpu")
    t = torch.from_numpy(np.ascontiguousarray(img)).permute(2, 0, 1)[None].to(dev)
    out = torch.zeros(1, 3, H * s, W * s, device=dev)
    for y in range(0, H, tile):
        for x in range(0, W, tile):
            y0 = max(0, y - ov)
            x0 = max(0, x - ov)
            y1 = min(H, y + tile + ov)
            x1 = min(W, x + tile + ov)
            patch = t[:, :, y0:y1, x0:x1]
            ph, pw = patch.shape[2], patch.shape[3]
            m = 8
            pad_h = (m - ph % m) % m
            pad_w = (m - pw % m) % m
            if pad_h or pad_w:
                patch = torch.nn.functional.pad(patch, (0, pad_w, 0, pad_h), mode="reflect")
            with torch.no_grad():
                res = d(patch)
            res = res[:, :, : ph * s, : pw * s]
            cy0 = (y - y0) * s
            cx0 = (x - x0) * s
            cy1 = cy0 + (min(H, y + tile) - y) * s
            cx1 = cx0 + (min(W, x + tile) - x) * s
            out[:, :, y * s: min(H, y + tile) * s, x * s: min(W, x + tile) * s] = res[:, :, cy0:cy1, cx0:cx1]
    return out[0].clamp(0, 1).permute(1, 2, 0).cpu().numpy()


def fill_transparent(rgb, alpha):
    """透明区 RGB 用最近不透明像素填充（避免超分时黑边渗入）"""
    solid = alpha > (8.0 / 255.0)
    if solid.all():
        return rgb
    ind = ndimage.distance_transform_edt(~solid, return_distances=False, return_indices=True)
    return rgb[ind[0], ind[1]]


def process(d, u, char_id="linshuang"):
    t0 = time.time()
    im = Image.open(f"{SRC}/{char_id}_{u}_fg.png").convert("RGBA")
    a = np.asarray(im, dtype=np.float32) / 255.0
    rgb = a[..., :3]
    al = a[..., 3]
    rgb_f = fill_transparent(rgb, al)
    print(f"[{u}] rgb upscale {rgb_f.shape} ...", flush=True)
    srgb = upscale_tile(d, rgb_f)
    print(f"[{u}] rgb -> {srgb.shape}  {time.time()-t0:.1f}s", flush=True)
    # alpha 同样走模型（单通道复制 3 份）
    a3 = np.repeat(al[..., None], 3, axis=2)
    sal = upscale_tile(d, a3)[..., 0]
    print(f"[{u}] alpha done {time.time()-t0:.1f}s", flush=True)
    # 缩到目标尺寸
    srgb8 = (srgb * 255.0 + 0.5).clip(0, 255).astype(np.uint8)
    sal8 = (sal * 255.0 + 0.5).clip(0, 255).astype(np.uint8)
    rgb_r = cv2.resize(srgb8, TARGET, interpolation=cv2.INTER_LANCZOS4)
    al_r = cv2.resize(sal8, TARGET, interpolation=cv2.INTER_LANCZOS4)
    out = np.dstack([rgb_r, al_r])
    os.makedirs(OUT, exist_ok=True)
    im_out = Image.fromarray(out, "RGBA")
    path = f"{OUT}/{char_id}_{u}_2048.png"
    im_out.save(path)
    print(f"[{u}] saved {path} {im_out.size} in {time.time()-t0:.1f}s", flush=True)


def parse_char(argv):
    """抽出 --char <id> / --char=<id>，返回 (char_id, 其余参数)。"""
    char_id = "linshuang"
    rest = []
    i = 0
    while i < len(argv):
        a = argv[i]
        if a == "--char" and i + 1 < len(argv):
            char_id = argv[i + 1]
            i += 2
            continue
        if a.startswith("--char="):
            char_id = a.split("=", 1)[1]
            i += 1
            continue
        rest.append(a)
        i += 1
    return char_id, rest


def main():
    argv = sys.argv[1:]
    if "-h" in argv or "--help" in argv:
        print(__doc__)
        return
    char_id, rest = parse_char(argv)
    if "--dry-run" in rest:
        _print_paths()
        return
    rest = [x for x in rest if not x.startswith("--")]
    us = [int(x) for x in rest] or [0, 1, 2, 3]
    path = MODEL_PATH if os.path.exists(MODEL_PATH) else FALLBACK
    if not os.path.exists(path):
        sys.exit("[错误] 找不到超分模型: %s（备选 %s）。请设置环境变量 COMFYUI_ROOT 指向 ComfyUI 根目录，"
                 "或 HHZ_UPSCALE_MODEL 直接指向 .pth 文件。" % (MODEL_PATH, FALLBACK))
    missing = [os.path.join(SRC, "%s_%d_fg.png" % (char_id, u)) for u in us
               if not os.path.exists(os.path.join(SRC, "%s_%d_fg.png" % (char_id, u)))]
    if missing:
        sys.exit("[错误] 找不到立绘输入: %s（需要跑过 tools/cutout_chars.py post）" % ", ".join(missing))
    print("char:", char_id, "model:", path, "cuda:", torch.cuda.is_available(), flush=True)
    d = load_desc(path)
    for u in us:
        process(d, u, char_id)


def _print_paths():
    path = MODEL_PATH if os.path.exists(MODEL_PATH) else FALLBACK
    print("ROOT       =", ROOT)
    print("SRC        =", SRC, "(存在)" if os.path.isdir(SRC) else "(缺失)")
    print("OUT        =", OUT)
    print("MODEL_PATH =", MODEL_PATH, "(存在)" if os.path.exists(MODEL_PATH) else "(缺失)")
    print("FALLBACK   =", FALLBACK, "(存在)" if os.path.exists(FALLBACK) else "(缺失)")
    print("使用模型   =", path if os.path.exists(path) else "(无可用模型)")


if __name__ == "__main__":
    main()
