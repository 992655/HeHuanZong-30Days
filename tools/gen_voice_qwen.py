# -*- coding: utf-8 -*-
"""用本机 D:\\Qwen3TTS 的 Qwen3-TTS VoiceDesign 服务（127.0.0.1:9880）给双修互动台词配音。
读取 _tts/batch.jsonl（text + output 路径），逐条合成覆盖到 voice/dual/<id>/<cat>_<i>.wav。
用法： python _gen_voice_qwen.py [--test]
"""
import json, io, os, re, sys, time
import requests

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))  # 由脚本位置推算工程根目录，换机器/目录不用改
URL = os.environ.get("HHZ_TTS_URL", "http://127.0.0.1:9880/")
BATCH = os.path.join(ROOT, "_tts", "batch.jsonl")
if not os.path.exists(BATCH):
    _b1 = os.path.join(ROOT, "_tts", "batch_v1.jsonl")
    if os.path.exists(_b1):
        BATCH = _b1

# 角色 → (音色ID, 基础后缀)
VOICE = {
    "linshuang": ("vd06", "+s2"),   # 清冷仙子 + 缱绻低语
    "baizhi": ("vd11", "+s2"),      # 妖娆媚音 + 呢喃气声
    "canglan": ("vd03", "+s3"),     # 高冷御姐 + 娇软尾音
}
# 情绪后缀：前戏用 +s2（低声呢喃），高潮段用 +s3（娇软黏腻、尾音拖长）
TRANS = {"kiss": "+s2", "touch": "+s2", "lick": "+s2", "finger": "+s2", "enter": "+s3", "double": "+s3", "climax": "+s3", "idle": ""}


def normalize(text: str) -> str:
    t = text.strip()
    t = t.replace("……", "，").replace("——", "，").replace("—", "，")
    t = t.replace("…", "，").replace("~", "，").replace("～", "，")
    t = t.replace("、", "")
    t = re.sub(r"，{2,}", "，", t)
    t = re.sub(r"^，", "", t)
    t = re.sub(r"，+([。！？])", r"\1", t)
    t = re.sub(r"^[，。！？]+", "", t)
    return t


def synth(text: str, voice_name: str) -> bytes:
    r = requests.post(URL, json={"text": text, "ref_audio_path": "./参考音色/%s.wav" % voice_name}, timeout=120)
    r.raise_for_status()
    if not r.content.startswith(b"RIFF"):
        raise RuntimeError("bad wav: %r" % r.content[:120])
    return r.content


def main() -> None:
    if "--test" not in sys.argv and "--legacy" not in sys.argv and "--force-v1" not in sys.argv:
        print("gen_voice_qwen.py 是 v1 兼容路径；正式语音真源是 tools/gen_voice_erotic.py (v2)。如确需运行，请加 --legacy。")
        return
    rows = [json.loads(l) for l in io.open(BATCH, "r", encoding="utf-8") if l.strip()]
    test = "--test" in sys.argv
    t0 = time.time()
    done = 0
    for r in rows:
        out = r["output"]
        cid = os.path.basename(os.path.dirname(out))
        fn = os.path.basename(out)
        cat = fn.rsplit("_", 1)[0]
        if cid not in VOICE:
            continue
        base, def_suf = VOICE[cid]
        vname = base + (TRANS[cat] if cat in TRANS else def_suf)
        text = normalize(r["text"])
        if test:
            if fn != "kiss_0.wav":
                continue
            dst = os.path.join(ROOT, "_tts", "qtest_%s.wav" % cid)
        else:
            dst = out
        t1 = time.time()
        try:
            wav = synth(text, vname)
        except Exception as e:
            print("FAIL", cid, fn, repr(e)[:200], flush=True)
            continue
        with open(dst, "wb") as f:
            f.write(wav)
        done += 1
        print("%s %s [%s] %.1fs %dKB | %s" % (cid, fn, vname, time.time() - t1, len(wav) // 1024, text), flush=True)
    print("done", done, "in %.1fs" % (time.time() - t0), flush=True)


if __name__ == "__main__":
    main()
