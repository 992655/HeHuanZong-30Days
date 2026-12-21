# -*- coding: utf-8 -*-
"""v1 兼容生成器（已退役，不是正式真源）：旧台词只有 14 条/角色。

正式台词真源是 tools/gen_voice_erotic.py（v2，19 条/角色）。
本脚本只写 _tts/batch_v1.jsonl 与 scripts/dual_lines_v1.gd 备份，绝不碰
scripts/dual_lines.gd / _tts/batch.jsonl；仅显式 --legacy 时才额外写那两份旧路径。
"""
import json, io, os, sys

LEGACY = "--legacy" in sys.argv

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))  # 由脚本位置推算工程根目录，换机器/目录不用改
TTS_DIR = os.path.join(ROOT, "_tts")
VOICE_DIR = os.path.join(ROOT, "voice", "dual")
os.makedirs(TTS_DIR, exist_ok=True)

_REF_DIR = os.environ.get("INDEXTTS_REF_DIR", r"D:\IndexTTS2\examples")
REF = {
    "linshuang": os.path.join(_REF_DIR, "voice_09.wav"),
    "baizhi": os.path.join(_REF_DIR, "voice_03.wav"),
    "canglan": os.path.join(_REF_DIR, "voice_04.wav"),
}

LINES = {
    "linshuang": {
        "kiss": [
            "嗯……别、别咬嘴唇……你亲得我腿都软了。",
            "唔……慢一点……我喘不过气了……",
        ],
        "touch": [
            "啊……你的手……怎么这么烫……",
            "嗯……别捏那里……我、我站不稳了……",
        ],
        "lick": [
            "嗯啊……别舔……那里不行……真的不行……",
            "哈啊……舌头别转……我会忍不住叫出来的……",
        ],
        "finger": [
            "啊……进来了……你的手指……太深了……嗯……",
            "唔嗯……那里别按……我、我要撑不住了……",
        ],
        "enter": [
            "啊——！好胀……等一下……等一……嗯……",
            "嗯……你、你动一动……我没让你停……",
        ],
        "double": [
            "不行……两边一起……我要坏了……啊嗯……",
        ],
        "climax": [
            "啊……不行了……我、我要去了……嗯啊——！",
            "唔……去了……凌霜、凌霜认输了……嗯……",
        ],
        "idle": [
            "……盯着我看什么。过来。",
        ],
    },
    "baizhi": {
        "kiss": [
            "嗯哼……小哥的舌头，比嘴甜多了。",
            "唔……这么急？姐姐还没亲够呢……",
        ],
        "touch": [
            "啊……轻点揉……姐姐这副身子，可经不起你折腾。",
            "嗯……手再往上一点……对，就是那里……",
        ],
        "lick": [
            "哈啊……你、你这张嘴真会舔……嗯……",
            "唔……别用牙齿……啊……姐姐腿都软了……",
        ],
        "finger": [
            "啊嗯……两根手指就……小哥真是学坏了……",
            "嗯……别抠那里……姐姐会叫出声的……",
        ],
        "enter": [
            "嗯啊——……进来了……好满……",
            "嗯……慢、慢点顶……姐姐今晚都是你的……",
        ],
        "double": [
            "啊……你、你从哪学的这一手……不行，前后都被你……嗯啊……",
        ],
        "climax": [
            "啊嗯……姐姐要去了……小哥，别停……嗯——！",
            "唔……去了去了……你这味药……姐姐受不住了……",
        ],
        "idle": [
            "小哥，看归看，手可别闲着呀。",
        ],
    },
    "canglan": {
        "kiss": [
            "哼……凡人的吻，倒也不算讨厌……嗯……",
            "唔……本殿下没准许你伸舌头……啊……",
        ],
        "touch": [
            "啊……谁准你碰……嗯……再重一点。",
            "唔……龙族的皮肤是凉的……你、你别乱揉……",
        ],
        "lick": [
            "哈啊……别、别舔那里……本殿下会……嗯……",
            "嗯……你那张嘴……怎么这么会舔……",
        ],
        "finger": [
            "啊……凡人……你的手指……弄、弄疼了……嗯……",
            "唔嗯……别碰那里……本殿下才没有湿……",
        ],
        "enter": [
            "啊——……凡、凡人……进来之前先说一声……",
            "嗯……你倒是……很会顶……啊……不许笑！",
        ],
        "double": [
            "混账……那里不许……啊嗯……本殿下、本殿下要站不住了……",
        ],
        "climax": [
            "啊……不、不行了……本殿下……嗯啊——！",
            "唔……本殿下……才没有……去了……啊……",
        ],
        "idle": [
            "凡人，本殿下今晚很有兴致……你最好别扫兴。",
        ],
    },
}

EMO = {
    "kiss": "用很慢的语速轻声说，每个字拖长，句中有停顿，气声重，带着喘息",
    "touch": "娇喘着，声音发软发颤，很慢地说，句尾拖长，断断续续",
    "lick": "耳语般轻轻地、慢慢地念，气息不稳，带喘，停顿明显",
    "finger": "边喘边说，声音发虚发软，语速很慢，句中不停换气",
    "enter": "带着一点短促的惊呼，然后放慢语速，气声说后半句，尾音发软",
    "double": "喘得厉害，断断续续地慢慢说，声音发颤，句中夹杂轻哼",
    "climax": "娇喘着拉长尾音慢慢喊出来，气息急促，声音发飘发颤",
}
EMO_IDLE = {
    "linshuang": "语速偏慢地轻声说，尾音短促，带一点命令的意味",
    "baizhi": "语速偏慢，慵懒带笑，尾音上扬，像在逗人",
    "canglan": "语速偏慢，高傲冷淡，语气傲慢",
}

def main():
    rows = []
    for cid, cats in LINES.items():
        od = os.path.join(VOICE_DIR, cid)
        os.makedirs(od, exist_ok=True)
        for cat, arr in cats.items():
            for i, text in enumerate(arr):
                out = os.path.join(od, "%s_%d.wav" % (cat, i))
                rows.append({
                    "text": text,
                    "voice": REF[cid],
                    "output": out,
                    "emotion_text": EMO_IDLE[cid] if cat == "idle" else EMO[cat],
                })

    with io.open(os.path.join(TTS_DIR, "batch.jsonl" if LEGACY else "batch_v1.jsonl"), "w", encoding="utf-8", newline="\n") as f:
        for r in rows:
            f.write(json.dumps(r, ensure_ascii=False) + "\n")

    # 生成 GDScript 台词表
    lines_gd = ["extends RefCounted", "## 双修互动台词表（由 _build_tts.py 生成；voice/dual/<id>/<cat>_<i>.wav 与下标对应）", "", "const LINES := {"]
    for cid, cats in LINES.items():
        lines_gd.append('\t"%s": {' % cid)
        for cat, arr in cats.items():
            items = ", ".join(json.dumps(t, ensure_ascii=False) for t in arr)
            lines_gd.append('\t\t"%s": [%s],' % (cat, items))
        lines_gd.append("\t},")
    lines_gd.append("}")
    lines_gd.append("")
    io.open(os.path.join(ROOT, "scripts", "dual_lines.gd" if LEGACY else "dual_lines_v1.gd"), "w", encoding="utf-8", newline="\n").write("\n".join(lines_gd))
    print("rows", len(rows))
    print("v1 legacy output done; formal source is tools/gen_voice_erotic.py (v2)")


if __name__ == "__main__":
    main()
