# -*- coding: utf-8 -*-
"""Live2D 路线 C · 第 3 步：压缩打包分层（透明像素 RGB 清零 + PSD 层按 bbox 裁剪存）。

- layers/*.png 仍是完整 2048x2806 画布（Editor 导入用），只是 alpha=0 处 RGB 清零，PNG 更小
- PSD 每层按 alpha 包围盒裁片 + offset（top/left），文件大幅变小，Editor/PS 里位置不变
用法：D:/ComfyUI/venv/Scripts/python.exe tools/live2d_c/step3_pack.py [0 1 2 3]
"""
import os
import sys

import numpy as np
from PIL import Image
from psd_tools import PSDImage
from psd_tools.api.layers import PixelLayer

OUT = "E:/Games/HeHuanZong/art/live2d_src"
W, H = 2048, 2806
ORDER = ["01_body", "02_sword", "03_hair_back", "04_face", "05_brow_L", "06_brow_R",
         "07_eye_L", "08_eye_R", "09_mouth", "10_hair_front", "11_hand_L", "12_hand_R"]


def main():
    for u in ([int(x) for x in sys.argv[1:]] or [0, 1, 2, 3]):
        d = f"{OUT}/linshuang_{u}"
        ldir = d + "/layers"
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
