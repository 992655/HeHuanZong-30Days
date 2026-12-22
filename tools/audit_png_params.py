# -*- coding: utf-8 -*-
"""PNG 元数据审计：扫描 art/char/*.png 与 art/pose/*.png，读 tEXt/iTXt/zTXt 里的
ComfyUI prompt（API 格式）/ workflow（UI 格式），抽出出图参数并与基线逐项比对。

只读纯标准库（struct/zlib/json），不依赖 PIL，也不改任何图片。

用法：
    python tools/audit_png_params.py                 # 扫描并写 tools/reports/png_audit.{md,csv}
    python tools/audit_png_params.py --no-write      # 只打印摘要，不落盘
    python tools/audit_png_params.py --out-dir D:/tmp/rep
    python tools/audit_png_params.py --root E:/Games/HeHuanZong   # 也可用环境变量 HHZ_ROOT

基线（2026-12-22 按实测多数值拍板，不是任务单初稿里的 DPM++ 2M Karras / CFG 5.2）：
    checkpoint NoobAI-XL*  /  sampler euler_ancestral  /  scheduler normal
    steps 30  /  cfg 5.0  /  画布 896x1344
实测：art/char 18 张无任何文本块；art/pose 21 张只有 tEXt `prompt`（无 `workflow` 键）。
"""
import argparse
import csv
import json
import os
import struct
import sys
import time
import zlib

ROOT = os.environ.get("HHZ_ROOT") or os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEFAULT_OUT = os.path.join(ROOT, "tools", "reports")

# 基线：实测多数值（21 张 pose 里 18 张为 cfg 5.0，全体 euler_ancestral + normal + 30 步 + 896x1344）
BASELINE = {
    "ckpt": "NoobAI-XL",          # ckpt_name 以该子串开头/包含即通过
    "sampler": "euler_ancestral",
    "scheduler": "normal",
    "steps": 30,
    "cfg": 5.0,
    "size": (896, 1344),
}
EPS = 1e-6


# ---------------------------------------------------------------- PNG chunk ----
def read_chunks(path):
    """返回 (width, height, text_chunks_dict, all_chunk_types)。"""
    with open(path, "rb") as f:
        data = f.read()
    if len(data) < 8 or data[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError("不是有效 PNG（签名不对）")
    i = 8
    w = h = None
    texts = {}
    types = []
    n = len(data)
    while i + 8 <= n:
        ln, = struct.unpack(">I", data[i:i + 4])
        ctype = data[i + 4:i + 8].decode("latin-1")
        body = data[i + 8:i + 8 + ln]
        types.append(ctype)
        if ctype == "IHDR" and ln >= 8:
            w, h = struct.unpack(">II", body[:8])
        elif ctype == "tEXt":
            k, _, v = body.partition(b"\0")
            texts.setdefault(k.decode("latin-1"), []).append(("tEXt", v.decode("latin-1", "replace")))
        elif ctype == "zTXt":
            k, _, rest = body.partition(b"\0")
            if rest[:1] == b"\0":
                try:
                    v = zlib.decompress(rest[1:])
                    texts.setdefault(k.decode("latin-1"), []).append(("zTXt", v.decode("utf-8", "replace")))
                except Exception as e:
                    texts.setdefault(k.decode("latin-1"), []).append(("zTXt", "<解压失败: %s>" % e))
        elif ctype == "iTXt":
            k, _, rest = body.partition(b"\0")
            if len(rest) >= 2:
                comp_flag = rest[0]
                rest = rest[2:]
                _lang, _, rest = rest.partition(b"\0")
                _tlang, _, text = rest.partition(b"\0")
                try:
                    if comp_flag == 1:
                        text = zlib.decompress(text)
                    texts.setdefault(k.decode("latin-1"), []).append(("iTXt", text.decode("utf-8", "replace")))
                except Exception as e:
                    texts.setdefault(k.decode("latin-1"), []).append(("iTXt", "<解压失败: %s>" % e))
        i += 12 + ln
        if ctype == "IEND":
            break
    return w, h, texts, types


# ------------------------------------------------------- ComfyUI 参数提取 ----
def _first(d, *keys):
    for k in keys:
        if k in d and d[k] not in (None, ""):
            return d[k]
    return None


def extract_from_api_prompt(js):
    """ComfyUI API 格式：{node_id: {class_type, inputs}}。返回参数 dict。"""
    out = {"format": "api", "ckpt": [], "vae": [], "sampler": [], "scheduler": [], "steps": [],
           "cfg": [], "seed": [], "latent": [], "denoise": []}

    def add(k, v):
        if v is None:
            return
        if v not in out[k]:
            out[k].append(v)

    for _nid, node in (js or {}).items():
        if not isinstance(node, dict):
            continue
        inp = node.get("inputs") or {}
        ct = str(node.get("class_type") or "")
        if "ckpt_name" in inp:
            add("ckpt", inp.get("ckpt_name"))
        if "vae_name" in inp:
            add("vae", inp.get("vae_name"))
        if "sampler_name" in inp:
            add("sampler", inp.get("sampler_name"))
        if "scheduler" in inp:
            add("scheduler", inp.get("scheduler"))
        if "steps" in inp:
            add("steps", inp.get("steps"))
        if "cfg" in inp:
            add("cfg", inp.get("cfg"))
        if "seed" in inp or "noise_seed" in inp:
            add("seed", _first(inp, "seed", "noise_seed"))
        if "denoise" in inp:
            add("denoise", inp.get("denoise"))
        if ct == "EmptyLatentImage" or ("width" in inp and "height" in inp and "latent" not in ct.lower()):
            if "width" in inp and "height" in inp:
                add("latent", (inp.get("width"), inp.get("height")))
    return out


def extract_from_ui_workflow(js):
    """ComfyUI UI 格式：{"nodes": [{type, widgets_values}]}。widgets_values 可能是 dict 或 list。"""
    out = {"format": "workflow", "ckpt": [], "vae": [], "sampler": [], "scheduler": [], "steps": [],
           "cfg": [], "seed": [], "latent": [], "denoise": []}

    def add(k, v):
        if v is None:
            return
        if v not in out[k]:
            out[k].append(v)

    for node in (js or {}).get("nodes") or []:
        if not isinstance(node, dict):
            continue
        ct = str(node.get("type") or "")
        wv = node.get("widgets_values")
        if isinstance(wv, dict):
            if "ckpt_name" in wv:
                add("ckpt", wv["ckpt_name"])
            if "vae_name" in wv:
                add("vae", wv["vae_name"])
            if "sampler_name" in wv:
                add("sampler", wv["sampler_name"])
            if "scheduler" in wv:
                add("scheduler", wv["scheduler"])
            if "steps" in wv:
                add("steps", wv["steps"])
            if "cfg" in wv:
                add("cfg", wv["cfg"])
            if "seed" in wv or "noise_seed" in wv:
                add("seed", _first(wv, "seed", "noise_seed"))
            if "width" in wv and "height" in wv:
                add("latent", (wv["width"], wv["height"]))
        elif isinstance(wv, list):
            if ct == "CheckpointLoaderSimple" and len(wv) >= 1:
                add("ckpt", wv[0])
            elif ct == "VAELoader" and len(wv) >= 1:
                add("vae", wv[0])
            elif ct == "EmptyLatentImage" and len(wv) >= 2:
                add("latent", (wv[0], wv[1]))
            elif "KSampler" in ct and len(wv) >= 6:
                # [seed, control_after_generate, steps, cfg, sampler_name, scheduler, denoise]
                add("seed", wv[0])
                add("steps", wv[2])
                add("cfg", wv[3])
                add("sampler", wv[4])
                add("scheduler", wv[5])
                if len(wv) >= 7:
                    add("denoise", wv[6])
    return out


def parse_meta(texts):
    """从文本块中解析出参数；返回 (params dict 或 None, 来源键, 说明列表)。"""
    notes = []
    raw = None
    key_used = None
    for k in ("prompt", "workflow", "comfy"):
        if k in texts and texts[k]:
            raw = texts[k][0][1]
            key_used = k
            break
    if raw is None:
        # 其它键里若有 JSON 也尝试一下
        for k, vals in texts.items():
            if vals and vals[0][1].strip().startswith("{"):
                raw = vals[0][1]
                key_used = k
                break
    if raw is None:
        return None, None, notes
    try:
        js = json.loads(raw)
    except Exception as e:
        notes.append("文本键 `%s` 不是合法 JSON：%s" % (key_used, e))
        return None, key_used, notes
    if isinstance(js, dict) and "nodes" in js and isinstance(js["nodes"], list):
        return extract_from_ui_workflow(js), key_used, notes
    if isinstance(js, dict):
        return extract_from_api_prompt(js), key_used, notes
    notes.append("文本键 `%s` 的 JSON 顶层不是对象" % key_used)
    return None, key_used, notes


def _one(vals):
    if not vals:
        return None
    if len(vals) == 1:
        return vals[0]
    return vals  # 多个不同值，原样保留


def _eq(a, b, eps=EPS):
    try:
        return abs(float(a) - float(b)) <= eps
    except Exception:
        return False


def judge(params, w, h):
    """返回 (issues 列表, 是否全过)。issues 里每项为 (字段, 期望, 实际)。"""
    if params is None:
        return [], False
    issues = []
    ck = params.get("ckpt") or []
    if not ck:
        issues.append(("checkpoint", BASELINE["ckpt"] + "*", "缺失"))
    elif not any(str(x).startswith(BASELINE["ckpt"]) for x in ck):
        issues.append(("checkpoint", BASELINE["ckpt"] + "*", ", ".join(map(str, ck))))
    sp = params.get("sampler") or []
    if sp != [BASELINE["sampler"]]:
        issues.append(("sampler", BASELINE["sampler"], ", ".join(map(str, sp)) if sp else "缺失"))
    sc = params.get("scheduler") or []
    if sc != [BASELINE["scheduler"]]:
        issues.append(("scheduler", BASELINE["scheduler"], ", ".join(map(str, sc)) if sc else "缺失"))
    st = params.get("steps") or []
    if len(st) != 1 or not _eq(st[0], BASELINE["steps"]):
        issues.append(("steps", str(BASELINE["steps"]), ", ".join(map(str, st)) if st else "缺失"))
    cf = params.get("cfg") or []
    if len(cf) != 1 or not _eq(cf[0], BASELINE["cfg"]):
        issues.append(("cfg", fmt_cfg(BASELINE["cfg"]), ", ".join(fmt_cfg(x) for x in cf) if cf else "缺失"))
    sw, sh = BASELINE["size"]
    if (w, h) != (sw, sh):
        issues.append(("画布", "%dx%d" % (sw, sh), "%dx%d" % (w, h)))
    # 潜空间尺寸（若提取到）与画布不一致也提示
    lat = params.get("latent") or []
    if lat and any(tuple(x) != (sw, sh) for x in lat if isinstance(x, (list, tuple))):
        issues.append(("latent", "%dx%d" % (sw, sh), ", ".join("%sx%s" % (x[0], x[1]) for x in lat if isinstance(x, (list, tuple)))))
    return issues, len(issues) == 0


# ---------------------------------------------------------------- 输出 ----
def fmt(v):
    if v is None or v == []:
        return "—"
    if isinstance(v, tuple):
        return "%sx%s" % (v[0], v[1])
    if isinstance(v, list):
        return ", ".join(fmt(x) for x in v)
    if isinstance(v, float) and abs(v - round(v)) < 1e-9:
        return "%g" % v
    return str(v)


def fmt_cfg(x):
    try:
        return "%.1f" % float(x)
    except Exception:
        return str(x)


def esc(s):
    return str(s).replace("|", "\\|").replace("\n", " ")


def build_rows(scan_dirs):
    rows = []
    for grp, d in scan_dirs:
        files = sorted(f for f in os.listdir(d) if f.lower().endswith(".png")) if os.path.isdir(d) else []
        if not os.path.isdir(d):
            print("[警告] 目录不存在，跳过：%s" % d, file=sys.stderr)
        for fn in files:
            p = os.path.join(d, fn)
            w, h, texts, types = read_chunks(p)
            params, key_used, notes = parse_meta(texts)
            issues, ok = judge(params, w, h) if params is not None else ([], False)
            row = {
                "group": grp,
                "file": fn,
                "width": w,
                "height": h,
                "size_kb": round(os.path.getsize(p) / 1024.0, 1),
                "chunks": ",".join(sorted(set(types))),
                "meta_keys": ",".join(sorted(texts.keys())),
                "meta_key_used": key_used or "",
                "has_meta": bool(params is not None),
                "format": (params or {}).get("format", ""),
                "ckpt": fmt((params or {}).get("ckpt")),
                "sampler": fmt((params or {}).get("sampler")),
                "scheduler": fmt((params or {}).get("scheduler")),
                "steps": fmt((params or {}).get("steps")),
                "cfg": ", ".join(fmt_cfg(x) for x in (params or {}).get("cfg") or []) or "—",
                "seed": fmt((params or {}).get("seed")),
                "vae": fmt((params or {}).get("vae")) if (params or {}).get("vae") else "随 ckpt 内置",
                "latent": fmt((params or {}).get("latent")),
                "notes": "; ".join(notes),
                "issues": "; ".join("%s 期望 %s 实际 %s" % (a, b, c) for a, b, c in issues),
                "verdict": ("无元数据" if params is None else ("通过" if ok else "离群")),
            }
            rows.append(row)
    return rows


def write_md(path, rows, scan_dirs, elapsed):
    L = []
    A = L.append
    now = time.strftime("%Y-%m-%d %H:%M:%S")
    total = len(rows)
    nometa = [r for r in rows if not r["has_meta"]]
    outlier = [r for r in rows if r["has_meta"] and r["verdict"] == "离群"]
    passed = [r for r in rows if r["has_meta"] and r["verdict"] == "通过"]
    A("# PNG 元数据审计报告（art/char + art/pose）")
    A("")
    A("- 生成时间：%s（耗时 %.2fs）" % (now, elapsed))
    A("- 生成命令：`python tools/audit_png_params.py`")
    A("- 扫描目录：%s" % "、".join("`%s`" % os.path.relpath(d, ROOT).replace("\\", "/") for _g, d in scan_dirs))
    A("- 纯标准库解析 PNG chunk（tEXt/iTXt/zTXt），**只读不改图**")
    A("")
    A("## 结论摘要")
    A("")
    A("| 项 | 数量 |")
    A("|---|---|")
    A("| 扫描 PNG 总数 | %d |" % total)
    A("| 通过（全部项与基线一致） | %d |" % len(passed))
    A("| 离群（有元数据但至少一项不一致） | **%d** |" % len(outlier))
    A("| 无元数据（无任何文本块或文本不可解析） | **%d** |" % len(nometa))
    A("")
    A("## 基线（2026-12-22 拍板：取实测多数值，不取任务单初稿的 DPM++ 2M Karras / CFG 5.2）")
    A("")
    A("| 字段 | 基线值 | 判据 |")
    A("|---|---|---|")
    A("| checkpoint | `%s*` | ckpt_name 以此开头 |" % BASELINE["ckpt"])
    A("| sampler | `%s` | 唯一值且相等 |" % BASELINE["sampler"])
    A("| scheduler | `%s` | 唯一值且相等 |" % BASELINE["scheduler"])
    A("| steps | %d | 唯一值且相等 |" % BASELINE["steps"])
    A("| cfg | %s | 唯一值且相等 |" % fmt_cfg(BASELINE["cfg"]))
    A("| 画布 | %dx%d | IHDR 宽高（latent 尺寸若提取到也核对） |" % BASELINE["size"])
    A("| vae | 不设基线 | 仅记录；无 VAELoader 节点记「随 ckpt 内置」 |")
    A("| seed | 不设基线 | 仅记录并统计分布（换种属正常） |")
    A("")
    A("> 标红约定：**❌ 值** 表示该项与基线不一致；`无元数据` 表示该图没有可解析的 ComfyUI prompt/workflow 文本。")
    A("")

    for grp, d in scan_dirs:
        sub = [r for r in rows if r["group"] == grp]
        A("## %s（%d 张）" % (grp, len(sub)))
        A("")
        A("路径：`%s`" % os.path.relpath(d, ROOT).replace("\\", "/"))
        A("")
        if not sub:
            A("（目录为空）")
            A("")
            continue
        if all(not r["has_meta"] for r in sub):
            A("**全部 %d 张均无元数据**（chunk 仅见 `%s`，无 tEXt/iTXt/zTXt）。" % (
                len(sub), ",".join(sorted({r["chunks"] for r in sub}))))
            A("")
            A("| 文件 | 尺寸 | chunk 类型 | 元数据 | 判定 |")
            A("|---|---|---|---|---|")
            for r in sub:
                A("| %s | %dx%d | `%s` | — | **无元数据** |" % (r["file"], r["width"], r["height"], r["chunks"]))
            A("")
        else:
            A("| 文件 | 尺寸 | ckpt | 采样器 / 调度 | 步数 | CFG | seed | VAE | latent | 判定 |")
            A("|---|---|---|---|---|---|---|---|---|---|")
            for r in sub:
                if not r["has_meta"]:
                    A("| %s | %dx%d | — | — | — | — | — | — | — | **无元数据** |" % (r["file"], r["width"], r["height"]))
                    continue
                bad = set()
                for part in r["issues"].split("; "):
                    if part:
                        bad.add(part.split(" ")[0])
                def cell(field, text):
                    return ("**❌ %s**" % esc(text)) if field in bad else esc(text)
                vae = "随 ckpt 内置" if r["vae"] == "随 ckpt 内置" else cell("vae", r["vae"])
                verdict = "通过" if r["verdict"] == "通过" else "**❌ 离群**"
                A("| %s | %s | %s | %s / %s | %s | %s | %s | %s | %s | %s |" % (
                    r["file"], cell("画布", "%dx%d" % (r["width"], r["height"])), cell("checkpoint", r["ckpt"]),
                    cell("sampler", r["sampler"]), cell("scheduler", r["scheduler"]),
                    cell("steps", r["steps"]), cell("cfg", r["cfg"]), r["seed"], vae, cell("latent", r["latent"]), verdict))
            notes = [r for r in sub if r["notes"]]
            if notes:
                A("")
                for r in notes:
                    A("- `%s` 解析备注：%s" % (r["file"], r["notes"]))
            A("")

    A("## 离群清单")
    A("")
    if not outlier:
        A("- 无（所有含元数据的图都与基线一致）")
    for r in outlier:
        A("- **%s**：%s" % (r["file"], r["issues"]))
    A("")
    A("## 无元数据清单")
    A("")
    if not nometa:
        A("- 无")
    else:
        A("共 %d 张：%s" % (len(nometa), "、".join("`%s`" % r["file"] for r in nometa)))
    A("")
    A("## seed 分布（仅 pose，参考）")
    A("")
    seeds = {}
    for r in rows:
        if r["has_meta"]:
            seeds.setdefault(r["seed"], []).append(r["file"])
    if seeds:
        A("| seed | 张数 | 文件 |")
        A("|---|---|---|")
        for s, fs in sorted(seeds.items(), key=lambda kv: (-len(kv[1]), kv[0])):
            A("| %s | %d | %s |" % (s, len(fs), "、".join(fs)))
    else:
        A("（无元数据，无 seed 可统计）")
    A("")
    A("## 说明与重跑")
    A("")
    A("- 报告落盘位置：`tools/reports/png_audit.md`、`tools/reports/png_audit.csv`（报告本身入库，随代码一起提交；无 `.gitignore` 忽略）。")
    A("- 重跑：`python tools/audit_png_params.py`（`--no-write` 只打印；`--root` 或 `HHZ_ROOT` 指定工程根）。")
    A("- 本步只审计不改图；后续「画布归一化」见 `tools/normalize_char_canvas.py`（默认只写 `tools/_normalized_out/` 暂存目录）。")
    A("- `art/char` 18 张无元数据的原因不在本工具可判定范围（切图/重打包时丢失或生成时未写入），要恢复需找回带 tEXt 的原始 ComfyUI 输出。")
    A("")
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(L))


def write_csv(path, rows):
    cols = ["group", "file", "width", "height", "size_kb", "chunks", "meta_keys", "meta_key_used", "has_meta",
            "format", "ckpt", "sampler", "scheduler", "steps", "cfg", "seed", "vae", "latent", "issues", "verdict"]
    with open(path, "w", encoding="utf-8-sig", newline="") as f:
        w = csv.DictWriter(f, fieldnames=cols, extrasaction="ignore", lineterminator="\r\n")
        w.writeheader()
        for r in rows:
            w.writerow(r)


def main(argv=None):
    ap = argparse.ArgumentParser(description="PNG 元数据审计（art/char + art/pose，纯标准库，只读）")
    ap.add_argument("--root", default=ROOT, help="工程根目录（默认 HHZ_ROOT 或脚本上两级）")
    ap.add_argument("--out-dir", default=None, help="报告输出目录（默认 <root>/tools/reports）")
    ap.add_argument("--no-write", action="store_true", help="只打印摘要，不写文件")
    args = ap.parse_args(argv)
    root = os.path.abspath(args.root)
    out_dir = os.path.abspath(args.out_dir) if args.out_dir else os.path.join(root, "tools", "reports")
    scan_dirs = [("art/char", os.path.join(root, "art", "char")), ("art/pose", os.path.join(root, "art", "pose"))]
    t0 = time.time()
    rows = build_rows(scan_dirs)
    elapsed = time.time() - t0
    nometa = sum(1 for r in rows if not r["has_meta"])
    outlier = [r for r in rows if r["has_meta"] and r["verdict"] == "离群"]
    passed = sum(1 for r in rows if r["has_meta"] and r["verdict"] == "通过")
    print("扫描 %d 张：通过 %d / 离群 %d / 无元数据 %d（%.2fs）" % (len(rows), passed, len(outlier), nometa, elapsed))
    for r in outlier:
        print("  [离群] %s: %s" % (r["file"], r["issues"]))
    if not args.no_write:
        os.makedirs(out_dir, exist_ok=True)
        md = os.path.join(out_dir, "png_audit.md")
        cv = os.path.join(out_dir, "png_audit.csv")
        write_md(md, rows, scan_dirs, elapsed)
        write_csv(cv, rows)
        print("已写：%s" % md)
        print("已写：%s" % cv)
    return 0


if __name__ == "__main__":
    sys.exit(main())
