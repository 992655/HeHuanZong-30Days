《合欢宗老祖逼我三十天脱单》
==========================================================================
原创 18+ 修仙题材 · 桌宠 + 文字冒险（AVG）· 2D 立绘换装 · Godot 4.8 工程
（玩法参考《不双修就去世》的“倒计时 + 属性 + 小游戏 + 多女主 + 桌宠”，
 剧情、角色、文本、代码、立绘、背景与 CG 全部为本工程新做。）

一、怎么启动
--------------------------------------------------------------------------
双击：E:\Games\HeHuanZong\启动游戏.cmd
（用本机 D:\tools\godot\Godot_v4.8-stable_win64.exe 打开本工程）

二、你在玩什么
--------------------------------------------------------------------------
你，一个加班到凌晨的社畜，摔下天台后撞见了合欢宗蛇妖老祖「幽姬」。
她把妖丹种进你丹田：三十天内不与一位道侣结成同心契（双修），就爆体而亡。
三十天，每天三点行动点，四位可攻略女修 + 老祖幽姬，四种结局。

三、四位道侣
--------------------------------------------------------------------------
凌霜  清冷剑修大师姐   偏爱属性：根骨
白芷  狐耳药铺老板娘   偏爱属性：悟性
小满  呆萌剑修小师妹   偏爱属性：身法
沧澜  神秘龙女         偏爱属性：神识
幽姬  合欢宗蛇妖老祖   （不可攻略，但可以进 2D 互动界面）

四、角色立绘与互动（2026-12-20 重做为 AI 立绘）
--------------------------------------------------------------------------
右侧立绘、图鉴卡片、互动大图、桌宠全部改用 AI 厚涂立绘（二次元古风，
1728×2368 原图缩为 864×1184 圆角透明 PNG），不再用代码手绘的矢量小人。
素材在 art\char\{角色}_{阶段}.png，由 scripts\char2d.gd 读取并显示。
· 右侧立绘：
    点头 = 摸头（开心）；点胸口 / 腿 = 戳一戳（害羞）；点衣服 = 脱一层。
    点右上角「♥ 互动」或在图鉴卡片点「♥ 互动」打开大图互动界面。
· 衣装共 4 档，每档是一张单独生成的 AI 立绘（同一人物、同一姿势、同一背景）：
    0 正装       → 原始官方装束（剑/药瓶葫芦/木剑/酒杯/青蛇 都保留）
    1 外袍褪下   → 外袍滑到手肘腰侧，露出素白交领中衣与内裙
    2 素白中衣   → 褪去外袍与腰封，只剩贴身短中衣 + 及膝内裙
    3 薄纱寝衣   → 只剩一件半透的素白薄纱寝衣，双臂抱胸、纱雾遮身
  小满（师妹）观感偏幼，只做保守的 1 层换装（外袍褪下 → 中衣），
  上限写在 char2d.gd 的 MAX_UND，点「脱一件」到上限会提示“再掀就不合适啦”。
· 在互动界面可用「脱一件 / 穿回一件 / 全部穿好」逐层切换；「换一位」在
  凌霜 / 白芷 / 小满 / 沧澜 / 幽姬 之间切换；每人每层的反应台词不同（data.gd 的 TOUCH）。
· 衣装进度写进存档（state.undress），主立绘、图鉴、互动界面、桌宠同步；
  3 秒内的表情反应会随后回到基础表情（薄纱寝衣=害羞，已双修=开心）。
· 表情：立绘本身为单张图，情绪靠叠加小特效表现（爱心、怒气、泪滴、Zzz、脸红线），
  不重绘五官。
· 动效（2026-12-20 追加，scripts\char2d.gd 内的网格 + 顶点着色器）：
  全部立绘（主界面 / 互动大图 / 图鉴 / 桌宠）都在动——
  ① 呼吸：上半身随 3 秒一息轻轻起伏、胸口微张，脚底钉住不动；
  ② 摇曳：越靠头顶摆幅越大，发丝/衣袖带细碎二次摆动，整张立绘还会绕底边中点左右
     轻摆约 ±0.6°；每个角色相位不同，几个人不会同步晃；
  ③ 点击反馈：戳/摸/脱的瞬间会压扁回弹并快速左右晃两下；
  ④ 开心表情（摸头、已结契）会原地小跳。
  图鉴卡片（animate=false）保持静止不晃。着色器参数：呼吸幅度 0.0085、横向张开
  0.013、主摆 0.016、二次摆 0.005，均在 SHADER_CODE 里改数字即可。
· 桌宠模式：窗口里是同一张立绘的圆角卡片（180×204），同样有呼吸起伏、摇曳与
  戳一戳回弹。

五、一天的流程
--------------------------------------------------------------------------
每天 3 点行动点（AP），底部六个按钮：
  · 御剑修行（鼠标躲火球，撑 15 秒）→ 成功 根骨+6 身法+5，失败 +2/+2
  · 丹房炼丹（40 秒内凑出三炉目标药力）→ 成功 悟性+6 福缘+5，失败 +2/+2
  · 静室悟道（4×2 翻牌配四对药材，45 秒 / 10 次）→ 成功 神识+6 悟性+4，失败 +2/+2
  · 拜访道侣（每位每天一次）：两段对话，带【属性判定】的选项好感 +6 并额外加点，
    普通选项好感 +4；三类内容轮换（每 3 次循环）
  · 秘境探索：从 4 个随机事件里抽一个，给属性 / 福缘 / 「妖丹线索」
  · 结束今日·入夜：触发当夜剧情（固定主线夜 + 随机夜池），入夜 = 进下一天
小游戏弹窗左下角有「放弃（-1 行动点）」，不会卡死。

六、属性、好感、双修与结局
--------------------------------------------------------------------------
属性：根骨 / 身法 / 悟性 / 神识 / 福缘（初始 30，上限 100）
好感：陌生(0) → 相识(20) → 心动(40) → 情动(60) → 可结契(80+)
双修（4 位道侣各有 1 段，18+ 文字 + 专属整屏 CG）：
  · 触发：好感 ≥80 且未结契 → 「拜访道侣」那一行标「♥ 可结同心契（双修）」→ 选中她。
  · 展示：整屏动态 CG（生图视频，24fps、106 帧、约 4.4 秒无缝循环）+ 底部文案面板，
    分页推进（2026-12-20 扩写）：凌霜 6 页 / 白芷 7 页 / 沧澜 6 页，每页约 100~200 字，
    按「开场 → 前戏 → 进入 → 高潮 → 余韵」推进，直写身体部位、动作、触感、声音与对话；
    第 1 页和（白芷的）第 4 页各有 2 个分支选项，选不同路线看到不同反应段落，
    最后汇合到同一结局页（「……（继续）」）→ 结算页显示余韵 +「XX 好感 +8
    同心契已结」→「继续」。每人只有一次。数据在 data.gd 的 DUAL[id].pages。
  · 每页底部有金色一行「◈ 动作细节：……」把这一页的动作拆成短句（“扶腰缓缓坐下，
    停住适应；随后帐摇、水声渐起”这种），结算页显示「◈ 余韵：……」；
    文字在 data.gd 的 DUAL_DETAIL / DUAL_RESULT_DETAIL（按页序一一对应）。
  · 动态 CG 画面动作（生图视频，4 段）：凌霜是抬眼看你、抚脸、额头相抵，银发与帐幔
    轻晃、烛火摇曳；白芷是狐尾摆动、狐耳微抖、抬手勾下巴凑近；沧澜是龙尾卷上腰间、
    指尖抚脸、窗外江灯闪烁；小满是靠在怀里被轻拍后背、往怀里蹭、头饰与发丝轻动。
  · 小满那段保持单屏含蓄写法（text + result），不写露骨细节。
  · 成功后在主界面左栏名字前出现 ♥、图鉴标「已结同心契（双修）」、后续拜访不再触发。
妖丹线索：0~6（秘境、主线夜 14 / 22 / 28 的特定选项可获得，带属性判定）
结局优先级（第 30 夜结算）：
  1. 反向双修（隐藏）：妖丹线索 ≥6 且 神识 ≥70 且 福缘 ≥65
  2. 独身飞升（隐藏）：悟性 ≥80 且 神识 ≥80 且 根骨 ≥70
  3. 续命：最高好感 ≥80 → 按最高好感角色出 4 种专属结局之一
  4. 爆体：以上都不满足

七、画面资源
--------------------------------------------------------------------------
· 角色立绘 18 张（art\char\，864×1184 圆角透明 PNG）：
  凌霜/白芷/沧澜/幽姬 各 4 档 + 小满 2 档。
  第 0 档取自 art\*.png（旧 AI 立绘原图），第 1~3 档由生图模型以原图为参考
  “只改衣服、保留脸/姿势/背景”逐张改出来。
· 场景背景 9 张（bg\，2688×1536）：bg_room 静室、bg_practice 演武场、bg_shop 药铺、
  bg_bamboo 竹林、bg_boat 江边画舫、bg_banquet 夜宴厅、bg_lantern 花灯节、
  bg_cave 洞穴、bg_courtyard 月夜庭院。
  事件按标题自动选背景（main.gd 的 _bg_for_title），弹窗后面透出场景。
· 整屏 CG 11 张（cg\，2688×1536）：
  cg_dual_<凌霜/白芷/小满/沧澜>   双修 CG（4 张）
  cg_end_love_<四人>              续命结局（4 张）
  cg_end_ascend / cg_end_subdue / cg_end_burst   飞升 / 反向双修 / 爆体（3 张）
  双修与结局都用「整屏 CG + 底部半透明文案板 + 按钮」。
· 双修动态 CG 帧序列（cg\video\<角色>\strip_00.jpg ~ strip_10.jpg，共 44 张）：
  每条纹理由 10 帧 896×512 横拼成 8960×512 的长图（最后一卷 6 帧），
  4 个角色各 106 帧、24fps ≈ 4.42 秒循环；首尾 18 帧做过交叉混合，循环无跳帧。
  main.gd 用 AtlasTexture 逐帧切区域播放（_flip_* 函数），只同时缓存相邻 2~3 卷纹理。
  注意：不能用 .ogv（本机 ffmpeg 的 libtheora 编出来的流 Godot 解出来是花屏），所以走帧序列。
  生图视频原件（5.2 秒 mp4，1344×768，带音轨）放在 预览\双修视频\，可直接用播放器看。
· 全部由 AI 生图生成，无第三方素材。

八、桌宠模式与 AI
--------------------------------------------------------------------------
顶栏「桌宠模式」：窗口缩成 300×360 透明无边框置顶小窗（右下角），显示当前道侣立绘卡片。
  · 左键戳她：冒台词、开心表情；每天前 3 次好感 +1（1 秒冷却），第 4 次起提示今天戳够了
  · 按住拖动：移动窗口（拖出屏幕会被挡住）
  · 右键菜单：回到游戏 / 说句话（AI）/ 换一位道侣 / 退出游戏
「说句话（AI）」调用 api_config.json 的 OpenAI 兼容接口（/chat/completions）：
  默认 http://127.0.0.1:8080/v1 ，模型 swift-qwen4-35b-a3b-iq3_s（本机 Qwen，先启动
  D:\StrataSwiftQwen4\启动.cmd），也可换任何 OpenAI 兼容接口（base_url / api_key / model）。
  没开服务或连不上：自动回退到预设台词。

九、文件清单
--------------------------------------------------------------------------
project.godot / main.tscn         工程与主场景
启动游戏.cmd                      GBK 批处理，双击启动
scripts\main.gd                   全部界面、流程、存档、桌宠、AI、背景/CG/互动界面
scripts\char2d.gd                 立绘角色卡：读 art\char\{id}_{und}.png、点击分区、情绪特效、MAX_UND
scripts\dual_play.gd              双修互动舞台：立绘点击 + 9 动作（各 2 条描述）+ 6 体位 + 抽送 5 档 + 快感/潮红 + 粒子 + 语音
scripts\dual_lines.gd             双修互动台词表（与 voice\dual\<id>\<cat>_<i>.wav 下标一一对应）
scripts\data.gd                   全部文案（角色/拜访/夜晚/秘境/双修/结局/2D 互动台词 TOUCH）
scripts\game_state.gd             规则与存档（属性/好感/天数/双修/衣装进度 undress/结局）
scripts\mini_dodge.gd             小游戏：御剑躲避
scripts\mini_alchemy.gd           小游戏：丹房炼丹
scripts\mini_memory.gd            小游戏：静室悟道
art\char\*.png                    18 张分层立绘（角色 × 衣装阶段）
art\*.png                         5 张原始立绘（第 0 档素材来源）
art\pose\*.png                    18 张体位差分图（3 角色 × 6 体位，本地 ComfyUI 生成）
bg\*.png                          9 张场景背景
cg\*.png                          11 张双修 / 结局 CG（静态图，结局与无视频时的兜底）
cg\video\<角色>\strip_*.jpg       4 组动态 CG 帧序列长图（双修场景循环播放）
预览\双修视频\*.mp4               4 段生图视频原件（凌霜/白芷/沧澜/小满）
voice\dual\<角色>\*.wav           双修互动语音 57 条（每人 19 条：台词 15 + 娇喘 4，Qwen3-TTS + 后期重制）
voice\dual_v1_bak\<角色>\*.wav       重制前旧语音备份（remaster 的 v1 源）
tools\gen_voice_erotic.py          v2 台词表 + 只合成缺失原始语音（写 dual_lines.gd 与 _vraw）
tools\remaster_voice.py           语音后期：提速/变调/EQ/压缩/混响/loudnorm 成 voice\dual
tools\gen_pose_art.py             调用本机 ComfyUI 生成体位差分图（all / one / dry，直接写 art\pose）
tools\build_dual_tts.py / gen_voice_qwen.py   v1 旧脚本（留着备查，已不用）
api_config.json                   桌宠 AI 聊天配置
预览\*.png                        界面预览（含互动 4 档换装）
README_使用说明.txt               本文件
存档目录：%APPDATA%\HeHuanZong30\save_auto.json / save_1.json / save_2.json / save_3.json

十、改起来在哪改
--------------------------------------------------------------------------
· 加/改剧情：scripts\data.gd（VISITS / NIGHT_MAIN / NIGHT_POOL / EXPLORE / DUAL / ENDINGS）
· 换角色立绘：把新图按 864×1184、文件名 {id}_{阶段}.png 放进 art\char\，跑一次
  D:\tools\godot\Godot_v4.8-stable_win64_console.exe --headless --path E:\Games\HeHuanZong --import
  点击区域与情绪特效在 scripts\char2d.gd；每人层数上限在 MAX_UND；脱衣/摸头台词在 data.gd 的 TOUCH
· 背景/CG：直接把同名文件放进 bg\ 或 cg\（改完跑一次 --import）；标题→背景映射在
  main.gd 的 _bg_for_title；双修/结局 CG 映射在 DUAL_CG / ENDING_CG
· 调数值：scripts\game_state.gd（START_STAT / AP_PER_DAY / 结局阈值在 finish_game）
· 调小游戏：各 mini_*.gd 顶部常量
· 改双修动作细节：scripts\data.gd 的 DUAL_DETAIL（每页一条）/ DUAL_RESULT_DETAIL（结算页）
· 换双修动态 CG：把生图视频抽帧 → 896×512、24fps、首尾交叉成无缝循环 → 10 帧一条横拼成
  cg\video\<角色>\strip_XX.jpg → 改 main.gd 顶部 FLIP_TOTAL / FLIP_STRIPS 两个常量 →
  跑一次 --import。加载规则：路径 res://cg/video/<去掉 cg_dual_ 前缀的 id>/strip_00.jpg 存在就播视频，
  不存在就退回 cg\<cg_id>.png 静态图 + 缓慢推镜。

十一、已验证（2026-12-20 立绘重做后复测）
--------------------------------------------------------------------------
· 脚本加载与 18 张立绘全部命中：5 个角色 × 各阶段 set_look 后 _tex 均非空；
  小满 set_look 设到 2/3/4 会被夹回 1。
· 逐层脱衣：凌霜点衣服 0→1→2→3，第 4/5 次停在 3；「全部穿好」回到 0；
  小满点两次停在 1 并提示“再掀就不合适啦”，穿回 +1 被夹在 1。
· 点击分区：互动界面虚拟坐标下 head/chest/clothes/legs 四点命中正确。
· 窗口截图核对：主界面（AI 立绘+属性栏）、道侣图鉴 4 张卡片、互动界面凌霜 4 档、
  小满 1 档、桌宠模式（300×360，四角 alpha=0，圆角卡片无背景残留）。
· 动效核对（2026-12-20 追加）：互动界面间隔 0.9 秒截两帧，立绘区域 285120 像素里
  83681 个灰度差 >8（29%），差异分布在整张立绘（头/发/肩/衣摆同步），左侧面板与
  背景零变化；着色器编译无报错，主界面立绘 is_processing=true。
· 双修多页流程核对（2026-12-20 追加）：自动跑完凌霜 / 白芷（走了第二个分支）/ 沧澜 /
  小满四段：每页文本行数 = 可见行数（无溢出），选项页按钮数正确，结算页包含
  +8 报告，点「继续」后 cg 关闭且 dual_done=true、好感 80→88；小满仍走旧单屏。
· 双修动态 CG 核对（2026-12-20 追加）：四段对话开场 cg_flip_on=true，0.55 秒内帧号
  9→22/23（≈24fps）推进正常；相隔 0.65 秒截两帧，上部 CG 区分别有 39.8% / 48.9% /
  28.4% / 47.2% 像素灰度差 >9（画面确在动）；每页底部「◈ 动作细节」与结算页「◈ 余韵」
  均已显示，加行后正文行数仍 ≤ 可见行数；点「继续」后 cg 隐藏、视频状态复位。
· 体位差分图全 POV 重出后复测（2026-12-21 第三次）：窗口自动化跑 3 个角色：脱两件 + 点「入」后
  pose_img.visible=true，贴图依次为 standing / lap / cowgirl（res://art/pose/<id>_<pose>.png 均加载）；
  「全部穿好」后 visible=false；「离开」后舞台关闭；18 张贴图 import 0 报错；无头 smoke 0 error。


十二、已知限制
--------------------------------------------------------------------------
· 立绘是单张网格变形做的“呼吸 + 摇曳”动效，不是 Live2D：没有眨眼、口型、头发单独
  摆动；情绪只有叠加小特效，脸不会变。图鉴卡片强制静止（animate=false）。
· 生图模型不接受完全裸露，所以第 3 档做成「薄纱寝衣」而不是一丝不挂；
  且生图重绘会有轻微差异（人物构图基本一致，细节可能微差）。
· 小满只做 1 层换装（见 MAX_UND）；她的双修剧情也只保留单屏含蓄写法，没有扩写露骨段落。
· 双修是“动态 CG（4.4 秒无声循环）+ 分页文字 + 选项 + 每页一行动作细节”；
  动态画面是生图视频的拥抱/依偎/抬手/尾巴摆动级别，不随文字阶段切换画面，
  也没有露骨动作视频、差分 CG、配音或 BGM（生图视频模型不接受露骨内容，且带音轨的原片已静音不用）。
· 每位角色 1 段双修剧情、1 张 CG（1 段视频）；无多周目差分 / BGM。
· 体位差分图（3 女主 × 6 体位，全 POV）内部一致：同一角色 6 张共用种子 + 同一套角色提示词 +
  暖光，发色/瞳型/头饰/肤色/体型统一；男主只在“你”的视角里露手臂、躯干或后脑勺，不露脸不露发。
  但它仍是二次元插画风，与 art\char 的厚涂原立绘不是同一笔触；且全部是“已入”之后的画面，
  站立相拥/怀抱坐姿 2 张抽送细节露得少，白芷/沧澜的胸围比设定写的偏大。
· 桌宠模式里角色固定为当前焦点道侣（幽姬会映射为凌霜），AI 聊天只用于桌宠。

十三、双修互动舞台（可互动人物，2026-12-20 夜新增）
--------------------------------------------------------------------------
入口：① 首次双修：剧情页最后一页点「进入双修互动 ▸」；② 已结契后：
在「♥ 互动」界面点「双修互动」重温（不加好感）。
界面：左边是可点击的 AI 立绘（同一套 art\char 四档衣装 + 网格呼吸/摇曳动效，
背景隐约透出双修 CG）；右边是控制面板。
· 动作 9 种：摸头 / 摸胸 / 摸腿 / 摸秘处 / 吻 / 舔 / 扣 / 入 / 双穴。
  直接点立绘也行：头=吻、胸口=摸胸、腿=摸腿、衣服=脱一层。
  衣装门槛：摸/吻随时；摸秘处、舔要褪外袍（≥1）；扣、入要脱到中衣（≥2）；
  双穴要寝衣（3）且本场先「入」过一次。不满足时按钮置灰，提示缺什么。
· 快感条：初始 26，各动作 +4~+19；满 100 触发高潮（白闪、爱心爆散、
  高潮台词与语音、快感回到 32、短暂冷却），可反复触发，次数记在状态栏。
· 抽送 5 档（面板「抽送」一行：停 / 慢 / 稳 / 快 / 狂）：点「入」自动切「稳」，
  点「双穴」自动切「快」；节拍 = 该体位基础每分钟 72~120 下 × 档位 0.82~1.42 倍。
  每拍全身顶动一下、快感 +0.35~+1.1，并随机播一条短娇喘（moan_0~3，1.6~5.5 秒，
  播完才换下一条，不叠在一起），立绘周围飘「啊…/好深…/嗯啊…」粉字；
  攒 8~14 拍偏插一句荤话/求饶（dirty，字幕 + 语音）。台词语音播放时不插喘声。
· 潮红/震屏：快感越高，脸颊 4 层粉红柔光、额头 3 道汗、整张立绘蒙粉红热雾；
  抽送时舞台整体轻震，高潮瞬间剧震 + 白闪 + 光圈扩散 + 爱心/光点爆散。
· 体位 6 式（◀ ▶ 切换）：站立相拥 / 怀抱坐姿 / 跨坐骑乘 / 侧卧缠绵 / 俯身背入 /
  仰卧抬腿。2026-12-21 起左侧是**真正的体位差分图**（art\pose\{角色}_{standing|lap|cowgirl|
  side|doggy|missionary}.png，3 角色 × 6 式 = 18 张，本地 ComfyUI NoobAI-XL 生成，
  896×1344，全 POV，同一角色 6 张同种子同人设）：脱到中衣（und≥2）并点过「入」之后，立绘换成对应体位插画，点 ◀ ▶ 立刻换图；
  换上的图仍跟着抽送节拍整张缩放/轻摆/顶动，和潮红/震屏/粒子叠在一起。
  未「入」或穿回正装时仍是最初的 Char2D 立绘（那阶段靠取景缩放/平移/镜像/倾斜，
  节奏同为每分钟 72~120 下）；前戏是轻晃 + 爱心/水滴粒子。
· 动作细节：每次动作底部显示一行「◈ 动作：…」（如“扶着腰一寸寸顶进去，停一停，
  再整根没入”）；表情随动作切到害羞，高潮切开心。
· 语音（57 条，每人 19 条）：凌霜 / 白芷 / 沧澜 各 19 条，对应 voice\dual\<id>\<cat>_<i>.wav
  （24kHz 单声道，1.6~9 秒），由本机 D:\Qwen3TTS 的 Qwen3-TTS VoiceDesign 合成 +
  ffmpeg 后期重制。类别：kiss 吻×2、touch 摸×2、lick 舔×2、finger 扣×2、enter 入×1、
  double 双穴×1、climax 高潮×2、dirty 荤话×2、moan 娇喘×4、idle 空闲×1。
  · 音色：凌霜 vd06 清冷仙子 / 白芷 vd11 妖娆媚音 / 沧澜 vd03 高冷御姐；2026-12-21 给
    D:\Qwen3TTS\tts_server.py 补了 +h1 被爱抚轻喘、+h2 被进入的娇喘、+h3 高潮失控、
    +h4 只剩呻吟 四个带喘后缀（备份 tts_server.py.bak-erotic）；enter/dirty 用 +h2，
    double/climax 用 +h3，moan 0~3 用 +h1/+h2/+h2/+h3。
  · 后期（tools\remaster_voice.py，统一滤镜）：去首尾静音 → 提速（台词 1.06~1.10 倍、
    娇喘 1.45 倍）→ rubberband 微升调 → 低切 85Hz / 180Hz 加厚 / 3kHz 提亮 → 压缩 →
    30/56ms 短混响 → 限幅 → loudnorm 到 -12 LUFS；成品平均音量约 -11~-17 dB（旧版约 -20~-27 dB）。
  · 台词表 scripts\dual_lines.gd（57 条）；重出流程：
    起 D:\Qwen3TTS\venv2\Scripts\python.exe tts_server.py（127.0.0.1:9880，等“服务就绪”）
    → 跑 tools\gen_voice_erotic.py（写 dual_lines.gd，缺的 _vraw\<id>\<cat>_<i>.wav 才合成，
    已存在就跳过）→ 关服务 → 跑 tools\remaster_voice.py（_vraw 优先、voice\dual_v1_bak 兜底，
    写出 voice\dual）→ Godot --headless --import。
    `_vraw\` 的 30 条原始合成保留（有 .gdignore 不导入）；旧语音源在 `voice\dual_v1_bak\`。
    只有改名/加条时注意删 `voice\dual\<id>\` 里同名的旧 .wav.import 让 Godot 重导。
· 结束：点「结束 · 结同心契」走原结算（余韵 CG + 好感 +8 +8 报告）；「跳过」同效；
  重温模式按钮是「离开」，不加好感、不改存档。
· 小满不进互动舞台（仍走原单屏含蓄剧情 + 动态 CG），也没有她的语音。
· 已知取舍：体位差分图只覆盖 3 位可上舞台的角色（凌霜/白芷/沧澜）× 6 式，没有按
  衣装档位/表情再分图（图里都是全裸的体位）；未「入」的前戏阶段仍是原立绘动效。
  图是本地 SDXL(NoobAI) 生成的二次元插画：同角色 6 张之间脸/肤色/发饰一致，全 POV 所以男主
  不露脸；但仍与 art\char 的厚涂立绘笔触不同。语音为本地 TTS + 后期，能听出是合成的；
  没有呼吸底噪、水声、BGM；语音播放时新语音会打断旧的。

十四、体位差分图（2026-12-21 加；同日两轮返工，现为第三版）
--------------------------------------------------------------------------
现状：18 张 = 3 女主（凌霜/白芷/沧澜）× 6 体位（standing/lap/cowgirl/side/doggy/missionary），
      全部 POV（第一人称“你”的视角），同一角色 6 张同种子（12346，沧澜站姿 12372）+ 同角色提示词
      + 暖光，脸、肤色、发色、发饰、体型一致；男主不露脸。
      工具：python tools\gen_pose_art.py all（重出全部 18 张，写 art\pose\<id>_<pose>.png）
            python tools\gen_pose_art.py one <角色> <体位>
            python tools\gen_pose_art.py dry

为什么这样（三轮踩坑）：
  ① 第一版（832×1216，3 人+体位靠 IPAdapter 参考原立绘）→ IPAdapter 把图染成荧光青/洋红且丢 1boy；
     纯提示词能出图但同图男女发色互换（银发安到男主头上）、肤色/体型各画各的 → 不合格。
  ② 第二版（896×1344，STYLE 厚涂+细长眼、NEG 排 moe/chibi/大眼/圆脸、强制女主发色权重、
     男主 human male+发色）→ 脸更成熟、发色对了，但仍是 4 张第三人称带男主、2 张 POV 混排：
     男主脸/发色/年龄不统一，女主肤色从白到粉到橘、胸围忽大忽小 → 仍不合格。
  ③ 第三版（本版）——从根上拆掉不统一的来源：
     - 全 POV：六个体位全部改成 “1girl, solo focus, pov, ...”，男主只是镜头/手臂/躯干/后脑勺，
       不画脸不发色 → “男主不统一”无对象。
     - 同种子 + 同完整提示词段：同一角色 6 张共用 seed=12346，角色段（发色/瞳色/发型/发饰/肤色/体型/
       场景/灯光）逐字相同，只换体位段 → 脸、肤色、发饰、体型一致。
       （种子的坑：凌霜 12345 整套发梢发青、戴金冠；换 12346 整套银白+蓝发带；沧澜 12346 发束/
        胸型稳，但 standing 反复出现白色小贴片/巨手/畸形，试 12359/12370/12371/12372 后取 12372。）
     - 暖光统一：三人的场景全部改暖（warm candlelight / golden lantern glow / warm pearl lamp light
       + “warm color palette”），肤色锁 “fair skin, porcelain skin” → 不再冷蓝发灰或橘黄。
     - 体型统一：凌霜 (medium breasts:1.1) + 负向 large/huge/gigantic breasts；
       白芷/沧澜 large breasts 但负向 huge/gigantic/hyper breasts，仍偏丰满但波动小了。
     - standing 专用提示词：
       凌霜：pov, standing, facing viewer, hug, arms around viewer's neck, lifted, legs wrapped...
       白芷/沧澜：pov, standing, full body, standing on floor, standing sex, facing viewer, hug,
                 arms around viewer's neck, one leg lifted...（沧澜加 straight blue dragon horns,
                 long blue dragon horns，否则角形卷曲不一致）
  ④ 确认不可用的两条路（别再浪费时间）：
     - IPAdapter（ip-adapter-plus_sdxl_vit-h + CLIP-ViT-H）：干净 RGB 方形裁切参考图、
       weight 0.25~0.55、linear/style transfer/ease out、V only/K+V、参考图换成生成的 anchor 图
       全部试过——低权重 0.25~0.35 能出图但整体染蓝/红/荧光色；0.5+ 直接爆色。
     - img2img：之前 360×360 测出彩色雪花噪点是分辨率太小（SDXL 离域）；896×1344 下
       VAEEncode→KSampler denoise 0.30/0.40/0.50 完全可用（正常出图、无噪点）。
       但跨体位重绘需要 denoise≥0.6，脸照样变 → 对“同人跨 6 体位”没帮助，没用。

生成参数：NoobAI-XL-v1.0，896×1344，30 步，CFG 5.0，euler_ancestral + normal，约 15 秒/张；
  ComfyUI 启动：cd /d D:\ComfyUI && venv\Scripts\python.exe main.py --listen 127.0.0.1 --port 8188 --disable-dynamic-vram
  （纯文生图不依赖 VAE/动态显存开关；本机实测加 --disable-dynamic-vram 稳）。
  出图后：D:\tools\godot\Godot_v4.8-stable_win64_console.exe --headless --path E:\Games\HeHuanZong --import

显示规则：scripts\dual_play.gd 的 _update_pose_visual()：enter_count>0 且 und>=2 时显示
  pose_img（TextureRect，STRETCH_KEEP_ASPECT_COVERED 铺满 476×640 舞台）；
  _strip/_dress_all/_pose_step/_do_action 都会调用它；换图不阻挡鼠标，底下的 Char2D
  还在接点击（头=吻/胸/腿/衣服）。

本轮复测：3 角色窗口自动化（脱两件 + 点「入」→ standing/lap/cowgirl 依次加载可见 →
  「全部穿好」隐藏 → 「离开」舞台关闭）；18 张 import 0 报错；无头 smoke 0 error。
预览：预览\体位差分\{凌霜,白芷,沧澜}_六体位.jpg（每角色 6 张总览）；
  20~23 号截图为更新后的游戏内画面。


────────────────────────────────────────────────────────────────────────
十五、女主分层抠图（背景 / 人物 分离 · 2026-12-21）
────────────────────────────────────────────────────────────────────────
把全部 41 张含女主的图拆成两张：人物层 + 背景层。

一、产出位置（原图保留不动；art\cut 共 82 张 PNG，约 151MB）
  art\cut\char\<名字>_fg.png / _bg.png   18 张立绘（864×1184：凌霜/白芷/沧澜/幽姬各 4 档 + 小满 2 档）
  art\cut\pose\<名字>_fg.png / _bg.png   18 张体位差分（896×1344：凌霜/白芷/沧澜 × 6 体位）
  art\cut\full\<名字>_fg.png / _bg.png    5 张高清全身（1728×2368：art\<名字>.png 的 2 倍图）
  * _fg.png：RGBA，人物单独一层，背景全透明（边缘去掉了原背景色，贴任何底色不起蓝边）
  * _bg.png：RGB，床/房间/景色完整背景，人物已抹掉重绘

二、预览
  1) 预览\抠图\层分离预览.html —— 交互式：顶部切「立绘 / 体位差分 / 高清」，
     每张卡点「原图 / 背景 / 人物（棋盘格透明底）/ 叠放」四档查看。
  2) 预览\抠图\总览_立绘.jpg / 总览_体位.jpg / 总览_高清.jpg —— 每张图左背景、右人物（棋盘格）对照。

三、做法（工具：tools\cutout_chars.py）
  1) 人物蒙版：char 用 BiRefNet（D:////ComfyUI////models////background_removal////BiRefNet，
     通用轮廓最干净）；pose 用 BiRefNet-matting（同样目录 BiRefNet-matting，会少把床单/枕头吞进人物）。
     纯 BiRefNet 有 3 处已知误判，脚本里已做定点修正：
       - pose\canglan_doggy：右侧铺在枕头上的大团黑发被判成背景 → SAM 点提示补回
         （SAM 权重 D:////ComfyUI////models////sams////sam_vit_b_01ec64.pth，需 segment_anything 包）。
       - pose\canglan_missionary：头后两个枕头被吞进人物 → SAM 分出枕头（膨胀 5px）减掉，
         再清掉左右两块白边（SUB_RECT）。
       - 其余由 matting 模型处理的体位图（如 baizhi_side 的枕头、baizhi_missionary 的床单角）
         已不再被吞进人物。
     兼容/依赖：ComfyUI venv 里补装了 timm 1.0.32 与 segment_anything（纯 Python 解到 site-packages）。
  2) 背景重绘：用 ComfyUI（127.0.0.1:8188，NoobAI-XL-v1.0）按角色提示词重绘人物所在区域。
     本轮定案的工作流是「LaMa 预填 + SDXL 精修」：
       ① 先用 LaMa（D:////ComfyUI////models////background_removal////big-lama////lama.pt，TorchScript）
          把洞补成平滑底色（不留人形）；
       ② 再把预填图 VAEEncode → SetLatentNoiseMask(洞) → KSampler denoise=1.0（28 步，CFG 5.5，
          euler_ancestral + normal，种子 424242，baizhi_standing 用 12346）精修成细节背景；
       ③ 合成时洞外用回原图像素（GaussianBlur 4 羽化），所以人物以外的原背景原样保留。
     不再用旧的「VAEEncodeForInpaint 填 0.5 灰 + 直接采样」：洞大时洞的形状会印进背景
     （人形灰影 / 人形白光走廊）。小满提示词改为「竹林 + 石径 + 远处亭子」；白芷体位提示词去掉
     「hanging lantern」；沧澜/白芷/凌霜体位背景走 v2 后床、被、灯、窗帘更完整。
  3) 人物边缘去背景色：F=(C-(1-α)B)/α，只用估计背景 B（即上面的 _bg 图）在软边（0.02<α<0.98）
     区间反解，硬边不动；所以就算把 _fg 贴到纯色/新背景上也没有原场景染色。
  4) 高清层 full：直接由 char\<名字>_0 的 alpha 与 _bg 放大 2 倍，洞外再贴回 1728 原图像素，
     保证 5 张高清图与对应立绘是同一套蒙版/背景。

四、重跑 / 改图
  起 ComfyUI：D:////ComfyUI////venv////Scripts////python.exe D:////ComfyUI////main.py --listen 127.0.0.1 --port 8188 --disable-dynamic-vram
  重跑合成与预览（不用 ComfyUI）：D:////ComfyUI////venv////Scripts////python.exe tools\cutout_chars.py post
  全量重做：同上运行 tools\cutout_chars.py all（需上面两个模型目录都在）
  缓存目录：tools\_cut_work\<group>\ 存 alpha / mask / pre / gen（约 70MB）；删掉对应文件
  即强制重算该阶段（例如删 pose\canglan_doggy.* 就重抠+重绘这张）。
  注意：BiRefNet/SAM 与 ComfyUI 同卡，脚本在 mask 阶段结束后会主动清显存；LaMa 预填在
  inpaint 前一次性跑完再释放——若把 LaMa/大模型留在显存里跑 ComfyUI，采样会退到 3~5 秒/步。

五、验证
  - 41×2 张文件齐全；层分离预览.html 为自包含单文件（内嵌缩略图 data URI，约 5.7MB，双击可离线打开）。
  - 41 张人物层逐张铺到品红底复查：无床单/枕头/背景大块残留；canglan_doggy 右侧长发已补全；
    canglan_missionary 枕头已去除；canglan_lap 的青色披布与尾/腰布相连，保留为人物服饰层。
  - 41 个背景逐张看总览：均为完整场景，无人物剪影。（canglan_missionary 右下深蓝床布、
    角色身上高光小光球等为原画/服饰元素，保留。）
  - 注：这套分层素材目前只落在 art\cut 与 预览\抠图，没有改动 Godot 场景/脚本；
    若要让游戏内用「新背景 + 人物层」叠放（比如换背景/桌宠），告诉一声即可接入。


────────────────────────────────────────────────────────────────────────
十六、v4.5 代码评审修复（外部模型静态审计 → 逐条核对后修复 · 2026-12-21 下午）
────────────────────────────────────────────────────────────────────────
外部评审报告列出 P0×5、P1×11、P2×12 组。逐条核对源码后，确认并修复了下列项
（备份在 scripts.bak-before-review\；无头回归测试 72 项全过；实窗口截图复验通过）。

一、P0（崩溃 / 核心失效）
  1. 炼丹答错必崩（mini_alchemy.gd）：_confirm() 错题分支先 selected=[] 再按 0..5 赋下标越界。
     改为 selected.fill(false)；_setup_round() 改用有界重试（先按目标凑出 2~3 味有效组合，
     6 格药材名从 9 种里随机取 6 种，不再只出 HERBS[0..5]，也不再把差值全堆到第一味出 24）。
  2. 主界面进度条（main.gd）：Bar 的 value/maxv/color 加 setter 自动 queue_redraw()，
     StyleBoxFlat 缓存复用不再每次重绘 new；妖丹线索条保存引用 mystery_bar，
     _refresh_all() 里同步 value（maxv=6），不再永久停在 0。
  3. 存读档事件去重失效（game_state.gd）：seen_nights / seen_explore 统一用 str(idx) 键，
     JSON 读写一致；from_dict 兜底非 Dictionary 字段、裁剪 day/ap/stats/aff/mystery、
     undress 按 Char2D.max_und(c) 裁剪（小满上限 1）、log_lines 非数组兜底。
  4. 抽送节拍不刷新 UI（dual_play.gd）：_on_beat() 加愉悦后立即 _refresh_ui()，
     _climax() 末尾也 _refresh_ui()；挂机推进时愉悦条/顶部字幕实时更新。
  5. 导出 / 判空兼容：char2d._update_tex 改用 ResourceLoader.exists；
     _load_ai_cfg 先读 exe 同级 api_config.json 再回退 res://，判空并校验 Dictionary；
     _open_saves 读档面板对 FileAccess.open 判空；AI 回包解析校验 choices/message 类型。

二、P1（逻辑 / 状态机 / 兼容）
  · DUAL 分支汇合：data.gd 给 8 个无 opts 的分支页加页级 "next"
    （凌霜页 1/2→3；白芷页 1/2→3、页 4/5→6；沧澜页 1/2→3），
    main._dual_open_page() 优先读 pg["next"]；两条支线不再顺播串页。
  · dual_play：_dress_all() 调 _stop_pump()（挡位归 0 / 节拍清零 / 停喘息）；
    未满足 und≥2 且 enter≥1 时加速档禁用、_set_pump 被拒；_say() 恢复 say_name 为角色名；
    初始高亮按钮改为「停」（pump_level 初始 0）；重温模式隐藏「跳过互动」；
    差分图显示时立绘 mouse_filter=IGNORE（点击不再穿透到被缩放/翻转的立绘）。
  · main._char_dress() 表情改用 _base_expr(id)（修正写反）；
    refresh_char_view 裁剪层数并区分按钮文案（未结契 / 仅剧情 / 不可用）；
    NOTIFICATION_WM_CLOSE_REQUEST 保底存自动档；退出桌宠无条件恢复 saved position（支持负坐标副屏）；
    进入桌宠前释放 dual_play；桌宠拖拽中鼠标左键已松则自动解除拖拽；_open_sub 置顶。
  · 动态 CG：图集从 10×1（8960×512，超 8192 纹理上限风险）无损重排为 5×2（4480×1024），
    tools/repack_cg_strips.py 可双向转换（已 --import）；_flip_set_frame 按 10 帧/卷索引，
    缓存环形保留前后卷（末卷预取 strip_00），循环接缝不再重新 load。
  · char2d.gd 重写绘制：网格立绘拆到子节点 MeshView（只它挂着色器材质），
    本节点不挂 material，特效与悬浮提示不再被顶点着色器扭曲；
    命中判定按绘制真实变换逆推（贴图宽高比 / 旋转 / 缩放 / 呼吸位移），
    热区改为 头 / 心口 / 衣服（y252..348）/ 腿（y348..436）互不重叠；_process 不可见时跳过重绘。
  · AI 聊天（main.gd）：新 _extract_ai_text() —— 成对 think 标签剥离；只有开标签（被 max_tokens
    截断）整段丢弃走兜底台词；只剥已知标签，不再吞普通以 < 开头的台词；
    api_config.json 与默认 max_tokens 180→512。
  · 其它：事件背景关键字补「落难」→ bg_cave；子面板 sub_content 高度 512→540（图鉴底部提示不再被裁）；
    detail_lbl 12px + 超长省略；飘字居中偏移 -40；mini_skip 构造位置重复修正；
    mini_dodge clip_contents=true、删死常量 HIT_R；mini_memory 用成员 fail_at 取代 set_meta。

三、P2（性能 / 工具链）
  · FxLayer 无粒子且无热雾/闪烁/光环时空转停止重绘；dual_play 震屏只抖舞台不再抖右侧面板；
    节拍推进 delta 钳位 0.05；差分图缩放去掉 +0.010*pose_idx 的体位递进；start() 停 voice、
    清 _pose_tex 与粒子；_open_sub 等小项。
  · 4 个语音脚本 ROOT 改为按脚本位置推算（不再硬编码 E://Games//HeHuanZong）；
    remaster_voice.py：ffmpeg 走 FFMPEG 环境变量 → PATH → 旧路径，自动建目标目录，
    失败删 .tmp.wav；跳过孤立的 v1 enter_1.wav；gen_voice_qwen.py TRANS 查表不再吞掉 def_suf。
    build_dual_tts.py 是 v1 生成器：不带 --force 直接退出，防止覆盖 v2 dual_lines.gd。
    gen_pose_art.py：默认 cfg 5.2，参数校验，raise_for_status，with 写文件，重跑前旧图留 .bak。
    cutout_chars.py：LaMa 整批只加载一次；do_post/inpaint 缺缓存先判并跳过；inpaint 轮询遇网络
    抖动重试；make_sheet 空分组保护；内嵌 JSON 转义 </；open 改 with。
  · 启动游戏.cmd 用 GBK + 单反斜杠路径并提示缺 Godot 时改路径；本机路径写成可改的 GODOT 变量。
  · 帮助弹窗/角色面板提示/注释里过时文案（代码绘制矢量角色、4 种结局、4 档名称）已同步。

四、验证方式
  · 无头回归（临时脚本，跑完已删）：GameState 存读畸形兜底 / 炼丹 80 轮生成 + 20 次错答 /
    记忆判负 / Bar 与 mystery_bar / 表情 / 按钮文案 / AI 文本清洗 / DUAL 三条线两条支路汇合 /
    CG 5×2 帧区域与环形缓存 / Char2D 五类命中 / 双修舞台穿回停抽送、入后差分图、_say 恢复说话人、
    节拍刷新与高潮 —— 72 项全 PASS。
  · 真窗口（RTX 3080 GL Compatibility）截主界面与双修舞台各一张核对渲染正常后删除。

五、未做（评审 P2 里属中长期重构，留待后续）
  · main.gd 拆分（save_manager / pet_controller / cg_player / char_view / event_dialog）；
  · dual_play 的 POSE_NAMES / POSE_IDS / POSES / POSE_DESC 合并为字典数组；
  · 20 个事件逐条补显式 "bg"（现仍靠标题关键字映射，已含「落难」）；
  · 差分图显示时暂停底层 portrait 的变换更新（现只停其点击）；桌宠 tap 未单独落盘（关窗/退出/换日会存）。


────────────────────────────────────────────────────────────────────────
十七、合并外部「修复版」（E:\夸克\合欢宗_源码与文档合集_修复版.md · 2026-12-21 下午）
────────────────────────────────────────────────────────────────────────
来源：另一个模型拿旧版合集（评审修复之前）改出的 v4.5-fixed。它没有第十六节已做的
72 项修复（没有 _extract_ai_text / mystery_bar / 5x2 CG 图集 / str 键存档 / 炼丹越界修复
等），整文件替换会把那些回退掉。所以只把「它确实新增、且当前没有」的项逐条核对后并入当前工程。

一、已采纳并入（回归 32 项 PASS；实窗口截图核对正常）
  1) 存档原子写：新增 scripts\save_service.gd
     · slot_path / write_json / read_json。write_json：先写 <slot>.tmp → 把现有正式档复制成
       <slot>.bak → remove 正式档 → rename .tmp 为正式档；rename 失败自动把 .bak 改回去。
     · main.gd：新增 const SaveService，_slot_path 委托；_save_slot 改原子写（失败 toast）；
       _try_load 正式档读不出 Dictionary 时自动回退 <slot>.bak；_open_saves 用同一读取并
       把 .bak 也算「有档可读」（显示读取按钮）。read_json 用 JSON.new().parse()，坏档只
       返回 null，不在控制台喷 ERROR。
     · game_state.from_dict：v != 1 时 push_warning（to_dict 本来就写 "v": 1）。
  2) dual_play.gd：
     · _sync_gates() 作唯一收口：_process 每帧、_do_action 后、_strip 后都校验
       _can_pump()（und>=2 且 enter_count>0）；不满足就 _stop_pump()（停档/归零节拍/
       停喘息/重置荤话间隔）。保留上轮的 _set_pump 拒绝与档位按钮禁用。
     · 差分图激活时把底层立绘 portrait.visible=false 隐藏（之前只是屏蔽点击）；
       _update_pose_transform 在 pose_img.visible 时提前 return，只做差分图自己的
       轻摆/顶动，不再叠 POSES 的立绘回退取景；隐藏后恢复立绘显示与点击。
     · _climax：beats_total 清零；详情首句改 (climax_count - 1) % size，
       第一次高潮取第 1 条（原来 1 % 3 = 第 2 条，差一格）。
  3) data.gd：白芷第 3 页（index 2）开头改中性桥接
     「她从柜上端起那杯温着的药酒，呷了一口，又凑过来，就着你的唇渡给你。酒液是暖的，入了喉却烧起来。」
     两条分支汇进来都读得通；上轮加的 next 汇合（第2页→3、第5/6页→6）保持。
  4) tools：
     · gen_voice_erotic.py：加 EXPECTED_COUNTS（kiss2/touch2/lick2/finger2/idle1/enter1/
       double1/climax2/dirty2/moan4）与 _validate_counts（写台词表前强校验）；--validate
       校验 57 条 wav 是否齐全（本机实测：voice validate: 57 lines, missing 0）；--force
       重生成；HHZ_TTS_URL 环境变量。
     · build_dual_tts.py：v1 正式退役——默认只写 _tts\batch_v1.jsonl 与
       scripts\dual_lines_v1.gd，绝不碰 scripts\dual_lines.gd 与 _tts\batch.jsonl；
       仅显式 --legacy 才写旧路径；参考音色目录用 INDEXTTS_REF_DIR 环境变量。
       （比上轮「--force 后覆盖 dual_lines.gd」更安全，已替换该逻辑。）
     · gen_voice_qwen.py：加守卫（需 --legacy / --test / --force-v1，否则提示正式真源是
       gen_voice_erotic.py 并退出）；HHZ_TTS_URL；_tts\batch.jsonl 不存在时退回 batch_v1.jsonl。
     · gen_pose_art.py：HHZ_CKPT 环境变量选底模；写图改 先写 .tmp 再 os.replace（原子替换）。
     · cutout_chars.py：COMFYUI_ROOT / COMFYUI_URL / HHZ_CKPT 环境变量；--force（重算
       mask、prefill、inpaint，即使缓存存在）；可选 HHZ_CUTOUT_CACHE_TAG（如设 v2 即换成
       <名>.alpha.v2.png 等一套新文件名，默认空=沿用现有缓存命名，不会让 70MB 缓存失效）。
     · remaster_voice.py：ffmpeg 查找兼容 FFMPEG_EXE（原已支持 FFMPEG 与 PATH）。
  5) 小整理：scripts.bak-before-review / scripts.bak-before-polish / voice\dual_v1_bak 加
     .gdignore，Godot 不再为旧备份报 UID 重复警告。

二、核对后没采纳的（它基于旧文件，采纳会丢上轮修复）
  · char2d.gd：它只把 legs 判定挪到 clothes 之前；当前是重写版（MeshView 子节点单独挂
    着色器 + 命中按真实绘制变换逆推 + 新热区 头/心口/衣服 y252-348/腿 y348-436），不动。
  · mini_alchemy.gd / mini_memory.gd / mini_dodge.gd / game_state.gd 的键归一化等：它没改，
    当前保留上轮版本（炼丹越界、记忆 fail_at、str 键等都在）。
  · main.gd 其余部分（Bar/mystery_bar/CG 5x2/AI 解析/窗口与桌宠等）：它没改到或仍是旧法，
    只并入存档三函数 + 头部 const。
  · dual_play 上轮的差分图缩放 pz 去掉了 +0.010*pose_idx 递进，本轮沿用。

三、验证方式（本轮）
  · 6 个 Python 工具 py_compile 通过；gen_voice_erotic.py --validate --lines 输出 57 lines / missing 0；
    build_dual_tts.py 输出 rows 42 + dual_lines_v1.gd；gen_voice_qwen.py 不带 --legacy 直接退出。
  · Godot --import：0 ERROR / 0 SCRIPT ERROR；无头 --quit-after 60 帧 smoke：0 error。
  · 无头回归（临时脚本，跑完已删）32 项全 PASS：原子写两次生成 .bak、手写坏档后 _try_load
    从 .bak 读回第 5 天、空档返回 false、from_dict 畸形字段兜底 + 版本警告、白芷页文本/next、
    门槛收口（_sync_gates 停档 / 未入拒绝切档 / 满足后生效）、差分图显示时立绘隐藏且不再
    叠加取景、穿回正装停抽送并恢复立绘显示/点击、高潮首句与第二次、节拍计数清零、
    AI think 清洗、Bar/mystery_bar、CG 5x2/106 帧。
  · 真窗口（RTX 3080）截双修舞台（差分图激活）一张：差分图铺满舞台、无空边，核对后已删。
  · 存档目录测试前备份、测试后原样恢复；测试写出的 mgmerge 存档位已删。

四、回退说明
  · scripts.bak-before-review\ 是更早的基线（第十六节修复之前），不含本轮合并。
  · 只撤「存档原子写」：删 scripts\save_service.gd，把 main.gd 的 _slot_path/_save_slot/
    _try_load/_open_saves 改回 FileAccess 直写即可（其余改动不依赖它）。
  · 只撤「差分图隐藏立绘」：_update_pose_visual 里去掉 portrait.visible 两行、还原 mouse_filter
    写法；_update_pose_transform 删掉 pose_img.visible 的提前 return 段。
  · 其余为单点改动，文件里搜索 _sync_gates / beats_total = 0 / (climax_count - 1) 即定位。
