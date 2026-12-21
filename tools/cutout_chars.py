# -*- coding: utf-8 -*-
"""合欢宗 · 女主分层抠图（背景是背景，人物是人物）

把 art/char、art/pose、art/full 三层素材拆成两张图：
  <名字>_fg.png  人物层：RGBA，背景全透明（带边缘去背景色）
  <名字>_bg.png  背景层：RGB，人物被抹掉重绘成完整场景

流程（三段都可单独跑）：
  1) mask     BiRefNet（D:/ComfyUI/models/background_removal/BiRefNet）出人物 alpha
  2) inpaint  ComfyUI（127.0.0.1:8188，NoobAI-XL-v1.0）按角色提示词把人物区域重绘成背景
  3) post     融合背景（洞外保留原图像素）、人物边缘去背景色、高清层（full）由 char_0 放大派生、
              写 预览/抠图/ 的总览图与层分离预览页

用法（必须用 ComfyUI 的 venv，里面才有 torch/cv2）：
  先起服务：D:\\ComfyUI\\venv\\Scripts\\python.exe D:\\ComfyUI\\main.py --listen 127.0.0.1 --port 8188 --disable-dynamic-vram
  D:\\ComfyUI\\venv\\Scripts\\python.exe tools\\cutout_chars.py all
  D:\\ComfyUI\\venv\\Scripts\\python.exe tools\\cutout_chars.py post    # 只重跑合成/预览
"""
import os, sys, glob, time, io, json, gc, base64
import numpy as np
import cv2
import torch
import requests
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(ROOT, "art")
OUT = os.path.join(ART, "cut")
WORK = os.path.join(ROOT, "tools", "_cut_work")
PREV = os.path.join(ROOT, "预览", "抠图")
COMFYUI_ROOT = os.environ.get("COMFYUI_ROOT", r"D:/ComfyUI")
MODEL_BIR = os.path.join(COMFYUI_ROOT, "models", "background_removal", "BiRefNet")          # 立绘 char：轮廓干净
MODEL_MAT = os.path.join(COMFYUI_ROOT, "models", "background_removal", "BiRefNet-matting")  # 体位 pose：少吞床单枕头
COMFY = os.environ.get("COMFYUI_URL", "http://127.0.0.1:8188").rstrip("/")
FORCE = False
CACHE_TAG = os.environ.get("HHZ_CUTOUT_CACHE_TAG", "")  # 可选：设成 v2 之类即换一套缓存文件名（旧缓存不删、可回退）；默认沿用现有命名
CHECKPOINT_NAME = os.environ.get("HHZ_CKPT", "NoobAI-XL-v1.0.safetensors")
NEG = ("worst quality, bad quality, low quality, lowres, old, early, human, people, 1girl, 1boy, "
       "person, face, character, portrait, silhouette, text, watermark, signature, blurry, "
       "jpeg artifacts, border, frame")
QA = "masterpiece, best quality, amazing quality, very aesthetic, absurdres, newest, scenery, no humans, "
SEED = 424242
# 个别图的种子（baizhi_standing 用 424242 会生成歪斜的倾斜视角，12346 正常）
SEEDS = {("pose", "baizhi_standing"): 12346}
# BiRefNet 漏掉的人物局部，用 SAM 点提示补回来（坐标为原图像素）
# canglan_doggy：右侧铺在枕头上的大团黑发被 BiRefNet 判成背景，fg 缺发、bg 留黑发残影
SAM_ADD = {("pose", "canglan_doggy"): [(750, 600), (700, 450), (790, 640)]}
# 反向：BiRefNet 把床上的枕头/床单当成人（只影响体位差分，matting 模型仍漏这些时）
# canglan_missionary：头后左右两个枕头被吞进 fg；SAM 分出枕头再膨胀 5px 减掉，再清掉两块边角白边
SAM_SUB = {("pose", "canglan_missionary"): [[(140, 200)], [(630, 180)], [(840, 150)], [(40, 300)], [(60, 60)]]}
SUB_RECT = {("pose", "canglan_missionary"): [(0, 0, 130, 370), (760, 0, 896, 380)]}  # x0,y0,x1,y1
LAMA = os.path.join(COMFYUI_ROOT, "models", "background_removal", "big-lama", "lama.pt")
SAM_CKPT = os.path.join(COMFYUI_ROOT, "models", "sams", "sam_vit_b_01ec64.pth")

CHARS = ["linshuang", "baizhi", "canglan", "youji", "xiaoman"]
from pose_ids import load_pose_ids  # 体位 id 单一真源：scripts/dual_play.gd 的 POSES（不再手抄）
POSE_IDS = load_pose_ids()

BG_CHAR = {
    "linshuang": "outdoors, snowy mountain landscape at night, huge full moon, starry sky, frost mist, "
                 "swirling snowflakes, cold blue glow, sharp icy cliffs, frozen snowfield, distant glowing "
                 "ice crystals, fantasy scenery, depth of field, soft lighting",
    "baizhi": "indoors, traditional chinese herbal medicine shop, wooden shelves full of glass jars and herbs, "
              "hanging dried herbs, red tassels, warm lantern glow, wooden counter, hanging lanterns, "
              "cozy warm atmosphere, depth of field",
    "canglan": "indoors, undersea palace, deep blue water, glowing coral, pearl lanterns, giant pearl, bubbles, "
               "sunken treasure, shimmering light rays, golden trinkets, ethereal blue atmosphere, "
               "ornate pillars, depth of field",
    "youji": "indoors, ancient chinese shrine, purple temple, tall wooden pillars, ornate carvings, "
             "glowing purple particles, incense smoke, hanging lanterns, golden ornaments, mysterious "
             "violet glow, depth of field, soft lighting",
    "xiaoman": "outdoors, lush bamboo forest, many tall green bamboo stalks, sunbeams filtering through "
               "bamboo leaves, mossy stone path, wooden pavilion roof in the distance, morning mist, "
               "fresh green tones, soft bokeh, depth of field",
}
BG_POSE = {
    "linshuang": "indoors, bedroom at night, canopy bed with dark wooden frame, white bedding, pillows, "
                 "warm candlelight, tall paper lanterns, flowing silk curtains, wooden floor, cozy "
                 "traditional chinese bedroom, warm amber lighting, depth of field",
    "baizhi": "indoors, cozy bedroom at night, wooden paneled walls, large bed with white sheets and orange "
              "red pillows, warm bedside lamp, silk curtains, wooden furniture, candles, "
              "warm amber lighting, depth of field",
    "canglan": "indoors, luxurious bedroom at night, blue silk curtains, large bed with white pillows and teal "
               "blue sheets, warm bedside lamps, carved wooden headboard, glowing lanterns, cozy warm "
               "lighting, depth of field",
}
# 白芷 / 沧澜 / 幽姬 / 小满 没有体位差分，只给实际存在的组合
for _cid in ("linshuang", "baizhi", "canglan"):
    pass
BG_POSE["youji"] = ("indoors, ancient chinese temple bedchamber, purple silk curtains, wooden bed, white sheets, "
                    "warm lantern light, violet glow, ornate carvings, depth of field")
BG_POSE["xiaoman"] = ("indoors, cozy small bedroom, wooden bed, soft green blanket, bamboo window, "
                      "warm morning light, plants, depth of field")


def items():
    """[(group, base, src_path, cid)]  group in char/pose/full"""
    res = []
    for p in sorted(glob.glob(os.path.join(ART, "char", "*.png"))):
        b = os.path.splitext(os.path.basename(p))[0]
        res.append(("char", b, p, b.split("_")[0]))
    for p in sorted(glob.glob(os.path.join(ART, "pose", "*.png"))):
        b = os.path.splitext(os.path.basename(p))[0]
        res.append(("pose", b, p, b.split("_")[0]))
    for cid in CHARS:
        p = os.path.join(ART, cid + ".png")
        if os.path.exists(p):
            res.append(("full", cid, p, cid))
    return res


def cache_paths(group, base):
    d = os.path.join(WORK, group)
    os.makedirs(d, exist_ok=True)
    if CACHE_TAG:
        sfx = ".%s" % CACHE_TAG
        return (os.path.join(d, base + ".alpha" + sfx + ".png"),
                os.path.join(d, base + ".mask" + sfx + ".png"),
                os.path.join(d, base + ".gen" + sfx + ".png"))
    return (os.path.join(d, base + ".alpha.png"),
            os.path.join(d, base + ".mask.png"),
            os.path.join(d, base + ".gen.png"))


# ---------------------------------------------------------------- 1) BiRefNet
_models = {}


def load_birefnet(path=MODEL_BIR):
    if path not in _models:
        from transformers import AutoModelForImageSegmentation
        t0 = time.time()
        _models[path] = AutoModelForImageSegmentation.from_pretrained(path, trust_remote_code=True).float().to("cuda").eval()
        print("[BiRefNet] loaded %s %.1fs" % (os.path.basename(path), time.time() - t0), flush=True)
    return _models[path]


@torch.no_grad()
def predict_alpha(m, pil, size=1024):
    im = pil.convert("RGB").resize((size, size), Image.BICUBIC)
    arr = np.asarray(im, dtype=np.float32) / 255.0
    arr = (arr - np.array([0.485, 0.456, 0.406], dtype=np.float32)) / np.array([0.229, 0.224, 0.225], dtype=np.float32)
    t = torch.from_numpy(arr.transpose(2, 0, 1)).unsqueeze(0).to("cuda")
    outs = m(t)
    o = outs[-1] if isinstance(outs, (list, tuple)) else (outs.logits if hasattr(outs, "logits") else outs)
    if isinstance(o, (list, tuple)):
        o = o[-1]
    mask = o.sigmoid().float().cpu().numpy()[0, 0]
    mk = Image.fromarray((mask * 255).clip(0, 255).astype(np.uint8)).resize(pil.size, Image.LANCZOS)
    return np.asarray(mk, dtype=np.float32) / 255.0


def clean_alpha(alpha):
    b = (alpha > 0.5).astype(np.uint8)
    n, lab, stats, _ = cv2.connectedComponentsWithStats(b, 8)
    if n > 1:
        areas = stats[1:, cv2.CC_STAT_AREA]
        mx = areas.max()
        keep = np.zeros_like(b)
        for i, a in enumerate(areas, 1):
            if a >= max(64, mx * 0.002):
                keep[lab == i] = 1
        keep = cv2.dilate(keep, np.ones((5, 5), np.uint8))
        alpha = alpha * keep
    return alpha


def make_hole(alpha, group):
    r = 12 if group == "pose" else 10
    hole = (alpha > 0.03).astype(np.uint8) * 255
    k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))
    return cv2.dilate(hole, k)


_sam = None


def sam_predictor(pil):
    global _sam
    if _sam is None:
        from segment_anything import sam_model_registry, SamPredictor
        _sam = SamPredictor(sam_model_registry["vit_b"](checkpoint=SAM_CKPT).to("cuda").eval())
    _sam.set_image(np.asarray(pil.convert("RGB")))
    return _sam


def sam_best(pred, points):
    m, scores, _ = pred.predict(point_coords=np.array(points, dtype=np.float32),
                                point_labels=np.ones(len(points), np.int32), multimask_output=True)
    return m[int(np.argmax(scores))].astype(np.float32)


def sam_add(alpha, pil, points):
    """SAM 点提示补回 BiRefNet 漏掉的人物局部（发团等），返回并集 alpha"""
    best = sam_best(sam_predictor(pil), points)
    return np.maximum(alpha, cv2.GaussianBlur(best, (0, 0), 1.2))


def sam_sub(alpha, pil, point_sets, rects):
    """SAM 分出被吞进 fg 的枕头等背景块，膨胀 5px 后减掉；rects 再清边角残白"""
    pred = sam_predictor(pil)
    sub = np.zeros(alpha.shape, np.float32)
    for pts in point_sets:
        sub = np.maximum(sub, sam_best(pred, pts))
    sd = cv2.dilate((sub > 0.5).astype(np.uint8), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (11, 11)))
    a = alpha * (1 - sd)
    for (x0, y0, x1, y1) in rects:
        a[y0:y1, x0:x1] = 0
    return a


def do_mask():
    todo = [it for it in items() if it[0] in ("char", "pose")]
    for i, (g, b, p, cid) in enumerate(todo):
        ap, mp, _ = cache_paths(g, b)
        if os.path.exists(ap) and os.path.exists(mp) and not FORCE:
            continue
        t0 = time.time()
        pil = Image.open(p)
        # 立绘用通用的 BiRefNet；体位差分用 matting 版（少吞床单/枕头）
        a = clean_alpha(predict_alpha(load_birefnet(MODEL_BIR if g == "char" else MODEL_MAT), pil))
        if (g, b) in SAM_ADD:
            a = sam_add(a, pil, SAM_ADD[(g, b)])
        if (g, b) in SAM_SUB:
            a = clean_alpha(sam_sub(a, pil, SAM_SUB[(g, b)], SUB_RECT.get((g, b), [])))
        Image.fromarray((a * 255 + 0.5).clip(0, 255).astype(np.uint8)).save(ap)
        Image.fromarray(make_hole(a, g)).save(mp)
        print("[mask] %s/%s %.1fs" % (g, b, time.time() - t0), flush=True)


def free_memory():
    global _sam
    _models.clear()
    _sam = None
    gc.collect()
    torch.cuda.empty_cache()


# ---------------------------------------------------------------- 2) LaMa 预填 + SDXL 精修
# v1 原来直接喂 VAEEncodeForInpaint（洞里填 0.5 灰），大洞时洞的形状会印进背景
# （人形灰影 / 人形白光）。改成：
#   ① LaMa 先把洞补成平滑合理的底色（无人物轮廓）
#   ② VAEEncode(prefill) + SetLatentNoiseMask(洞) + KSampler denoise=1.0
#      让 SDXL 只把洞里的 LaMa 底色精修成细节背景，洞外保持原图像素。
def upload_png(name, path_or_bytes):
    if isinstance(path_or_bytes, (bytes, bytearray)):
        data = bytes(path_or_bytes)
    else:
        with open(path_or_bytes, "rb") as f:
            data = f.read()
    r = requests.post(COMFY + "/upload/image", files={"image": (name, data, "image/png")},
                      data={"overwrite": "true", "type": "input"}, timeout=90)
    r.raise_for_status()


def pre_path(group, base):
    ap, mp, gp = cache_paths(group, base)
    return ap.replace(".alpha.png", ".pre.png").replace(".alpha.%s.png" % CACHE_TAG, ".pre.%s.png" % CACHE_TAG)


def load_lama():
    """整个批量共用一份 LaMa（原来每张图都 jit.load 一次再销毁，36 张图白耗显存/加载时间）"""
    return torch.jit.load(LAMA, map_location="cuda").eval()


def lama_prefill(lama, src, mask_png, out_png):
    img = Image.open(src).convert("RGB")
    w, h = img.size
    arr = np.asarray(img, dtype=np.float32) / 255.0
    hole = (np.asarray(Image.open(mask_png).convert("L"), dtype=np.float32) > 127).astype(np.float32)
    ph, pw = (8 - h % 8) % 8, (8 - w % 8) % 8
    arr_p = np.pad(arr, ((0, ph), (0, pw), (0, 0)), mode="reflect")
    hole_p = np.pad(hole, ((0, ph), (0, pw)), mode="reflect")
    with torch.no_grad():
        out = lama(torch.from_numpy(arr_p.transpose(2, 0, 1)).unsqueeze(0).cuda(),
                   torch.from_numpy(hole_p)[None, None].cuda())
    o = np.clip(out[0].permute(1, 2, 0).cpu().numpy()[:h, :w], 0, 1)
    Image.fromarray((o * 255).astype(np.uint8)).save(out_png)


def inpaint_one(group, base, src, cid):
    ap, mp, gp = cache_paths(group, base)
    if os.path.exists(gp) and not FORCE:
        return
    pre_p = pre_path(group, base)
    for need, what in ((pre_p, "prefill"), (mp, "mask")):
        if not os.path.exists(need):
            raise FileNotFoundError("%s/%s 缺少 %s 缓存: %s（请先跑 mask / 清掉对应缓存重来）" % (group, base, what, need))
    img_pre = Image.open(pre_p).convert("RGB")
    hole = Image.open(mp)
    buf_s, buf_m = io.BytesIO(), io.BytesIO()
    img_pre.save(buf_s, "PNG")
    hole.convert("RGB").save(buf_m, "PNG")
    wn = "hhzcut_%s_%s.png" % (group, base)
    mn = "hhzcutm_%s_%s.png" % (group, base)
    upload_png(wn, buf_s.getvalue())
    upload_png(mn, buf_m.getvalue())
    prompt = QA + (BG_CHAR[cid] if group == "char" else BG_POSE[cid])
    seed = SEEDS.get((group, base), SEED)
    g = {
        "1": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": CHECKPOINT_NAME}},
        "2": {"class_type": "LoadImage", "inputs": {"image": wn}},
        "3": {"class_type": "LoadImageMask", "inputs": {"image": mn, "channel": "red"}},
        "4": {"class_type": "VAEEncode", "inputs": {"pixels": ["2", 0], "vae": ["1", 2]}},
        "5": {"class_type": "SetLatentNoiseMask", "inputs": {"samples": ["4", 0], "mask": ["3", 0]}},
        "6": {"class_type": "CLIPTextEncode", "inputs": {"text": prompt, "clip": ["1", 1]}},
        "7": {"class_type": "CLIPTextEncode", "inputs": {"text": NEG, "clip": ["1", 1]}},
        "8": {"class_type": "KSampler", "inputs": {"model": ["1", 0], "positive": ["6", 0], "negative": ["7", 0],
                                                   "latent_image": ["5", 0], "seed": int(seed), "steps": 28, "cfg": 5.5,
                                                   "sampler_name": "euler_ancestral", "scheduler": "normal", "denoise": 1.0}},
        "9": {"class_type": "VAEDecode", "inputs": {"samples": ["8", 0], "vae": ["1", 2]}},
        "10": {"class_type": "SaveImage", "inputs": {"images": ["9", 0], "filename_prefix": "hhzcut_%s_%s" % (group, base)}},
    }
    t0 = time.time()
    r = requests.post(COMFY + "/prompt", json={"prompt": g, "client_id": "hhz-cutout"}, timeout=30)
    r.raise_for_status()
    j = r.json()
    if "prompt_id" not in j:
        raise RuntimeError("queue fail %s %s: %s" % (group, base, str(j)[:400]))
    pid = j["prompt_id"]
    while time.time() - t0 < 420:
        try:
            hr = requests.get(COMFY + "/history/" + pid, timeout=15)
            hr.raise_for_status()
            h = hr.json()
        except requests.RequestException:
            time.sleep(1.5)   # 服务短暂抖动/重启：等一会儿再查，不直接崩掉整批
            continue
        if pid in h:
            outs = h[pid].get("outputs", {})
            if not outs:
                raise RuntimeError("exec err %s/%s: %s" % (group, base, str(h[pid].get("status"))[:400]))
            img = list(outs.values())[0]["images"][0]
            vr = requests.get(COMFY + "/view", params={"filename": img["filename"], "subfolder": img.get("subfolder", ""), "type": img["type"]}, timeout=90)
            vr.raise_for_status()
            data = vr.content
            with open(gp, "wb") as fo:
                fo.write(data)
            print("[inpaint] %s/%s %.1fs %dKB" % (group, base, time.time() - t0, len(data) // 1024), flush=True)
            return
        time.sleep(0.6)
    raise TimeoutError("inpaint timeout %s/%s" % (group, base))


def do_inpaint():
    its = [it for it in items() if it[0] != "full"]
    pending = list(its) if FORCE else [it for it in its if not os.path.exists(cache_paths(it[0], it[1])[2])]
    if not pending:
        return
    need_pre = [(g, b, p) for (g, b, p, _cid) in pending if FORCE or not os.path.exists(pre_path(g, b))]
    if need_pre:
        lama = load_lama()
        try:
            for (g, b, p) in need_pre:
                lama_prefill(lama, p, cache_paths(g, b)[1], pre_path(g, b))
                print("[prefill] %s/%s" % (g, b), flush=True)
        finally:
            del lama
            gc.collect()
            torch.cuda.empty_cache()
    for it in pending:
        inpaint_one(*it)


# ---------------------------------------------------------------- 3) post
def soft_mask(mask_png, sigma=4.0):
    m = np.asarray(Image.open(mask_png), dtype=np.float32) / 255.0
    return cv2.GaussianBlur(m, (0, 0), sigma)


def decontaminate(orig, bg, alpha):
    """用背景估计把半透明边缘里的原背景色反解掉: F = (C - (1-a)B)/a"""
    B = bg.astype(np.float32)
    A = np.clip(alpha, 1e-3, 1.0)[..., None]
    F = np.clip((orig.astype(np.float32) - (1 - A) * B) / A, 0, 255)
    w = np.clip((alpha - 0.02) / 0.12, 0, 1) * np.clip((0.98 - alpha) / 0.12, 0, 1)
    rgb = orig.astype(np.float32) * (1 - w[..., None]) + F * w[..., None]
    return np.clip(rgb, 0, 255).astype(np.uint8)


def save_pair(group, base, rgb, alpha, bg):
    os.makedirs(os.path.join(OUT, group), exist_ok=True)
    fg = np.dstack([decontaminate(rgb, bg, alpha), (alpha * 255 + 0.5).clip(0, 255).astype(np.uint8)])
    Image.fromarray(fg, "RGBA").save(os.path.join(OUT, group, base + "_fg.png"))
    Image.fromarray(bg, "RGB").save(os.path.join(OUT, group, base + "_bg.png"))


def do_post():
    produced = 0
    for g, b, p, cid in items():
        if g == "full":
            continue
        ap, mp, gp = cache_paths(g, b)
        missing = [os.path.basename(x) for x in (ap, mp, gp) if not os.path.exists(x)]
        if not os.path.exists(p) or missing:
            print("[post][skip] %s/%s 缺文件: %s" % (g, b, missing or [p]), flush=True)
            continue
        src = np.asarray(Image.open(p).convert("RGB"))
        alpha = np.asarray(Image.open(ap).convert("L"), dtype=np.float32) / 255.0
        gen = Image.open(gp).convert("RGB")
        if gen.size != (src.shape[1], src.shape[0]):
            gen = gen.resize((src.shape[1], src.shape[0]), Image.LANCZOS)
        gen = np.asarray(gen)
        soft = soft_mask(mp)[..., None]
        bg = np.clip(src.astype(np.float32) * (1 - soft) + gen.astype(np.float32) * soft, 0, 255).astype(np.uint8)
        save_pair(g, b, src, alpha, bg)
        produced += 1
        print("[post] %s/%s" % (g, b), flush=True)

    # full：由 char/<cid>_0 的 alpha/bg 放大 2x，洞外贴回 1728 原图像素
    for cid in CHARS:
        fp = os.path.join(ART, cid + ".png")
        if not os.path.exists(fp):
            continue
        ap, mp, _ = cache_paths("char", cid + "_0")
        if not (os.path.exists(ap) and os.path.exists(mp) and os.path.exists(os.path.join(OUT, "char", cid + "_0_bg.png"))):
            print("[post][skip] full/%s 缺 char/%s_0 的分层缓存" % (cid, cid), flush=True)
            continue
        a0 = np.asarray(Image.open(ap).convert("L"), dtype=np.float32) / 255.0
        src = np.asarray(Image.open(fp).convert("RGB"))
        h, w = src.shape[:2]
        alpha = np.clip(cv2.resize(a0, (w, h), interpolation=cv2.INTER_LANCZOS4), 0, 1)
        bg0 = Image.open(os.path.join(OUT, "char", cid + "_0_bg.png")).convert("RGB")
        s0 = soft_mask(mp)
        soft = np.clip(cv2.resize(s0, (w, h), interpolation=cv2.INTER_LINEAR), 0, 1)[..., None]
        bgup = np.asarray(bg0.resize((w, h), Image.LANCZOS), dtype=np.float32)
        bg = np.clip(src.astype(np.float32) * (1 - soft) + bgup * soft, 0, 255).astype(np.uint8)
        save_pair("full", cid, src, alpha, bg)
        produced += 1
        print("[post] full/%s" % cid, flush=True)

    if produced == 0:
        print("[post][skip] 本轮没有任何成品产出（全部缺原图/缓存），跳过预览；先跑 mask/inpaint 或检查缓存", flush=True)
        return
    make_previews()


# ---------------------------------------------------------------- previews
CHECKER_CSS = ""


def checker_canvas(size_w, size_h, cell=18, c1=232, c2=196):
    yy, xx = np.mgrid[0:size_h, 0:size_w]
    c = (((xx // cell) + (yy // cell)) % 2).astype(np.uint8)
    return np.where(c[..., None] == 0, c1, c2).astype(np.uint8).repeat(3, axis=2)


def pair_tile(group, base, tw):
    """左背景、右人物（棋盘底）拼成一张 tile；缺 _fg 或 _bg 任一返回 None 并打印 [tile][skip]"""
    bg_p = os.path.join(OUT, group, base + "_bg.png")
    fg_p = os.path.join(OUT, group, base + "_fg.png")
    missing = [os.path.basename(x) for x in (bg_p, fg_p) if not os.path.exists(x)]
    if missing:
        print("[tile][skip] %s/%s 缺 %s" % (group, base, "/".join(missing)), flush=True)
        return None
    bg = Image.open(bg_p).convert("RGB")
    fg = Image.open(fg_p).convert("RGBA")
    w, h = bg.size
    th = int(round(tw * h / w))
    bg_t = bg.resize((tw, th), Image.LANCZOS)
    fg_t = fg.resize((tw, th), Image.LANCZOS)
    chk = Image.fromarray(checker_canvas(tw, th, max(8, tw // 14)))
    chk.paste(fg_t, (0, 0), fg_t)
    tile = Image.new("RGB", (tw * 2 + 8, th), (24, 20, 18))
    tile.paste(bg_t, (0, 0))
    tile.paste(chk, (tw + 8, 0))
    return tile


def make_sheet(group, out_name, cols, tw):
    its = [(g, b) for g, b, _, _ in items() if g == group]
    tiles = []
    for g, b in its:
        t = pair_tile(g, b, tw)
        if t is not None:
            tiles.append(t)
    if not tiles:
        print("[sheet][skip] %s 分组没有可用的 _fg/_bg 成品" % group, flush=True)
        return
    twh = tiles[0].size
    rows = (len(tiles) + cols - 1) // cols
    gap = 10
    sheet = Image.new("RGB", (cols * twh[0] + (cols + 1) * gap, rows * twh[1] + (rows + 1) * gap), (24, 20, 18))
    for i, t in enumerate(tiles):
        x = gap + (i % cols) * (twh[0] + gap)
        y = gap + (i // cols) * (twh[1] + gap)
        sheet.paste(t, (x, y))
    os.makedirs(PREV, exist_ok=True)
    sheet.save(os.path.join(PREV, out_name), quality=86)
    print("[sheet]", out_name, sheet.size, flush=True)


def _uri(img, fmt, w=520, **kw):
    h = int(round(w * img.size[1] / img.size[0]))
    im = img.resize((w, h), Image.LANCZOS)
    b = io.BytesIO()
    im.save(b, fmt, **kw)
    mime = "jpeg" if fmt == "JPEG" else "webp"
    return "data:image/%s;base64,%s" % (mime, base64.b64encode(b.getvalue()).decode())


def make_html():
    groups = {"char": "立绘（18）", "pose": "体位差分（18）", "full": "高清原图（5）"}
    data = []
    skipped = 0
    for k, (g, b, p, cid) in enumerate(items()):
        bg_p = os.path.join(OUT, g, b + "_bg.png")
        fg_p = os.path.join(OUT, g, b + "_fg.png")
        missing = [os.path.basename(x) for x in (p, bg_p, fg_p) if not os.path.exists(x)]
        if missing:
            skipped += 1
            print("[html][skip] %s/%s 缺 %s" % (g, b, "/".join(missing)), flush=True)
            continue
        orig = Image.open(p).convert("RGB")
        bg = Image.open(bg_p).convert("RGB")
        fg = Image.open(fg_p).convert("RGBA")
        data.append({"g": g, "b": b, "cid": cid,
                     "src": _uri(orig, "JPEG", 400, quality=78),
                     "bg": _uri(bg, "JPEG", 400, quality=78),
                     "fg": _uri(fg, "WEBP", 400, quality=74, method=4)})
        if k % 8 == 0:
            print("[html] encode", k, flush=True)
    if not data:
        print("[html][skip] 没有任何可用成品（原图/_bg/_fg），跳过层分离预览.html 生成", flush=True)
        return
    if skipped:
        print("[html] 跳过 %d 项缺图条目，实际写入 %d 项" % (skipped, len(data)), flush=True)
    title = {"linshuang": "凌霜", "baizhi": "白芷", "canglan": "沧澜", "youji": "幽姬", "xiaoman": "小满"}
    html = """<!DOCTYPE html>
<html lang="zh-CN"><head><meta charset="utf-8"><title>合欢宗 · 女主分层抠图</title>
<style>
*{box-sizing:border-box}body{margin:0;background:#161110;color:#f1e6d8;font-family:"Microsoft YaHei","PingFang SC",sans-serif}
header{position:sticky;top:0;z-index:5;background:linear-gradient(180deg,#1e1614,#1a1312);border-bottom:1px solid #3a2a22;padding:14px 22px;display:flex;align-items:center;gap:18px;flex-wrap:wrap}
h1{font-size:18px;margin:0;letter-spacing:2px;color:#f4c98a;font-weight:600}
h1 small{color:#b39880;font-weight:400;font-size:12px;margin-left:8px;letter-spacing:0}
.tabs{display:flex;gap:8px;flex-wrap:wrap}
.tab{padding:6px 14px;border:1px solid #4a362c;border-radius:16px;background:#241a17;color:#d9c3aa;cursor:pointer;font-size:13px}
.tab.on{background:#7a3b3b;border-color:#c98a63;color:#fff}
.tip{margin-left:auto;font-size:12px;color:#a08670}
.grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(260px,1fr));gap:16px;padding:20px 22px 60px}
.card{background:#1f1715;border:1px solid #382820;border-radius:12px;overflow:hidden;display:flex;flex-direction:column}
.stage{position:relative;background:#28201c;display:flex;justify-content:center;align-items:flex-start}
.stage .holder{position:relative;width:100%;background:#2b2420}
.stage img{display:block;width:100%;height:auto}
.stage img.fgview{position:absolute;inset:0}
.stage.checker{background-image:conic-gradient(#c9c1b7 25%,#e9e3da 0 50%,#c9c1b7 0 75%,#e9e3da 0);background-size:22px 22px}
.meta{display:flex;align-items:center;gap:8px;padding:9px 11px 4px}
.name{font-size:14px;color:#f4d8b0;font-weight:600}
.role{font-size:11px;color:#a08670;border:1px solid #4a362c;border-radius:10px;padding:1px 7px}
.seg{display:flex;margin:6px 10px 12px;border:1px solid #42302a;border-radius:8px;overflow:hidden}
.seg button{flex:1;padding:5px 0;background:#261c18;border:0;color:#bfa78e;font-size:12px;cursor:pointer}
.seg button.on{background:#5a3a2f;color:#ffe3b8}
.seg button+button{border-left:1px solid #42302a}
</style></head><body>
<header>
  <h1>合欢宗 · 女主分层抠图<small>背景是背景，人物是人物</small></h1>
  <div class="tabs" id="tabs"></div>
  <div class="tip">点「原图 / 背景 / 人物 / 叠放」切换查看</div>
</header>
<div class="grid" id="grid"></div>
<script>
const DATA = __DATA__;
const NAMES = __NAMES__;
const GROUPS = __GROUPS__;
let cur = "char";
const tabs = document.getElementById("tabs");
Object.keys(GROUPS).forEach((g) => {
  const b = document.createElement("div"); b.className = "tab"; b.textContent = GROUPS[g];
  b.onclick = () => { cur = g; render(); };
  b.dataset.g = g; tabs.appendChild(b);
});
function setMode(card, mode) {
  const d = card._d, holder = card.querySelector(".holder");
  let img = holder.querySelector("img.base");
  holder.innerHTML = "";
  holder.className = "holder";
  img = document.createElement("img"); img.className = "base";
  if (mode === "fg") { img.src = d.fg; holder.classList.add("checker"); }
  else if (mode === "bg") { img.src = d.bg; }
  else if (mode === "stack") {
    const b = document.createElement("img"); b.src = d.bg; holder.appendChild(b);
    const f = document.createElement("img"); f.src = d.fg; f.className = "fgview"; holder.appendChild(f);
  } else { img.src = d.src; }
  if (mode !== "stack") holder.appendChild(img);
  card.querySelectorAll(".seg button").forEach((x) => x.classList.toggle("on", x.dataset.m === mode));
}
function render() {
  document.querySelectorAll(".tab").forEach((t) => t.classList.toggle("on", t.dataset.g === cur));
  const grid = document.getElementById("grid"); grid.innerHTML = "";
  DATA.filter((d) => d.g === cur).forEach((d) => {
    const card = document.createElement("div"); card.className = "card"; card._d = d;
    card.innerHTML = '<div class="holder"></div><div class="meta"><span class="name">' + NAMES[d.cid] + '</span><span class="role">' + d.b + '</span></div>' +
      '<div class="seg"><button data-m="orig">原图</button><button data-m="bg">背景</button><button data-m="fg">人物</button><button data-m="stack">叠放</button></div>';
    card.querySelectorAll(".seg button").forEach((b) => { b.onclick = () => setMode(card, b.dataset.m); });
    grid.appendChild(card);
    setMode(card, "orig");
  });
}
render();
</script></body></html>"""
    def _safe_json(obj):
        # 内嵌到 <script> 里：转义 </ 防止数据里的字符串提前闭合脚本
        return json.dumps(obj, ensure_ascii=False).replace("</", "<\\/")
    html = html.replace("__DATA__", _safe_json(data))
    html = html.replace("__NAMES__", json.dumps(title, ensure_ascii=False))
    html = html.replace("__GROUPS__", json.dumps(groups, ensure_ascii=False))
    os.makedirs(PREV, exist_ok=True)
    with open(os.path.join(PREV, "层分离预览.html"), "w", encoding="utf-8") as f:
        f.write(html)
    print("[html] 层分离预览.html", flush=True)


def make_previews():
    make_sheet("char", "总览_立绘.jpg", 3, 300)
    make_sheet("pose", "总览_体位.jpg", 3, 300)
    make_sheet("full", "总览_高清.jpg", 2, 360)
    make_html()


def main():
    global FORCE
    FORCE = "--force" in sys.argv
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    mode = args[0] if args else "all"
    if mode in ("all", "mask"):
        do_mask()
        free_memory()
    if mode in ("all", "inpaint"):
        do_inpaint()
    if mode in ("all", "post"):
        do_post()
    if mode == "preview":
        make_previews()
    print("DONE", mode, flush=True)


if __name__ == "__main__":
    main()
