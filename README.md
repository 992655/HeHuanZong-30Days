# 合欢宗老祖逼我三十天脱单 · v4.5

> 原创 18+ 修仙题材 · 桌宠 + 文字冒险（AVG）· Godot 4.8 · Windows 单机

一款带互动舞台、AI 立绘差分、动态 CG 帧序列与本地语音的成人向修仙文字冒险。玩家扮演穿进修仙门派的外门弟子，三十天内找到道侣结同心契续命；期间经营根骨、身法、悟性、神识、福缘五项修为，触发夜晚事件、秘境探索、小游戏与分支剧情，最终按选择与修为结算 4 类结局（6 种 CG）。

## 玩法与功能

- **30 天循环**：每日 3 点行动点，拜访 / 修炼小游戏 / 秘境探索 / 入夜推进；好感分 5 档，最高好感 ≥80 后拜访触发「双修」剧情。
- **4 位可攻略女主 + 幽姬 / 小满**：凌霜（清冷剑修）、白芷（药铺妖狐）、沧澜（深海龙女）、幽姬（妖丹线索）、小满（师妹，小游戏 / 图鉴）。
- **立绘互动（`scripts/char2d.gd`）**：AI 厚涂立绘 4 档换装（正装 → 外袍褪下 → 素白中衣 → 薄纱寝衣；小满 1 档），16×22 网格 + 顶点着色器做呼吸 / 摇曳 / 点击弹跳；可直接点击头 / 心口 / 衣服 / 腿，热区随真实绘制变换计算。
- **双修剧情（`scripts/data.gd`）**：多页分支 + 选择汇合（`next` 字段），每页附动作细节与余韵，按角色分支不同走向。
- **双修互动舞台（`scripts/dual_play.gd`）**：立绘 + 9 种动作（带衣装 / 入次数门槛）、6 档体位切换、5 档抽送节拍（停 / 慢 / 稳 / 快 / 狂）、愉悦条（初 26，满 100 触发高潮后回落 32，冷却 0.9s）、潮红 / 震屏 / 飘字 / 粒子特效；差分图激活时切换 POV 插画并隐藏底层立绘。
- **动态 CG（`scripts/main.gd`）**：4 段 AI 视频抽帧成 106 帧 24fps 序列，图集 5×2 排版（4480×1024），交叉淡化循环 + 环形缓存。
- **本地语音**：`scripts/dual_lines.gd` 57 条台词（3 角色 × 19 类），`voice/dual/` 成品 WAV；由本地 Qwen3-TTS 生成、`tools/remaster_voice.py` 统一后期（提速 / 变调 / EQ / 压缩 / 短混响 / 响度 -12 LUFS）。
- **小游戏（`scripts/mini_*.gd`）**：御剑躲避（15 秒 3 命）、炼丹配比（三炉丹力凑目标）、辨药记忆（4×2 翻牌 10 步）。
- **桌宠模式**：窗口变为透明置顶小桌宠，左键戳 / 拖动 / 右键菜单（回到游戏 / 说句话（接本地 LLM）/ 换一位道侣 / 退出）。
- **本地 LLM 聊天**：`api_config.json` 指向本机 `127.0.0.1:8080/v1`；回复解析兼容思考标签截断并自动兜底。
- **存档**：`%APPDATA%\HeHuanZong30\save_*.json`，自动存档 + 3 个手动位；`scripts/save_service.gd` 原子写（`.tmp` → `.bak` → 重命名），坏档自动回退备份；读入时字段类型与范围兜底，版本号提示。
- **图鉴与结局**：立绘 / 场景 / CG 图鉴；结局含结契续命（按对象 4 种 CG / 台词）、爆体、隐藏「独身飞升」与隐藏「反向双修」。

## 运行

- 需要 **Godot 4.8**（开发时用 `D:\tools\godot\Godot_v4.8-stable_win64.exe`）。
- 双击 `启动游戏.cmd`，或 `Godot_v4.8-stable_win64.exe --path <本目录>`。
- 首次打开会自动导入资源（`.godot/` 为缓存，不随仓库提交；首次需等待导入生成）。
- 语音 / 桌宠 AI 为可选本地服务：TTS `127.0.0.1:9880`、LLM `127.0.0.1:8080`；不启动时语音静音、桌宠聊天走兜底台词，游戏本体不受影响。
- 存档位置：`%APPDATA%\HeHuanZong30\`。

## 基本操作

- 主界面：点行动按钮（拜访 / 修炼 / 秘境 / 入夜），右侧立绘可直接点击部位或衣装；「♥ 互动」为角色特写面板；图鉴查看已解锁立绘 / 场景 / CG。
- 双修剧情：逐页阅读，分支选项决定后续走向；最后一页进入互动舞台（或跳过直接看结果）。
- 互动舞台：左侧点身体部位触发动作；右侧动作按钮 / ◀▶ 体位 / 抽送档位（停·慢·稳·快·狂）/ 脱·穿 / 结束·结同心契 / 跳过互动；重温时隐藏跳过。
- 桌宠：顶栏「桌宠模式」；左键戳、拖动移动、右键菜单、退出恢复原窗口位置。

## 目录结构

```
main.tscn / project.godot / 启动游戏.cmd / api_config.json
scripts/                 GDScript 源码
  main.gd                主控：界面 / 流程 / 存档入口 / 小游戏调度 / 桌宠 / CG 帧序列
  data.gd                全部文案与数据表（角色、事件、双修分支页、结局、台词提示）
  char2d.gd              2D 立绘节点：立绘区 + 顶点着色器 + 点击热区
  dual_play.gd           双修互动舞台（动作门槛 / 节拍 / 愉悦条 / 差分图 / 粒子）
  dual_lines.gd          双修台词表（由 gen_voice_erotic.py 生成）
  save_service.gd        存档原子读写服务
  game_state.gd          纯状态与规则（可无头测试）：修为、好感、线索、事件去重
  mini_alchemy.gd / mini_dodge.gd / mini_memory.gd   三个小游戏
  dual_lines_v1.gd       v1 旧台词表备份（兼容，不参与正式流程）
art/                     立绘 / 差分图 / 高清图 / 分层抠图（art/cut/{char,pose,full}）
bg/                      9 张场景背景
cg/                      结局与双修 CG；cg/video/*/strip_*.jpg 为 106 帧动态序列
voice/dual/              57 条成品语音（按角色分目录）
预览/                    实机截图、抠图总览、层分离预览页、体位差分总览
tools/                   素材生产与验证工具（Python）
  gen_pose_art.py        ComfyUI 出 POV 差分图（NoobAI-XL，896×1344，30 步，CFG 5.2，同角色同种子）
  cutout_chars.py        分层抠图：BiRefNet / BiRefNet-matting / SAM 修正 + LaMa 预填 + SDXL 精修 + 合成预览
  gen_voice_erotic.py    语音 v2 台词与合成（正式真源，含 --validate 校验 57 条）
  gen_voice_qwen.py      v1 兼容配音脚本（需 --legacy）
  remaster_voice.py      语音统一后期
  build_dual_tts.py      v1 台词表兼容生成器（只写 dual_lines_v1.gd，不覆盖正式表）
  repack_cg_strips.py    动态 CG 图集 10×1 ↔ 5×2 转换
README_使用说明.txt       完整使用 / 修改 / 验证说明（十七节，含各轮修复记录）
```

## 素材工具链（可选，需要本机模型）

- 出图：ComfyUI（`127.0.0.1:8188`）+ `NoobAI-XL-v1.0.safetensors`；`python tools/gen_pose_art.py all|one <cid> <pose>|dry`。
- 抠图：需 `PyTorch`、`transformers`、`timm`、`segment_anything` 及 `BiRefNet`、`BiRefNet-matting`、`big-lama` 权重；`python tools/cutout_chars.py all|mask|inpaint|post|preview [--force]`。支持环境变量 `COMFYUI_ROOT` / `COMFYUI_URL` / `HHZ_CKPT` / `HHZ_CUTOUT_CACHE_TAG`。
- 语音：Qwen3-TTS 服务 `127.0.0.1:9880`；`python tools/gen_voice_erotic.py --lines|--validate|--force`；`python tools/remaster_voice.py`（ffmpeg 走 `FFMPEG` / `FFMPEG_EXE` / PATH）。
- 工具脚本均可独立运行，路径按脚本位置推算，已通过 `py_compile`；语音校验输出 `57 lines, missing 0`。

## 状态与说明

- 当前版本 **v4.5**（2026-12-21）：完成评审修复 72 项 + 合并外部「修复版」新增项，无头回归与实窗口检查均通过。
- 本仓库为私人项目：含成人向文本与画面，请勿公开分发或用于商业用途；素材仅限本项目使用。
- 初始化资源缓存：克隆后首次用 Godot 4.8 打开会自动重建 `.godot/`；克隆 / 拉取后如遇立绘或图集缺失，执行 `Godot_v4.8-stable_win64_console.exe --headless --path <本目录> --import` 重新导入即可。
