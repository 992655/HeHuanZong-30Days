# -*- coding: utf-8 -*-
"""把动态 CG 的帧序列长图在「10×1（8960×512）」与「5×2（4480×1024）」两种图集布局间互转。

背景：单张图集宽 8960px，超过部分老核显 / 虚拟机 / GL Compatibility 驱动的 8192 纹理上限，
也用满显存；改成 5×2 后最宽 4480。帧内容不变，只是重新排布（无重采样，像素无损）。

用法：
  python tools/repack_cg_strips.py            # 10×1 → 5×2（默认，幂等：已是 5×2 则跳过）
  python tools/repack_cg_strips.py --to-10x1  # 还原回 10×1
"""
import os, sys, glob
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
VIDEO = os.path.join(ROOT, "cg", "video")
FW, FH = 896, 512
FRAMES_PER_STRIP = 10


def repack(path, src_cols, src_rows, dst_cols, dst_rows):
    im = Image.open(path).convert("RGB")
    sw, sh = FW * src_cols, FH * src_rows
    if im.size != (sw, sh):
        return False
    # 逐帧取出（按行优先）
    frames = []
    for i in range(FRAMES_PER_STRIP):
        c, r = i % src_cols, i // src_cols
        frames.append(im.crop((c * FW, r * FH, (c + 1) * FW, (r + 1) * FH)))
    # 第 10 张（strip_10）只有 6 帧，剩余空位补黑
    out = Image.new("RGB", (FW * dst_cols, FH * dst_rows), (0, 0, 0))
    for i, fr in enumerate(frames):
        c, r = i % dst_cols, i // dst_cols
        out.paste(fr, (c * FW, r * FH))
    # 原子写：先写同目录临时文件，成功后再 os.replace 覆盖，避免中途中断损坏图集
    tmp = path + ".tmp.jpg"
    out.save(tmp, quality=95, subsampling=0)
    os.replace(tmp, path)
    return True


def main():
    to_old = "--to-10x1" in sys.argv
    src_cols, src_rows = (5, 2) if to_old else (10, 1)
    dst_cols, dst_rows = (10, 1) if to_old else (5, 2)
    files = sorted(glob.glob(os.path.join(VIDEO, "*", "strip_*.jpg")))
    done = skip = 0
    for p in files:
        if repack(p, src_cols, src_rows, dst_cols, dst_rows):
            done += 1
        else:
            skip += 1
    print("repack %dx%d -> %dx%d : done=%d skip=%d" % (src_cols, src_rows, dst_cols, dst_rows, done, skip))


if __name__ == "__main__":
    main()
