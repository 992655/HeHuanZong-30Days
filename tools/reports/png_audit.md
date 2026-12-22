# PNG 元数据审计报告（art/char + art/pose）

- 生成时间：2026-12-22 13:36:19（耗时 0.03s）
- 生成命令：`python tools/audit_png_params.py`
- 扫描目录：`art/char`、`art/pose`
- 纯标准库解析 PNG chunk（tEXt/iTXt/zTXt），**只读不改图**

## 结论摘要

| 项 | 数量 |
|---|---|
| 扫描 PNG 总数 | 39 |
| 通过（全部项与基线一致） | 18 |
| 离群（有元数据但至少一项不一致） | **3** |
| 无元数据（无任何文本块或文本不可解析） | **18** |

## 基线（2026-12-22 拍板：取实测多数值，不取任务单初稿的 DPM++ 2M Karras / CFG 5.2）

| 字段 | 基线值 | 判据 |
|---|---|---|
| checkpoint | `NoobAI-XL*` | ckpt_name 以此开头 |
| sampler | `euler_ancestral` | 唯一值且相等 |
| scheduler | `normal` | 唯一值且相等 |
| steps | 30 | 唯一值且相等 |
| cfg | 5.0 | 唯一值且相等 |
| 画布 | 896x1344 | IHDR 宽高（latent 尺寸若提取到也核对） |
| vae | 不设基线 | 仅记录；无 VAELoader 节点记「随 ckpt 内置」 |
| seed | 不设基线 | 仅记录并统计分布（换种属正常） |

> 标红约定：**❌ 值** 表示该项与基线不一致；`无元数据` 表示该图没有可解析的 ComfyUI prompt/workflow 文本。

## art/char（18 张）

路径：`art/char`

**全部 18 张均无元数据**（chunk 仅见 `IDAT,IEND,IHDR`，无 tEXt/iTXt/zTXt）。

| 文件 | 尺寸 | chunk 类型 | 元数据 | 判定 |
|---|---|---|---|---|
| baizhi_0.png | 864x1184 | `IDAT,IEND,IHDR` | — | **无元数据** |
| baizhi_1.png | 864x1184 | `IDAT,IEND,IHDR` | — | **无元数据** |
| baizhi_2.png | 864x1184 | `IDAT,IEND,IHDR` | — | **无元数据** |
| baizhi_3.png | 864x1184 | `IDAT,IEND,IHDR` | — | **无元数据** |
| canglan_0.png | 864x1184 | `IDAT,IEND,IHDR` | — | **无元数据** |
| canglan_1.png | 864x1184 | `IDAT,IEND,IHDR` | — | **无元数据** |
| canglan_2.png | 864x1184 | `IDAT,IEND,IHDR` | — | **无元数据** |
| canglan_3.png | 864x1184 | `IDAT,IEND,IHDR` | — | **无元数据** |
| linshuang_0.png | 864x1184 | `IDAT,IEND,IHDR` | — | **无元数据** |
| linshuang_1.png | 864x1184 | `IDAT,IEND,IHDR` | — | **无元数据** |
| linshuang_2.png | 864x1184 | `IDAT,IEND,IHDR` | — | **无元数据** |
| linshuang_3.png | 864x1184 | `IDAT,IEND,IHDR` | — | **无元数据** |
| xiaoman_0.png | 864x1184 | `IDAT,IEND,IHDR` | — | **无元数据** |
| xiaoman_1.png | 864x1184 | `IDAT,IEND,IHDR` | — | **无元数据** |
| youji_0.png | 864x1184 | `IDAT,IEND,IHDR` | — | **无元数据** |
| youji_1.png | 864x1184 | `IDAT,IEND,IHDR` | — | **无元数据** |
| youji_2.png | 864x1184 | `IDAT,IEND,IHDR` | — | **无元数据** |
| youji_3.png | 864x1184 | `IDAT,IEND,IHDR` | — | **无元数据** |

## art/pose（21 张）

路径：`art/pose`

| 文件 | 尺寸 | ckpt | 采样器 / 调度 | 步数 | CFG | seed | VAE | latent | 判定 |
|---|---|---|---|---|---|---|---|---|---|
| baizhi_cowgirl.png | 896x1344 | NoobAI-XL-v1.0.safetensors | euler_ancestral / normal | 30 | 5.0 | 12346 | 随 ckpt 内置 | 896x1344 | 通过 |
| baizhi_doggy.png | 896x1344 | NoobAI-XL-v1.0.safetensors | euler_ancestral / normal | 30 | 5.0 | 12346 | 随 ckpt 内置 | 896x1344 | 通过 |
| baizhi_lap.png | 896x1344 | NoobAI-XL-v1.0.safetensors | euler_ancestral / normal | 30 | 5.0 | 12346 | 随 ckpt 内置 | 896x1344 | 通过 |
| baizhi_missionary.png | 896x1344 | NoobAI-XL-v1.0.safetensors | euler_ancestral / normal | 30 | 5.0 | 12346 | 随 ckpt 内置 | 896x1344 | 通过 |
| baizhi_prelude.png | 896x1344 | NoobAI-XL-v1.0.safetensors | euler_ancestral / normal | 30 | **❌ 5.2** | 12346 | 随 ckpt 内置 | 896x1344 | **❌ 离群** |
| baizhi_side.png | 896x1344 | NoobAI-XL-v1.0.safetensors | euler_ancestral / normal | 30 | 5.0 | 12346 | 随 ckpt 内置 | 896x1344 | 通过 |
| baizhi_standing.png | 896x1344 | NoobAI-XL-v1.0.safetensors | euler_ancestral / normal | 30 | 5.0 | 12346 | 随 ckpt 内置 | 896x1344 | 通过 |
| canglan_cowgirl.png | 896x1344 | NoobAI-XL-v1.0.safetensors | euler_ancestral / normal | 30 | 5.0 | 12346 | 随 ckpt 内置 | 896x1344 | 通过 |
| canglan_doggy.png | 896x1344 | NoobAI-XL-v1.0.safetensors | euler_ancestral / normal | 30 | 5.0 | 12346 | 随 ckpt 内置 | 896x1344 | 通过 |
| canglan_lap.png | 896x1344 | NoobAI-XL-v1.0.safetensors | euler_ancestral / normal | 30 | 5.0 | 12346 | 随 ckpt 内置 | 896x1344 | 通过 |
| canglan_missionary.png | 896x1344 | NoobAI-XL-v1.0.safetensors | euler_ancestral / normal | 30 | 5.0 | 12346 | 随 ckpt 内置 | 896x1344 | 通过 |
| canglan_prelude.png | 896x1344 | NoobAI-XL-v1.0.safetensors | euler_ancestral / normal | 30 | **❌ 5.2** | 12372 | 随 ckpt 内置 | 896x1344 | **❌ 离群** |
| canglan_side.png | 896x1344 | NoobAI-XL-v1.0.safetensors | euler_ancestral / normal | 30 | 5.0 | 12346 | 随 ckpt 内置 | 896x1344 | 通过 |
| canglan_standing.png | 896x1344 | NoobAI-XL-v1.0.safetensors | euler_ancestral / normal | 30 | 5.0 | 12372 | 随 ckpt 内置 | 896x1344 | 通过 |
| linshuang_cowgirl.png | 896x1344 | NoobAI-XL-v1.0.safetensors | euler_ancestral / normal | 30 | 5.0 | 12346 | 随 ckpt 内置 | 896x1344 | 通过 |
| linshuang_doggy.png | 896x1344 | NoobAI-XL-v1.0.safetensors | euler_ancestral / normal | 30 | 5.0 | 12346 | 随 ckpt 内置 | 896x1344 | 通过 |
| linshuang_lap.png | 896x1344 | NoobAI-XL-v1.0.safetensors | euler_ancestral / normal | 30 | 5.0 | 12346 | 随 ckpt 内置 | 896x1344 | 通过 |
| linshuang_missionary.png | 896x1344 | NoobAI-XL-v1.0.safetensors | euler_ancestral / normal | 30 | 5.0 | 12346 | 随 ckpt 内置 | 896x1344 | 通过 |
| linshuang_prelude.png | 896x1344 | NoobAI-XL-v1.0.safetensors | euler_ancestral / normal | 30 | **❌ 5.2** | 12350 | 随 ckpt 内置 | 896x1344 | **❌ 离群** |
| linshuang_side.png | 896x1344 | NoobAI-XL-v1.0.safetensors | euler_ancestral / normal | 30 | 5.0 | 12346 | 随 ckpt 内置 | 896x1344 | 通过 |
| linshuang_standing.png | 896x1344 | NoobAI-XL-v1.0.safetensors | euler_ancestral / normal | 30 | 5.0 | 12346 | 随 ckpt 内置 | 896x1344 | 通过 |

## 离群清单

- **baizhi_prelude.png**：cfg 期望 5.0 实际 5.2
- **canglan_prelude.png**：cfg 期望 5.0 实际 5.2
- **linshuang_prelude.png**：cfg 期望 5.0 实际 5.2

## 无元数据清单

共 18 张：`baizhi_0.png`、`baizhi_1.png`、`baizhi_2.png`、`baizhi_3.png`、`canglan_0.png`、`canglan_1.png`、`canglan_2.png`、`canglan_3.png`、`linshuang_0.png`、`linshuang_1.png`、`linshuang_2.png`、`linshuang_3.png`、`xiaoman_0.png`、`xiaoman_1.png`、`youji_0.png`、`youji_1.png`、`youji_2.png`、`youji_3.png`

## seed 分布（仅 pose，参考）

| seed | 张数 | 文件 |
|---|---|---|
| 12346 | 18 | baizhi_cowgirl.png、baizhi_doggy.png、baizhi_lap.png、baizhi_missionary.png、baizhi_prelude.png、baizhi_side.png、baizhi_standing.png、canglan_cowgirl.png、canglan_doggy.png、canglan_lap.png、canglan_missionary.png、canglan_side.png、linshuang_cowgirl.png、linshuang_doggy.png、linshuang_lap.png、linshuang_missionary.png、linshuang_side.png、linshuang_standing.png |
| 12372 | 2 | canglan_prelude.png、canglan_standing.png |
| 12350 | 1 | linshuang_prelude.png |

## 说明与重跑

- 报告落盘位置：`tools/reports/png_audit.md`、`tools/reports/png_audit.csv`（报告本身入库，随代码一起提交；无 `.gitignore` 忽略）。
- 重跑：`python tools/audit_png_params.py`（`--no-write` 只打印；`--root` 或 `HHZ_ROOT` 指定工程根）。
- 本步只审计不改图；后续「画布归一化」见 `tools/normalize_char_canvas.py`（默认只写 `tools/_normalized_out/` 暂存目录）。
- `art/char` 18 张无元数据的原因不在本工具可判定范围（切图/重打包时丢失或生成时未写入），要恢复需找回带 tEXt 的原始 ComfyUI 输出。
