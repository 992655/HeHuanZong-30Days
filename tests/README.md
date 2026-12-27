# tests/ · 常驻无头回归

回应审计报告「缺点 5：测试不入库」。纯 GDScript，不依赖编辑器 UI，直接跑 SceneTree：

```bat
:: 任选其一（GODOT_EXE 可指向你自己的 Godot 4.8 控制台版）
tests\run_tests.cmd
Godot_v4.8-stable_win64_console.exe --headless --path . --script res://tests/run_tests.gd
```

退出码 0 = 全通过；1 = 有失败（末尾打印失败项列表）。当前 131 项，覆盖：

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
| 11 | 立绘 18 + 分层差分 36 + 语音 57 + 凌霜部件 12×4 | 缺点 5-7 |
| 12 | 事件显式 bg：NIGHT_MAIN 10 + NIGHT_POOL 26 + EXPLORE 24 = 60 条每条合法；结构完整性断言（标题/正文/选项数/选项非空/eff 合法/前缀/VISITS 5 段·POST 3 条）；经 flow._present_event 改名不改背景 | 第三批 3.3 + v6.6 |
| 13 | 体位 id 单一真源：dual_play POSES ↔ 3 角色×6 体位差分 / prelude；Python 工具用 load_pose_ids | 第三批 3.4 |

## 第二批：新模块冒烟 `tests/smoke_main.gd`（独立 104 项）

```bat
Godot_v4.8-stable_win64_console.exe --headless --path . --script res://tests/smoke_main.gd
```
退出码 0 = 全过；1 = 有失败。覆盖：

| # | 测试 | 说明 |
|---|---|---|
| 1 | 脚本全量解析 | `scripts/` 下全部 `.gd` 逐个 `load()`（20 个）+ `l2d_preview.gd` / `run_tests.gd` + shader 文件存在与 `load()` |
| 2 | 主场景冒烟 + 旧档兼容 | 先写一份 v4.5 格式旧档（含缺失属性键 / 越界 99 / 未登记 `ghost` id / 非法 focus）到 `user://save_auto.json`，再实例化 `res://main.tscn` 等 8 帧：断言读档兜底正确、`ui/portrait_2d/portrait_bg/lbl_day/lbl_ap/lbl_mystery` 与 6 个行动按钮齐全、`flow/screens/char_view/pet/audio` 已装配；结束/兜底时从跑前快照还原真实自动存档（见表格第 5 行） |
| 3 | Live2D 路径（v6.4 双角色） | `supports(linshuang)` / `supports(baizhi)` 为 true，`xiaoman/canglan/youji/ghost` 为 false；同一实例依次 `set_look(linshuang)`（12 层）与 `set_look(baizhi)`（13 层）全部部件 + 垫底整图非空、四档换装返回 true；白芷层表有 `09_ear_L/10_ear_R` 无 `02_sword`；切回凌霜重建为 12 层；`set_look(xiaoman)` 返回 false 且停用；`Char2D` 网格路径仅 `xiaoman/canglan/youji`，`Char2D(linshuang/baizhi)` 启用 Live2D |
| 4 | AudioDirector | 6 个音频常量路径 `ResourceLoader.exists` 全真；`setup` 后 `_streams` 6 条全载入 |
| 6 | 鉴赏模式·角色页（[5] 节，19 项） | main 装配 `gallery_mode`；`open_for(baizhi)` 初始 正装/平静；切 3 档+喘息 时 Char2D 同步且 `st.undress` 不变；小满夹到 1 档且第 2/3 档按钮禁用；5 角色逐个切换；幽姬双修互动禁用、凌霜可用（无需 dual_done）；`close_mode` 隐藏。另 `SHADER_FILES` 补 `post_fx`/`l2d_grade`/`stage_heat`（存在+load 共 +6 项） |
| 5 | 自动存档备份/还原（[0] 节，3 项） | 跑前把真实 `save_auto.json` / `.bak` / `.tmp` 读入内存；`_initialize` 结尾与 `_finalize` 兜底都调用 `_restore_auto_save()`（幂等，原本不存在的后缀删除残留）；逐字节对照跑前快照 |

变异自测（2026-12-21）：临时把 `live2d_model.gd` 的 `supports()` 改成只认 `nobody` → smoke 退出码 1、报
`supports(linshuang)==true` 等 15 项 FAIL；改回后 65 PASS / 0 FAIL（未提交坏状态）。
v6.4（2026-12-22）：Live2D 节改为凌霜 / 白芷双角色循环（+9 项，70→79 PASS）；`run_tests.gd` [11] 部件断言 48→100（凌霜 48 + 白芷 52，仍 130 项）。
v6.5（2026-12-22）：SHADER_FILES 补 `post_fx`/`l2d_grade`/`stage_heat`（+6 项）；新增 [5] 鉴赏模式·角色页 19 项；合计 79→104 PASS；`run_tests.gd` 仍 130 项。
哨兵验收（2026-12-22）：预置带 `__SMOKE_SENTINEL__` 的 `save_auto.json`（161B）/ `.bak`（22B）/ `.tmp`（22B）→ 连跑两次 smoke，均 PASS 70 / FAIL 0，三文件 sha256 前 16 位 3eb18bc073e5f2e3 / 660ca7f116f4b0d2 / 6e6ba18300b76690 与跑前一致（幂等）。
第三批追加：旧档读入后 `_open_char_view_for("ghost")` 回退凌霜、`_open_char_view_for("baizhi")` 标题/副标题刷新（+2 项 → 67 项）。
畸形存档幽灵 id（aff/undress/dual_done/visited_today/visit_count 混入 `ghost`）的读档过滤与查表默认值断言在 `run_tests.gd` 第 [2] 节。
v6.6（2026-12-27）：事件池扩写——`run_tests.gd` [12] 的事件数断言 20→60，并新增 1 条结构完整性断言（总 130→131 项）；同节顺带核对 VISITS 每人 5 段、POST_DUAL_VISITS 每人 3 条、选项 aff 递减与 need==偏好属性。`smoke_main.gd` 未动，仍 104 项。
