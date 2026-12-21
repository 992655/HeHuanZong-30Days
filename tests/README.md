# tests/ · 常驻无头回归

回应审计报告「缺点 5：测试不入库」。纯 GDScript，不依赖编辑器 UI，直接跑 SceneTree：

```bat
:: 任选其一（GODOT_EXE 可指向你自己的 Godot 4.8 控制台版）
tests\run_tests.cmd
Godot_v4.8-stable_win64_console.exe --headless --path . --script res://tests/run_tests.gd
```

退出码 0 = 全通过；1 = 有失败（末尾打印失败项列表）。当前 104 项，覆盖：

| # | 测试 | 对应审计项 |
|---|---|---|
| 1 | GameState 存读档 round-trip + SaveService 原子写/读回 | 缺点 5-1 |
| 2 | 畸形存档字段兜底（非法类型/越界/未知角色/坏 JSON） | 缺点 4 |
| 3 | seen_nights / seen_explore 字符串键一致性 | 缺点 5-2 |
| 4 | DUAL 三条线分支汇合、next 合法（含白芷 p4/p5→6） | 缺点 5-3 |
| 5 | 互动舞台 _can_pump / _sync_gates 门槛收口 | 缺点 5-4 |
| 6 | 炼丹 40 轮出题有解 + 错答扣时清空 | 缺点 5-5 |
| 7 | 记忆配对完成 / 步数耗尽判负 | 缺点 5-5 |
| 8 | AI think 清洗（闭合/截断/正文含 `<`/💭>） | 缺点 5-6 |
| 9 | CG 5×2 图集帧索引 + 11 条 strip × 4 角色 4480×1024 | 缺点 5-6 |
| 10 | Char2D 2.5D 动效契约（无 TIME、无高频波、角色系数、mipmaps） | 2.5D 方案 P0 |
| 11 | 立绘 18 + 分层差分 36 + 语音 57 + 凌霜部件 12×4；事件 bg 覆盖率统计 | 缺点 5-7 / 缺点 6 |
