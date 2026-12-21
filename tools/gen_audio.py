#!/usr/bin/env python3
"""程序化合成游戏音频（无外部素材依赖）：主界面 / 双修 BGM、呼吸底噪、抽送 / 高潮音效。

用法（需要 numpy；本机用 D:/ComfyUI/venv/Scripts/python.exe 运行）：
    python tools/gen_audio.py            # 缺失才生成
    python tools/gen_audio.py --force    # 全部重写
输出目录：audio/*.wav（44.1kHz / 16-bit / mono；循环素材首尾按环形写入，可无缝 loop）
"""
from __future__ import annotations

import argparse
import math
import sys
import wave
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "audio"
SR = 44100
TAU = 2.0 * math.pi


def write_wav(path: Path, x: np.ndarray, peak: float = 0.85) -> None:
    x = np.asarray(x, dtype=np.float64)
    m = float(np.max(np.abs(x))) if x.size else 0.0
    if m > 1e-9:
        x = x / m * peak
    pcm = np.clip(x * 32767.0, -32768, 32767).astype("<i2")
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def add_wrap(dst: np.ndarray, src: np.ndarray, start: int, gain: float = 1.0) -> None:
    """把 src 叠进 dst，超出末尾的部分绕回开头（保证环形循环素材接缝无缝）。"""
    n = dst.size
    idx = (start + np.arange(src.size)) % n
    np.add.at(dst, idx, src * gain)


def fade_edges(x: np.ndarray, ms: float = 3.0) -> np.ndarray:
    k = max(1, int(SR * ms / 1000.0))
    if x.size < 2 * k:
        return x
    ramp = np.linspace(0.0, 1.0, k) ** 2
    y = x.copy()
    y[:k] *= ramp
    y[-k:] *= ramp[::-1]
    return y


def note_freq(name: str) -> float:
    # 十二平均律：A4=440，如 D3 / F#4 / Bb2
    semis = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}
    pitch = name[0].upper()
    rest = name[1:]
    if rest.startswith("#"):
        pitch += "#"
        rest = rest[1:]
    elif rest.startswith("b"):
        rest = rest[1:]
        pitch = pitch[0] + ("#" if False else "")  # 降号单独处理
        flat = True
    else:
        flat = False
    octave = int(rest)
    midi = 12 * (octave + 1) + semis[pitch]
    if name[1:2] == "b":
        midi -= 1
    return 440.0 * (2.0 ** ((midi - 69) / 12.0))


def pluck(freq: float, dur: float, t60: float = 1.8, bright: float = 0.55, seed: int = 0) -> np.ndarray:
    """Karplus-Strong 拨弦近似古筝音色。"""
    n = int(SR * dur)
    N = max(2, int(round(SR / freq)))
    rng = np.random.default_rng(seed)
    buf = rng.uniform(-1.0, 1.0, N).astype(np.float64)
    for _ in range(2):
        buf = 0.5 * (buf + np.roll(buf, 1))
    decay = 0.5 ** (1.0 / (freq * t60 * 0.5))
    decay = min(0.9995, max(0.9, decay))
    damp = 0.5 + 0.28 * (1.0 - bright)
    out = np.empty(n, dtype=np.float64)
    for i in range(n):
        j = i % N
        nxt = (j + 1) % N
        v = buf[j]
        out[i] = v
        buf[j] = decay * (damp * v + (1.0 - damp) * buf[nxt])
    out = fade_edges(out, 2.0)
    # 整体指数回落，避免长尾压住后续音符
    out *= np.exp(-np.arange(n) / (SR * dur * 0.55))
    return out


def soft_pad(freqs: list[float], dur: float, detune: float = 0.004, seed: int = 0) -> np.ndarray:
    n = int(SR * dur)
    t = np.arange(n) / SR
    rng = np.random.default_rng(seed)
    out = np.zeros(n)
    for f in freqs:
        for d in (-detune, 0.0, detune):
            ph = rng.uniform(0, TAU)
            lfo = 0.72 + 0.28 * np.sin(TAU * (1.0 / dur) * t * 1.0 + rng.uniform(0, TAU))
            out += lfo * np.sin(TAU * f * (1.0 + d) * t + ph)
    return out / max(1, len(freqs) * 3)


def noise_burst(dur: float, lo: float, hi: float, decay: float, seed: int = 0) -> np.ndarray:
    rng = np.random.default_rng(seed)
    n = int(SR * dur)
    t = np.arange(n) / SR
    x = rng.standard_normal(n)
    # 简单 FFT 带通（短样本足够）
    spec = np.fft.rfft(x)
    freqs = np.fft.rfftfreq(n, 1.0 / SR)
    mask = np.exp(-0.5 * ((np.log(np.maximum(freqs, 1.0)) - math.log(math.sqrt(lo * hi))) / (0.5 * math.log(hi / lo))) ** 2)
    x = np.fft.irfft(spec * mask, n)
    env = np.exp(-t / decay) * np.minimum(1.0, t / 0.004)
    return x * env


def make_bgm_main() -> np.ndarray:
    dur = 30.0
    n = int(SR * dur)
    t = np.arange(n) / SR
    mix = np.zeros(n)
    # 暖色底垫：D 羽调（D F G A C）
    pad = soft_pad([note_freq("D3"), note_freq("A3"), note_freq("D4")], dur, 0.003, 11)
    mix += 0.24 * pad
    mix += 0.10 * np.sin(TAU * note_freq("D2") * t) * (0.75 + 0.25 * np.sin(TAU * 2 * t / dur))
    # 旋律：72bpm，桦式五声，留白多
    beat = dur / 36.0  # 36 拍
    melody = [
        (0, "D4"), (2, "A4"), (3, "C5"), (5, "A4"), (6, "F4"), (8, "G4"), (10, "D4"), (11, "F4"),
        (14, "A4"), (16, "C5"), (18, "D5"), (19, "C5"), (21, "A4"), (22, "G4"), (24, "F4"), (26, "D4"),
        (28, "G4"), (29, "A4"), (31, "C5"), (33, "A4"), (34, "F4"),
    ]
    for i, (b, nm) in enumerate(melody):
        f = note_freq(nm)
        s = pluck(f, 2.4, 2.2, 0.62, seed=100 + i)
        add_wrap(mix, s, int(b * beat * SR), 0.34 if b % 8 == 0 else 0.28)
        # 八度泛音轻轻衬一层
        s2 = pluck(f * 2.0, 1.4, 1.2, 0.45, seed=200 + i)
        add_wrap(mix, s2, int((b + 0.02) * beat * SR), 0.06)
    # 低音拨弦
    for k, b in enumerate(range(0, 36, 4)):
        f = note_freq(["D2", "A2", "F2", "C3"][k % 4])
        s = pluck(f, 3.2, 3.0, 0.35, seed=300 + k)
        add_wrap(mix, s, int(b * beat * SR), 0.28)
    # 轻微空间感（环形延迟叠加）
    for delay_s, g in ((0.11, 0.16), (0.23, 0.10), (0.37, 0.07)):
        mix += g * np.roll(mix, int(delay_s * SR))
    return mix


def make_bgm_dual() -> np.ndarray:
    dur = 32.0
    n = int(SR * dur)
    t = np.arange(n) / SR
    mix = np.zeros(n)
    # 低沉暖垫：D 羽调 + 轻微拍频；慢呼吸
    pad = soft_pad([note_freq("D2"), note_freq("A2"), note_freq("D3"), note_freq("F3")], dur, 0.006, 21)
    mix += 0.42 * pad * (0.82 + 0.18 * np.sin(TAU * 4 * t / dur))
    mix += 0.12 * np.sin(TAU * note_freq("D1") * 1.0 * t + 0.3) * (0.7 + 0.3 * np.sin(TAU * 3 * t / dur))
    # 慢旋律（64bpm，32 拍）
    beat = dur / 32.0
    melody = [(0, "D4"), (3, "F4"), (6, "A4"), (9, "G4"), (12, "F4"), (15, "D4"), (18, "C4"), (21, "D4"),
              (24, "A4"), (27, "G4"), (29, "F4"), (31, "D4")]
    for i, (b, nm) in enumerate(melody):
        s = pluck(note_freq(nm), 3.2, 2.8, 0.4, seed=500 + i)
        add_wrap(mix, s, int(b * beat * SR), 0.2)
    # 远处的低频心跳脉冲（每 2 秒一次）
    for k in range(int(dur / 2.0)):
        tt = np.arange(int(SR * 0.35)) / SR
        hb = np.sin(TAU * (58.0 - 16.0 * tt) * tt) * np.exp(-tt / 0.085)
        add_wrap(mix, hb, int(k * 2.0 * SR), 0.15)
    for delay_s, g in ((0.17, 0.2), (0.31, 0.13), (0.53, 0.08)):
        mix += g * np.roll(mix, int(delay_s * SR))
    return mix


def make_breath_loop() -> np.ndarray:
    dur = 8.0
    n = int(SR * dur)
    t = np.arange(n) / SR
    rng = np.random.default_rng(77)
    noise = rng.standard_normal(n)
    # 带通（300-1800Hz 附近）让噪声更像鼻息，而不是白噪嘶声
    spec = np.fft.rfft(noise)
    freqs = np.fft.rfftfreq(n, 1.0 / SR)
    mask = np.exp(-0.5 * ((np.log(np.maximum(freqs, 1.0)) - math.log(700.0)) / 0.55) ** 2)
    air = np.fft.irfft(spec * mask, n)
    # 两个呼吸周期，周期 4 秒：吸气 1.6s（0~0.5）→ 呼气 1.9s（0.5~0.95）
    ph = (t % 4.0) / 4.0
    env_in = np.exp(-0.5 * ((ph - 0.22) / 0.10) ** 2)
    env_out = 0.75 * np.exp(-0.5 * ((ph - 0.66) / 0.13) ** 2)
    env = env_in + env_out
    env *= np.minimum(1.0, np.minimum(t, dur - t) / 0.05)  # 首尾归零
    return air * env


def make_thrust(hard: bool = False) -> np.ndarray:
    dur = 0.30 if hard else 0.24
    n = int(SR * dur)
    t = np.arange(n) / SR
    base = 72.0 if hard else 96.0
    thump = np.sin(TAU * (base - 22.0 * t / dur) * t) * np.exp(-t / (0.075 if hard else 0.055))
    slap = noise_burst(dur, 700.0 if hard else 900.0, 2600.0 if hard else 1800.0, 0.045 if hard else 0.03, seed=41 + (1 if hard else 0))
    mix = 0.85 * thump + (0.55 if hard else 0.4) * slap
    # 一点低频体感
    mix += 0.22 * np.sin(TAU * 55.0 * t) * np.exp(-t / 0.06)
    return fade_edges(mix, 2.0)


def make_climax() -> np.ndarray:
    dur = 1.4
    n = int(SR * dur)
    t = np.arange(n) / SR
    boom = np.sin(TAU * (82.0 - 30.0 * t / dur) * t) * np.exp(-t / 0.32)
    swell = noise_burst(dur, 200.0, 4000.0, 0.4, seed=99) * 0.35
    # 上行泛音闪烁
    shimmer = np.zeros(n)
    for k, f in enumerate((523.25, 659.25, 783.99, 1046.5)):
        shimmer += np.sin(TAU * f * t) * np.exp(-np.maximum(0.0, t - 0.08 * k) / 0.3) * (t >= 0.08 * k) * 0.12
    return fade_edges(boom + swell + shimmer, 3.0)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--force", action="store_true")
    args = ap.parse_args()
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    jobs = [
        ("bgm_main.wav", make_bgm_main, 0.72),
        ("bgm_dual.wav", make_bgm_dual, 0.62),
        ("breath_loop.wav", make_breath_loop, 0.55),
        ("sfx_thrust_soft.wav", lambda: make_thrust(False), 0.8),
        ("sfx_thrust_hard.wav", lambda: make_thrust(True), 0.9),
        ("sfx_climax.wav", make_climax, 0.9),
    ]
    for name, fn, peak in jobs:
        path = OUT_DIR / name
        if path.exists() and not args.force:
            print(f"skip {name} (exists)")
            continue
        x = fn()
        write_wav(path, x, peak)
        print(f"wrote {name}: {x.size / SR:.2f}s {path.stat().st_size} bytes")
    return 0


if __name__ == "__main__":
    sys.exit(main())
