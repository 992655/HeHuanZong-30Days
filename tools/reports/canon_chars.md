# 角色 canon 定版图登记 + 画布归一化决议（A1/A2/A4/A5）

拍板日期：2026-12-22（帅柯「先干吧」，按《合欢宗_未完成项全清单.md》建议执行）

## 1. canon 定版图口径（A4）

每角色以**正装档 `<id>_0`** 为 canon 定版图；以后重绘、换装、做 Live2D 分层都拿它做五官 / 体型 / 配色基准。
审计基线见 `tools/reports/png_audit.md`：`NoobAI-XL*` / `euler_ancestral` + `normal` / 30 步 / CFG 5.0 / 896×1344。

| 角色 | 定版图（整图） | 人物抠图（运行时） | 衣装档数 | Live2D 部件 |
|---|---|---|---|---|
| 凌霜 linshuang | `art/char/linshuang_0.png` | `art/cut/char/linshuang_0_fg.png` | 4（0–3） | 12 层（`RIGS.linshuang`） |
| 白芷 baizhi | `art/char/baizhi_0.png` | `art/cut/char/baizhi_0_fg.png` | 4（0–3） | 13 层（`RIGS.baizhi`，含狐耳） |
| 沧澜 canglan | `art/char/canglan_0.png` | `art/cut/char/canglan_0_fg.png` | 4（0–3） | 待做（B1） |
| 小满 xiaoman | `art/char/xiaoman_0.png` | `art/cut/char/xiaoman_0_fg.png` | 2（0–1） | 不做重部件（B2 简易眨眼） |
| 幽姬 youji | `art/char/youji_0.png` | `art/cut/char/youji_0_fg.png` | 4（0–3） | 不做重部件（B3 简易眨眼可选） |

规则：
1. 新图进 `art/char/` 前，五官/发色/体型与本表定版图对齐；换装四档之间漂移要记录（C4 历史档暂不重画）。
2. 整图（`art/char/*.png`）是带圆角 alpha 遮罩的整幅插画；人物层在 `art/cut/char/*_fg.png`，两者不要混用。
3. `art/char` 现有 18 张无 PNG 文本块（C3），以后保存新图必须保留 `prompt`/`workflow` 文本块或写同名 sidecar JSON 登记生成参数。

## 2. 画布归一化（A1 / A2）

- **A1 参数：接受并登记**——画布 864×1184、目标身高（alpha 包围盒高）1100 px、脚底距底边 24 px（基线 y=1160）、按包围盒水平居中、alpha 阈值 8、左右至少留白 8 px。
  - 报告：`tools/reports/canvas_norm_dryrun.md`；对照拼图：`预览/画布归一化_对照拼图.jpg`（原件 `tools/_normalized_out/comparison_sheet.jpg`，暂存目录已 `.gitignore`）。
  - 生成器：`tools/normalize_char_canvas.py`（默认 `--dry-run`；`--out` 只写暂存目录；无 `--inplace`）。
- **A2 决定：不替换现有 `art/cut/char/*_fg.png`**。
  - 理由：现有 18 张 fg 脚底本来就对齐（底距 0），身高极差只有 65px（约 5.3%）；替换要连带 `art/char` 整图、`art/live2d_src/base` 2048 底图、`art/live2d_parts` 部件与枢轴全部重跑复测，收益不成比例。
  - 以后新图出片进库前，用 `python tools/normalize_char_canvas.py` 的 dry-run 表对照上述参数把关；不达标的不进库。

## 3. `art/live2d_src/` 停止跟踪（A5 / D5）

- 2026-12-22 起 `.gitignore` 增加 `art/live2d_src/*`，仅保留 `art/live2d_src/.gdignore` 与 `art/live2d_src/README_live2d_C.md` 在库；212 个 PSD / 2048 底图 / 分层 PNG / 预览图已 `git rm --cached`（**本机文件原样保留**）。
- 仓库不再随每次改动膨胀；历史提交里的旧对象不会消失（要彻底瘦身需重写历史，风险大，不做）。
- 新克隆想跑需要 2048 底图时：按 `art/live2d_src/README_live2d_C.md` 用 `tools/live2d_c/step1_upscale.py --char <id>` 等重跑生成（本机已有，不必重跑）。
- 沧澜分层（B1）同样只提交 `art/live2d_parts/canglan_*`（运行时用）；`art/live2d_src/` 产物本地保留、不入库。

## 4. 凌霜裸体底 canon（2026-12-22 帅柯定）

- 定稿图：`预览/裸体底_定稿/linshuang_nude_base_s12347.png`（896×1344；原文件 `tools/_probe/nude_base/linshuang_nude_faceid_s12347.png`）
- 生成方式：IPAdapter FaceID plusv2（SDXL），参考图 `art/char/linshuang_0.png`；`weight 0.9 / weight_faceidv2 1.0 / lora 0.6 / end_at 0.85`；NoobAI-XL-v1.0，30 步，CFG 5.0，euler_ancestral + normal，seed 12347；脚本 `tools/_probe/gen_nude_faceid.py`。
- 说明：不是硬贴原图脸；脸由 FaceID 身份约束在生成阶段给入。ArcFace 余弦 0.245 只是数字（动漫脸该指标不可靠），以帅柯肉眼为准。
- 后续若用它叠衣/切层：先走 `tools/normalize_char_canvas.py` dry-run 对照 §2 参数，再进 `art/`。
