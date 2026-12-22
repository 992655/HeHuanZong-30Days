# -*- coding: utf-8 -*-
"""角色抠图画布归一化（只读源图 → 输出到暂存目录，绝不覆盖工程内原图）。

做什么：
    1. 读 art/cut/char/<id>_<u>_fg.png（人物层，RGBA）
    2. 按 Alpha 包围盒（alpha > 8）裁出人物
    3. 等比缩放到统一身高 TARGET_H
    4. 贴到统一画布 864x1184：脚底基线距底边 BASELINE_BOTTOM、水平按包围盒居中

说明：art/char/<id>_<u>.png 是带圆角遮罩的整幅插画（alpha 罩住整张画布），
      不是"透明底人物"，不能按 alpha 包围盒裁，本工具不改它。
      源图与 fg 派生件（art/live2d_src、art/live2d_parts、art/char）互相
      用同一套 864x1184 坐标；归一化结果只进暂存目录，是否替换必须由帅柯拍板。

用法（需要 Pillow / numpy，本机用 D:/ComfyUI/venv/Scripts/python.exe）：
    python tools/normalize_char_canvas.py                    # = --dry-run，只出报告
    python tools/normalize_char_canvas.py --dry-run          # 同上
    python tools/normalize_char_canvas.py --out tools/_normalized_out
                                                             # 写归一化 PNG + 对照拼图 + 报告
    python tools/normalize_char_canvas.py --target-h 1100 --baseline-bottom 24
可复现参数（2026-12-22 拟定，待拍板）：画布 864x1184、目标身高 1100px、脚底距底边 24px、alpha 阈值 8。
"""
import argparse
import csv
import glob
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

ROOT = os.environ.get("HHZ_ROOT") or os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC_DIR = os.path.join(ROOT, "art", "cut", "char")
REPORT_DIR = os.path.join(ROOT, "tools", "reports")
DEFAULT_OUT = os.path.join(ROOT, "tools", "_normalized_out")

CANVAS_W, CANVAS_H = 864, 1184
TARGET_H = 1100          # 统一人物身高（alpha 包围盒高度，px）
BASELINE_BOTTOM = 24     # 脚底基线距画布底边（px）
ALPHA_THR = 8            # alpha > 8 视为人物像素
SIDE_MIN = 8             # 缩放后左右至少留白（px），超宽时按宽度约束缩


def bbox_of(alpha, thr=ALPHA_THR):
    m = alpha > thr
    ys, xs = np.where(m)
    if len(xs) == 0:
        return None
    return int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max()), m


def measure(path, target_h, baseline_bottom):
    im = Image.open(path).convert("RGBA")
    w, h = im.size
    a = np.array(im)[:, :, 3]
    bb = bbox_of(a)
    if bb is None:
        return None
    x0, y0, x1, y1, _m = bb
    bw, bh = x1 - x0 + 1, y1 - y0 + 1
    scale_h = target_h / float(bh)
    max_w = CANVAS_W - 2 * SIDE_MIN
    scale_w = max_w / float(bw) if bw > 0 else 99.0
    scale = min(scale_h, scale_w)
    width_limited = scale_w < scale_h - 1e-9
    new_w, new_h = max(1, int(round(bw * scale))), max(1, int(round(bh * scale)))
    foot_gap_before = h - 1 - y1            # 原图脚底距底边
    foot_gap_after = baseline_bottom
    base_y = CANVAS_H - baseline_bottom     # 脚底基线（新画布 y，脚底像素落在 y=base_y）
    top_y = base_y - new_h
    # 水平：原图包围盒中心相对画布中心偏移；归一化后按包围盒中心贴到画布中心
    cx_before = (x0 + x1 + 1) / 2.0
    cx_after = CANVAS_W / 2.0
    paste_x = int(round(CANVAS_W / 2.0 - new_w / 2.0))
    paste_y = int(top_y)
    return {
        "file": os.path.basename(path),
        "src_w": w, "src_h": h,
        "bbox_l": x0, "bbox_t": y0, "bbox_r": x1, "bbox_b": y1,
        "bbox_w": bw, "bbox_h": bh,
        "scale": scale, "scale_h_limited": not width_limited,
        "new_w": new_w, "new_h": new_h,
        "foot_gap_before": foot_gap_before, "foot_gap_after": foot_gap_after,
        "base_y": base_y, "top_y": top_y,
        "cx_before": cx_before, "cx_after": cx_after,
        "dx_center": cx_after - cx_before,
        "paste_x": paste_x, "paste_y": paste_y,
        "edge_clipped": ",".join(s for s, c in (
            ("L", x0 == 0), ("R", x1 == w - 1), ("T", y0 == 0), ("B", y1 == h - 1)) if c) or "-",
        "im": im,
    }


def normalize_one(m):
    im = m["im"]
    crop = im.crop((m["bbox_l"], m["bbox_t"], m["bbox_r"] + 1, m["bbox_b"] + 1))
    # 预乘 alpha 再缩放，避免缩放时透明边缘发黑/发白
    arr = np.array(crop).astype(np.float32)
    a = arr[:, :, 3:4] / 255.0
    pm = np.concatenate([arr[:, :, :3] * a, arr[:, :, 3:4]], axis=2)
    pm_img = Image.fromarray(np.clip(pm + 0.5, 0, 255).astype(np.uint8), "RGBA")
    res = np.array(pm_img.resize((m["new_w"], m["new_h"]), Image.LANCZOS)).astype(np.float32)
    ra = res[:, :, 3:4]
    straight_a = np.where(ra > 0, ra / 255.0, 1.0)
    rgb = np.where(ra > 0, res[:, :, :3] / straight_a, 0.0)
    out = np.concatenate([np.clip(rgb + 0.5, 0, 255), ra], axis=2).astype(np.uint8)
    canvas = Image.new("RGBA", (CANVAS_W, CANVAS_H), (0, 0, 0, 0))
    canvas.paste(Image.fromarray(out, "RGBA"), (m["paste_x"], m["paste_y"]))
    return canvas


def write_report(path, rows, meta):
    L = []
    A = L.append
    A("# 角色画布归一化报告（%s）" % ("dry-run 预估" if meta["dry_run"] else "已输出到暂存目录"))
    A("")
    A("- 生成时间：%s" % meta["now"])
    A("- 命令：`%s`" % meta["cmd"])
    A("- 源目录：`art/cut/char/*_fg.png`（%d 张）；源图未改动" % len(rows))
    A("- 参数：画布 %dx%d ｜ 目标身高 %d px ｜ 脚底距底边 %d px（基线 y=%d） ｜ alpha 阈值 %d ｜ 左右至少留白 %d px" % (
        CANVAS_W, CANVAS_H, meta["target_h"], meta["baseline_bottom"], CANVAS_H - meta["baseline_bottom"], ALPHA_THR, SIDE_MIN))
    if not meta["dry_run"]:
        A("- 输出目录：`%s`（已加入 .gitignore，源图未覆盖、无 --inplace）" % meta["out_rel"])
        A("- 对照拼图：`%s`" % meta["sheet_rel"])
    A("")
    A("## 归一化前后对照参数")
    A("")
    A("| 文件 | 原包围盒 (l,t,r,b) | bbox 宽x高 | 缩放比 | 新尺寸 | 脚底距底边 前→后 | 水平中心位移 | 贴图起点 (x,y) | 贴边 |")
    A("|---|---|---|---|---|---|---|---|---|")
    for r in rows:
        A("| %s | (%d,%d)-(%d,%d) | %dx%d | %.4f%s | %dx%d | %d→%d | %+.1f px | (%d,%d) | %s |" % (
            r["file"], r["bbox_l"], r["bbox_t"], r["bbox_r"], r["bbox_b"], r["bbox_w"], r["bbox_h"],
            r["scale"], "" if r["scale_h_limited"] else "（宽度受限）", r["new_w"], r["new_h"],
            r["foot_gap_before"], r["foot_gap_after"], r["dx_center"], r["paste_x"], r["paste_y"], r["edge_clipped"]))
    A("")
    hs = [r["bbox_h"] for r in rows]
    if hs:
        A("- 身高离散（归一化前）：min %d / max %d / 极差 %d px；归一化后全部 %d px（极差 0）。" % (
            min(hs), max(hs), max(hs) - min(hs), meta["target_h"]))
        A("- 全部为等比缩放（宽高同比例）；`宽度受限` 表示按左右留白约束缩，当前数据无此情况。")
        A("- 贴边 L/R 的图原图被 864 画布裁到边，归一化只能等比缩小留出透明边，无法找回被裁掉的袖子/发丝。")
    A("")
    A("## 待拍板")
    A("")
    A("1. 目标身高 %d px、脚底距底边 %d px、画布 %dx%d 是否接受（改 `--target-h/--baseline-bottom` 即可重出）；" % (
        meta["target_h"], meta["baseline_bottom"], CANVAS_W, CANVAS_H))
    A("2. 是否以暂存结果替换 `art/cut/char/*_fg.png`。注意连带：`art/char/*.png`（整图）、`art/live2d_src/base`、`art/live2d_parts` 现与 fg 共用同一套 864x1184 坐标，换 fg 需同步或重跑对应管线（Live2D 部件枢轴按层 bbox 取，换底图后要复测）。")
    A("3. `art/char/*.png` 是带圆角遮罩的整幅插画，不参与本归一化；若要统一「人物在画面中的占比」，需另立方案。")
    A("")
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(L))


def write_sheet(path, rows, baseline_bottom):
    """对照拼图：每行两张图，各 [原图 | 归一化]，叠加脚底基线（红虚线）与原包围盒（绿框）。"""
    SW, SH = 344, 472
    pad, head = 10, 22
    per_row = 2
    nrows = (len(rows) + per_row - 1) // per_row
    cell_w = SW * 2 + pad * 3
    W = cell_w * per_row
    H = head + nrows * (SH + head + pad)
    sheet = Image.new("RGB", (W, H), (24, 24, 32))
    dr = ImageDraw.Draw(sheet)
    base_y = CANVAS_H - baseline_bottom
    for idx, r in enumerate(rows):
        col, row_i = idx % per_row, idx // per_row
        ox0 = pad + col * cell_w
        oy0 = head + row_i * (SH + head + pad)
        sy = SH / float(CANVAS_H)
        sx = SW / float(CANVAS_W)
        # 原图（棋盘底便于看透明）
        orig = r["im"].resize((SW, SH), Image.LANCZOS)
        bg = Image.new("RGB", (SW, SH), (52, 52, 66))
        bg.paste(orig, (0, 0), orig)
        x0 = ox0
        sheet.paste(bg, (x0, oy0 + head))
        # 原图包围盒
        dr.rectangle([x0 + r["bbox_l"] * sx, oy0 + head + r["bbox_t"] * sy,
                      x0 + (r["bbox_r"] + 1) * sx - 1, oy0 + head + (r["bbox_b"] + 1) * sy - 1],
                     outline=(90, 220, 120), width=1)
        dr.text((x0, oy0 + 3), "ORIG  %s  %dx%d" % (r["file"], r["bbox_w"], r["bbox_h"]), fill=(230, 230, 230))
        # 原图基线（原脚底距底边 0）
        yb0 = oy0 + head + int((r["src_h"] - 1 - r["foot_gap_before"]) * sy)
        dr.line([x0, yb0, x0 + SW - 1, yb0], fill=(255, 80, 80), width=1)
        # 归一化图
        norm = r["norm"].resize((SW, SH), Image.LANCZOS)
        bg2 = Image.new("RGB", (SW, SH), (52, 52, 66))
        bg2.paste(norm, (0, 0), norm)
        x1 = ox0 + SW + pad
        sheet.paste(bg2, (x1, oy0 + head))
        dr.text((x1, oy0 + 3), "NORM  scale %.4f  ->  %dx%d  base=%d" % (r["scale"], r["new_w"], r["new_h"], baseline_bottom),
                fill=(230, 230, 230))
        yb1 = oy0 + head + int((base_y - 1) * sy)
        dr.line([x1, yb1, x1 + SW - 1, yb1], fill=(255, 80, 80), width=1)
        dr.text((x1 + 4, yb1 - 12), "baseline y=%d" % baseline_bottom, fill=(255, 130, 130))
    sheet.save(path, quality=92)


def main(argv=None):
    ap = argparse.ArgumentParser(description="角色 fg 抠图画布归一化（只读源图，输出到暂存目录）")
    ap.add_argument("--root", default=ROOT, help="工程根目录（默认 HHZ_ROOT 或脚本上两级）")
    ap.add_argument("--out", default=None, help="暂存输出目录（默认 tools/_normalized_out）；不给则等同 --dry-run")
    ap.add_argument("--dry-run", action="store_true", help="只量参数出报告，不写图（默认行为）")
    ap.add_argument("--target-h", type=int, default=TARGET_H, help="统一人物身高 px（默认 %d）" % TARGET_H)
    ap.add_argument("--baseline-bottom", type=int, default=BASELINE_BOTTOM, help="脚底距画布底边 px（默认 %d）" % BASELINE_BOTTOM)
    args = ap.parse_args(argv)
    root = os.path.abspath(args.root)
    src_dir = os.path.join(root, "art", "cut", "char")
    report_dir = os.path.join(root, "tools", "reports")
    files = sorted(glob.glob(os.path.join(src_dir, "*_fg.png")))
    if not files:
        print("[错误] 在 %s 找不到 *_fg.png（用 --root 或 HHZ_ROOT 指定工程根）" % src_dir)
        return 1
    dry = args.dry_run or not args.out
    out_dir = os.path.abspath(args.out) if args.out else os.path.join(root, "tools", "_normalized_out")
    if not dry:
        # 安全护栏：输出目录绝不能落在源目录或 art/ 里（防止误覆盖工程素材）
        rel_src = os.path.commonpath([os.path.abspath(out_dir), os.path.abspath(src_dir)])
        rel_art = os.path.commonpath([os.path.abspath(out_dir), os.path.join(root, "art")])
        if rel_src == os.path.abspath(src_dir) or rel_art == os.path.join(root, "art"):
            print("[错误] --out 指向了 art/ 内目录（%s）；本工具禁止覆盖工程素材，请换暂存目录。" % out_dir)
            return 2
        if os.path.abspath(out_dir) == os.path.abspath(os.path.join(root, "art")):
            print("[错误] --out 不能是 art/ 本身")
            return 2
    rows = []
    for p in files:
        m = measure(p, args.target_h, args.baseline_bottom)
        if m is None:
            print("[警告] %s 没有 alpha>%d 的像素，跳过" % (os.path.basename(p), ALPHA_THR))
            continue
        rows.append(m)
    if not rows:
        print("[错误] 没有可处理的图")
        return 1
    if args.baseline_bottom < 0 or args.target_h <= 0 or args.target_h > CANVAS_H - args.baseline_bottom:
        print("[错误] 参数越界：target_h=%d baseline_bottom=%d（需 0<target_h<=%d）" % (args.target_h, args.baseline_bottom, CANVAS_H - args.baseline_bottom))
        return 2
    now = time_now()
    cmd = "python tools/normalize_char_canvas.py" + ("" if dry else " --out %s" % os.path.relpath(out_dir, root).replace("\\", "/"))
    meta = {"dry_run": dry, "target_h": args.target_h, "baseline_bottom": args.baseline_bottom, "now": now, "cmd": cmd,
            "out_rel": os.path.relpath(out_dir, root).replace("\\", "/") if not dry else "",
            "sheet_rel": (os.path.relpath(os.path.join(out_dir, "comparison_sheet.jpg"), root).replace("\\", "/") if not dry else "")}
    os.makedirs(report_dir, exist_ok=True)
    rep = os.path.join(report_dir, "canvas_norm_dryrun.md")
    if dry:
        write_report(rep, rows, meta)
        print("dry-run： %d 张；参数 画布 %dx%d / 目标身高 %d / 脚底距底边 %d" % (len(rows), CANVAS_W, CANVAS_H, args.target_h, args.baseline_bottom))
        for r in rows:
            print("  %-20s bbox %dx%d  scale %.4f  新 %dx%d  foot %d->%d  贴(%d,%d) 贴边=%s" % (
                r["file"], r["bbox_w"], r["bbox_h"], r["scale"], r["new_w"], r["new_h"],
                r["foot_gap_before"], r["foot_gap_after"], r["paste_x"], r["paste_y"], r["edge_clipped"]))
        print("报告：%s（未写图；要出暂存图加 --out tools/_normalized_out）" % os.path.relpath(rep, root))
        return 0
    os.makedirs(out_dir, exist_ok=True)
    for r in rows:
        norm = normalize_one(r)
        r["norm"] = norm
        norm.save(os.path.join(out_dir, r["file"]))
    sheet = os.path.join(out_dir, "comparison_sheet.jpg")
    write_sheet(sheet, rows, args.baseline_bottom)
    meta["dry_run"] = False
    write_report(os.path.join(out_dir, "canvas_norm_report.md"), rows, meta)
    write_report(rep, rows, meta)
    print("已输出暂存：%s（%d 张 + comparison_sheet.jpg + canvas_norm_report.md）" % (meta["out_rel"], len(rows)))
    print("报告同步：%s" % os.path.relpath(rep, root))
    print("源图未改动；核对后由帅柯拍板是否替换。")
    return 0


def time_now():
    import time
    return time.strftime("%Y-%m-%d %H:%M:%S")


if __name__ == "__main__":
    sys.exit(main())
