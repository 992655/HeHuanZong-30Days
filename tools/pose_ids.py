# -*- coding: utf-8 -*-
"""体位 id 单一真源解析：直接读 scripts/dual_play.gd 的 `const POSES := [...]`，
Python 工具（cutout_chars.py / gen_pose_art.py）不再手抄体位列表。

用法：
    from pose_ids import load_pose_ids
    POSES = load_pose_ids()            # ["standing", "lap", "cowgirl", "side", "doggy", "missionary"]
    POSES = load_pose_ids("E:/其他克隆/scripts/dual_play.gd")   # 也可显式指路径

解析失败抛 RuntimeError，并说明文件位置与期望格式（`const POSES := [ {"id": "..."}, ... ]`）。
"""
import os
import re

ROOT = os.environ.get("HHZ_ROOT") or os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEFAULT_POSES_FILE = os.path.join(ROOT, "scripts", "dual_play.gd")

_POSES_BLOCK = re.compile(r"const\s+POSES\s*:?=\s*\[(.*?)\n\]", re.S)
_ID_ITEM = re.compile(r'"id"\s*:\s*"([A-Za-z0-9_\-]+)"')


def load_pose_ids(path=None):
    """返回 scripts/dual_play.gd 里 POSES 的 id 列表（按定义顺序）。"""
    p = path or DEFAULT_POSES_FILE
    try:
        with open(p, encoding="utf-8") as f:
            src = f.read()
    except OSError as e:
        raise RuntimeError("无法读取体位定义文件 %s：%s（可用 HHZ_ROOT 指定工程根）" % (p, e))
    m = _POSES_BLOCK.search(src)
    if not m:
        raise RuntimeError("在 %s 里找不到 `const POSES := [...]` 区块；请保持 dual_play.gd 的 POSES 定义格式" % p)
    ids = _ID_ITEM.findall(m.group(1))
    if not ids:
        raise RuntimeError('%s 的 POSES 区块里没解析到任何 `"id": "..."` 条目' % p)
    if len(set(ids)) != len(ids):
        raise RuntimeError("%s 的 POSES 含重复 id：%s" % (p, ids))
    return ids


if __name__ == "__main__":
    print("POSES_FILE =", DEFAULT_POSES_FILE)
    print("pose ids =", load_pose_ids())
