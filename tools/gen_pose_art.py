# -*- coding: utf-8 -*-
"""合欢宗 · 双修体位差分图（3 女主 × 6 体位，全部第一人称 POV、同人同脸同肤色）

依赖本机 ComfyUI（默认 127.0.0.1:8188）：
  cd /d D:\\ComfyUI && venv\\Scripts\\python.exe main.py --listen 127.0.0.1 --port 8188 --disable-dynamic-vram

用法：
  python tools\\gen_pose_art.py all          # 按固定种子/提示词重出 18 张，写入 art\\pose\\<id>_<pose>.png
  python tools\\gen_pose_art.py one linshuang cowgirl
  python tools\\gen_pose_art.py dry

设计（2026-12-21 第三版，解决“男主不统一 / 肤色不一 / 脸不一样”）：
  1. 全部 6 个体位改第一人称 POV（1girl, solo focus, pov, ...）：
     男主不再露脸/露发，最多出现手臂、躯干或后脑勺（“你”的视角），从根上消掉男主人设漂移。
     这也是这类游戏最常见的演出方式。
  2. 同一角色 6 张共用同一个种子（12346）+ 同一段完整角色提示词（发色/瞳色/发型/饰物/肤色/体型），
     只替换体位段；6 张一起出、同肤色同脸同发饰同体型。
     （固定种子的坑：若某角色种子不好会出现共享artifact：凌霜 12345 发梢发青+金冠，
       12346 正常；对 12346 下沧澜站姿执了 3 个种子，12372 才无白色贴片/无巨大手臂。）
  3. 统一暖光：三人的场景都改成 candlelight / lantern / pearl lamp 的暖光 + “warm color palette”，
     肤色锁 “fair skin, porcelain skin”（凌霜）/“fair skin”（白芷、沧澜），避免冷蓝月光把凌霜照成惨白、
     把沧澜照成青灰。
  4. 体型：凌霜 (medium breasts:1.1) + 负向 large/huge breasts；白芷/沧澜 large breasts 但负向
     huge/gigantic/hyper breasts，减少夸张波动。
  5. 郑在实验后确认不可用的两条路（别再试）：
     - IPAdapter（ip-adapter-plus_sdxl_vit-h）：低权重 0.25~0.35 能出图但整张染蓝/红/荧光色，
       0.5+ 直接炸；参考图换 clean RGB、换 anchor、换 style transfer/K+V 均无解。
     - img2img（VAEEncode→KSampler）在 896×1344 下其实可用（之前 360×360 太小才出雪花噪点），
       但跨体位重绘需要 denoise≥0.6，脸照样变，对“跨 6 体位单脸”没帮助。
  6. 注意：传教士/骑乘等 POV 提示词里保留 pussy/cum/vaginal fluid 能稳定画面，缺了会变成合腿或内裤。

出图后：D:\\tools\\godot\\Godot_v4.8-stable_win64_console.exe --headless --path E:\\Games\\HeHuanZong --import
"""
import os, sys, time
import requests

URL = "http://127.0.0.1:8188"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "art", "pose")
W, H = 896, 1344
SEED = 12346

NEG_BASE = ("worst quality, bad quality, low quality, lowres, old, early, bad anatomy, bad hands, extra fingers, "
            "missing fingers, fused fingers, extra arms, extra limbs, deformed, disfigured, mutated, "
            "chibi, moe, loli, huge eyes, round face, flat colors, cel shading, childlike, cartoon, "
            "text, watermark, signature, multiple views, comic, 3d, blurry, jpeg artifacts, child")

STYLE = ("soft painterly style, thick paint, semi-realistic anime illustration, delicate facial features, "
         "narrow eyes, mature female, soft shading, ")
TAIL = "soft lighting, warm color palette, detailed background, depth of field, soft colors"

# 通用 POV 体位（五人共用；standing 另有专用提示词）
POV = {
    "standing_gen": "pov, standing, facing viewer, hug, arms around viewer's neck, lifted, legs wrapped around viewer's waist, breast press, vaginal sex, looking at viewer, nude, completely nude, nipples, blush, sweat, open mouth, ",
    "standing_full": "pov, standing, full body, standing on floor, standing sex, facing viewer, hug, arms around viewer's neck, one leg lifted, vaginal sex, looking at viewer, nude, completely nude, nipples, blush, sweat, open mouth, ",
    "lap": "pov, sitting, straddling viewer's lap, facing viewer, arms around viewer's neck, hug, vaginal sex, looking at viewer, nude, completely nude, nipples, blush, sweat, open mouth, ",
    "cowgirl": "pov, cowgirl position, girl on top, straddling viewer, sitting on penis, leaning forward, hands on viewer's chest, looking down at viewer, bouncing, vaginal sex, looking at viewer, nude, completely nude, nipples, blush, sweat, open mouth, ",
    "side": "pov, lying on side, on bed, facing viewer, one leg raised, side view, vaginal sex, head on pillow, looking at viewer, nude, completely nude, nipples, blush, sweat, half-closed eyes, ",
    "doggy": "pov, from behind, doggy style, bent over, on bed, head turned back, looking back at viewer, arched back, vaginal sex, nude, completely nude, nipples, blush, sweat, open mouth, ",
    "missionary": "pov, missionary, lying on back, legs up, spread legs, vaginal sex, pussy, cum, vaginal fluid, looking at viewer, head on pillow, heavy breathing, open mouth, blush, sweat, completely nude, nipples, ",
}

CHARS = {
    "linshuang": {
        "tags": ("1girl, solo focus, (silver hair:1.15), (white hair:1.1), very long hair, high ponytail, pale blue eyes, calm expression, cool beauty, "
                 "blue hair ribbon, hair ornament, porcelain skin, fair skin, slender, (medium breasts:1.1), long legs, "),
        "bg": "indoors, bedroom, canopy bed, white bedding, warm candlelight, golden lantern glow, silk curtains, ",
        "neg": ", large breasts, huge breasts, gigantic breasts, blue hair, cyan hair, aqua hair, teal hair, crown, tiara, gold hair ornament",
    },
    "baizhi": {
        "tags": ("1girl, solo focus, (orange hair:1.2), long wavy hair, fox ears, amber eyes, seductive smile, half-closed eyes, mature, "
                 "hair flower, red tassel, earrings, fair skin, curvy, large breasts, wide hips, "),
        "bg": "indoors, herbal medicine shop, wooden shelves, glass jars, warm lantern light, bed, silk bedding, ",
        "neg": ", green hair, blue hair, cyan hair, purple hair, multiple girls",
        "neg_standing": ", huge breasts, gigantic breasts, hyper breasts, green hair, blue hair, cyan hair, purple hair, multiple girls",
    },
    "canglan": {
        "tags": ("1girl, solo focus, (black hair:1.2), very long hair, blue dragon horns, golden eyes, aloof expression, sharp gaze, "
                 "dragon tail, blue earrings, pearl jewelry, fair skin, curvy, large breasts, wide hips, "),
        "bg": "indoors, sea palace bedchamber, warm pearl lamp light, golden glow, water reflections on wall, gauze curtains, huge bed, ",
        "neg": ", white hair, blonde hair, silver hair, pointy ears, elf ears, multiple girls, horns on viewer",
        "neg_standing": ", huge breasts, gigantic breasts, hyper breasts, white hair, blonde hair, silver hair, pointy ears, elf ears, multiple girls, horns on viewer",
        "tags_standing": ("1girl, solo focus, (black hair:1.2), very long hair, (straight blue dragon horns:1.2), long blue dragon horns, golden eyes, aloof expression, sharp gaze, "
                          "dragon tail, blue earrings, pearl jewelry, fair skin, curvy, large breasts, wide hips, "),
    },
}

from pose_ids import load_pose_ids  # 体位 id 单一真源：scripts/dual_play.gd 的 POSES（不再手抄）
POSES = load_pose_ids()

# 前戏状态差分（半褪内袍 / 贴身相拥，非进入；用于「入」之前过渡，减少从立绘直接跳到全裸 POV 的割裂）
PRELUDE = ("pov, standing, facing viewer, close hug, arms around viewer's neck, body press, foreheads almost touching, "
           "looking at viewer, blush, sweat, parted lips, half-closed eyes, (loose inner robe:1.15), open robe, "
           "bare shoulders, cleavage, intimate atmosphere, foreplay, no penetration, ")
PRELUDE_SEEDS = {"linshuang": 12350, "baizhi": 12346, "canglan": 12372}


def build_prelude(cid, seed, steps=30, cfg=5.0):
    c = CHARS[cid]
    tags = c.get("tags_standing", c["tags"]) if cid == "canglan" else c["tags"]
    neg = NEG_BASE + c.get("neg_standing", c["neg"]) + ", 2girls, multiple girls, yuri, another girl, second woman"
    pos = STYLE + tags + PRELUDE + c["bg"] + TAIL
    g = build(cid, "cowgirl", seed, steps, cfg)
    g["3"]["inputs"]["text"] = pos
    g["4"]["inputs"]["text"] = neg
    g["11"]["inputs"]["filename_prefix"] = "hhz_prelude_%s" % cid
    return g

# 每张图的种子（默认 SEED；沧澜站立在 12346/12359/12370/12371 都有贴片/巨手/畸形，12372 干净）
SEEDS = {("canglan", "standing"): 12372}


def build(cid, pose, seed, steps=30, cfg=5.0):
    c = CHARS[cid]
    if pose == "standing":
        if cid == "baizhi":
            tags, ptxt = c["tags"], POV["standing_full"]
            neg = NEG_BASE + c.get("neg_standing", c["neg"])
        elif cid == "canglan":
            tags, ptxt = c["tags_standing"], POV["standing_full"]
            neg = NEG_BASE + c.get("neg_standing", c["neg"])
        else:
            tags, ptxt = c["tags"], POV["standing_gen"]
            neg = NEG_BASE + c["neg"]
    else:
        tags, ptxt = c["tags"], POV[pose]
        neg = NEG_BASE + c["neg"]
    pos = STYLE + tags + ptxt + c["bg"] + TAIL
    return {
        "1": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": os.environ.get("HHZ_CKPT", "NoobAI-XL-v1.0.safetensors")}},
        "3": {"class_type": "CLIPTextEncode", "inputs": {"text": pos, "clip": ["1", 1]}},
        "4": {"class_type": "CLIPTextEncode", "inputs": {"text": neg, "clip": ["1", 1]}},
        "8": {"class_type": "EmptyLatentImage", "inputs": {"width": W, "height": H, "batch_size": 1}},
        "9": {"class_type": "KSampler", "inputs": {
            "model": ["1", 0], "seed": int(seed), "steps": int(steps), "cfg": float(cfg),
            "sampler_name": "euler_ancestral", "scheduler": "normal",
            "positive": ["3", 0], "negative": ["4", 0], "latent_image": ["8", 0], "denoise": 1.0}},
        "10": {"class_type": "VAEDecode", "inputs": {"samples": ["9", 0], "vae": ["1", 2]}},
        "11": {"class_type": "SaveImage", "inputs": {"images": ["10", 0], "filename_prefix": "hhz_pose_%s_%s" % (cid, pose)}},
    }


def run(g, dst, timeout=300):
    r = requests.post(URL + "/prompt", json={"prompt": g, "client_id": "hhz-pose"}, timeout=30)
    r.raise_for_status()
    j = r.json()
    if "prompt_id" not in j:
        print("POST FAIL", dst, r.text[:400], flush=True)
        return None
    pid = j["prompt_id"]
    t0 = time.time()
    while time.time() - t0 < timeout:
        hr = requests.get(URL + "/history/" + pid, timeout=15)
        hr.raise_for_status()
        h = hr.json()
        if pid in h:
            hist = h[pid]
            outs = hist.get("outputs", {})
            if outs:
                img = list(outs.values())[0]["images"][0]
                vr = requests.get(URL + "/view", params={"filename": img["filename"], "subfolder": img.get("subfolder", ""), "type": img["type"]}, timeout=90)
                vr.raise_for_status()
                data = vr.content
                p = os.path.join(OUT, dst)
                if os.path.exists(p):
                    os.replace(p, p + ".bak")   # 重跑前把旧图留一份 .bak，不直接覆盖丢失
                tmp = p + ".tmp"
                with open(tmp, "wb") as fo:
                    fo.write(data)
                os.replace(tmp, p)   # 先写临时文件再原子替换，写一半中断不会留下半张图
                print("OK %s %.1fs %dKB" % (dst, time.time() - t0, len(data) // 1024), flush=True)
                return p
            print("EXEC ERR", dst, str(hist.get("status"))[:300], flush=True)
            return None
        time.sleep(0.7)
    print("TIMEOUT", dst, flush=True)
    return None


def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else "dry"
    if mode == "dry":
        for cid in CHARS:
            for pose in POSES:
                print("%s_%s.png seed=%d" % (cid, pose, SEEDS.get((cid, pose), SEED)))
        return
    os.makedirs(OUT, exist_ok=True)
    if mode == "one":
        if len(sys.argv) < 4:
            print("用法: python tools/gen_pose_art.py one <角色: %s> <体位: %s>" % ("|".join(CHARS), "|".join(POSES)))
            raise SystemExit(2)
        cid, pose = sys.argv[2], sys.argv[3]
        if cid not in CHARS or pose not in POSES:
            print("参数不合法: cid=%r pose=%r；可选角色 %s，可选体位 %s" % (cid, pose, list(CHARS), POSES))
            raise SystemExit(2)
        run(build(cid, pose, SEEDS.get((cid, pose), SEED)), "%s_%s.png" % (cid, pose))
        return
    if mode == "all":
        for cid in CHARS:
            for pose in POSES:
                run(build(cid, pose, SEEDS.get((cid, pose), SEED)), "%s_%s.png" % (cid, pose))
        print("DONE")
        return
    if mode == "prelude":
        want = sys.argv[2:] or list(CHARS)
        for cid in want:
            if cid not in CHARS:
                print("skip unknown char", cid)
                continue
            run(build_prelude(cid, PRELUDE_SEEDS.get(cid, SEED)), "%s_prelude.png" % cid)
        print("DONE")
        return
    print("未知模式 %r；用法: all | one <cid> <pose> | prelude [cid...] | dry" % mode)
    raise SystemExit(2)


if __name__ == "__main__":
    main()
