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
  起 ComfyUI：D:/ComfyUI/venv////Scripts////python.exe D:////ComfyUI////main.py --listen 127.0.0.1 --port 8188 --disable-dynamic-vram
  重跑合成与预览（不用 ComfyUI）：D:/ComfyUI/venv////Scripts////python.exe tools\cutout_chars.py post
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
    gen_pose_art.py：默认 cfg 5.0（v6.4 由 5.2 对齐回基线 5.0），参数校验，raise_for_status，with 写文件，重跑前旧图留 .bak。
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

十八、v4.6 深度打磨（按用户评审报告：架构 / 分层 / 音频 / 数值 / 内容 · 2026-12-21 晚）

一、main.gd 拆分（1985 行 → 472 行，纯协调层）
  · scripts\ui_kit.gd      公共样式：sb / panel / label / button / style_btn / bar + Bar、BgLayer 两个内嵌类。
  · scripts\main_ui.gd     静态方法，接收 host：build / refresh（含 progress_hint 动态提示）/ open_dlg / close_dlg /
                           add_opt / show_pages / show_result / confirm / open_sub / close_sub。
  · scripts\flow.gd        RefCounted，host=main：开局、事件、小游戏、拜访、双修分页、秘境、入夜、结局、_secret_whisper()。
  · scripts\screens.gd     RefCounted，host=main：存档/读档/图鉴/玩法说明/重开/清档。
  · scripts\cg_view.gd     Control：整屏 CG + 动态帧序列（原 main 的 _flip_* 全部迁入）。
  · scripts\char_view.gd   Control：♥ 道侣互动全屏页（分层背景 + 换装 + 热区）。
  · scripts\pet_mode.gd    Control：桌宠窗口 / 拖动 / 菜单 / AI 聊天的 HTTPRequest 全部迁入。
  · main.gd 只保留：st / focus / tex_cache、UI 节点引用、_ready 组装、_process（toast / mood 计时）、
    _char_part_action / _char_dress / _base_expr / _bg_for_title / _get_tex、各模块薄转发函数。
  · 外部对接变化：dual_play.start(host, id, replay) 的宿主由 main 传入；DualPlay 访问 main.st / main.audio。
  · 改流程看 flow.gd；改界面看 main_ui.gd；改存档/图鉴看 screens.gd；改桌宠看 pet_mode.gd。

二、分层抠图接入（art\cut）
  · char2d.gd：新增 use_cutout（默认 false）与 static cut_bg_path(id, und)；use_cutout=true 时读
    art\cut\char\<id>_<und>_fg.png（透明人物层，坐标与原图一致，热区不变）。
  · 主界面：main_ui.build 在 Char2D 下加 portrait_bg（TextureRect 251.6×344.7 @ (21.2,28.7)），
    main.gd 的 _refresh_portrait_bg(id, und) 跟着角色/衣装切换 bg；frame.clip_contents 裁圆角。
  · ♥ 互动页：char_view.gd 增加 layer_bg（392.4×537.8 @ (107.8,101.1)），与 art 人物层对齐。
  · 桌宠：pet_mode.gd 增加 backdrop（148.9×204 @ (75.6,92)），加圆角 shader（BG_SHADER，radius 0.07）
    让桌面透明窗口里仍是一张圆角小卡；portrait.use_cutout=true。
  · 双修舞台：char_bg（背景层，覆盖整个 stage）+ portrait 用 fg；进入「入」后 pose_img 用
    art\cut\pose\<id>_<pose>_fg.png，pose_bg 用同目录 _bg.png；背景层只做 5% 视差/呼吸，人物层做顶动。
  · 缺图兜底：fg 缺失回退 art\char\...；pose 缺失回退 art\pose\...；bg 缺失则该背景层隐藏。

三、音频总控（scripts\audio_director.gd + audio\）
  · 素材全部程序化合成：tools\gen_audio.py（numpy + wave，44.1kHz/16-bit/mono；固定公式可重生成）：
    bgm_main.wav 30s（D 羽调古筝拨弦 + 暖垫）、bgm_dual.wav 32s（低频暖垫 + 心跳 + 慢旋律）、
    breath_loop.wav 8s（两轮呼吸带通噪声）、sfx_thrust_soft/hard.wav（撞击+水声）、sfx_climax.wav（1.4s 低频+闪光）。
    循环素材用环形写入（尾部绕回开头），AudioStreamWAV 设 LOOP_FORWARD，loop_end=时长×mix_rate。
  · 主界面：main._ready 创建 AudioDirector 并 play_main()；双修入口 flow._open_dual_play → audio.play_dual()；
    舞台结束 _on_dual_play_finished → audio.leave_dual() 回主 BGM。
  · 双修舞台：每帧 set_dual_intensity(arousal/100) 控制呼吸底噪音量（-36dB→-15dB）；
    _on_beat() 播 thrust(pump_level)（3/4 档用 hard 版）；_climax() 播 climax()。
  · 静音：main._unhandled_input 监听 M 键 → audio.toggle()（只关 BGM/底噪/音效，不影响语音）。
  · 导入：首次运行执行 --headless --import 生成 6 个 .wav.import。

四、数值与内容
  · 双修数值：AROUSAL_START 18.0（原 26）、AROUSAL_CLIMAX 26.0（原 32）；动作 gain 下调为
    3 / 5.5 / 4.5 / 8 / 5.5 / 8.5 / 10.5 / 12 / 15（原 4/7/6/10/7/11/13/15/19）；
    抽送每拍 add 0.28 / 0.45 / 0.68 / 0.95（原 0.35/0.55/0.80/1.10）。
  · 狂档风险：_climax 时若 pump_level>=4 → 过载：_stop_pump()，cd=2.2（普通 0.8），详情追加「狂档过载」。
  · 结契后拜访：data.gd 新增 POST_DUAL_VISITS（每人 2 条，选项 aff 4/6 + 判定属性 60/68 给 bonus 3）；
    game_state.use_visit() 在 dual_done[id]=true 时优先走该池（cnt % size 轮换），无则回原 VISITS。
  · 隐藏结局引导：main_ui.progress_hint(st) 在左侧「妖丹线索」下方显示实时条件/缺口；
    flow._secret_whisper() 每 3 天夜里以「【幽姬的轻笑】」写入日志；玩法说明新增完整阈值与 M 键提示。
  · 帮助面板：文本压缩为单换行 + 字号 13 + 行距 4，按钮挪到 y486，避免溢出。

五、前戏差分（art\pose\*_prelude.png）
  · tools\gen_pose_art.py 新增 prelude 模式：build_prelude(cid, seed) 复用角色 tags/背景/负面词，
    正向追加「loose inner robe / open robe / bare shoulders / close hug / foreplay / no penetration」等。
  · 种子：linshuang=12350（12346 会出第二名女性，已弃）、baizhi=12346、canglan=12372；
    命令：python tools\gen_pose_art.py prelude            # 3 张全出
          python tools\gen_pose_art.py prelude canglan     # 单出一张
  · 接入：dual_play._update_pose_visual 在 enter_count==0 且 und>=2 时显示 <id>_prelude.png；
    enter 后切回 POV 差分 fg+bg；全部穿回后回到分层立绘。

六、验证记录（本轮）
  · tools\gen_audio.py 生成 6 个 wav；gen_pose_art.py prelude 生成 3 张 png；均 py_compile 通过。
  · Godot --headless --import：新音频/前戏图 0 ERROR。
  · 临时无头回归 _t_full.gd（跑完已删）56 项全 PASS：
    main 行数 <600、主界面/互动/桌宠分层贴图、cut 资产齐全、音频加载与开关、开场翻页、存档往返、
    结契后拜访池、双休舞台音频切换、初始 18、前戏图显示、入后 pose fg+bg、狂档过载停抽 cd>2.1、
    穿回恢复背景层、结束后释放并回主 BGM、隐藏提示/幽姬低语各条件、结局 4 级优先级、桌宠进入/退出。
  · 真窗口（RTX 3080）截图核对后已删：主界面分层、♥ 互动分层、玩法说明不溢出、双修跨坐分层舞台、桌宠圆角卡。
  · 测试产生的 %APPDATA%\HeHuanZong30\save_*.json* 已清理；ComfyUI 8188 已停。

七、回退说明
  · v4.5 基线是 git 提交 04d9df4（E:\Games\HeHuanZong，分支 main）；
    整轮回退：git -C E:/Games/HeHuanZong checkout 04d9df4 -- scripts art/pose audio tools README.md README_使用说明.txt
    （art/pose/*_prelude.png、audio/、新脚本需一并手动删/恢复；.new 文件不在旧提交里）。
  · 只关分层：char2d.use_cutout=false 且删 main_ui 的 portrait_bg/layer_bg/backdrop 叠放即可退回原图路径。
  · 只关音频：main._ready 不创建 AudioDirector（或 M 键静音）；舞台代码会判空跳过。
  · 只退数值：dual_play 顶部 AROUSAL_START/AROUSAL_CLIMAX 与 ACTIONS/gain、PUMP_LEVELS/add 改回原值。


================================================================================
十九、v4.7 凌霜 Live2D 式参数模型（2026-12-21；贴片部分已于 v4.8 弃用，见第二十二节）
================================================================================
一、为什么不是 Cubism 的 .moc3
  · 本机 C://Program Files\Live2D Cubism 5.3 是 GUI 编辑器：导入 PSD → 手工拉网格/加旋转变形器/绑参数/做
    关键帧/导出 .moc3，没有可脚本化的命令行；模型文件是闭源格式，无法由代码直接生成。
  · 所以本轮用 Godot 原生把 Live2D 的核心机制（分层 + 参数 + 变形场 + 物理 + 表情贴片）完整重做，
    先让角色在游戏里真正动起来；素材侧的重绘贴片以后也可作为进 Cubism 手工绑骨的底稿。
二、五官贴片（art\live2d\linshuang\<und>\，und=0..3）
  · 7 种 × 4 套衣装 = 28 张全画布 864×1184 RGBA；RGB 为重绘内容，alpha 就是羽化遮罩（运行时按权重叠在底图上）：
      eyes_half  半睁（睡眼/含情，害羞、撩拨、喘息用）      eyes_closed 闭眼（眨眼、睡着、高潮）
      eyes_smile 笑眼（开心、摸头）                        mouth_half  微张（轻喘/欲言）
      mouth_open 张开（说话/喘息）                          mouth_wide  大张（高潮/急促）
      mouth_smile 抿嘴微笑
  · 生成：tools\gen_live2d_patches.py（D:/ComfyUI/venv 的 python，需本机 ComfyUI 8188 + NoobAI-XL-v1.0）。
      流程：裁脸区 (340,250)-(580,470) 240×220 → Lanczos 放大 1024×936 → VAEEncode → SetLatentNoiseMask
            （dpmpp_2m + karras，28~30 步，denoise 0.72~0.88，CFG 4.8~5.2，种子固定）→ VAEDecode →
            缩回 240×220 → 按羽化遮罩贴回 864×1184。
      锚点：EYE_L(431.5,300.5,27,14.5) EYE_R(504.5,306,25.5,14.5) MOUTH(461.5,369.5,25,15)
            （四套衣装同种子 12346，五官位置差 ≤1.5px，共用锚点）；羽化：眼 2.2 / 嘴 3.0px。
      关键坑：ComfyUI LoadImage 的 MASK 输出是 1-alpha（透明处=1），上传遮罩图必须写反相 alpha，
              否则会把「整张脸以外」全部重绘、眼睛反而不动（已在脚本内修正并验证）。
      种子槽位：SEED_PICK 固定人工挑图的偏移（0 嘴半 s1、0 嘴大 s1、1 嘴半 s3、1 嘴开 s0、1 嘴大 s1、
                2 嘴半 s2、2 嘴开 s0、2 嘴大 s3、3 嘴半 s3、3 嘴大 s2），其余 s0；重跑可复现。
      命令（工程根）：D:/ComfyUI/venv/Scripts/python.exe tools\gen_live2d_patches.py linshuang all
                      ... --only eyes_closed,mouth_open --cand --seeds 3   （候选图到 _l2d_probe\cand 不落盘）
      踩过并放弃的：细眉遮罩重绘（brows_angry / brows_worried）在 8~10px 细带上会把眉毛和发丝抹糊，全部弃用；
                    嘴部提示词含 wet/glossy 易出白色高光斑，改「inside of mouth visible / natural lips」后稳定。
  · 导入：新增 PNG 后执行 Godot --headless --import（本次 0 ERROR，生成 .import）。
三、运行时（scripts\live2d_model.gd + scripts\shaders\）
  · 结构：Live2DModel(Node) 持有一个 864×1184 透明 SubViewport，四层全画布 TextureRect：
      base   (l2d_base.gdshader)  底图 art/cut/char/linshuang_<und>_fg.png + 视线偏移
      eyes   (l2d_patch.gdshader) 贴片 eyes_half / eyes_closed / eyes_smile 三权重混合
      mouth  (l2d_patch.gdshader) 贴片 mouth_half / mouth_open / mouth_wide / mouth_smile 四权重混合
      fx     (l2d_fx.gdshader)    程序化腮红渐变+斜线、眼眶泪光+滑落泪珠、太阳穴汗珠（SDF，随时间循环）
    可见性门控：宿主 is_visible_in_tree() 为假或角色不支持时 render_target_update_mode=DISABLED，零开销。
  · 刚性整卡变换（l2d_common.gdshaderinc，固定 864×1184 坐标系，四层共用同一组参数保证严格对齐）：
      u_shift(x,y)：整卡平移；u_rot：绕下摆支点 (432,1140) 旋转；u_scale：整体缩放；u_pivot：支点。
      逆映射 p' = pivot + scale·R(rot)·(p−pivot) + shift，底图 / 贴片 / 腮红泪汗用同一个 l2d_warp，
      不做任何局部网格扭曲。注意：v4.7 初版曾用「头部椭圆扭曲 + 胸腔局部缩放 + 24 块局部网格弹簧」，
      实际观感五官 / 发髻 / 剑被拉歪（用户反馈"都变形了"），v4.7.1 已整体删除，改为只做整卡刚性运动。
      u_gaze：只在虹膜羽化掩膜（u_eye_l/u_eye_r 椭圆）内采样偏移（±2.4 / ±1.8px），睫毛与眼睑轮廓不动。
  · 参数与表情（EXPR 表）：idle / happy / shy / angry / sad / sleep / tease / moan（游戏现用 idle·happy·shy，
    其余在参数台与接口可用）。眼睑权重：e≥0.55→w_half=(1-e)/0.45；e<0.55→w_half=e/0.55,w_closed=1-e/0.55；
    smile 优先并挤压其余权重。口型：0→half(0.33)→open(0.66)→wide(1.0) 线性分段 + mouth_smile 混合。
    眨眼：CD 2.2~5.4s，持续 0.17s（0.32 闭合 / 0.08 保持 / 0.60 睁开），16% 概率 0.13s 后再眨一次；
    仅当睁眼目标≥0.86 且非笑眼时触发。口型：set_talking(0..1) 驱动 0.16+0.62·talk+0.10·talk·sin(27t)，0.16s
    无调用后衰减；set_arousal(0..1)：腮红 +0.30、泪 +0.18、汗 +0.22、微张嘴 +0.28、呼吸速率 +0.9。
  · 参数映射（_push_uniforms）：
      sx = 8·ang_x + 10·body_x + 1.4·wind·sin(0.61t)
      sy = 5·ang_y − 2.6·(breath−0.5) − 4.5·bounce + 0.8·wind·sin(0.43t+1.1)
      rot(°) = 1.5·ang_z + 0.5·ang_y + 1.8·body_z + 0.5·body_x + 0.7·bounce + 0.30·wind·sin(0.77t)
      scale = 1 + 0.008·(breath−0.5) + 0.0015·wind·sin(0.45t+0.6)
      ang_x/y/z、body_x/z 仍由 鼠标跟随 + 表情 bias + 轻微自动漂移平滑得到；观感是整卡轻移 / 轻摆，
      不是头部 3D 转头（单层人物图做不到不扭曲的转头，需分部件抠图后才能加）。
  · 回弹：点击 / 切装 / 切表情 → _bounce_v += 5~15（set_bounce），弹簧 k=150、c=10.5（ζ≈0.43，约 2Hz），
    _bounce 钳 ±1.6，映射为整卡轻跃 4.5px + 0.7° 轻点头；set_wind(0..1.5) 只调整呼吸式轻摆幅度。
  · 对 Char2D 的接口（char2d.gd）：use_live2d（默认 true）+ _sync_live()；_draw() 在模型激活时走 _draw_live()：
    将 ViewportTexture 按 864:1184 等比铺进 360×440 设计框，_last_xf 同步供点击热区逆推；expr 改为带 setter
    自动同步 set_expr；_gui_input 鼠标移动换算 look_target、点击 set_bounce、MOUSE_EXIT 归零；
    新增 Char2D.set_talking(v) / set_arousal(v) 转发给模型（其他角色无 Live2D 自动忽略）。
  · 场景接入：主界面角色卡、♥ 互动页、桌宠、双修舞台、图鉴都通过 Char2D 自动获得；dual_play._process 每帧
    传 heat=arousal/100 给 set_arousal，voice/moan_player.playing 时用 0.55+0.35·sin(21t)·sin(7.3t) 驱动口型，
    start() 里归零；结束时随舞台释放；pose 差分图盖住立绘时 portrait.visible=false，SubViewport 自动停更。
四、参数台（l2d_preview.gd + l2d_preview.tscn，独立场景）
  · 运行：Godot_v4.8-stable_win64_console.exe --path E://Games//HeHuanZong res://l2d_preview.tscn
  · 左侧 480×658 展示模型（背景用 art/cut/char/linshuang_<und>_bg.png）；右侧：4 衣装 / 8 表情 /
    「自动眨眼」「微风」勾选 / 「回到预设」「滑块归零」/ 15 个滑块（头部 3 轴、身体 2 轴、呼吸、眼睛睁开、
    笑眼、张嘴、微笑、腮红、泪光、汗珠、视线 XY）；拖任意滑块进入手动模式；点表情回到预设；鼠标移到
    人物上 = 头部 + 视线跟随；Esc 退出。
五、验证记录（本轮）
  · ComfyUI 局部生成：测试 9 种 → 弃眉毛 → 7 种 × 4 套 = 28 张；发现问题逐项重出（mouth_half/wide 在 1/2/3
    号衣装的白色高光斑、2 号 mouth_open、3 号 mouth_half），最终 28 张逐套对照通过。
  · Godot --headless --import 0 ERROR；真实窗口（RTX 3080，OpenGL 3.3）逐项截图：模型参数全分辨率 864×1184
    实际输出 24 帧（idle / shy / happy / moan / 眼 0.8·0.55·0.3·0、笑眼、嘴 0.3·0.6·0.9、微笑、头 x±、y+、
    歪头 ±、身体 x/z、呼吸、视线 ±、腮红泪汗），人工核对无裂缝/穿帮，腮红与泪汗第一版过重已调淡；
    真游戏窗口抓图：主界面角色卡、♥ 互动页（正装/素白中衣/摸头→笑眼+腮红+爱心）、双修舞台（开心/热感）、
    桌宠圆角卡、图鉴卡片全部正常；预览场景无上限约 1900 FPS（关 vsync 测试），实际开销可忽略。
  · 临时脚本/原始帧/截图/_l2d_probe 全部清理，测试存档已清，ComfyUI 已停。
六、回退与扩展
  · 一键关闭：scripts/char2d.gd 把 use_live2d 设 false（或 Live2DModel.supports 返回 false），所有角色立即
    回到原来的网格着色器立绘；art/live2d、scripts/shaders、live2d_model.gd、l2d_preview.* 可整体删除。
  · 换回机制：char2d._draw_live 只在 _live_active 时接管；non-凌霜角色 100% 走旧路径（本次未改其逻辑）。
  · 扩到白芷/沧澜/小满/幽姬：同管线——gen_live2d_patches.py 的锚点/表情提示词按角色微调（尤其兽耳/龙角/
    发色），运行时把锚点/EXPR 提成每角色配置；整卡刚性动作对所有角色通用，无需逐角色改物理。
  · 口型升级方向：当前来自语音播放与正弦包络，后续可用 AudioEffectSpectrumAnalyzer / 离线能量包络驱动。
  · 真正 .moc3：需在 Cubism Editor 里按部件拆 PSD（眼白/瞳孔/睫毛/嘴/发束/衣装分层并补遮挡）后手工绑骨；
    本轮未做（GUI 不可脚本化），现有贴片可作为表情层参考。

================================================================================
二十、v4.7.1 修正：取消局部网格变形，改为整卡刚性动作（2026-12-21）
================================================================================
· 起因：v4.7 录屏里出现明显变形——头部椭圆位移场把脸/眼/鼻拉歪，24 块弹簧把发髻、长马尾、袖口、
  剑穗甩成"果冻"，切表情/转动时五官局部扭曲。用户反馈"都变形了"。
· 修复：
  1) l2d_common.gdshaderinc 重写为刚性相似变换（u_shift / u_rot / u_scale / u_pivot），删除 u_head /
     u_body / u_breath / u_feature_off / u_locks / u_lock_mv；l2d_base / l2d_patch / l2d_fx 统一用 l2d_warp。
  2) live2d_model.gd：删除 LOCK_DEFS 24 块弹簧、_lk_* 物理数组、_vel_h/_vel_b 惯性；保留整卡平移 /
     旋转 / 呼吸缩放；_update_physics 改为单一 bounce 弹簧；set_bounce 做轻跃回弹；视线幅度降为
     ±2.4 / 1.8px；EXPR 表情表、眨眼、口型、氛围逻辑不变。
  3) l2d_fx.gdshader：腮红 0.30→0.24、斜线 0.20→0.13、泪光 0.62→0.52、高光 0.60→0.50、汗珠 0.58→0.46。
  4) l2d_preview.gd 提示文案同步；15 个滑块照旧可用（角度 / 身体 / 呼吸现在映射到整卡刚性动作）。
· 验证：9 组全分辨率参数（含极限 angle_x/y/z=±1、body_x/z=±1、gaze=±1）渲染核对：五官 / 眼睑 / 嘴 /
  耳坠 / 剑 / 发丝像素形状与底图完全一致，只发生整卡位移 / 轻转 / 缩放；无序曲、无裂缝、无拉丝。
  重录 18s 展示并逐帧抽查通过（旧文件已删，见第二十一节的新文件名）。

================================================================================
二十一、v4.7.2 贴片权重纯态化 + 动作展示重录（2026-12-21）
================================================================================
· 起因：v4.7.1 后用户反馈"重做也一样"。检查高清成片发现：整卡已无像素扭曲，但五官贴片权重
  仍是长区间线性混合——睁眼↔半睁、半睁↔闭眼、微张↔张开↔大张之间长时间 50/50 叠图，
  会叠出双瞳/双唇/重牙（说话与表情切换时最明显，像脸糊了/变形）；happy 等切换也有一瞬叠影。
· 修复（scripts/live2d_model.gd）：
  1) 新增 static _band(v, lo, hi)（smoothstep）。眼睛权重改为：
     w_closed = 1 - band(e,0.30,0.42)；w_half = (1 - band(e,0.78,0.88)) * (1 - w_closed)；
     e≥0.88 纯睁眼、0.42≤e≤0.78 纯半睁、e≤0.30 纯闭眼，仅在 0.10 宽窄带过一帧。
  2) 嘴部改为四档纯态：s0=band(m,0.02,0.08)、s1=band(m,0.30,0.36)、s2=band(m,0.63,0.69)；
     w_half=s0·(1-s1)、w_open=s1·(1-s2)、w_wide=s2；微笑 msm=band(0.35,0.65)。
  3) 表情平滑加快：eye 26→30、smile 9→16、mouth 15→20、msmile 10→16，穿过窄带只需 1~2 帧。
  4) EXPR.moan 的 mouth 0.72→0.60，常态高潮口型用更自然的 mouth_open，超大张嘴只在语音驱动
     峰值或参数台手动时出现。
  5) 说明：EXPR.angry 的 eye=0.90 现映射为纯睁眼底图（上一版 0.90 会混入 22% 半睁导致眼神发灰）。
· 验证：8 个 EXPR 预设 864×1184 高分辨率重渲（_chk4/sheet_expr2）— 眼神/眉/嘴单层清晰无双影；
  说话段连续 16 帧口部特写逐帧检查（_talk_check）— 每帧为单一嘴型，仅 1~2 帧过渡无重唇；
  重录 449 帧 17.9s，编码为 预览/凌霜Live2D/5_动作展示_修正版.mp4 与 5_动作展示_修正版.gif
  （旧 4_动作展示* 已删除，避免播放器/预览缓存旧画面）。临时脚本/帧/检查图/_chk3/_chk4 已清理。

================================================================================
二十二、v4.8 素颜统一版：整批删除 AI 换眼/换嘴贴片，五官 100% 用原画（2026-12-21）
================================================================================
· 起因：用户反馈「怎么这么丑 / 眼睛都不一样不协调 / bug 还多」。逐张高清核对后确认问题都在贴片：
  1) eyes_half：四套衣装眼神发灰/发棕（原画是亮蓝），左右眼不对称（左眼半睁右眼近乎一条缝），
     贴片本身还带一颗白色泪滴——导致 shy/tease/moan/sad 眼神变样、angry 也莫名带泪。
  2) eyes_smile：0/1/2 号衣装左右眼形状、眼影浓度、高光不一致；1 号像闪光贴纸。
  3) eyes_closed：0 号左眼肿、右眼几乎看不到睫毛，眨眼/闭眼不协调。
  4) mouth_half / mouth_open / mouth_wide：2 号衣装出现白色矩形牙块、嘴唇歪；3 号 half 档畸形。
  5) 四套衣装原画本身眼型/眼妆就略有差别（同种子仍不完全一致），跨衣装共用同一套贴片锚点进一步放大不协调。
  结论：单张立绘做 AI 局部重绘贴片这条路，稳定性和一致性都不可用；再修也是补丁摞补丁，全部撤掉。
· 改动：
  1) 删除 art/live2d/ 全部 28 张贴片（.import 一并移除）、scripts/shaders/l2d_patch.gdshader、
     tools/gen_live2d_patches.py；导出/缓存不再带这些资源。
  2) scripts/live2d_model.gd 重写为 v4.8：SubViewport 只剩 2 层——人物层（art/cut/char/linshuang_<und>_fg.png）
     + 情绪层（l2d_fx.gdshader：腮红/泪光/汗珠）。没有眼睛层、嘴层、没有眨眼/口型贴片。
  3) 表情表 EXPR（只用姿态/视线/氛围，不替换任何五官像素）：
     idle  / happy(抬头视线、笑弧靠原画、腮红0.42、呼吸1.15、身体轻倾0.10)
     shy   (视线偏开-0.32/低头0.26、腮红0.88、泪0.14、侧倾-0.12、呼吸1.25)
     angry (俯视-0.08、侧倾0.18、腮红0.30、汗0.10、呼吸1.30)
     sad   (低头0.36、侧倾-0.16、泪0.75、呼吸1.05)   tease(腮红0.65、泪0.15、汗0.10、呼吸1.40)
     moan  (腮红0.95、泪0.50、汗0.50、呼吸1.85、微仰-0.20)   sleep 已删除（原画不能闭眼，不再假装睡）
  4) set_talking(0~1) 不再换嘴型：改为轻微点头（rot += talk·sin(8.6t)·0.42°、sy += talk·sin(8.6t)·0.9px）
     + 呼吸加快（p_breath_speed += 0.35·talk）；双修舞台语音驱动照旧调用。
  5) 视线偏移缩减为 ±2.2 / ±1.5px（只动虹膜羽化区）；回弹/整卡刚性变换沿用 v4.7.1；
     视觉活动只剩：呼吸缩放 ±0.45%、整卡轻移/轻转、点击轻跃、腮红泪汗、视线、说话点头。
  6) l2d_preview.gd 重写：4 衣装 / 7 表情（去掉 sleep）/ 12 滑块（左右、俯仰、歪头、身体左右/侧倾、
     呼吸、腮红、泪光、汗珠、视线 X/Y、说话点头）+ 微风勾选 + 回到预设/滑块归零；不再有自动眨眼、
     眼睛/嘴贴片滑块。
· 验证：
  · Godot --headless --import：0 ERROR；live2d_model.gd / l2d_preview.gd --check-only 均通过。
  · 7 个表情各渲染 864×1184 全分辨率（_chk5/sheet_expr）：全部使用同一双原画亮蓝眼，
    眼型/瞳孔/睫毛/嘴唇与原画逐像素相同，仅姿态、腮红、泪、汗不同——无发灰、无不对称、无双影。
  · 参数台实窗截图（_chk5/preview_ui）：4 衣装、7 表情、12 滑块布局正常无溢出。
  · 真实游戏窗口截图：主界面角色卡、♥ 互动页（摸头→开心，腮红+爱心）、双修舞台（热感）全部正常。
  · 重录 442 帧 / ~17.7s：预览/凌霜Live2D/6_动作展示_素颜版.mp4 与 .gif（旧 5_修正版* 已删除）；
    新静态对照：1_素颜表情对照.jpg、2_参数台界面.jpg（旧贴片对照图 1/2 已删，3 号全身图是原画仍保留）。
  · 临时脚本 / 帧 / 截图 / _chk5 / 测试存档全部清理，ComfyUI 未启动。
· 代价（如实说明）：不再有眨眼、闭眼、换嘴型、笑眼；表情差异比以前克制。换来的是五官永远和原画一致、
  不崩不花。若以后要真正的表情变化，正确路线不是 AI 重贴图，而是给凌霜补画分部件图（眼白/瞳孔/
  上下睫毛/眼睑皮肤/上唇/下唇/口腔/舌），再做局部变形或帧切换。
二十三、v4.9 动作协调版：整卡动作方向一致 / 节律统一 / 幅度收敛（2026-12-21）
· 用户反馈：「动作看着怎么这么不协调呢」。
· 根因（逐条对 v4.8 代码核算）：
  1) 反向抵消：鼠标向右时 sx=+9px，但 ang_z=-look_x*0.30、body_z=-look_x*0.22 让旋转朝反方向（头顶约 -7px），
     头部净位移只有约 +2px，而脚底（支点处）+16px —— 脚比头动得多，看起来像被拽着脚走；
  2) 支点在脚底 (432,1140) 且多路旋转直接相加（ang_z*1.6 + ang_y*0.5 + body_z*1.9 + body_x*0.5 +
     bounce*0.7 + wind），最大可到 3.5°+，绕 840px 长力臂甩出 → 头顶位移 50px+，整张立绘像硬纸板；
  3) 待机漂移用了 0.37 / 0.43 / 0.47 / 0.52 / 0.61 / 0.77 / 0.83 rad/s 七个互不相关的频率叠在平移与旋转上 → 无规律乱漂；
  4) 说话点头 talk*sin(t*8.6) 是 1.37Hz 的来回复摆，且相位用全局时间（按下瞬间可能从负相位起步）；
  5) 点击/切表情回弹带 bounce*0.7° 的斜向旋转而不是上下轻沉；低头 ang_y 还带 +0.5° 横偏。
· 改法（scripts/live2d_model.gd 重写动作层，对外接口与调用方均不变）：
  · 支点上移到衣摆着地处 PIVOT=(432,990)：sway 0.95° 时头顶约 15px、下摆约 2.5px（不滑）；
  · 幅度常量集中：M_SWAY_X=2.0 / M_SWAY_ROT=0.95° / M_BOB_Y=12 / M_TILT_ROT=1.6° / M_BODY_X=14 /
    M_BODY_ROTX=0.18° / M_BODY_Z=1.05° / M_BODY_SX=1.6 / M_BREATH_SC=0.011 / M_BOUNCE_Y=10 /
    M_BOUNCE_SC=0.008 / M_NOD_Y=9；
  · 每轴单一来源、方向一致：look_x → ang_x(sway) + gaze_x（同为 +），look_y → ang_y(bob) + gaze_y（同为 +），
    删除 -look_x / -look_y / body_x 的反向旋转项；自动模式 body_x = body_z = 0；
  · 表情 bias 保持原符号只做幅度适配；lean 改走 ang_z 歪头通道（M_TILT_ROT=1.6°）：
    happy 0.17 / shy -0.21 / angry 0.27 / sad -0.25 / tease 0.07 / moan 0；
  · 漂移全部锁在呼吸相位：drift_s = 0.24*sin(breath_phase*0.5)（8.4s 一个来回 = 呼吸半频）、
    drift_b = 0.05*sin(breath_phase*0.5 + 2.0)，由 set_wind / 微风勾选开关；
  · 说话/喘息点头：独立节拍 _nod_phase += dt*TAU*(1.35 + 0.55*arousal)，down = 0.5 - 0.5*cos(phase) 单向 0→1，
    sy += _nod_env*M_NOD_Y*down（最多下压 9px），不再有旋转与负相位抖动；
  · 点击回弹改垂直轻沉：sy += _bounce*10、sc -= _bounce*0.008，初速 9.0（点击 set_bounce）/ 2.4（切装切表情）；
  · l2d_common.gdshaderinc 默认 u_pivot 同步改 (432,990)；l2d_preview.gd 底部说明改新描述。
· 验证：
  · Godot --check-only：live2d_model.gd、l2d_preview.gd 均通过；
  · 实窗录 490 帧 / 19.6s（--fixed-fps 25，frame_post_draw 逐帧存 PNG；临时脚本 _rec_l2d 已删）；
  · 亮像素质心量测（1152×720 截屏像素，相对待机基准）：look_R 头 +2.07 / 脚 +0.72；look_L 头 -3.38 / 脚 -0.73；
    body_z+ 头 +3.79 / 脚 +0.22；body_z- 头 -6.61 / 脚 -0.41 —— 头在动、下摆几乎不动，方向一致；
  · 抽帧核对 look / tilt / talk 三段连续帧：点头为单向下压、无左右斜切；7 表情五官仍为原画同一双眼；
  · 交付：预览/凌霜Live2D/6_动作展示_协调版.mp4 与 .gif（旧 6_动作展示_素颜版.* 已删）。
· 局限与回退：整卡刚性变换无法只动头不带动身体；要「只歪头 / 只转头 / 只动肩」仍需给凌霜补画分部件
  （头发束、头颈分界、肩袖）。当前模型已按通道（sway / bob / tilt / body）拆好，补图后可直接接。
  v4.8 动作层备份：scripts.bak-before-v49_live2d_model.gd；预览脚本备份：scripts.bak-before-v49_l2d_preview.gd。
二十四、v5.0 自然动作版：按 Live2D Cubism / 迪士尼 12 原则重做动作层（2026-12-21）
· 用户反馈：「你是不是不会调啊 不行从网上学学呢」——v4.9 只修了几何一致性（方向不打架），动作仍是
  指数平滑逼近 + 单相位正弦，观感机械。v5.0 按公开资料重写动作层，对 char2d / dual_play / char_view /
  pet_mode 等调用方零改动（Live2DModel 对外接口不变）。
· 参考（网上核过）：
  1) Live2D Cubism SDK 手册 CubismBreath 默认参数：ParamAngleX 周期 6.5345 / ParamAngleY 3.5345 /
     ParamAngleZ 5.5345 / ParamBodyAngleX 15.5345 / ParamBreath 3.2345 —— 各轴周期错开、不锁同一相位；
  2) Cubism 物理调参经验：输入幅度收窄、先稳阻尼再谈幅度、避免多输入叠同一输出造成抖动；
  3) 迪士尼 12 原则（AnimSchool / sprite 教程）：follow-through & overlap（头晚 1~2 帧跟上、脚锚定）、
     ease-in-out、squash & stretch、非匀速 timing；
  4) 2D 待机常规：双脚在锚点上不动、只让上身/头动、布料头发最后跟。
· 改法（scripts/live2d_model.gd，v5.0）：
  · 新增内部类 class Spring（二阶阻尼弹簧：a = -2ζωv - ω²(x-t)），step 内按 ≤8ms 子步积分
    （n = ceil(dt/0.008)），保证 25fps 录屏与 60fps 实机的弹簧曲线一致、不为大 dt 砍掉峰值；
  · 通道与参数：sway ω=5.0 ζ=0.62；bob ω=5.5 ζ=0.70；tilt ω=3.8 ζ=0.55；body_x/z ω=3.0 ζ=0.80；
    gaze ω=16 ζ=0.85；预览滑块手动模式统一 ω=14 ζ=0.90（跟手、无回弹）；
  · 待机微动（乘 _wind，各轴独立周期）：sway 0.18·sin(2πt/6.53)；bob 0.10·sin(2πt/3.53+0.7)；
    tilt 0.14·sin(2πt/5.53+1.9)；body_x 0.10·sin(2πt/15.53+0.4)；
  · 呼吸（BREATH_PERIOD=3.6s，INHALE_FRAC=0.40）：_br_curve(ph) 三角相位 + cos 缓动 = 吸气 40% 周期、
    呼气 60%；再叠加 overlap 项 sy += (_br_curve(breath_phase-0.55)-0.5)·M_HEAD_LAG_Y(3.5px)
    —— 头比胸廓晚约 0.16s 跟上；
  · 视线两级：_look_x/_look_y 用 _sm(rate=9) 先走，头 sway/bob 走 ω=5 弹簧后到；随机跳视
    saccade：每 randf(2.6~5.2)s 在 ±0.28/±0.18（→ ±0.56/±0.25px）内换一次目标；
  · 说话/喘息：_nod_phase 累加 TAU·(1.55+0.50·arousal)，down=_br_curve(_nod_phase)（非对称下压），
    sy += env·9.0·down；另加次级轻摇 sx += env·1.4·sin(_nod_phase·0.5)；
  · 点击/切装回弹：弹簧 k=170 c=8.5（ω≈13, ζ≈0.33），初速 set_bounce 12.0·strength / 切装切表情 3.0；
    位移 sy += _bounce·10；squash & stretch：sc_y *= 1 - _bounce·0.014、sc_x *= 1 + _bounce·0.007；
  · scripts/shaders/l2d_common.gdshaderinc：uniform float u_scale → uniform vec2 u_scale（x/y 分开，
    逆映射除以 max(u_scale, vec2(0.2))）；默认 u_pivot (432,990) 不变。
· 验证：
  · --check-only 通过；实窗录 490 帧 / 19.6s（--fixed-fps 25，_rec_l2d 临时脚本已删；录制时
    root.gui_disable_input=true 防止系统鼠标误点按钮——上一轮曾出现录制中途衣装被点掉的假象）；
  · 质心量测（1152×720 像素，相对待机基准）：look_R 头 +2.99 / 脚 +1.26；look_L 头 -2.65 / 脚 -0.89；
    tilt± 头 ±6.9~7.1 / 脚 ±0.2；body 头 +4.03 / -6.73，脚 ≤0.51；
  · 点击回弹（t=2.2s）全身质心 y：401.44 → 403.30（下沉，f55）→ 400.99（回弹过冲，f62）→ 衰减回 401.9；
  · 抽帧核对：点击时下沉+回弹无变形；look/talk 段 10 连帧动作连续、方向一致、下摆稳定。
  · 交付：预览/凌霜Live2D/7_动作展示_自然版.mp4 与 .gif（旧 6_动作展示_协调版.* 已删）。
· 代价 / 回退：弹簧带过冲，表情切换/鼠标划动时头会有 1 次轻微回弹（刻意保留，幅度 6~9%）；
  squash & stretch 在回弹瞬间有 y 压 1.4%、x 扩 0.7% 的瞬时形变（保体积近似，静止时恒为等比）。
  v4.9 备份：scripts.bak-before-v50_live2d_model.gd、scripts.bak-before-v50_l2d_common.gdshaderinc。
二十五、v6.0 部件分层版：12 层骨骼 + 真眨眼 + 部件级表情（2026-12-21）
· 背景：用户看了路线 C 的 moc3 反馈「感觉效果不佳」——其原因一是 Editor 自动排版把 2048 层缩到 40% 且
  未绑 Deformer/参数（静态），二是整卡方案始终「只能整张动」。于是改用路线 C 拆好的 12 层直接驱动。
· 素材：tools/live2d_c/step4_parts.py → art/live2d_parts/linshuang_{0..3}/{01_body,02_sword,03_hair_back,
  04_face,05_brow_L,06_brow_R,07_eye_L,08_eye_R,09_mouth,10_hair_front,11_hand_L,12_hand_R}.png（1024×1403）。
  关键处理：① alpha 预乘后 INTER_AREA 缩到 1024（避免透明黑 RGB 混入）；② 距离变换把最近有效颜色填满
  alpha=0 区域（RGB bleed，否则 Godot 过滤出黑边）；③ 需互相压边的层（sword/hair_back/face/hair_front/
  双手）alpha 外扩 2px（5×5 椭圆）+ 高斯 0.55 羽化——两层各带半透明羽化边直接相接会叠出黑缝（实测 5539px 缺口）。
  眉/眼/嘴不扩（下面压着不透明的 04_face，扩了睫毛会变粗）。
· 代码：scripts/live2d_model.gd 重写为骨骼树（对外接口不变）：
  · body_bone（pivot 432,1040）：01_body + 垫底整图（art/cut/char/linshuang_<u>_fg.png，防错位露背景）；
    变换 = 重心平移 body_x*10px + 侧倾 body_z*1.10° + 呼吸缩放(1±0.0065/0.003) + 点击回弹(y+10*_bounce,
    sx+0.005, sy-0.012)。
  · sword_bone（挂 body 下，pivot 703,800）：弹簧 ω=4.5 ζ=0.42 跟踪 -(body_z*0.95+body_x*0.35)+微风。
  · hair_bone（pivot 330,150）：根跟随 head*0.70，旋转弹簧 ω=4.2 ζ=0.45 跟踪 ang_x*1.7+ang_z*0.8+微风 0.55°。
  · head_bone（pivot 452,425）：position=(ang_x*7 + 说话次级, ang_y*9 + 表情 head_dy + 点头 9*down + 呼吸
    overlap 3.5*lag)，rotation=ang_x*1.35°+ang_z*2.30°；子层 face/brows/eyes/mouth/hair_front/fx。
  · 五官：相对前发视差滑移 ang_x*2.2px；眉各自绕眉心旋转/平移（RIG_EXPR 表）；眼层绕眼心竖缩放
    = eye_sy(表情) * (1-0.94*_blink)；视线 = 眼层整体微移(±1.1/0.8px)；嘴纵缩放 mouth_sy*(1+0.16*_talk)。
  · 眨眼：_update_blink() 每 1.9~4.8s 一次（觉醒时更快），单次 0.24s：0→0.36 闭合 / 0.36→0.52 闭住 /
    0.52→1 睁开；预览台新增「闭眼（眨眼）」滑块（手动模式）。
  · 手：hand_l_bone / hand_r_bone 与身体同一变换（pivot 1040），在头骨之后绘制保证最上层。
  · fx（腮红/泪/汗）：挂 head_bone 内，材质 u_shift=0/u_rot=0/u_scale=1 → shader 画在画布坐标，
    随头骨整体变换，不再需要整卡 warp。
· 表情表 RIG_EXPR（眉 dy/rot、eye_sy、mouth_sy、head_dy）：
  idle 全 0/1；happy 眉-1.6px 外挑3° eye .86 mouth 1.07 头-1.5；shy 眉+0.5 内压2° eye .92；
  angry 眉+2.2 内下压8° eye .90 头+1.2；sad 眉内上挑8° eye .84 头+2.4；tease 右眉-2.2 eye .88 头-0.6；
  moan 眉-1.8 内挑4° eye .58 mouth 1.14 头-2.0。
· 验证：--check-only 通过；--headless --import 0 ERROR；预览/主场景无头启动无脚本错误；探针 21 状态
  （idle/ax±/az/ay±/body/breath±/blink .5&1/talk/7 表情/und1-3）渲染逐张核对：无黑缝、无露底、四套衣装正常；
  实窗录 500 帧 / 20s（--fixed-fps 25，_rec_rig 临时脚本已删）→ 9_部件版_动作展示.mp4(3.8MB)/gif(7.5MB)。
· 已知限制：① 没有闭眼/张口差分美术，眨眼=眼层竖向压扁（眼形是原画那双眼被压扁），嘴只能微缩放；
  ② 后发整束绕一个支点摆（未拆成多束）；③ 前发含发冠与鬓发同一层，只能微旋 ±0.95°；
  ④ 转头是头组绕颈根整体旋转+五官滑移，不是透视重绘——大幅转头会露馅，幅度已压在 1.35°+7px。
· 回退：v5.0 备份 scripts.bak-before-v60_live2d_model.gd、scripts.bak-before-v60_l2d_preview.gd。
二十六、v6.1：2.5D 流畅度 P0（char2d.gd）+ 审计报告落地（tests / requirements / 原子写 / gdignore）（2026-12-21）
· 依据：用户转来《合欢宗_2.5D角色流畅度优化方案.md》与《合欢宗_代码缺点审计报告.md》（后者基于旧 HEAD 04d9df4）。
· 2.5D P0（scripts/char2d.gd，只影响 白芷/小满/沧澜/幽姬 的网格着色器路径；凌霜走 live2d_model.gd 不受影响）：
  1) SHADER_CODE 重写：uniform time/move/amp/freq；呼吸 sin(tt*1.5) 只在胸口带 exp(-((UV.y-0.49)/0.14)^2) 横向
     0.007*br 张开 + 上半身轻抬 0.0032；脸部椭圆权重 (0.5,0.22)/(0.16,0.155) 把变形压到 0.35；主体慢弯
     0.005*sin(tt*0.9-UV.y*1.1)*up²；头顶发梢 0.0035*sin(...-0.55) 晚半拍；删除 h*2.4 / h*6.0 / UV.x*5.0 三项。
  2) GDScript：新增 _click_t/_move_amt；_ready 改 set_process(true)；_process 每帧 t+=min(dt,0.05)，
     _move_amt 指数趋近 (1-exp(-3dt))，animate 关掉后平滑归位并在完全静止时停止重绘；
     点击只记 _click_t=t（不再 _press/_wob 硬切）；_draw 删掉 bob/双频旋转/abs(sin)，改脚底锚定：
     breathe_y=1+0.003*sin(1.5t+phase)*amp（happy 加 sin²*1.0%），rot=sin(0.9t+phase)*0.004*amp+click_rot，
     click_rot=sin(15ct)e^{-4ct}*0.018，click_scale=1+0.03(1-e^{-16ct})e^{-3ct}；th=DH*s*click_scale*breathe_y，
     pivot=(中线, bottom_y)。_draw_mesh 传 time/move/phase/amp/freq。
  3) CHAR_PARAMS：linshuang 0.80/1.00、baizhi 1.15/1.00、xiaoman 1.30/1.08、canglan 1.00/0.94、youji 1.00/0.92。
  4) art/char 18 张 + art/pose 21 张 .import 设 mipmaps/generate=true（其中 14 个原为 false 已改，余下本就 true）。
  5) 实测（白芷 360x440，绿幕底，60fps 360 帧）：idle 脚底 y 位移 0.0px、头顶 1px、头区质心 x 3.19px；
     点击 底 0px、宽 322→331(+2.8%)→t=3.1s 回到 321；happy 底 0px；animate=false 后宽 323→321 平滑无跳变。
     关键帧实拍：预览/2.5D优化_白芷动效关键帧.jpg。
· 审计报告处置：
  · 已修（本轮）：tests/run_tests.gd 入库（104 项全 PASS，tests/README.md 列对照表；tests/run_tests.cmd 一键跑）；
    tools/requirements.txt；repack_cg_strips.py 原子写；art/live2d_src/.gdignore（192MB 离线分层源不再导入）。
  · 已修（前几轮，报告基于旧提交未反映）：main.gd 已拆为 main(486)/main_ui/flow/ui_kit/screens/cg_view/char_view/pet_mode/
    save_service/audio_director 等；存档原子写；语音 v2 单真源 57 条校验；动态 CG 5×2。
  · 校正：报告建议 art/cut/ 加 .gdignore —— 当前运行时仍引用 art/cut/char/*_fg|_bg.png 与 art/cut/pose/*.png，
    不能整目录忽略；只对真离线的 art/live2d_src/ 加了 .gdignore。
  · 仍待办：dual_play 体位四平行数组合并+POSE_IDS 与 Python 共源；FLIP_*/热区像素魔数配置化；事件显式 bg（实测 0/30，
    全走 _bg_for_title 标题映射）；CHARS.art 死字段；export_presets.cfg/图标/LICENSE/.gitattributes；v1 备份残留 .import
    与 scripts/dual_lines_v1.gd；直下标统一 .get；cutout_chars post 缺缓存防御；图片导入压缩档位实测。
· 回退：scripts.bak-before-v61_char2d.gd（v6.0 char2d）。
二十七、v6.2 任务单第 1 步（P0）核对 + 补齐两处缺失本地补丁（2026-12-21）
· 依据《给DS_合欢宗下一步任务单.md》第 0/1 步。现场与任务单描述的差异：
  1) 任务单说本地应有两处未提交补丁，实际工作区都没有：
     a) 启动游戏.cmd 与 HEAD 一致，仍是字面 /r/n 换行（set GODOT 那行后面接 /r/nif not exist，把后续整行拼坏），
        路径写成双斜杠、无 GODOT_EXE 支持。→ 已按任务单重建：GBK + CRLF、单反斜杠 D:\tools\godot\Godot_v4.8-stable_win64.exe、
        增加 if defined GODOT_EXE set GODOT=%GODOT_EXE%、缺失时中文提示并以 1 退出；把 start 换 echo 干跑验证输出
        WOULD_START "D:\tools\godot\Godot_v4.8-stable_win64.exe" --path ...（rc=0）。
     b) README_使用说明.txt 第 314 行仍写 CFG 5.0。→ 已改 CFG 5.2（与 tools/gen_pose_art.py 默认 cfg=5.2 一致；CRLF 保持）。
  2) 任务单第 1 步的 P0 改动已在上一轮 v6.1 落到 scripts/char2d.gd 与 39 个 .import，本轮只对齐两处精度：
     - 脸部椭圆中心 (UV.y - 0.22) → (UV.y - 0.218)（设计中心 180,96 → 96/440 = 0.218）；
     - 呼吸纵向轻抬一项补乘 rigid（脸部变形整体 ×0.35，之前只有横向呼吸与主体弯乘了 rigid）。
     逐项核对在位：uniform time/move/amp/freq（无全局 TIME）、无 h*6.0 / UV.x*5.0 两条高频、胸口高斯呼吸
     0.007@1.5、主体慢弯 0.005*sin(tt*0.9-UV.y*1.1)*up²、头顶滞后 0.0035（-0.55rad）、脚底锚定
     bottom_y = _oy + DH*_s、呼吸缩放 1+0.003*sin(t*1.5+phase)*move、旋转 0.004rad、happy sin²*0.010、
     点击 sin(ct*15)*exp(-ct*4)*0.018 / 1+0.03*(1-exp(-ct*16))*exp(-ct*3)、_click_t/_move_amt、t+=minf(delta,0.05)、
     _ready set_process(true)、_draw_mesh 传 time/move；art/char 18 + art/pose 21 张 .import 均 mipmaps/generate=true。
· 复测（Godot 4.8 stable，实窗 + 无头）：
  - --check-only --script res://scripts/char2d.gd 通过；--headless --import ERROR 0；
  - tests/run_tests.gd → === 结果：PASS 104 / FAIL 0 ===（rc=0）。
  - 探针（白芷 360×440，绿幕底，60fps 446 帧 / 7.4s；另跑 30fps 224 帧；时间线 0-2.0 待机 / 2.00 起每 0.15s 连点 3 次 /
    4.0 happy / 5.2 回 idle / 6.0 animate=false 淡出 / 7.4 停）：
    · 脚底：bbox 底边恒为 y=439.0，全程 range 0.00px（60/30fps 相同）；脚底 12 行质心 y 波动 0.17px（取整噪声）；
    · 待机 0.3-1.95s：头顶 range 1.00px = 0.23% 身高（身高 439px，限值 1.5%）；bbox 顶被卡边截在 y=0（立绘满 440 画布）；
      宽度 range 4px（含旋转/取整）；头区顶 25 行质心 x 摆幅 3.10px；
    · 五官漂移（相位相关，脸框 142,94-206,150，参考 t=0.5s）：待机屏幕位移 max 1.85px（dy -1.84..0.02，dx -0.79..0.23）；
      相对头发框 150,22-228,70 的非刚性差 max 0.81px（mean 0.45）→ 在 1~2px 内；
    · 单击（t=2.0）：脸 dy 峰值 -7.76px 出现在 +0.083s；宽度 324→330~332（+1.8~2.5%），峰值在 +0.10~0.25s；
      之后单调衰减、无二次过零；按公式残留 0.6s 时缩放 +0.50%（头顶 2.2px / 脸 1.6px）、1.0s 时 +0.15%（0.66px）；
      连点 3 次（0.15s 间隔）为峰值叠加，30fps 峰值仍在 +0.10s；
    · happy 4.0-5.2s：头顶 1.00px、脚底 0.00px、宽度 range 6px；五官相对头发非刚性 max 1.47px；
    · 淡出 6.0s 起：逐帧最大台阶 宽度 1px / 头顶 0px（无跳帧），7.0-7.4s 各量 range 全部 0.00；
    · 30fps 与 60fps 全部指标一致（头顶 1.00、脚底 0.00、点击峰 +0.10s、待机脸漂移 max 1.87 vs 1.85px）。
  - 关键帧拼图归档：预览/2.5D优化_P0验收_白芷关键帧.jpg（idle / click peak / decay / settled / happy / fade / rest）。
· 未由我验证（留给用户在真窗口看）：主界面与角色特写的 10 秒主观观感录屏（命令见汇报）。
· 备注 / 差异：char2d.gd 已带 v6.1 写入的 CHAR_PARAMS（每角色 amp/freq，任务单第 4 步第 2 条内容），
  白芷 amp=1.15 已计入上述实测；若要求 P0 纯公式（全员 amp=1）可把表里值改 1.0。任务单第 2 步（tests/ 入库）也已在
  v6.1 完成，本次只复跑。后续第 3 步起未动，等确认。
· 回退：scripts.bak-before-v61_char2d.gd（v6.0 char2d）；启动游戏.cmd 可由 HEAD 恢复（不推荐，旧版换行是坏的）。
二十八、v6.3 补修任务单第 1–4 批（2026-12-21，对应《给DS_v6.2补修任务单.md》）
· 提交：5acab95 第一批、3942a64 误入库 pyc 清理、e3cf5c7 第二批 smoke、f23cf35 第三批+第四批 1/2、c60fca8 第四批 3。
· 第一批（两个 bug）：
  - tests/run_tests.cmd：删字面 /r/n，五行 CRLF ASCII：@echo off / setlocal / if not defined GODOT_EXE set GODOT_EXE=D:
    tools godot Godot_v4.8-stable_win64_console.exe（单反斜杠）/ 调 Godot --headless --path %~dp0.. --script res://tests/run_tests.gd %*/
    exit /b %ERRORLEVEL%。在其它工作目录用批处理实测 rc=0，末尾 === 结果：PASS 104 / FAIL 0 ===（该批时点）。
  - tools/live2d_c/step1_upscale.py、step2_build_layers.py、step3_pack.py、step4_parts.py：ROOT 改
    os.environ.get('HHZ_ROOT') or 按 __file__ 向上三级；COMFYUI_ROOT 默认 D:/ComfyUI；MODEL_PATH/FALLBACK/CKPT 由它派生，
    支持 HHZ_UPSCALE_MODEL / HHZ_SAM_CKPT 覆盖；step3 OUT=ROOT/art/live2d_src，step4 SRC/DST 同源；每个脚本加 --help / --dry-run，
    缺模型/权重/输入时中文报错指明缺哪个文件。在临时克隆目录（无 art、COMFYUI_ROOT 指向不存在目录）逐脚本验证：--dry-run rc=0 且
    ROOT 指向克隆根；正常调用 rc=1 且打印 [错误] 找不到超分模型/SAM 权重/分层目录/缺少 48 个分层输入。
  - editor_gui_helper.py 从 tools/live2d_c/ 移到 tools/_probe/（.gitignore 忽略，保留本地文件），OUT 默认
    ROOT/tools/_l2d_probe/，可用 HHZ_PROBE_OUT 覆盖，shot 前 os.makedirs。.gitignore 增 tools/_probe/、tools/_l2d_probe/、__pycache__/。
· 第二批：tests/smoke_main.gd（独立脚本，不改 run_tests 计数），命令 Godot --headless --path . --script res://tests/smoke_main.gd：
  [1] scripts/ 20 个 .gd 全 load + l2d_preview/run_tests + shader 三文件存在、两 shader load 为 Shader；
  [2] 写 v4.5 旧档（缺属性键/越界 99/ghost 未登记 id/非法 focus）到 user://save_auto.json → 实例化 main.tscn 等 8 帧：
      day/ap/mystery/aff/undress/stats/日志兜底正确、ui/portrait_2d/portrait_bg/lbl_day/lbl_ap/lbl_mystery 与 6 个行动按钮齐全、
      flow/screens/char_view/pet/audio 已装配、结尾清理测试存档；第三批追加：_open_char_view_for(ghost) 回退凌霜、_open_char_view_for(baizhi) 标题/副标题刷新；
  [3] Live2D：supports 仅 linshuang；其余 5 id false；set_look(linshuang,idle,0..3) 全 true，12 层+垫底贴图非空；set_look(baizhi) false 且 active=false；
      4 个非凌霜 Char2D _tex/_mat 非空且 _live_active=false；Char2D(linshuang) _live_active=true；
  [4] AudioDirector 6 路径 ResourceLoader.exists 全真；setup 后 _streams 6 条全载入。
  结果：=== 结果：PASS 67 / FAIL 0 ===（rc=0）。变异自测：临时把 live2d_model.gd supports() 改成只认 nobody → rc=1、15 项 FAIL，
  恢复后复跑 67 PASS（坏状态未提交）。
· 第三批：
  - 3.1 W/H：screens.gd/main_ui.gd/flow.gd/dual_play.gd/char_view.gd 删除本地常量，改 UI.W/UI.H；另发现 cg_view.gd 也有一份，同样收口；
    ui_kit.gd 保留 const W/H=1152/720；小游戏 640×420 与 dual_play STAGE_W/H 不动。
  - 3.2 Data.UNDRESS_NAMES 新常量；dual_play.gd/char_view.gd 改 Data.UNDRESS_NAMES。
  - 3.3 20 条事件补 bg：夜晚主线 10（第一夜/第十四夜/第十八夜/第二十八夜 bg_room；第三夜 bg_banquet；第六夜 bg_shop；第十夜 bg_practice；
    第二十二夜 bg_cave；第二十五夜 bg_lantern；第三十夜 bg_courtyard）；夜话 6（剑穗 practice；卖药郎 shop；跟丢的师妹 bamboo；江心月 boat；
    妖丹示警 room；偷酒贼 room）；探索 4（妖气裂隙 cave；雾中棋局 bamboo；灵泉 bamboo；落难少女 cave）。_bg_for_title 保留作兜底。
    run_tests [12]：9 张背景资源存在、20 条都有合法 bg；用最小假宿主调 flow._present_event（其兜底恒返 bg_room），
    断言剑穗=bg_practice、把标题改成「夜宴 灯会 江心月 到期」后仍取事件自带 bg、无 bg 才会走标题兜底。
  - 3.4 dual_play.gd：POSES 合并为 6 个字典（id/name/desc/zoom/cx/cy/rot/flip/amp/bpm），删 POSE_NAMES/POSE_IDS/POSE_DESC，
    7 处引用（取图 key、pose_bg 路径、_pose_step 三行、sub_lbl、pose_lbl）改 POSES[pose_idx][id/name/desc]；UI 文案与 pose_idx 数值不变。
    新增 tools/pose_ids.py：load_pose_ids() 用正则解析 scripts/dual_play.gd 的 const POSES 区块，失败分别抛 RuntimeError 指明
    缺文件/无区块/无 id/重复 id；cutout_chars.py 与 gen_pose_art.py 改 POSE_IDS/POSES = load_pose_ids()（不再手抄）。
    run_tests [13]：解析 6 个 id；linshuang/baizhi/canglan 各 6 个体位差分一一对应 + prelude 另计；art/pose 无多余散图；
    dual_play 无旧三数组；两 Python 文件含 load_pose_ids 且无旧字面量；pose_ids.py 存在。
  - 3.5 CG cg_view.gd FLIP_* 加集中注释（布局 5×2=10 帧/条、11 条=106 帧，FLIP_TOTAL 等保留，测试断言仍核对文件）；
    char2d.gd 三热区改 Rect2(DW*f, DH*f, ...) 分数表达（数值与原 112,166,136,100 / 66,252,228,96 / 96,348,168,88 一致）；
    查表收口：game_state.from_dict 仅收登记角色（visited_today/visit_count 只留 CHAR_ORDER+youji；dual_done 按 CHAR_ORDER 重建；
    aff/undress 本就按登记重建）；new_game 给 dual_done 预置 4 个 false；stat_add/aff_add 对未登记键直接 return；
    best_heroine/best_aff/aff_add/use_visit/finish_game/flow 的 aff/stat/CHARS/DUAL/VISITS、char_view、main_ui、pet_mode、screens 全部改 .get 默认值，
    flow 新增 _char_name(id) 对未登记 id 回退显示 id；main_ui refresh 对非法 focus 回退 linshuang。
    run_tests [2] 追加：ghost id 混入 aff/undress/dual_done/visited_today/visit_count → 读档后不进表、tier_of/can_visit/dual_done.get 不崩、
    Char2D 打开角色卡回退凌霜、apply_eff 不写 ghost、_fmt_eff 显示 ghost+中文名。
· 第四批：
  - cutout_chars.py：do_post 计数 produced，全跳过时打印 [post][skip] 并 return（不生成预览）；pair_tile 入口查 _bg 与 _fg，缺则 [tile][skip] 返回 None；
    make_sheet 收集非 None tile；make_html 逐项判原图/_bg/_fg，缺则 [html][skip] 并跳过，无数据不写 html 并打印 [html][skip]，有跳过时打印跳过数。
  - 删除 data.gd 的 CHARS[4].art 与 YOUJI.art（全仓 grep 零读取；事件 art 字段保留）。
  - art/cut/full/.gdignore 新建（工具预览目录，运行时不用；art/cut/char、art/cut/pose 未忽略）。
· 最终验证（行尾还原为原 LF/CRLF 后）：
  - Godot --headless --import：ERROR 0；主场景无头 40 帧无 SCRIPT/Parse 错误；
  - tests/run_tests.gd → === 结果：PASS 130 / FAIL 0 ===（rc=0）；
  - tests/smoke_main.gd → === 结果：PASS 67 / FAIL 0 ===（rc=0）；
  - 直下标残留：stats/aff/CHARS/VISITS/DUAL/ENDINGS 直接下标 48 → 15 处（其余为 CHAR_ORDER/STATS 循环不变量），
    外部输入三类（存档回填键、按角色 id 查表、按事件 id 查表）已走 .get/过滤。
· 未做（第五批，后续开发）：白芷/沧澜 12 层部件+blink 铺开、小满简易眨眼、ComfyUI audit_png_params.py / normalize_char_canvas.py；
  暂缓项（图标/export_presets/LICENSE、_process 轮询重构、main.gd 二次拆分、Live2D 插件/VRM）未动；art/live2d_src 未瘦身。
· 回退：按批次 git revert 5acab95 / e3cf5c7 / f23cf35 / c60fca8（3942a64 仅清 pyc）。

二十九、v6.4 第五批任务单 ①–④（2026-12-22，对应《明日任务单_第五批开发.md》）
· ① smoke 存档修复（9fd9b95）：tests/smoke_main.gd 在 _initialize 第一行 _backup_auto_save() 把真实 save_auto.json/.bak/.tmp 读成字节存内存；结束后 _restore_auto_save()（原本不存在则删残留，存在则逐字节写回）+ _finalize() 兜底，均可重入。新增 [0] 3 项逐字节断言。哨兵 __SMOKE_SENTINEL__ 三件套（161/22/22 字节）连跑两遍均 PASS 且 sha256 不变；无档环境跑完目录无残留。smoke 70→79 PASS（含 ④ 的双角色项）。
· ② PNG 元数据审计（c4a2966）：新增 tools/audit_png_params.py（纯标准库解析 PNG chunk 的 tEXt/zTXt/iTXt；兼容 ComfyUI API prompt 与 UI workflow；合成 PNG 自测 5 例）。扫 art/char + art/pose 共 39 张 → 通过 18、离群 3（baizhi/canglan/linshuang 三张 *_prelude.png CFG 5.2）、无元数据 18（art/char 全部，只有 IHDR/IDAT/IEND）。基线按实测多数值：NoobAI-XL* / euler_ancestral + normal / 30 步 / CFG 5.0 / 896×1344；VAE 随 ckpt 内置；seed 12346×18、12350×1（linshuang_prelude）、12372×2（canglan_prelude、canglan_standing）。报告 tools/reports/png_audit.md + .csv 入库。本步只审计不改图。
· ③ 画布归一化（b4251bd；c8bfd5b .gitignore 补 tools/_normalized_out/、__pycache__/、*.pyc）：新增 tools/normalize_char_canvas.py（需 Pillow/numpy → D:/ComfyUI/venv/Scripts/python.exe）。源 art/cut/char/*_fg.png（art/char/*.png 是带圆角 alpha 遮罩的整幅插画，不能按人物裁，不参与）。默认 --dry-run 只量 bbox/缩放比/脚底偏移并写 tools/reports/canvas_norm_dryrun.md；--out 写暂存 tools/_normalized_out/（18 张 PNG + comparison_sheet.jpg 对照拼图 + canvas_norm_report.md）；无 --inplace，--out 指向 art/ 内目录直接拒绝。参数：画布 864×1184 / 目标身高 1100 px / 脚底距底边 24 px（基线 y=1160）/ alpha>8 / 左右至少留白 8。实测归一后 18 张身高全 1100、底距全 24、中心 431.5~432.5。待帅柯拍板：参数是否接受、是否替换 fg（连带 art/char、art/live2d_src、art/live2d_parts 共用坐标，换后需重测/重跑）。
· ④ 白芷 13 层部件接入（3e60d6c）：
  - 管线：tools/live2d_c/step1_upscale / step2_build_layers / step3_pack / step4_parts 全部支持 --char <id>（默认 linshuang，行为不变）；新 tools/live2d_c/chars.py 集中管理每角色 layers / dilate / sam_parts / brow_reg / mouth_reg(/mouth_rule) / und_override；覆盖项为 None = 该衣装该部件空掩码占位。
  - 白芷编号：01_body 02_hair_back 03_face 04_brow_L 05_brow_R 06_eye_L 07_eye_R 08_mouth 09_ear_L 10_ear_R 11_hair_front 12_hand_L 13_hand_R（无剑；狐耳两层；und1–3 的 hair_addL/R 与 hair_back 因 SAM 会把白衣/红袍圈进 → 置空；und1–3 睁眼更圆 → 眼框收紧 [344,303,400,337] / [438,286,490,314]）。
  - 产物：art/live2d_src/base/baizhi_{0..3}_2048.png；art/live2d_src/baizhi_{0..3}/（layers 13 + PSD 34~38MB + 预览/联系表）；art/live2d_parts/baizhi_{0..3}/（1024×1403 ×13 + .import，共 52 张）。
  - 代码：scripts/live2d_model.gd 改为 RIGS 逐角色表（layers 绘制顺序 + pivots）+ _build_rig() 动态建骨骼树（同实例换角色自动重建）+ supports() 按 RIGS 登记且四档全部层文件 ResourceLoader.exists（缺任一 → false 回退 Char2D 网格 shader）；狐耳随头骨（无独立弹簧）；char2d.gd 注释同步。
  - 测试：run_tests [11] 部件断言 48→100（凌霜 48 + 白芷 52）→ 130 PASS / 0 FAIL；smoke [3] 改凌霜 + 白芷双角色循环（层数 12/13、四档换装、白芷专属层与无 02_sword、切回凌霜重建、Char2D(linshuang/baizhi) 启用 Live2D）→ 79 PASS / 0 FAIL；--headless --import 0 ERROR。
  - 预览：预览/白芷Live2D/1_白芷vs凌霜_并排动作.mp4（并排 25fps 276 帧：待机+自动眨眼→转头→点击回弹×2→四套换装）、1_白芷vs凌霜_并排动作.gif、2_白芷_表情对照.jpg、3_白芷_四套衣装.jpg、4_白芷_转头特写.jpg。
· 未做：沧澜复制部件、小满简易眨眼、归一化替换源图（待拍板）；暂缓项（图标/export_presets/LICENSE、_process 轮询重构、main.gd 再拆、Live2D 插件/VRM、art/live2d_src 瘦身）未动。
· 回退：git revert 9fd9b95 c4a2966 b4251bd c8bfd5b 3e60d6c；白芷素材回退删 art/live2d_parts/baizhi_*、art/live2d_src/baizhi_*、art/live2d_src/base/baizhi_*。

三十、v6.4 后待办清理（对应《合欢宗_未完成项全清单.md》，2026-12-22）
· A3：归一化对照拼图副本入库 `预览/画布归一化_对照拼图.jpg`（1.6MB；源 tools/_normalized_out/comparison_sheet.jpg，该目录仍 gitignore）。
· C5：tools/gen_pose_art.py 的 build()/build_prelude() 默认 cfg 5.2 → 5.0，与 tools/audit_png_params.py 基线和 18/21 张现存 pose 图一致；
  文档两处（生成参数段、工具说明段）同步改 5.0；v6.2 历史段原写“第 314 行 CFG 5.0→5.2”属当时状态，已被本节覆盖。
  现有 baizhi/canglan/linshuang 三张 *_prelude.png 仍是 5.2（历史图不重画），审计继续标离群；若重出 prelude 会按 5.0 写入并在下次审计变通过。
· E9：README v6.1 历史段“仍待办：dual_play 体位平行数组合并…”加注：其中体位数组合并、事件 bg、直下标收口、工具链缓存防御已在 v6.3 完成；export_presets/图标/LICENSE 仍暂缓。
· 未动（等帅柯拍板）：A1/A2 归一化是否替换 fg（建议不替换，只留档）、A4 每角色 canon 定版图登记、A5/D5 art/live2d_src 移出跟踪或 LFS；B 系列沧澜/小满/幽姬、D 发布项、E7/E8 等其余 E 类。
· 拍板记录（2026-12-22，帅柯「先干吧」）：
  - A1 接受归一化参数（864×1184 / 身高 1100 / 脚底距底边 24 / 居中 / alpha>8）登记；A2 不替换现有 art/cut/char/*_fg.png，只留档（新图进库前用 dry-run 把关）。
  - A4 每角色 canon = 正装 <id>_0（linshuang/baizhi/canglan/xiaoman/youji）；登记表与规则见 tools/reports/canon_chars.md。
  - A5 art/live2d_src/ 停止跟踪：.gitignore 加 art/live2d_src/* 并保留 .gdignore + README_live2d_C.md；git rm -r --cached 212 个 PSD/底图/分层文件，
    本机 364MB 保留不动；历史对象不删；以后需要 2048 底图时按 README_live2d_C.md 用 tools/live2d_c/step1-4 --char 重建。

三十一、双修舞台节奏改造（2026-12-22）
· 来源：《不双修就去世》Spine 骨架实测（tools/reports/tbn_spine_teardown.md）：
  抽送基准 51~77 次/分、加速档同幅提快到 90~112 次/分、高潮档 120~136 次/分且幅度约 ×1.6。
· scripts/dual_play.gd：
  - PUMP_LEVELS 的 bpm 倍率：慢 0.82 / 稳 1.00 / 快 1.35 / 狂 1.85（原 1.18 / 1.42）
  - POSES 的 bpm（周期=120/bpm）：standing 114、lap 120、cowgirl 128、side 108、doggy 136、missionary 124
    （原 72/86/104/92/120/110，折合抽送 36~60 次/分 → 现在 54~68 次/分）
  - push 波形：(1-cos)/2 换成 16 点 PUSH_WAVE，值取自 ChaRu_Loop 骨盆 Y 曲线（慢回、快顶、缓落）
  - rhythm>0.9（狂档）时 lift 的幅度倍率 1.25 → 1.6（对应高潮段实测 +68%）
· 验证：tests/run_tests.cmd 仍 130 PASS / FAIL 0。

三十二、质感包 v6.5（2026-12-22）
· 全屏后处理：main.gd _build_post_fx() 建 CanvasLayer(50) + ColorRect 挂 scripts/shaders/post_fx.gdshader
  （uniform 可调：u_bloom 0.20 / u_vignette 0.30 / u_grain 0.016 / u_sat 1.06 / u_contrast 1.04 / u_warm 0.022）。
  整个画面（含 UI）统一获得亮部柔光、暖冷分色、暗角、胶片颗粒；不需要时把该 CanvasLayer 的 visible 设 false。
· 角色打光：scripts/shaders/l2d_grade.gdshader 被 live2d_model.gd 的 grade_mat 应用到所有部件层；
  char2d.gd SHADER_CODE 增加 fragment() 同款打光（左上暖光、右下冷影、顶部天光、对比/饱和 +3~7%）。
· 双修舞台：heat_rect 改用 stage_heat.gdshader（u_heat 随快感 0..1、u_time 驱动呼吸脉冲；中心暖粉、四角冷紫压暗）。
  pose_img 加待机呼吸（scale ±0.004、rotation ±0.004）。
· 主界面背景：ui_kit.gd BgLayer 加 _process → 月晕呼吸 / 90 颗星闪烁 / 26 颗暖色浮尘上升。
· 验收图：预览/质感包_v65/1_主界面_后处理.png、2_角色打光_凌霜白芷小满.png、3_舞台灯光叠层.png。
· 回归：tests/run_tests.cmd 130 PASS / FAIL 0；tests/smoke_main.gd 79 PASS / FAIL 0。

三十三、鉴赏模式 · 角色页（2026-12-22）
· 入口：主界面顶栏「鉴赏」按钮（位于 读档 与 桌宠模式 之间）→ 打开 scripts/gallery_mode.gd 全屏页。
· 功能：5 位角色（凌霜/白芷/小满/沧澜/幽姬）随意切；衣装 0..上限（小满 1 档，其余 3 档）；
  表情 7 档（平静/开心/害羞/生气/难过/挑逗/喘息）手动切换；凌霜/白芷为 Live2D 部件版（自动眨眼呼吸），其余走网格立绘动效。
· 只读：不改 st.undress / 不写存档 / 不改 focus；「关闭」回到主界面。
· 双修互动：凌霜/白芷/小满/沧澜可直接进双修舞台 replay 模式（不看是否结同心契）；幽姬无互动素材，按钮禁用。
· 不在本轮范围：CG 浏览、场景浏览、体位差分浏览（后续再加）。
· 测试：tests/smoke_main.gd [5] 节 19 项；SHADER_FILES 补 3 个新 shader；run_tests 仍 130 PASS。

三十四、事件池扩写（v6.6，2026-12-27）
· 夜话池 NIGHT_POOL 6 → 26：每条 {"title":"夜话 · X","speaker":"旁白|幽姬","bg":...,"art":""|"youji","text","opts":[2~3]}。
  30 天里主线 10 夜仍固定；其余 20 夜由 night_event_for 从未看过的池条目里抽（逻辑未改，标题自动拼「第 N 夜 · 」）。
  新 20 条：檐下听雨 / 守炉 / 屋顶数星 / 醉龙 / 灯谜 / 剑鸣 / 药田有贼 / 木剑断了 / 江笛 / 妖丹发烫 /
  藏经阁残卷 / 试药 / 小满的包袱 / 龙鳞 / 月下独酌 / 绣篮 / 狐尾打结 / 后山温泉 / 画舫夜宴 / 迷路的小蛇。
  其中 3 条幽姬现身（speaker=幽姬、art=youji）：妖丹发烫（第 10 条）、月下独酌（第 15 条）、迷路的小蛇（第 20 条）。
· 探索池 EXPLORE 4 → 24：新 20 条秘境（残碑 / 噬灵藤 / 虚空石桥 / 倒流溪 / 剑冢 / 药圃遗迹 / 幻境糖摊 / 龙鳞池 /
  回声洞 / 镜潭 / 石鼓 / 迷阵 / 断崖藤梯 / 偷草小妖 / 古井 / 蝶谷 / 蛇蜕 / 灵狐引路 / 风穴 / 古战场残念）。
· 拜访池 VISITS 每人 3 → 5 段（新 2 段：好选项门槛 52 / 56，bonus_val 2）；
  POST_DUAL_VISITS 每人 2 → 3 条（新 1 条：好选项门槛 72，bonus_val 3）。
· 数值：夜话 aff 3~5、stat 1~4、mystery 0~1；探索 stat 2~4，或 mystery 1 + stat 1~3，少量夹带 aff 2~4；
  拜访好选项 aff 6 + 偏爱属性 bonus 2（结契后 7 + 3），普通选项 aff 4。
· 校验：tests/run_tests.gd [12] 的 20 → 60 断言 + 新增 1 条结构断言（总数 130 → 131 PASS / 0 FAIL）；smoke_main 仍 104 PASS。
  临时抽查：30 天给出 30 个不重复夜标题；探索 24 条池一轮全不重复；每角色连访 6 次恰好覆盖 5 段。
· 回退：git revert 对应提交即可（本次改动只在 scripts/data.gd 的数据段与 tests/run_tests.gd）。
