# -*- coding: utf-8 -*-
"""Live2D 路线 C · 第 3 步：压缩打包分层（透明像素 RGB 清零 + PSD 层按 bbox 裁剪存）。

- layers/*.png 仍是完整 2048x2806 画布（Editor 导入用），只是 alpha=0 处 RGB 清零，PNG 更小
- PSD 每层按 alpha 包围盒裁片 + offset（top/left），文件大幅变小，Editor/PS 里位置不变
用法：python tools/live2d_c/step3_pack.py [--char linshuang|baizhi] [0 1 2 3] | --dry-run | --help
环境变量：HHZ_ROOT（工程根，默认按本脚本位置向上三级）
"""
import os
import sys

import numpy as np
from PIL import Image
from psd_tools import PSDImage
from psd_tools.api.layers import PixelLayer

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import chars  # noqa: E402

ROOT = os.environ.get("HHZ_ROOT") or os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "art", "live2d_src")
W, H = 2048, 2806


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
    order = chars.layer_names(char_id)
    if "--dry-run" in rest:
        print("ROOT =", ROOT)
        print("OUT  =", OUT, "(存在)" if os.path.isdir(OUT) else "(缺失)")
        print("CHAR =", char_id, "LAYERS =", len(order))
        return
    rest = [x for x in rest if not x.startswith("--")]
    us = [int(x) for x in rest] or [0, 1, 2, 3]
    ready = [u for u in us if os.path.isdir(os.path.join(OUT, "%s_%d" % (char_id, u), "layers"))]
    if not ready:
        sys.exit("[错误] 找不到分层目录: %s/%s_<u>/layers（先跑 step2_build_layers.py --char %s）" % (OUT, char_id, char_id))
    for u in us:
        d = os.path.join(OUT, "%s_%d" % (char_id, u))
        ldir = os.path.join(d, "layers")
        if not os.path.isdir(ldir):
            print("skip", u)
            continue
        psd = PSDImage.new("RGBA", (W, H))
        for fn in order:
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
        out = f"{d}/{char_id}_{u}_live2d.psd"
        psd.save(out)
        chk = PSDImage.open(out)
        tot = sum(os.path.getsize(f"{ldir}/{fn}.png") for fn in order)
        print(f"[{char_id} {u}] psd={os.path.getsize(out)/1e6:.1f}MB layers={len(list(chk))} png_total={tot/1e6:.1f}MB "
              f"offsets={[ (l.name, l.offset) for l in list(chk)[:3] ]}", flush=True)


if __name__ == "__main__":
    main()
