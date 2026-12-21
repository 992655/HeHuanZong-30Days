# -*- coding: utf-8 -*-
"""双修互动语音 v2（只重出最关键的 10 句/角色：入、双穴、高潮×2、荤话×2、娇喘×4）
其余（吻/摸/舔/扣/自报家门）保留 v1 语音与文本。
输出：scripts/dual_lines.gd（合并后的完整台词表） + _vraw/<id>/<cat>_<i>.wav（原始合成）
"""
import io, json, os, sys, time
import requests

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))  # 由脚本位置推算工程根目录，换机器/目录不用改
URL = os.environ.get("HHZ_TTS_URL", "http://127.0.0.1:9880/")
RAW = os.path.join(ROOT, "_vraw")
VOICE = {"linshuang": "vd06", "baizhi": "vd11", "canglan": "vd03"}

NEW = {
    "linshuang": {
        "enter": ["啊——！进来了……好胀……嗯……别动，等我一下……"],
        "double": ["不行……前后一起……要坏了……啊嗯……慢一点……"],
        "climax": ["啊——不行了！去了、去了……嗯啊——！", "唔嗯……啊、啊……去了……凌霜认输了……哈啊……"],
        "dirty": ["再深一点……啊……凌霜……还想要……", "求你了……别停……把我弄坏吧……嗯啊……"],
        "moan": ["嗯、哈啊、嗯、", "啊、啊、嗯啊、", "嗯啊、太深、啊、", "啊、嗯、啊——、"],
    },
    "baizhi": {
        "enter": ["嗯啊——……进来了……好满……啊……"],
        "double": ["啊……你、你从哪学的……前后一起……姐姐要疯了……"],
        "climax": ["啊嗯——姐姐去了……小哥别停……嗯——！", "唔啊……去了去了……啊、啊……受不住了……"],
        "dirty": ["小哥……啊……再用力一点……姐姐还要……", "嗯啊……操我……把姐姐操坏吧……啊……"],
        "moan": ["嗯、啊、嗯哼、", "啊、啊、小哥、嗯啊、", "嗯啊、好深、啊、", "啊、嗯啊、啊——、"],
    },
    "canglan": {
        "enter": ["啊——……凡、凡人……进来之前先说……嗯啊……"],
        "double": ["混账……那里不许……啊嗯……本殿下要站不住了……"],
        "climax": ["啊——不、不行了……本殿下……去了……嗯啊——！", "唔啊……本殿下才没有……啊、啊……去了……"],
        "dirty": ["凡人……啊……再深一点……本殿下准了……嗯……", "嗯啊……不许停……顶到最里面……啊……"],
        "moan": ["嗯、哈啊、嗯、", "啊、啊、凡人、嗯啊、", "嗯啊、太深、啊、", "啊、嗯、啊——、"],
    },
}

# 未重出的类别沿用 v1 文本（voice/dual 里 v1 文件保持不动）
KEEP = {
    "linshuang": {
        "kiss": ["嗯……别、别咬嘴唇……你亲得我腿都软了。", "唔……慢一点……我喘不过气了……"],
        "touch": ["啊……你的手……怎么这么烫……", "嗯……别捏那里……我、我站不稳了……"],
        "lick": ["嗯啊……别舔……那里不行……真的不行……", "哈啊……舌头别转……我会忍不住叫出来的……"],
        "finger": ["啊……进来了……你的手指……太深了……嗯……", "唔嗯……那里别按……我、我要撑不住了……"],
        "idle": ["……盯着我看什么。过来。"],
    },
    "baizhi": {
        "kiss": ["嗯哼……小哥的舌头，比嘴甜多了。", "唔……这么急？姐姐还没亲够呢……"],
        "touch": ["啊……轻点揉……姐姐这副身子，可经不起你折腾。", "嗯……手再往上一点……对，就是那里……"],
        "lick": ["哈啊……你、你这张嘴真会舔……嗯……", "唔……别用牙齿……啊……姐姐腿都软了……"],
        "finger": ["啊嗯……两根手指就……小哥真是学坏了……", "嗯……别抠那里……姐姐会叫出声的……"],
        "idle": ["小哥，看归看，手可别闲着呀。"],
    },
    "canglan": {
        "kiss": ["哼……凡人的吻，倒也不算讨厌……嗯……", "唔……本殿下没准许你伸舌头……啊……"],
        "touch": ["啊……谁准你碰……嗯……再重一点。", "唔……龙族的皮肤是凉的……你、你别乱揉……"],
        "lick": ["哈啊……别、别舔那里……本殿下会……嗯……", "嗯……你那张嘴……怎么这么会舔……"],
        "finger": ["啊……凡人……你的手指……弄、弄疼了……嗯……", "唔嗯……别碰那里……本殿下才没有湿……"],
        "idle": ["凡人，本殿下今晚很有兴致……你最好别扫兴。"],
    },
}

STYLE = {"enter": "h2", "double": "h3", "climax": "h3", "dirty": "h2", "moan": ["h1", "h2", "h2", "h3"]}


def merged():
    out = {}
    for cid in NEW:
        d = {}
        d.update(KEEP[cid])
        for cat in ["enter", "double", "climax", "dirty", "moan"]:
            d[cat] = NEW[cid][cat]
        out[cid] = d
    return out


EXPECTED_COUNTS = {"kiss": 2, "touch": 2, "lick": 2, "finger": 2, "idle": 1,
                   "enter": 1, "double": 1, "climax": 2, "dirty": 2, "moan": 4}


def _validate_counts(data):
    for cid, cats in data.items():
        got = {cat: len(arr) for cat, arr in cats.items()}
        if got != EXPECTED_COUNTS:
            raise SystemExit("voice lines mismatch for %s: expected %s, got %s"
                             % (cid, EXPECTED_COUNTS, got))


def validate_outputs():
    data = merged()
    _validate_counts(data)
    missing = []
    total = 0
    for cid, cats in data.items():
        for cat, arr in cats.items():
            for i in range(len(arr)):
                total += 1
                path = os.path.join(ROOT, "voice", "dual", cid, "%s_%d.wav" % (cat, i))
                if not os.path.exists(path) or os.path.getsize(path) <= 2000:
                    missing.append(path)
    print("voice validate: %d lines, missing %d" % (total, len(missing)))
    for path in missing[:20]:
        print("MISSING", path)
    return 1 if missing else 0


def write_lines():
    data = merged()
    _validate_counts(data)
    body = json.dumps(data, ensure_ascii=False, indent="\t")
    s = "extends RefCounted\n## 双修互动台词表（tools/gen_voice_erotic.py 生成；voice/dual/<id>/<cat>_<i>.wav 与下标对应）\n\nconst LINES := " + body + "\n"
    io.open(os.path.join(ROOT, "scripts", "dual_lines.gd"), "w", encoding="utf-8", newline="\n").write(s)
    n = sum(len(v) for c in data.values() for v in c.values())
    print("lines written:", n, flush=True)


def main():
    write_lines()
    if "--validate" in sys.argv:
        raise SystemExit(validate_outputs())
    if "--lines" in sys.argv:
        return
    force = "--force" in sys.argv
    t0 = time.time()
    done = 0
    total = sum(len(v) for c in NEW.values() for v in c.values())
    for cid, cats in NEW.items():
        d = os.path.join(RAW, cid)
        os.makedirs(d, exist_ok=True)
        for cat, arr in cats.items():
            for i, text in enumerate(arr):
                out = os.path.join(d, "%s_%d.wav" % (cat, i))
                if os.path.exists(out) and os.path.getsize(out) > 2000 and not force:
                    done += 1
                    continue
                st = STYLE[cat]
                if isinstance(st, list):
                    st = st[min(i, len(st) - 1)]
                vname = VOICE[cid] + "+" + st
                try:
                    r = requests.post(URL, json={"text": text, "ref_audio_path": "./参考音色/%s.wav" % vname}, timeout=300)
                    if not r.content.startswith(b"RIFF"):
                        print("FAIL", cid, cat, i, r.status_code, r.content[:80], flush=True)
                        continue
                    open(out, "wb").write(r.content)
                    done += 1
                    print("[%d/%d] %s/%s_%d %s %.0fs %dKB | %s" % (done, total, cid, cat, i, vname, time.time() - t0, len(r.content) // 1024, text), flush=True)
                except Exception as e:
                    print("ERR", cid, cat, i, repr(e)[:160], flush=True)
    print("DONE %d/%d in %.0fs" % (done, total, time.time() - t0), flush=True)


if __name__ == "__main__":
    main()
