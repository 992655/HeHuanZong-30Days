# -*- coding: utf-8 -*-
"""GUI 驱动助手（临时工具，不随仓库分发）：截图 / 鼠标 / 键盘（ctypes user32/SendInput）。

用法：python tools/_probe/editor_gui_helper.py shot|click|drag|key ...
截图默认落到 tools/_l2d_probe/（工程内，已被 .gitignore 忽略）。
环境变量：HHZ_ROOT（工程根，默认按本脚本位置向上三级）、HHZ_PROBE_OUT（覆盖截图输出目录）。
"""
import ctypes
import os
import sys
import time

from PIL import ImageGrab

ROOT = os.environ.get("HHZ_ROOT") or os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.environ.get("HHZ_PROBE_OUT") or os.path.join(ROOT, "tools", "_l2d_probe")
os.makedirs(OUT, exist_ok=True)
OUT = OUT.rstrip("/\\") + "/"

u32 = ctypes.windll.user32
SW = u32.GetSystemMetrics(0)
SH = u32.GetSystemMetrics(1)


def shot(name="shot.jpg", q=85):
    os.makedirs(OUT, exist_ok=True)
    im = ImageGrab.grab(all_screens=True)
    im.convert("RGB").save(OUT + name, quality=q)
    print("SHOT", im.size, OUT + name)


def move(x, y):
    u32.SetCursorPos(int(x), int(y))
    time.sleep(0.05)


def click(x, y, n=1, right=False):
    move(x, y)
    for _ in range(n):
        if right:
            u32.mouse_event(0x0008, 0, 0, 0, 0)
            u32.mouse_event(0x0010, 0, 0, 0, 0)
        else:
            u32.mouse_event(0x0002, 0, 0, 0, 0)
            u32.mouse_event(0x0004, 0, 0, 0, 0)
        time.sleep(0.08)
    print("CLICK", x, y)


def drag(x1, y1, x2, y2, steps=12):
    move(x1, y1)
    u32.mouse_event(0x0002, 0, 0, 0, 0)
    time.sleep(0.05)
    for i in range(1, steps + 1):
        move(x1 + (x2 - x1) * i / steps, y1 + (y2 - y1) * i / steps)
        time.sleep(0.02)
    u32.mouse_event(0x0004, 0, 0, 0, 0)
    print("DRAG", x1, y1, x2, y2)


def key(vk, ctrl=False, shift=False, alt=False, n=1):
    for _ in range(n):
        if ctrl:
            u32.keybd_event(0x11, 0, 0, 0)
        if shift:
            u32.keybd_event(0x10, 0, 0, 0)
        if alt:
            u32.keybd_event(0x12, 0, 0, 0)
        u32.keybd_event(vk, 0, 0, 0)
        time.sleep(0.03)
        u32.keybd_event(vk, 0, 2, 0)
        if alt:
            u32.keybd_event(0x12, 0, 2, 0)
        if shift:
            u32.keybd_event(0x10, 0, 2, 0)
        if ctrl:
            u32.keybd_event(0x11, 0, 2, 0)
        time.sleep(0.06)
    print("KEY", hex(vk), "ctrl" if ctrl else "")


def typ(text):
    # 逐字符 WM_CHAR（支持路径中文/符号），用 SendInput 的 unicode 方式
    for ch in text:
        code = ord(ch)
        inp = (ctypes.c_ulong * 3)(1, code, 0x0004)
        u32.keybd_event(0, 0, 0, 0)
        ctypes.windll.user32.SendInput(1, ctypes.byref(inp), ctypes.sizeof(inp) if False else 28)
    print("TYPE", text)


if __name__ == "__main__":
    a = sys.argv[1:]
    if not a:
        shot()
    elif a[0] == "shot":
        shot(a[1] if len(a) > 1 else "shot.jpg")
    elif a[0] == "click":
        click(int(a[1]), int(a[2]), int(a[3]) if len(a) > 3 else 1, right=(len(a) > 4 and a[4] == "r"))
    elif a[0] == "drag":
        drag(*[int(v) for v in a[1:5]])
    elif a[0] == "key":
        key(int(a[1], 0), ctrl="c" in a[2:], shift="s" in a[2:], alt="a" in a[2:], n=int(a[3]) if len(a) > 3 and a[3].isdigit() else 1)
