# 合欢宗老祖逼我三十天脱单 · v6.6

> 原创 18+ 修仙题材 · 桌宠 + 文字冒险（AVG）· Godot 4.8 · Windows 单机

一款带互动舞台、AI 立绘差分、分层抠图、动态 CG 帧序列与本地语音的成人向修仙文字冒险。玩家扮演穿进修仙门派的外门弟子，三十天内找到道侣结同心契续命；期间经营根骨、身法、悟性、神识、福缘五项修为，触发夜晚事件、秘境探索、小游戏与分支剧情，最终按选择与修为结算 4 类结局（6 种 CG）。

## 玩法与功能

- **30 天循环**：每日 3 点行动点，拜访 / 修炼小游戏 / 秘境探索 / 入夜推进；好感分 5 档，最高好感 ≥80 后拜访触发「双修」剧情；**结契后再拜访会触发每位女主专属的后日谈对话**（每人 3 条轮换，小满保持陪伴向）。
- **4 位可攻略女主 + 幽姬 / 小满**：凌霜（清冷剑修）、白芷（药铺妖狐）、沧澜（深海龙女）、幽姬（妖丹线索）、小满（师妹，小游戏 / 图鉴）。
- **立绘互动（`scripts/char2d.gd`）**：AI 厚涂立绘 4 档换装（正装 → 外袍褪下 → 素白中衣 → 薄纱寝衣；小满 1 档），16×22 网格 + 顶点着色器做呼吸 / 摇曳 / 点击弹跳；可直接点击头 / 心口 / 衣服 / 腿，热区随真实绘制变换计算。
- **凌霜 2D 参数角色（v5.0 自然动作版，`scripts/live2d_model.gd` + `scripts/shaders/l2d_*.gdshader`）**：凌霜在主界面角色卡、♥ 互动页、双修舞台、桌宠、图鉴改用「原画人物层 + 程序化情绪层」的运行时——**不叠加任何 AI 换眼/换嘴/换脸贴片**，五官 100% 来自原画，四套衣装与所有表情下眼睛、眉毛、嘴唇的形状配色完全一致；动作为**整卡刚性变换**（平移 + 绕衣摆着地处 `PIVOT=(432,990)` 旋转 ≤1.6° + 缩放 + 回弹瞬间轻微 squash & stretch），不做局部网格扭曲。动作层按行业做法重做：① 二阶阻尼**惯性弹簧**（子步积分，25/60fps 曲线一致）替代指数平滑，sway/bob/tilt/body/gaze 各自带速度与过冲；② 待机微动按 **Live2D Cubism SDK `CubismBreath` 默认周期**错开（sway 6.53s / bob 3.53s / tilt 5.53s / 重心慢漂 15.53s），十几秒才重复一次；③ 呼吸非对称（吸气 40% / 呼气 60%，cos 缓动），头比胸廓晚 ≈0.16s 跟上（overlap）；④ 视线两级跟随（眼 ω=16 先到、头 ω=5 后到）+ 每 2.6~5.2s 一次极轻视线跳视（saccade）；⑤ 说话/喘息为非对称单向点头（下快上慢）+ 极轻慢速左右摇；⑥ 点击/切装 = 垂直下沉 + 保形 squash & stretch（y 压 1.4% / x 扩 0.7%）+ 一次回弹（ζ≈0.33）。视线只在虹膜轻移（±2.0/±1.4px）；情绪只靠腮红 / 泪光 / 汗珠 / 呼吸加快 / 姿态与说话点头表达。独立预览参数台：`l2d_preview.tscn`（12 个滑块 + 7 个表情 + 4 套衣装）。
- **分层抠图已接入**：主界面角色卡、♥ 互动页、桌宠、双修舞台都改为「背景层 + 人物层」叠放（`art/cut/char/<id>_<und>_{bg,fg}.png`）；双修 POV 姿态同样使用 `art/cut/pose/*_{bg,fg}.png`，人物与背景分层运动，背景可直接替换。
- **双修剧情（`scripts/data.gd`）**：多页分支 + 选择汇合（`next` 字段），每页附动作细节与余韵，按角色分支不同走向。
- **双修互动舞台（`scripts/dual_play.gd`）**：立绘 + 9 种动作（带衣装 / 入次数门槛）、6 档体位切换、5 档抽送节拍（停 / 慢 / 稳 / 快 / 狂）、愉悦条（初 18，满 100 触发高潮后回落 26、冷却 0.8s）、潮红 / 震屏 / 飘字 / 粒子特效。
  - **前戏差分**：脱到中衣及以下、还没「入」时显示该角色半褪内袍的前戏图（`art/pose/<id>_prelude.png`），再过渡到全裸 POV 差分，减少跳变。
  - **狂档风险**：在「狂」档触发高潮会过载——本档抽送被逼停、冷却延长到 2.2s，需要重新起势。
- **音频（`scripts/audio_director.gd` + `audio/`）**：程序化合成的 32s 主界面 BGM、32s 双修 BGM、8s 呼吸底噪（音量随口染快感强度上升）、抽送软/硬节拍音效与高潮音效；双修时 BGM 交叉淡入淡出；按 **M** 随时开关音乐 / 音效。
- **动态 CG（`scripts/cg_view.gd`）**：4 段 AI 视频抽帧成 106 帧 24fps 序列，图集 5×2 排版（4480×1024），交叉淡化循环 + 环形缓存。
- **本地语音**：`scripts/dual_lines.gd` 57 条台词（3 角色 × 19 类），`voice/dual/` 成品 WAV；由本地 Qwen3-TTS 生成、`tools/remaster_voice.py` 统一后期（提速 / 变调 / EQ / 压缩 / 短混响 / 响度 -12 LUFS）。
- **小游戏（`scripts/mini_*.gd`）**：御剑躲避（15 秒 3 命）、炼丹配比（三炉丹力凑目标）、辨药记忆（4×2 翻牌 10 步）。
- **桌宠模式（`scripts/pet_mode.gd`）**：窗口变为透明置顶小桌宠，左键戳 / 拖动 / 右键菜单（回到游戏 / 说句话（接本地 LLM）/ 换一位道侣 / 退出）；人物层与圆角背景层叠放。
- **本地 LLM 聊天**：`api_config.json` 指向本机 `127.0.0.1:8080/v1`；回复解析兼容思考标签截断并自动兜底。
- **存档**：`%APPDATA%\HeHuanZong30\save_*.json`，自动存档 + 3 个手动位；`scripts/save_service.gd` 原子写（`.tmp` → `.bak` → 重命名），坏档自动回退备份；读入时字段类型与范围兜底，版本号提示。
- **图鉴与结局**：立绘 / 场景 / CG 图鉴；结局含结契续命（按对象 4 种 CG / 台词）、爆体、隐藏「独身飞升」与隐藏「反向双修」。
- **隐藏结局弱引导**：左侧「妖丹线索」下方会按当前进度提示反向双修 / 独身飞升的条件与差多少；每 3 天夜里幽姬会留一句「轻笑」低语；玩法说明里写明全部阈值。

## 运行

- 需要 **Godot 4.8**（开发时用 `D:\tools\godot\Godot_v4.8-stable_win64.exe`）。
- 双击 `启动游戏.cmd`，或 `Godot_v4.8-stable_win64.exe --path <本目录>`。
- 首次打开会自动导入资源（`.godot/` 为缓存，不随仓库提交；首次需等待导入生成）。
- 语音 / 桌宠 AI / 音频为可选本地服务：TTS `127.0.0.1:9880`、LLM `127.0.0.1:8080`；不启动时语音静音、桌宠聊天走兜底台词，游戏本体不受影响。BGM 与音效为内置 WAV，无需服务。
- 存档位置：`%APPDATA%\HeHuanZong30\`。

## 基本操作

- 主界面：点行动按钮（拜访 / 修炼 / 秘境 / 入夜），右侧立绘可直接点击部位或衣装；「♥ 互动」为角色特写面板；图鉴查看已解锁立绘 / 场景 / CG；按 **M** 开关音乐 / 音效。
- 双修剧情：逐页阅读，分支选项决定后续走向；最后一页进入互动舞台（或跳过直接看结果）。
- 互动舞台：左侧点身体部位触发动作；右侧动作按钮 / ◀▶ 体位 / 抽送档位（停·慢·稳·快·狂）/ 脱·穿 / 结束·结同心契 / 跳过互动；重温时隐藏跳过。
- 桌宠：顶栏「桌宠模式」；左键戳、拖动移动、右键菜单、退出恢复原窗口位置。

## 目录结构

```
main.tscn / project.godot / 启动游戏.cmd / api_config.json
scripts/                 GDScript 源码（main.gd 472 行，仅协调层）
  main.gd                主控协调：状态持有、模块组装、转发
  ui_kit.gd              公共样式 / 面板 / 按钮 / 进度条 / 夜空背景
  main_ui.gd             主界面构建、刷新、对话弹窗、子系统面板
  flow.gd                开局 / 每日事件 / 小游戏调度 / 拜访与双修剧情 / 秘境 / 入夜 / 结局
  screens.gd             存档读写 / 图鉴 / 玩法说明
  cg_view.gd             整屏 CG 播放（静态推镜 + 106 帧动态序列图集）
  char_view.gd           ♥ 道侣互动全屏页（分层立绘 + 逐层换装）
  pet_mode.gd            桌宠模式（透明窗口 / 拖动 / 菜单 / 本地 LLM）
  audio_director.gd      BGM / 呼吸底噪 / 抽送与高潮音效总控
  data.gd                全部文案与数据表（角色、事件、双修分支页、结契后拜访、结局）
  char2d.gd              2D 立绘节点（其他角色走 art/cut/char 人物层 + 顶点着色器；凌霜走 2D 参数角色模型）+ 点击热区
  live2d_model.gd        凌霜 2D 参数角色（原画人物层 + 腮红泪汗 / 视线 / 整卡刚性动作 / 点击回弹 / SubViewport）
  shaders/                l2d_common.gdshaderinc（共用刚性变换）+ l2d_base（人物层）/ l2d_fx（腮红泪汗）
  dual_play.gd           双修互动舞台（动作门槛 / 节拍 / 愉悦条 / 前戏与体位差分 / 粒子）
  dual_lines.gd          双修台词表（由 gen_voice_erotic.py 生成）
  save_service.gd        存档原子读写服务
  game_state.gd          纯状态与规则（可无头测试）：修为、好感、线索、事件去重
  mini_alchemy.gd / mini_dodge.gd / mini_memory.gd   三个小游戏
  dual_lines_v1.gd       v1 旧台词表备份（兼容，不参与正式流程）
art/                     立绘 / 体位差分 / 前戏差分 / 分层抠图（art/cut/{char,pose,full}）
bg/                      9 张场景背景
cg/                      结局与双修 CG；cg/video/*/strip_*.jpg 为 106 帧动态序列
audio/                   程序化合成音频：bgm_main / bgm_dual / breath_loop / sfx_thrust_soft|hard / sfx_climax
voice/dual/              57 条成品语音（按角色分目录）
预览/                    实机截图、抠图总览、层分离预览页、体位差分总览
tools/                   素材生产与验证工具（Python）
  gen_audio.py           合成全部 BGM / 底噪 / 音效（numpy；需指定 --force 才覆盖）
  gen_pose_art.py        ComfyUI 出 POV 体位差分 + 前戏差分（NoobAI-XL，896×1344，30 步，CFG 5.0）
  cutout_chars.py        分层抠图：BiRefNet / BiRefNet-matting / SAM 修正 + LaMa 预填 + SDXL 精修 + 合成预览
  gen_voice_erotic.py    语音 v2 台词与合成（正式真源，含 --validate 校验 57 条）
  gen_voice_qwen.py      v1 兼容配音脚本（需 --legacy）
  remaster_voice.py      语音统一后期
  build_dual_tts.py      v1 台词表兼容生成器（只写 dual_lines_v1.gd，不覆盖正式表）
  repack_cg_strips.py    动态 CG 图集 10×1 ↔ 5×2 转换
l2d_preview.gd / .tscn   凌霜 2D 参数台（独立运行：Godot --path <本目录> res://l2d_preview.tscn）
README_使用说明.txt       完整使用 / 修改 / 验证说明（二十四节，含各轮修复与 v5.0 记录）
```

## 素材工具链（可选，需要本机模型）

- 出图：ComfyUI（`127.0.0.1:8188`）+ `NoobAI-XL-v1.0.safetensors`；`python tools/gen_pose_art.py all|one <cid> <pose>|prelude [cid...]|dry`。
- 抠图：需 `PyTorch`、`transformers`、`timm`、`segment_anything` 及 `BiRefNet`、`BiRefNet-matting`、`big-lama` 权重；`python tools/cutout_chars.py all|mask|inpaint|post|preview [--force]`。支持环境变量 `COMFYUI_ROOT` / `COMFYUI_URL` / `HHZ_CKPT` / `HHZ_CUTOUT_CACHE_TAG`。
- 语音：Qwen3-TTS 服务 `127.0.0.1:9880`；`python tools/gen_voice_erotic.py --lines|--validate|--force`；`python tools/remaster_voice.py`（ffmpeg 走 `FFMPEG` / `FFMPEG_EXE` / PATH）。
- 音频：`python tools/gen_audio.py [--force]`（需要 numpy；可借用 `D:/ComfyUI/venv/Scripts/python.exe`），固定种子/公式合成，产物在 `audio/`，改完执行 `Godot --headless --import`。
- 工具脚本均可独立运行，路径按脚本位置推算，已通过 `py_compile`；语音校验输出 `57 lines, missing 0`。

## 状态与说明

- 当前版本 **v6.3 补修任务单第 1–4 批**（2026-12-21，按《给DS_v6.2补修任务单.md》；第 5 批后续开发未动）：
  - **第一批**（`5acab95`）：`tests/run_tests.cmd` 修字面 `/r/n`（独立 CRLF 行、单反斜杠 GODOT_EXE）；`tools/live2d_c/step1-4` 去写死路径（`ROOT=__file__ 向上三级`+`HHZ_ROOT`，模型/权重走 `COMFYUI_ROOT`/`HHZ_SAM_CKPT`/`HHZ_UPSCALE_MODEL`，新增 `--help`/`--dry-run` 与中文缺失提示）；`editor_gui_helper.py` 移到 `tools/_probe/`（忽略）输出默认 `tools/_l2d_probe/`。
  - **第二批**（`e3cf5c7`，另 `3942a64` 清误入库 pyc）：新增 `tests/smoke_main.gd` 独立冒烟（脚本全量解析 / main.tscn + v4.5 旧档兼容 / Live2D 路径 / AudioDirector 6 音频 / 旧档后开角色卡），**67 PASS**；变异自测（临时改坏 supports → 15 FAIL rc=1）。
  - **第三批 + 第四批 1/2**（`f23cf35`）：W/H 收口 `UI.W/UI.H`（screens/main_ui/flow/dual_play/char_view + 另发现 cg_view）；`UNDRESS_NAMES` 移 `Data.UNDRESS_NAMES`；夜晚 10 + 夜话 6 + 探索 4 事件补显式 `bg`（9 张合法背景，测试走 `flow._present_event` 改名不改背景）；`dual_play` 体位四数组合并为 `POSES` 单数组（id/name/desc+变换），新增 `tools/pose_ids.py` 供 cutout_chars/gen_pose_art 解析（不再手抄），测试核对 3 角色×6 体位差分 ↔ POSES；CG `FLIP_*` 集中注释、char2d 热区改分数表达；存档 `from_dict` 过滤未登记角色 id（aff/undress/dual_done/visited_today/visit_count）、`stat_add/aff_add` 忽略未登记键、按 id 查表补 `.get` 默认值；`cutout_chars.py` 预览/合成缓存防御（do_post 全跳过跳过预览、pair_tile 双判 _fg/_bg、make_html 逐项判存在）；删除 `Data.CHARS/YOUJI.art` 死字段。`run_tests.gd` 产 **130 PASS / 0 FAIL**。
  - **第四批 3**（`c60fca8`）：`art/cut/full/.gdignore`（仅工具预览用，运行时零引用；`art/cut/char`、`art/cut/pose` 仍被运行时引用未忽略）。
  - 第 5 批（白芷/沧澜 12 层部件、眨眼铺开、ComfyUI 统一出图两个工具）留作后续开发，本轮未动；`art/live2d_src` 仍留库（瘦身暂缓）。
- 当前版本 **v6.4 第五批任务单 ①–④**（2026-12-22，按《明日任务单_第五批开发.md》；条目 ⑤ 文档即本节）：
  - **① smoke 存档备份/还原**（`9fd9b95`）：`tests/smoke_main.gd` 在 `_initialize` 第一行把真实 `save_auto.json`/`.bak`/`.tmp` 读入内存，结束与 `_finalize` 兜底逐字节还原（原本不存在的后缀删除残留），新增 `[0]` 3 项逐字节断言；哨兵档 `__SMOKE_SENTINEL__`（161B/22B/22B）连跑两次 sha256 不变。`tests/README.md` 同步。
  - **② PNG 元数据审计**（`c4a2966`）：新增 `tools/audit_png_params.py`（纯标准库解析 PNG chunk 的 tEXt/zTXt/iTXt，兼容 ComfyUI API `prompt` 与 UI `workflow`；合成 PNG 自测 5 例）→ `tools/reports/png_audit.{md,csv}`。基线取实测多数值（`NoobAI-XL*` / `euler_ancestral` + `normal` / 30 步 / CFG 5.0 / 896×1344；VAE 随 ckpt 内置）：扫 39 张 → 通过 18、**离群 3**（`baizhi/canglan/linshuang_prelude.png` CFG 5.2）、**无元数据 18**（`art/char` 全部）；seed 12346×18、12350×1（`linshuang_prelude`）、12372×2（`canglan_prelude`、`canglan_standing`）。
  - **③ 画布归一化**（`b4251bd`；`c8bfd5b` 补 `.gitignore`）：新增 `tools/normalize_char_canvas.py`（Pillow/numpy，用 `D:/ComfyUI/venv/Scripts/python.exe`）对 `art/cut/char/*_fg.png` 做 alpha 包围盒（>8）裁剪 → 等比缩放到统一身高 1100 → 贴到 864×1184、脚底距底边 24（基线 y=1160）、水平居中；**只写暂存目录** `tools/_normalized_out/`（已忽略），无 `--inplace`，`--out` 指向 `art/` 内目录直接拒绝。实测 18 张归一后身高全 1100、底距全 24、包围盒中心 431.5~432.5；报告 `tools/reports/canvas_norm_dryrun.md`、对照拼图 `tools/_normalized_out/comparison_sheet.jpg`。**待拍板**：① 1100 / 24 / 864×1184 参数；② 是否替换 fg（连带 `art/char/*.png`、`art/live2d_src`、`art/live2d_parts` 共用坐标需同步）。注：`art/char/*.png` 是带圆角 alpha 遮罩的整幅插画，不参与本归一化。
  - **④ 白芷 13 层部件接入**（`3e60d6c`）：`tools/live2d_c/step1–4` 全部加 `--char <id>`（默认 `linshuang`，行为不变），角色层表 / SAM 点位 / 眉嘴区 / 逐衣装覆盖集中到 `tools/live2d_c/chars.py`；实测白芷无剑、左手举药瓶 / 右手提葫芦、新增狐耳 → 13 层（`01_body, 02_hair_back, 03_face, 04_brow_L, 05_brow_R, 06_eye_L, 07_eye_R, 08_mouth, 09_ear_L, 10_ear_R, 11_hair_front, 12_hand_L, 13_hand_R`）。产物 `art/live2d_src/base/baizhi_{0..3}_2048.png`、`art/live2d_src/baizhi_{0..3}/`（layers 13 + PSD + 预览）、`art/live2d_parts/baizhi_{0..3}/`（1024×1403 部件 + `.import`）。`scripts/live2d_model.gd` 改为 `RIGS` 逐角色表 + `_build_rig()` 动态建骨骼树（支持同实例换角色重建）+ `supports()` 按四档层文件存在性判断（缺任一张回退 Char2D 网格 shader，不崩）；身体 / 头 / 后发 / 双手骨骼与弹簧沿用，狐耳随头骨（无独立弹簧）。`tests/run_tests.gd` 部件断言 48 → **100**（凌霜 48 + 白芷 52）；`tests/smoke_main.gd` Live2D 节改双角色循环（层数 12/13、四档换装、专属层、切回重建、Char2D 接入）→ **79 PASS / 0 FAIL**（此前 70）。
  - 白芷草稿级限制（写进交付）：und1–3 的 `hair_addL/R`、`hair_back` SAM 掩码会把白衣/红袍一起圈进 → 置空（`02_hair_back.png` 为透明占位，那部分后发像素归 `01_body`，不独立摆）；und1–3 睁眼更圆 → 眼部 SAM 框单独收紧；狐耳随头骨整体动。
  - 预览：`预览/白芷Live2D/1_白芷vs凌霜_并排动作.mp4`（864×1184 并排，25fps 276 帧，待机+自动眨眼→转头→点击回弹×2→四套换装）、`1_白芷vs凌霜_并排动作.gif`、`2_白芷_表情对照.jpg`、`3_白芷_四套衣装.jpg`、`4_白芷_转头特写.jpg`。临时探测任务（`tools/_l2d_probe/render_baizhi_l2d*.gd`）未入库。
  - **待办清理**（对应《合欢宗_未完成项全清单.md》，2026-12-22）：**A3** 归一化对照拼图副本入库 `预览/画布归一化_对照拼图.jpg`（源 `tools/_normalized_out/comparison_sheet.jpg`，1.6MB）；**C5** `tools/gen_pose_art.py` 默认 CFG 5.2 → **5.0**（与审计基线、18/21 张现存 pose 一致；3 张历史 `*_prelude` 仍为 5.2 → 审计里继续标离群，重出才变 5.0）；**E9** 上一条 v6.1 历史段的“仍待办”加注说明哪些已在 v6.3 完成。
  - **拍板记录（2026-12-22，帅柯「先干吧」）**：**A1** 接受归一化参数登记（864×1184 / 身高 1100 / 底距 24）；**A2** 不替换现有 `art/cut/char/*_fg.png`（只留档）；**A4** 每角色 canon = 正装 `<id>_0`；**A5** `art/live2d_src/` 停止跟踪（`.gitignore` 忽略除 `.gdignore`/`README_live2d_C.md` 外全部，本机 364MB 保留，历史对象不删）。登记表与理由：`tools/reports/canon_chars.md`。
  - **节奏改造（2026-12-22，按《不双修就去世》Spine 实测数据）**：`scripts/dual_play.gd` 的 `PUMP_LEVELS` 快 1.18→1.35、狂 1.42→1.85；`POSES` 六个体位 bpm 改为 114/120/128/108/136/124（周期=120/bpm，折合 54~68 次/分）；`push` 由 `(1-cos)/2` 换成 16 点非对称波形 `PUSH_WAVE`（慢回快顶）；`rhythm>0.9` 的 `lift` 幅度倍率 1.25→1.6。依据 `tools/reports/tbn_spine_teardown.md` 第 2 节与 `tools/reports/tbn_rhythm.json`。
  - **质感包 v6.5（2026-12-22）**：① 全屏后处理 `scripts/shaders/post_fx.gdshader` + `main.gd._build_post_fx()`（CanvasLayer 50：亮部柔光 bloom、对比 1.04/饱和 1.06、暖调分色、暗角 0.30、24fps 胶片颗粒 0.016）；② 角色打光 `scripts/shaders/l2d_grade.gdshader`（Live2D 各层共用同一材质：左上暖主光 ×1.06 / 右下冷影 ×0.94 / 顶部天光 / 配色微调），`Char2D.SHADER_CODE` 加同名片元同款打光；③ 双修舞台 `scripts/shaders/stage_heat.gdshader` 替换 `heat_rect` 纯色叠层（中心暖光呼吸 + 边缘冷紫压暗 + 随快感增亮），并给 `pose_img` 加待机呼吸微动；④ 主界面 `BgLayer` 加月晕呼吸、星闪、26 颗暖色浮尘（v6.5 让静态背景有生命感）。验收截图 `预览/质感包_v65/`（3 张）。验证：run_tests 130 PASS、smoke 79 PASS。
  - **鉴赏模式 · 角色页（2026-12-22）**：新增 `scripts/gallery_mode.gd`（5 角色 × 4 档衣装（小满 1 档）× 7 表情手动切换，只读预览不改 `st.undress`）；`main.gd` 装配 `gallery_mode` 并提供 `_open_gallery_mode(cid)` / `_open_dual_from_gallery(id)`（双修互动直接 `flow._open_dual_play(id, true)`，不检查 dual_done；幽姬无素材禁用）；顶栏按钮重排（图鉴 664/存档 726/读档 788/**鉴赏 850**/桌宠 912/说明 1006/退出 1068 宽 50~88）。smoke_main 新增 [5] 节 19 项 + 3 个新 shader 断言（共 79→104 PASS）；截图 `预览/鉴赏模式/`。场景/CG/体位页本轮未做。
  - **事件池扩写（v6.6，2026-12-27）**：`scripts/data.gd` 随机内容池 20 → 60 条事件 + 12 条拜访。① `NIGHT_POOL` 6 → 26（新增 20 条「夜话 · …」：檐下听雨/守炉/屋顶数星/醉龙/灯谜/剑鸣/药田有贼/木剑断了/江笛/妖丹发烫/藏经阁残卷/试药/小满的包袱/龙鳞/月下独酌/绣篮/狐尾打结/后山温泉/画舫夜宴/迷路的小蛇；其中 3 条幽姬现身 `speaker=幽姬, art=youji`）；② `EXPLORE` 4 → 24（新增 20 条「秘境 · …」：残碑/噬灵藤/虚空石桥/倒流溪/剑冢/药圃遗迹/幻境糖摊/龙鳞池/回声洞/镜潭/石鼓/迷阵/断崖藤梯/偷草小妖/古井/蝶谷/蛇蜕/灵狐引路/风穴/古战场残念）；③ `VISITS` 每人 3 → 5 段（新 2 段门槛 52/56）、`POST_DUAL_VISITS` 每人 2 → 3 条（新 1 条门槛 72）；④ 测试 `run_tests.gd` [12]：`evs.size()==20` → `==60`，新增 1 条结构断言（标题/正文/池事件 ≥2 选项/选项 text、result 非空/eff 键合法/夜话·秘境标题前缀/VISITS 5 段与 POST 3 条形状及 aff 顺序）→ **131 PASS / 0 FAIL**；smoke 仍 104 PASS；另用临时抽查确认 30 天给出 30 个不重复夜标题、探索 24 条一轮不重复、每角色连访 6 次恰好覆盖 5 段。⑤ 兼容：只追加到数组末尾，`visit_count`/`seen_explore` 旧索引 0–5 语义不变。
  - 回退：`git revert 9fd9b95 c4a2966 b4251bd c8bfd5b 3e60d6c`；白芷素材回退删除 `art/live2d_parts/baizhi_*`、`art/live2d_src/baizhi_*`、`art/live2d_src/base/baizhi_*`。
- 上一版 **v6.2 任务单第 1 步核对版**（2026-12-21，按《给DS_合欢宗下一步任务单》执行第 1 步 P0 并停手）：
  - **两处本地补丁缺失、按任务单描述重建**：`启动游戏.cmd`（HEAD 版把换行写成了字面 `/r/n` 导致第二行起全断；重建为 GBK + CRLF、单反斜杠路径、支持 `GODOT_EXE` 环境变量覆盖；干跑验证输出 `WOULD_START D:/tools/godot/Godot_v4.8-stable_win64.exe --path ...`）；`README_使用说明.txt` 第 314 行 `CFG 5.0`→`CFG 5.2`（与 `tools/gen_pose_art.py` 默认 `cfg=5.2` 一致）。
  - **P0 已在上一轮 v6.1 落地，本轮只对齐两处精度**（`scripts/char2d.gd` `SHADER_CODE`）：脸部椭圆中心 `UV.y 0.22→0.218`（=96/440）；呼吸纵向轻抬也乘脸部权重 `rigid`（脸部变形整体 ×0.35）。其余 P0 项（删三条高频波纹、`time/move/amp/freq` uniforms、胸口高斯呼吸 0.007@1.5、慢速主体弯 0.005、发梢滞后 0.0035、脚底锚定缩放 ±0.3% + 旋转 0.004rad、点击衰减振荡、`_click_t/_move_amt`、`t += minf(delta, 0.05)`、`set_process(true)`、`art/char` 18 + `art/pose` 21 张 mipmaps）核对在位。
  - **复测（白芷 360×440，60fps 446 帧 / 30fps 224 帧：待机→连点3次→happy→关闭动效淡出）**：脚底 y 全程 439.0（**0.00px**）；待机头顶 1.00px = 0.23% 身高（限 1.5%）；五官屏幕位移待机 max 1.85px、相对头发非刚性 max 0.81px（1~2px 内）；单击发力峰 +0.08~0.10s，公式残留 0.6s=0.50%（头顶 2.2px）/1.0s=0.15%（0.66px）、无二次过零；happy 头顶 1.00px/脚底 0.00px；`animate=false` 逐帧最大台阶 1px、尾部 range 全 0；30fps 与 60fps 数值一致；`--check-only` 通过、`--import` 0 ERROR、`tests/run_tests.gd` **104 PASS / 0 FAIL**。关键帧 `预览/2.5D优化_P0验收_白芷关键帧.jpg`。
  - 差异提示：`char2d.gd` 已带 v6.1 写入的每角色 `CHAR_PARAMS`（amp/freq，属任务单第 4 步内容）；任务单第 2 步 `tests/` 也已在 v6.1 入库，本次只复跑。按任务单要求只做第 1 步并停手，第 3 步起等确认。
- 上一版 **v6.1 流畅度 + 工程化班**（2026-12-21，回应《2.5D 角色流畅度优化方案》与《代码缺点审计报告》）：
  - **2.5D P0（`scripts/char2d.gd`，白芷/小满/沧澜/幽姬的网格立绘路径）**：删掉 shader 里三条高频波纹/横向噪声（`h*2.4`、`h*6.0`、`UV.x*5.0`），只留胸口带呼吸（周期 4.2s，脸椭圆权重压到 0.35）+ 相位随高度滞后的主体慢弯 + 头顶发梢晚半拍；时间改由 GDScript 传 `time` uniform（不再用 TIME），`move` 改 `_move_amt` 指数淡入淡出（`animate=false` 平滑归位）；删掉全身 bob/双频旋转/`abs(sin)` 硬折返；点击改按点击时刻的衰减振荡 `rot=sin(15ct)e^{-4ct}·0.018`、`scale=1+0.03(1-e^{-16ct})e^{-3ct}`；待机 = 脚底锚定纵向呼吸缩放 ±0.3% + 旋转 0.004rad；`CHAR_PARAMS` 按人分幅度/频率（凌霜 0.8 / 白芷 1.15 / 小满 1.30·1.08× / 沧澜 1.00·0.94× / 幽姬 1.00·0.92×）；`art/char` 18 张与 `art/pose` 21 张 `.import` 开 mipmaps。实测白芷 360×440：脚底位移 idle/点击/happy/淡出全程 **0.0px**，头顶 ≤1px，头区质心摆幅 ≤3.2px，点击宽 322→331(+2.8%) 再衰减回归、无二次抖。
  - **审计报告落地**：新增常驻无头回归 `tests/run_tests.gd`（`tests/run_tests.cmd` 一键跑，**104 项全 PASS**：存读档 round-trip / 畸形存档兜底 / seen_* 字符串键 / DUAL 三分支汇合（含白芷 next:6）/ 双修门槛收口 / 炼丹有界与错答 / 记忆判负 / AI think 清洗 / CG 5×2 帧索引与 4×11 strip 尺寸 / 2.5D 动效契约 / 资源完整性 立绘18+差分36+语音57+部件48）；`tools/requirements.txt`；`repack_cg_strips.py` 改原子写（`.tmp.jpg` + `os.replace`）；`art/live2d_src/.gdignore`（192MB 离线源素材不再被 Godot 导入）。报告里「main.gd 近 2000 行上帝文件」「存档原子写」「3 条语音校验」等已在 v4.6–v5.0 修完（现 `main.gd` 486 行，UI/流程/桌宠/CG/特写已分文件）。仍待办：dual_play 体位平行数组合并、CG/热区魔数配置化、事件显式 `bg`（当前 0/30 走标题映射）、`export_presets/图标/LICENSE`、直下标收口、工具链缺缓存防御。**（v6.4 注：上句是 v6.1 当时快照；体位数组合并、事件 bg、直下标收口、工具链缓存防御均已在 v6.3 完成，`export_presets/图标/LICENSE` 仍暂缓。）**
  - 2.5D 关键帧实拍 `预览/2.5D优化_白芷动效关键帧.jpg`；`char2d.gd` 回退点 `scripts.bak-before-v61_char2d.gd`。
- 上一版 **v6.0 部件分层版**（2026-12-21）：用户反馈路线 C 导出的 moc3「效果不佳」（静态叠图 + 图集自动排版把 2048 层缩到 ~40%），于是把路线 C 拆出的 12 层部件直接接进 Godot 运行时（`art/live2d_parts/linshuang_<und>/{01_body..12_hand_R}.png`，1024×1403，由 `tools/live2d_c/step4_parts.py` 生成：预乘面积缩小 + 最近色外扩 RGB + 需重叠层 dilate 2px 消缝）。`scripts/live2d_model.gd` 重写为**骨骼树**：身体骨（呼吸缩放/重心/侧倾/点击回弹）→ 剑骨（握点滞后摆）；后发骨（束发处二阶弹簧滞后 + 微风）；头骨（脸/眉/眼/嘴/前发绕颈根转头·歪头·点头，五官相对前发 ±2.2px 视差滑移）；双手骨（跟身体）；fx 层挂头骨内。新增**真眨眼**（眼层绕眼心竖向压扁，自动间隔 1.9~4.8s，`blink` 滑块可手动）与**部件级表情**（眉位移/转动、眼睑半垂、嘴形，`RIG_EXPR` 表）；身体骨下垫一张原画整图防错位露底。对外接口与 v5.0 完全一致。验证：探针 21 状态无黑缝/无空洞；实窗录 500 帧 / 20s。交付 `预览/凌霜Live2D/9_部件版_动作展示.{mp4,gif}`、`1_部件版_表情对照.jpg`、`2_参数台界面.jpg`、`3_四套衣装全身.jpg`、`10_部件版_转头与眨眼特写.jpg`（旧 `7_动作展示_自然版.*` 已删）。v5.0 备份：`scripts.bak-before-v60_live2d_model.gd`、`scripts.bak-before-v60_l2d_preview.gd`。
- 上一版 **v5.0 自然动作版**（2026-12-21）：用户反馈 v4.9「是不是不会调，从网上学学」，按成熟做法重做动作层（对外接口不变，调用方零改动）——参考 Live2D Cubism SDK 官方 `CubismBreath` 默认周期（AngleX 6.53s / AngleY 3.53s / AngleZ 5.53s / BodyAngleX 15.53s / Breath 3.23s）、Cubism 物理「输入幅度收窄 + 阻尼优先」、迪士尼 12 原则的 follow-through / overlap / squash & stretch / ease-in-out：① 指数平滑换成**二阶阻尼弹簧**（`class Spring`，内建 ≤8ms 子步积分，25fps 录屏与 60fps 实机曲线一致），鼠标/表情变化后带头部过冲回弹；② 待机微动四轴**错周期**（6.53 / 3.53 / 5.53 / 15.53s），不再单相位同频；③ 呼吸**非对称曲线**（吸气 40% / 呼气 60%，cos 缓动）+ 头比胸廓晚 ≈0.16s 的 overlap 项；④ 视线两级（ω=16 眼先到 / ω=5 头后到）+ 2.6~5.2s 随机轻跳视；⑤ 说话点头改非对称下压（1.55Hz）+ 极轻慢速左右次级摇；⑥ 点击回弹改 squash & stretch（`l2d_common.gdshaderinc` 的 `u_scale` 由 float 改 vec2：y 压 1.4% / x 扩 0.7%，ζ≈0.33）。量化（1152×720 像素）：点击质心 y 401.44→403.30→回弹 400.99 再衰减；look_R 头 +2.99/脚 +1.26；look_L 头 −2.65/脚 −0.89；tilt ±7/脚 ≤0.25；body ±4~7/脚 ≤0.5。展示 `预览/凌霜Live2D/7_动作展示_自然版.{mp4,gif}`（19.6s / 490 帧；旧 `6_动作展示_协调版.*` 已删）。v4.8/v4.9 结论保留：AI 换眼/换嘴贴片整批已删除（`art/live2d/`、`l2d_patch.gdshader`、`tools/gen_live2d_patches.py`），只用原画 `art/cut/char/linshuang_<und>_fg.png` + 程序化腮红/泪/汗；v4.9 属于退化版本（动作机械、无惯性），已被 v5.0 取代。备份：`scripts.bak-before-v50_live2d_model.gd`（v4.9）、`scripts.bak-before-v50_l2d_common.gdshaderinc`（v4.9 shader）、`scripts.bak-before-v49_live2d_model.gd`（v4.8）。
- 路线 C 真 Live2D（离线素材，游戏运行时不引用）：`art/live2d_src/` 有凌霜 4 套衣装的 2048 超分底图、分层 PSD 草稿（12 层）、以及 **Editor 5.3 导出的 `linshuang_0.moc3` + `model3.json` + `cdi3.json` + 2048 图集 + `linshuang_0_live2d.cmo3` 工程**，官方 Cubism Viewer 5.3 实测可渲染（截图 `预览/凌霜Live2D/8_moc3_CubismViewer实拍.jpg`）。注意该 moc3 尚无 Deformer / 参数绑定 / 物理，是静态分层模型。流程与坑见 `art/live2d_src/README_live2d_C.md`；重建脚本 `tools/live2d_c/step{1_upscale,2_build_layers,3_pack}.py`。
- 本仓库为私人项目：含成人向文本与画面，请勿公开分发或用于商业用途；素材仅限本项目使用。
- 初始化资源缓存：克隆后首次用 Godot 4.8 打开会自动重建 `.godot/`；克隆 / 拉取后如遇立绘、音频或图集缺失，执行 `Godot_v4.8-stable_win64_console.exe --headless --path <本目录> --import` 重新导入即可。
