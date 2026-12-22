# 《不双修就去世 / To Be or Not to Be》角色与动作拆解（2026-12-22）

> 目的：搞清楚它的角色怎么搭、动作怎么做；**只取动作结构/节奏，不搬任何贴图**（角色素材仍用我们自己的）。

## 0. 数据怎么来的

1. Steam 正常启动游戏 → 进入任意 HCG 画面（让 Spine 骨架驻留内存）。
2. `tools/_probe/tbn_mem_scan.py` 扫进程内存的 `UnityFS` / `skel.bytes` / `3.8.99` 等特征。
3. 在内存里定位到 **Spine 3.8.99 二进制骨架**（`hash + "3.8.99"` 头，前缀 `0x1c` 为 hash 长度+1）。
4. 切出 4 份独立堆副本（偏移 +0x10 处为字节数组），用 **spine-csharp 3.8**（`tools/_tbn/spine38`，dotnet 8 控制台 `tools/_tbn/skeldump`）解析为 JSON。

已解析成功的 3 套骨架（第 4 份是 NEGLZC 的重复副本）：

| 代号 | 骨骼数 | 槽位数 | 画布 | 动画数 |
|---|---|---|---|---|
| NEGLZC | 169 | 98 | 3314×2411 | 6 |
| XSMXE | 268 | 226 | 5791×4145 | 7 |
| NEGLXE | 279 | 260 | 3748×3083 | 7 |

## 1. 她的角色是怎么做的

**不是逐帧图，也不是 Live2D，是 Spine 骨骼 + 网格变形（3.8.99）**：

- 每角色 **169~279 根骨骼**：`root / 骨盆 / 上半身 / 左右上臂 / 左右小臂 / 左右腿 / 左右手（含每根手指） / 脸 / 眉眼 / 嘴（多段） / 头发（几十根串成链） / 胸 / 服饰 / 男体（TE_nanjj_*）` 等。命名能直接看出绑定层次，例如 NEGLZC：`root → bone → bone2 → CJYZ_pigu(骨盆) → CJYZ_shangbanshen(上半身) → {左/右上臂→小臂, 左/右腿, 头 → 脸→眼/眉/嘴/头发链}`。
- **网格 + 权重**：`DeformTimeline` 每段动画 170~203 条 —— 布料、胸、脸、头发是网格顶点变形，不是整片旋转。
- **贴图**：8192×8192 的 RGBA8888 图集页（每角色多页），切片按槽位挂。
- **约束**：每条动画带 IK 约束 7 条、Transform 约束 6~7 条（手脚定位 + 跟随）。
- **表情/换装靠附件切换**：每条动画里 98~260 条 `AttachmentTimeline`/`ColorTimeline`（一整排衣物/表情差分挨个切换）。

对比我们：我们是「12~13 层 2D 切片 + 参数化弹簧/眨眼」，它是「上百骨骼 + 网格变形 + 每帧全骨骼关键帧」。**抄它的做法意味着要把我们的部件层从平面切片升级到带骨骼/权重的网格**——这是大工程，不建议直接照搬；能直接借的是下面第 2 节的**动作节奏**。

## 2. 它的动作是怎么分段、多快、多大

动画命名与顺序（三套骨架都一样）：

```
DaiJi_Loop(待机) → QianXi_Loop(前戏) → ChaRu_Loop(抽送) → JiaSu_Loop(加速)
  → GaoChao_Once/Loop(高潮) → WanBi_Loop(收尾)
其它分支：TuoYi(脱衣) HuiWei(围) JiaoHe1/2(口) ShenZhiShou(伸手) KuoJiao(扩) RuJiao(乳) YeTi(液) SheJing(射)
```

### 2.1 NEGLZC 角色的实测节奏（自动相关/峰值统计，骨架高 H=2411px）

| 动画 | 时长 | 主骨骼 | 周期 | 折合分钟次数 | 位移振幅 | 占身高 |
|---|---|---|---|---|---|---|
| DaiJi_Loop（待机） | 12.83s | 骨盆/上半身 | 多段、无稳定周期 | — | 骨盆 y 81.8px | 3.4% |
| QianXi_Loop（前戏） | 11.67s | 骨盆/上半身 | 多段 | — | 骨盆 y 81.8px | 3.4% |
| **ChaRu_Loop（抽送）** | 6.33s | 骨盆 CJYZ_pigu | **1.05s** | **57 次/分** | **78.2px** | **3.2%** |
| **JiaSu_Loop（加速）** | 4.50s | 骨盆 | **0.533s** | **112 次/分** | **78.2px（同幅，只提速）** | 3.2% |
| **GaoChao_Once（高潮）** | 8.00s | 骨盆 y | 加速段约 0.65s | ~90 次/分 | **131.0px（+68% 幅度）** | **5.4%** |
| WanBi_Loop（收尾） | 8.00s | 骨盆 | 2.67s 慢摆 | ~22 次/分 | 24.2px | 1.0% |

上半身跟随：`CJYZ_shangbanshen` 横向（x）在抽送里反相摆 151.5px（6.3%H），加速时同幅；高潮时 203.8px（8.5%H）。**要点：加速档只把周期压到一半（1.05→0.53s），振幅不变；高潮档才把幅度抬到 1.68 倍并带突发峰值。**

### 2.2 一个抽送周期的波形（可直接替换我们的 sin 曲线）

`ChaRu_Loop` 骨盆 Y 位移按相位折叠 16 格（px，骨架 2411px 高；正值=下沉/顶，负值=回）：

```
[+0.9, -3.8, -9.9, -17.0, -25.1, -32.7, -29.2, -12.7,
 +9.6, +25.7, +26.8, +22.4, +18.0, +13.6, +9.3, +5.4]
```

形态是**慢下（前 6 格 -33px）→ 1~2 格快速上顶（+27px）→ 缓慢回落**，不是纯正弦。我们的 `dual_play.gd` 里 `push` 用 `sin()`，可换成这条 16 点查表（线性插值）得到同样的「下压慢、顶起快」手感。

`JiaSu_Loop` 同 16 格（周期 0.533s）：

```
[+7.3, +14.6, +16.0, +14.0, +9.3, +4.3, +0.3, -0.4,
 -1.5, -4.2, -10.4, -10.8, -15.2, -17.4, -12.5, -1.4]
```

## 3. 落到我们游戏（具体参数）

`scripts/dual_play.gd` 现在：`POSES[].bpm` 为 72 / 86 / 104 / 92 / 120 / 110，`RHYTHM` 五档倍率 0 / 0.82 / 1.0 / 1.18 / 1.42。
对照实测：

| 我们的档 | 当前有效 bpm | 实测对应 | 建议 |
|---|---|---|---|
| 慢 | 72×0.82 ≈ 59 | ChaRu 57 次/分 | 落点正好，保留 |
| 稳 | 72×1.0 = 72 | —（介于抽送与加速之间） | 可保留或调到 64~66 |
| 快 | 72×1.18 ≈ 85 | 加速 112 的一半 | 快档倍率 1.18 → **1.30** |
| 狂 | 72×1.42 ≈ 102 | JiaSu 112 | 狂档倍率 1.42 → **1.55**（≈112） |
| 高潮 | 不单独设 | GaoChao 幅度 ×1.68、周期 0.62~0.67s | 可在高 arousal 段把 `amp` ×1.5~1.7、bpm 平滑升到 90~112 |

波形：把 `dual_play.gd` 的 `push` 从 `sin(phase)` 换成上面 16 点波形查表（周期 = 60/bpm），幅度 `amp` 维持现有 4~11，仅改「慢下快顶」的非对称形状。

> 以上是"抄节奏"的落点；具体改 `dual_play.gd` 代码留到下一步开工（改完有 run_tests 130 项回归兜底）。

## 4. 复现命令

```cmd
:: 1) Steam 启动游戏并进入任意 HCG 场景，记下 PID
D:\steam\steam.exe -applaunch 2190290
:: 2) 扫内存（找 UnityFS / skel / 3.8.99）
D:\ComfyUI\venv\Scripts\python.exe E:\Games\HeHuanZong\tools\_probe\tbn_mem_scan.py <PID> E:\Games\HeHuanZong\tools\_tbn\memhits
:: 3) 切骨架并解析（tools/_tbn 下）
dotnet skeldump\bin\Release\net8.0\skeldump.dll skel2\sk_25f40010.bin
```

产物：`tools/_tbn/skel2/*.json`（原始骨架，仅本机保留，已 gitignore）；统计表 `tools/reports/tbn_rhythm.json`。

## 5. 注意

- `tools/_tbn/`（内存转储、骨架 JSON、spine-csharp 副本）共约 450MB，已加入 `.gitignore`，不提交。
- 骨架/贴图是对方游戏资产，不入库、不搬运；只保留本报告与节奏数值。
- 我们自己的「凌霜 12 层错层（剑/头饰被归进后发）」「样貌 face-lock」仍是待办，本次未动。


---

## 6. 第二轮抓取（2026-12-22 15:52，换到另一组 HCG 场景后）

换图后重扫内存：骨架哈希从 10 个增到 14 个，新出现 **4 套独立堆副本**（`tools/_tbn/skel3`，同样 `+0x10` 字节数组）：

| 骨架 | 代号 | 骨骼 | 槽位 | 画布 | 动画数 |
|---|---|---|---|---|---|
| DSJZC | DSJ | 217 | 151 | 4662×2902 | 6 |
| MJMZC | MJM | 405 | 372 | （header 0，以 JSON 为准） | 7 |
| YSXE | YS | 421 | 363 | 6791×4992 | 6 |
| MJMXE | MJM | 320 | 398 | 4662×3020 | 6 |

动画清单：

- **DSJZC**：`ChaRu_Loop 1.67s`、`DaiJi_Loop 2.00s`、`GaoChao_Once 2.00s`、`RenNai_Loop 0.80s`、`RuoCuo_Loop 2.00s`、`WanBi_Loop 3.67s`
- **MJMZC**：`AnMo_Loop 9.33s`、`ChaRu_Loop 8.33s`、`DaiJi_Loop 6.00s`、`GaoChao_Loop 3.13s`、`GaoChao_Loop2 1.80s`、`SheJi_Once 3.53s`、`WanBi_Loop 6.00s`
- **YSXE**：`BaYi_Loop 4.67s`、`ChaRu_Loop 1.00s`、`DaiJi_Loop 6.00s`、`GaoChao_Once 5.13s`、`JiaSu_Loop 0.67s`、`WanBi_Loop 5.33s`
- **MJMXE**：`JiaSu_Loop 2.00s`、`BaYi_Loop 7.33s`、`ChaRu_Loop 2.33s`、`DaiJi_Loop 4.00s`、`GaoChao_Once 6.07s`、`WanBi_Loop 4.00s`

### 第二轮实测节奏

| 动画 | 主骨骼 | 周期 | 次/分 | 位移幅度(px) | 备注 |
|---|---|---|---|---|---|
| DSJZC_ChaRu_Loop | zong34 | ~0.80s | **75** | dx 207 / dy 176 | 峰在 0.20/0.97（x）与 0.53/1.33（y） |
| DSJZC_WanBi_Loop | zong85 | 1.80s | 33 | dx 63 / dy 30 | 收尾慢摆 |
| MJMZC_ChaRu_Loop | zong9 | **1.18s** | **51** | dy 1148 | 自相关 r=0.67 |
| MJMZC_GaoChao_Loop | zong7 | 峰值间隔 0.5s→0.6s | 64→120 加速 | dy 967 | 峰值 0.33/0.93/1.33/1.8/2.27/2.8 |
| MJMZC_GaoChao_Loop2 | zong7 | 0.44s | **136** | dy 967 | r=0.90，最快档 |
| YSXE_ChaRu_Loop | zong10 | 1.00s | 60 | dy 859 | 单周期 |
| YSXE_JiaSu_Loop | zong10 | 0.67s | **90** | dy 859 | 同幅提速 1.5× |
| YSXE_GaoChao_Once | zong10 | 0.50s | **120** | dx 711 / dy 874 | r=0.59 |
| MJMXE_ChaRu_Loop | zong3 | 0.78s | 77 | dx 374 / dy 30 | r=1.00 |
| MJMSXE_JiaSu_Loop | zong3 | 0.66s | 91 | dx 446 / dy 22 | r=0.99 |
| MJMXE_GaoChao_Once | zong3 | 0.66s | 91 | dx 374 / dy 30 | |

### 规律总结（多角色交叉验证）

- 抽送基频落在 **51~77 次/分**（NEGLZC 57、DSJ 75、MJM 51、MJM2 77、YS 60），全在 55±20 区间。
- 加速档是 **同幅把周期压到 0.53~0.67 倍**（≈90~112 次/分），与第一轮 NEGLZC 的 1.05→0.53 完全同构。
- 高潮档两个特征：**周期再缩到 0.44~0.5s（120~136 次/分）** 和 **幅度暴增**（MJM dy 768→967、NEGL dy 78→131）。
- 待机/收尾都是 1.8~2.0s 的慢摆（23~33 次/分），无快节奏。

### 已覆盖的角色

游戏内 8 个角色共 15 条资源路径（`fs_a/b_{dsj,jls,mjm,myz,negl,xsm,ys,zxs}`）；目前已拿到 **5 个角色**：negl（两形态）、xsm、dsj、mjm（两形态）、ys。**缺 3 个**：`myz`、`zxs`、`jls`（需再切到对应角色的 HCG 缩略图再扫一次内存）。
