# -*- coding: utf-8 -*-
"""Live2D 路线 C · 第 3 步：压缩打包分层（透明像素 RGB 清零 + PSD 层按 bbox 裁剪存）。

- layers/*.png 仍是完整 2048x2806 画布（Editor 导入用），只是 alpha=0 处 RGB 清零，PNG 更小
- PSD 每层按 alpha 包围盒裁片 + offset（top/left），文件大幅变小，Editor/PS 里位置不变
用法：python tools/live2d_c/step3_pack.py [0 1 2 3] | --dry-run | --help
环境变量：HHZ_ROOT（工程根，默认按本脚本位置向上三级）
"""
import os
import sys

import numpy as np
from PIL import Image
from psd_tools import PSDImage
from psd_tools.api.layers import PixelLayer

ROOT = os.environ.get("HHZ_ROOT") or os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "art", "live2d_src")
W, H = 2048, 2806
ORDER = ["01_body", "02_sword", "03_hair_back", "04_face", "05_brow_L", "06_brow_R",
         "07_eye_L", "08_eye_R", "09_mouth", "10_hair_front", "11_hand_L", "12_hand_R"]


def main():
    argv = sys.argv[1:]
    if "-h" in argv or "--help" in argv:
        print(__doc__)
        return
    if "--dry-run" in argv:
        print("ROOT =", ROOT)
        print("OUT  =", OUT, "(存在)" if os.path.isdir(OUT) else "(缺失)")
        return
    us = [int(x) for x in argv] or [0, 1, 2, 3]
    ready = [u for u in us if os.path.isdir(os.path.join(OUT, "linshuang_%d" % u, "layers"))]
    if not ready:
        sys.exit("[错误] 找不到分层目录: %s/linshuang_<u>/layers（先跑 step2_build_layers.py）" % OUT)
    for u in us:
        d = os.path.join(OUT, "linshuang_%d" % u)
        ldir = os.path.join(d, "layers")
        if not os.path.isdir(ldir):
            print("skip", u)
            continue
        psd = PSDImage.new("RGBA", (W, H))
        for fn in ORDER:
            p = f"{ldir}/{fn}.png"
            im = Image.open(p).convert("RGBA")
            a = np.asarray(im).copy()
            a[a[..., 3] == 0, :3] = 0
            im = Image.fromarray(a, "RGBA")
            im.save(p, optimize=True)
            bb = im.getchannel("A").getbbox()
            if bb is None:
                print("  empty layer", fn)
                continue
            crop = im.crop(bb)
            lay = PixelLayer.frompil(crop, psd, name=fn, top=bb[1], left=bb[0])
            psd.append(lay)
        out = f"{d}/linshuang_{u}_live2d.psd"
        psd.save(out)
        chk = PSDImage.open(out)
        tot = sum(os.path.getsize(f"{ldir}/{fn}.png") for fn in ORDER)
        print(f"[{u}] psd={os.path.getsize(out)/1e6:.1f}MB layers={len(list(chk))} png_total={tot/1e6:.1f}MB "
              f"offsets={[ (l.name, l.offset) for l in list(chk)[:3] ]}", flush=True)


if __name__ == "__main__":
    main()
