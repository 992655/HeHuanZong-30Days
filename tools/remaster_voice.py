# -*- coding: utf-8 -*-
"""双修语音后期：把 _vraw（新合成）与 voice/dual_v1_bak（旧语音）统一重制成更有冲击力的成品。
链：去首尾静音 -> 提速 -> 变调 -> 低切/提亮/加厚 -> 压缩 -> 短混响 -> 限幅 -> 响度标准化到 -12 LUFS
用法： python tools/remaster_voice.py [char_id]
"""
import os, shutil, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))  # 由脚本位置推算工程根目录，换机器/目录不用改
# 依次查：环境变量 FFMPEG → PATH 里的 ffmpeg → 旧的本机默认路径
FF = (os.environ.get("FFMPEG", "") or os.environ.get("FFMPEG_EXE", "") or shutil.which("ffmpeg")
      or r"C:\Users\Administrator\AppData\Local\Microsoft\WinGet\Links\ffmpeg.exe")
RAW = os.path.join(ROOT, "_vraw")
BAK = os.path.join(ROOT, "voice", "dual_v1_bak")
OUT = os.path.join(ROOT, "voice", "dual")
CHARS = ["linshuang", "baizhi", "canglan"]

# 类别 -> (tempo, pitch 倍率, 3000Hz 增益, 混响量)
PARAMS = {
    "moan": (1.45, 1.07, 4.0, 0.20),
    "climax": (1.10, 1.05, 4.0, 0.26),
    "double": (1.10, 1.05, 4.0, 0.26),
    "enter": (1.08, 1.04, 3.5, 0.22),
    "dirty": (1.08, 1.04, 3.5, 0.22),
    "kiss": (1.06, 1.03, 3.0, 0.20),
    "touch": (1.06, 1.03, 3.0, 0.20),
    "lick": (1.06, 1.03, 3.0, 0.20),
    "finger": (1.06, 1.03, 3.0, 0.20),
    "idle": (1.02, 1.00, 2.0, 0.12),
}


def run(cmd):
    r = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    return r.returncode, r.stderr.decode("utf-8", "replace")


def remaster(src, dst, cat):
    if not os.path.exists(FF):
        print("FAIL", os.path.basename(dst), "找不到 ffmpeg，请设环境变量 FFMPEG 或装进 PATH")
        return False
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    tempo, pitch, pres, echo = PARAMS.get(cat, (1.06, 1.03, 3.0, 0.20))
    af = (
        "silenceremove=start_periods=1:start_duration=0.02:start_threshold=-45dB,"
        "areverse,silenceremove=start_periods=1:start_duration=0.06:start_threshold=-45dB,areverse,"
        f"atempo={tempo},rubberband=pitch={pitch},"
        "highpass=f=85,"
        "equalizer=f=180:t=q:w=1.0:g=2,"
        f"equalizer=f=3000:t=q:w=1.2:g={pres},"
        "acompressor=threshold=-20dB:ratio=3.5:attack=6:release=140:makeup=4,"
        f"aecho=0.8:0.7:30|56:{echo}|{echo * 0.55},"
        "alimiter=limit=0.95,"
        "loudnorm=I=-12:TP=-1.0:LRA=6,"
        "aresample=24000"
    )
    tmp = dst + ".tmp.wav"
    code, err = run([FF, "-y", "-hide_banner", "-loglevel", "error", "-i", src, "-af", af, "-ar", "24000", "-ac", "1", "-c:a", "pcm_s16le", tmp])
    if code != 0 or not os.path.exists(tmp) or os.path.getsize(tmp) < 2000:
        print("FAIL", os.path.basename(dst), code, err[:200])
        if os.path.exists(tmp):
            try:
                os.remove(tmp)   # 清掉失败留下的半截 .tmp.wav
            except OSError:
                pass
        return False
    os.replace(tmp, dst)
    return True


def main():
    only = sys.argv[1] if len(sys.argv) > 1 else ""
    ok = 0
    fail = 0
    for cid in CHARS:
        if only and cid != only:
            continue
        for src_dir, tag in ((os.path.join(RAW, cid), "new"), (os.path.join(BAK, cid), "v1")):
            if not os.path.isdir(src_dir):
                continue
            for fn in sorted(os.listdir(src_dir)):
                if not fn.endswith(".wav"):
                    continue
                if tag == "v1" and os.path.exists(os.path.join(RAW, cid, fn)):
                    continue  # 新合成的同名文件优先
                if tag == "v1" and fn == "enter_1.wav":
                    continue  # v2 的 enter 只有 1 句，旧的 enter_1 是孤儿文件，不混进成品目录
                if tag == "new":
                    # 只有被新脚本登记的新类别才覆盖（moan/dirty 等）；避免 _vraw 里残留的整批文件干扰
                    pass
                cat = fn.rsplit("_", 1)[0]
                dst = os.path.join(OUT, cid, fn)
                if remaster(os.path.join(src_dir, fn), dst, cat):
                    ok += 1
                    print("ok", cid, fn, tag, flush=True)
                else:
                    fail += 1
    print("DONE ok=%d fail=%d" % (ok, fail), flush=True)


if __name__ == "__main__":
    main()
