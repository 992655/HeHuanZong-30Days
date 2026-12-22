extends Control
## 双修互动舞台：可点击的 AI 立绘 + 动作（摸/吻/舔/扣/入/双穴）+ 体位切换 + 快感条 + 本地语音
## 由 main.gd 的 _open_dual_play() 创建；结束时 emit finished(replay)。

signal finished(replay: bool)

const Data = preload("res://scripts/data.gd")
const UI = preload("res://scripts/ui_kit.gd")
const Lines = preload("res://scripts/dual_lines.gd")
const Char2D = preload("res://scripts/char2d.gd")

const STAGE_X := 34.0
const STAGE_Y := 58.0
const STAGE_W := 476.0
const STAGE_H := 640.0
const VOICE_DIR := "res://voice/dual/"
const POSE_ART_DIR := "res://art/pose/"
const CUT_CHAR_DIR := "res://art/cut/char/"
const CUT_POSE_DIR := "res://art/cut/pose/"
# 抽送档位：0 停手，1 慢，2 稳，3 快，4 狂
const AROUSAL_START := 18.0
const AROUSAL_CLIMAX := 26.0

const PUMP_LEVELS := [
	{"name": "停", "rhythm": 0.0, "bpm": 0.0, "moan_db": -60.0, "add": 0.0},
	{"name": "慢", "rhythm": 0.42, "bpm": 0.82, "moan_db": -7.0, "add": 0.28},
	{"name": "稳", "rhythm": 0.68, "bpm": 1.00, "moan_db": -3.5, "add": 0.45},
	{"name": "快", "rhythm": 0.88, "bpm": 1.35, "moan_db": -1.5, "add": 0.68},
	{"name": "狂", "rhythm": 1.00, "bpm": 1.85, "moan_db": 0.0, "add": 0.95},
]

# 抽送波形：取自《不双修就去世》ChaRu_Loop 骨盆 Y 曲线按相位折叠的 16 格（0=回退最低，1=顶到最高）
# 形态为「慢回、快顶、缓落」的非对称波形，替换原先对称的 (1-cos)/2
const PUSH_WAVE := [
	0.565, 0.486, 0.383, 0.264, 0.128, 0.0, 0.059, 0.336,
	0.711, 0.982, 1.0, 0.926, 0.852, 0.778, 0.706, 0.640,
]

static func _push_wave(ph: float) -> float:
	var x: float = fposmod(ph, 1.0) * float(PUSH_WAVE.size())
	var i: int = int(x)
	var f: float = x - float(i)
	var a: float = float(PUSH_WAVE[i % PUSH_WAVE.size()])
	var b: float = float(PUSH_WAVE[(i + 1) % PUSH_WAVE.size()])
	return lerpf(a, b, f)

# 体位：POV 差分图（art/pose/<id>_<pose>.png）按同一套节拍缩放/轻摆；没有差分图时退回立绘取景
const POSES := [
	{"id": "standing", "name": "站立相拥", "desc": "站在窗前，她背靠着你，你从身后搂住她的腰，抵着她一点点磨",
		"zoom": 1.00, "cx": 0.50, "cy": 0.42, "rot": 0.00, "flip": false, "amp": 4.0, "bpm": 114.0},
	{"id": "lap", "name": "怀抱坐姿", "desc": "把她抱坐在腿上，面对面慢慢往下沉，腿根贴得没有一丝缝",
		"zoom": 1.14, "cx": 0.50, "cy": 0.40, "rot": 0.00, "flip": false, "amp": 6.0, "bpm": 120.0},
	{"id": "cowgirl", "name": "跨坐骑乘", "desc": "她跨坐在你身上，自己扭着腰往下坐，越坐越深，乳尖在你眼前晃",
		"zoom": 1.30, "cx": 0.50, "cy": 0.38, "rot": 0.00, "flip": false, "amp": 10.0, "bpm": 128.0},
	{"id": "side", "name": "侧卧缠绵", "desc": "侧躺着，你从背后环住她，抬起她一条腿从侧后慢慢送进去",
		"zoom": 1.24, "cx": 0.50, "cy": 0.46, "rot": -0.15, "flip": false, "amp": 7.0, "bpm": 108.0},
	{"id": "doggy", "name": "俯身背入", "desc": "她低着头趴在床沿，腰塌下去、臀抬起来，你扶着她的腰从后面整根没入",
		"zoom": 1.34, "cx": 0.50, "cy": 0.50, "rot": 0.05, "flip": true, "amp": 11.0, "bpm": 136.0},
	{"id": "missionary", "name": "仰卧抬腿", "desc": "她仰躺着，腿被架到你肩上，整个人被压到最深的地方",
		"zoom": 1.28, "cx": 0.50, "cy": 0.55, "rot": 0.11, "flip": false, "amp": 9.0, "bpm": 124.0},
]

const ACTIONS := [
	{"id": "touch_head", "label": "摸头", "cat": "touch", "gain": 3.0, "und": 0, "enter": 0,
		"details": ["指腹顺着她的发根揉下去，她眯起眼，喉咙里溢出一声轻哼", "你扣住她的后脑往自己怀里带，她顺着你的力道仰起脸，眼神都软了"]},
	{"id": "touch_chest", "label": "摸胸", "cat": "touch", "gain": 5.5, "und": 0, "enter": 0,
		"details": ["掌心覆上去用力揉捏，隔着衣料把乳尖捻硬，再两指夹住轻轻一拧", "一手一只揉得变了形，指缝夹着乳尖往上提，她整个人都软下去"]},
	{"id": "touch_legs", "label": "摸腿", "cat": "touch", "gain": 4.5, "und": 0, "enter": 0,
		"details": ["手掌贴着大腿内侧一路往上摸，指尖蹭过那片已经发潮的软肉", "你扣住她的膝弯往两边分，拇指按着腿根内侧打圈，她腿抖了一下"]},
	{"id": "touch_secret", "label": "摸秘处", "cat": "touch", "gain": 8.0, "und": 1, "enter": 0,
		"details": ["指尖探进裙底，拨开薄薄一层阻隔，按住那颗小核打圈，圈圈都带出水声", "两根指腹贴着湿滑的缝来回蹭，蹭得她夹紧了腿又忍不住松开"]},
	{"id": "kiss", "label": "吻", "cat": "kiss", "gain": 5.5, "und": 0, "enter": 0,
		"details": ["扣住她的后颈吻下去，舌头撬开齿关缠上去，吻得她喘不上气", "你含住她的下唇轻轻咬，再舔进去，把她嘴里的呜咽全堵回去"]},
	{"id": "lick", "label": "舔", "cat": "lick", "gain": 8.5, "und": 1, "enter": 0,
		"details": ["低头把乳尖含进嘴里，舌尖一圈圈绕着顶，再一路往下舔，埋进她腿间", "嘴唇顺着锁骨往下，舌尖沿着腰线打转，最后停在那片湿软上细细地舔"]},
	{"id": "finger", "label": "扣", "cat": "finger", "gain": 10.5, "und": 2, "enter": 0,
		"details": ["两指并拢插进去，屈起指节在里面一下一下地抠，抠得她又湿又颤", "指腹压着里面那块凸起碾磨，拇指还在外面按着核，前后一起夹"]},
	{"id": "enter", "label": "入", "cat": "enter", "gain": 12.0, "und": 2, "enter": 0,
		"details": ["扶着腰一寸寸顶进去，停一停让她适应，再整根没入，一下比一下重", "把你抵在入口磨了两下，腰一沉直接送到底，她整个人都绷紧了"]},
	{"id": "double", "label": "双穴", "cat": "double", "gain": 15.0, "und": 3, "enter": 1,
		"details": ["前穴含着你抽送，后穴被一指一节慢慢开拓，两边一起被填满", "你在前面慢慢磨，后面又探进去一根，前后都塞得满满的，她话都说不成句"]},
]



class FxLayer extends Control:
	var items: Array = []
	var flash := 0.0
	var heat := 0.0
	var ring := 0.0

	func _process(delta: float) -> void:
		var was_active: bool = flash > 0.0 or ring > 0.0 or heat > 0.01 or not items.is_empty()
		flash = maxf(0.0, flash - delta * 1.5)
		ring = maxf(0.0, ring - delta * 2.6)
		var i: int = items.size() - 1
		while i >= 0:
			var it: Dictionary = items[i]
			it["life"] = float(it["life"]) - delta
			if float(it["life"]) <= 0.0:
				items.remove_at(i)
			else:
				it["pos"] = (it["pos"] as Vector2) + (it["vel"] as Vector2) * delta
				it["vel"] = (it["vel"] as Vector2) + Vector2(0.0, float(it.get("grav", -34.0))) * delta
			i -= 1
		# 既没有粒子也没有热雾/闪烁/光环时不再空转重绘
		if was_active or flash > 0.0 or ring > 0.0 or heat > 0.01 or not items.is_empty():
			queue_redraw()

	func _draw() -> void:
		# 潮红：快感越高，脸颊周围越红（三层柔光叠在立绘头部位置）
		if heat > 0.01:
			var hc := Vector2(272.0, 222.0)
			for k in range(4):
				var rr: float = (64.0 - k * 13.0)
				draw_circle(hc, rr, Color(1.0, 0.30, 0.42, 0.10 * heat))
			# 额头细汗
			for s in range(3):
				var ph: float = fmod(Time.get_ticks_msec() / 1000.0 * (0.5 + 0.2 * s) + s * 0.31, 1.0)
				var sp := Vector2(244.0 + s * 22.0 + sin(ph * 9.0) * 2.0, 186.0 + ph * 46.0)
				draw_circle(sp, 2.4, Color(0.86, 0.95, 1.0, clampf(0.65 * heat * (1.0 - ph), 0.0, 0.8)))
		if ring > 0.01:
			var rad: float = 40.0 + (1.0 - ring) * 190.0
			draw_arc(Vector2(272.0, 380.0), rad, 0.0, TAU, 40, Color(1.0, 0.72, 0.80, 0.35 * ring), 3.0, true)
		for it in items:
			var p: Vector2 = it["pos"]
			var life: float = float(it["life"]) / float(it["max_life"])
			var kind: String = str(it["kind"])
			if kind == "heart":
				_heart(p, float(it["size"]) * (0.7 + 0.5 * (1.0 - life)), Color(1.0, 0.45, 0.62, clampf(life, 0.0, 1.0) * 0.9))
			elif kind == "drop":
				draw_circle(p, float(it["size"]) * (0.5 + 0.5 * life), Color(0.82, 0.93, 1.0, 0.75 * clampf(life, 0.0, 1.0)))
			elif kind == "text":
				var tf := ThemeDB.fallback_font
				draw_string(tf, p - Vector2(40.0, 0.0), str(it.get("txt", "啊…")), HORIZONTAL_ALIGNMENT_CENTER, 80.0, int(float(it["size"]) * (0.8 + 0.4 * (1.0 - life))), Color(1.0, 0.62, 0.74, clampf(life * 1.4, 0.0, 0.95)))
			else:
				draw_circle(p, float(it["size"]) * life, Color(1.0, 0.86, 0.62, 0.85 * clampf(life, 0.0, 1.0)))
		if flash > 0.0:
			draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.88, 0.94, flash * 0.7))

	func _heart(c: Vector2, r: float, col: Color) -> void:
		draw_circle(c + Vector2(-r * 0.5, -r * 0.22), r * 0.62, col)
		draw_circle(c + Vector2(r * 0.5, -r * 0.22), r * 0.62, col)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 1.05, 0.0), c + Vector2(r * 1.05, 0.0), c + Vector2(0.0, r * 1.18)]), col)


class ArousalBar extends Control:
	var value := 0.0

	func _draw() -> void:
		var r := Rect2(0.0, 0.0, size.x, size.y)
		draw_rect(r, Color(0.12, 0.08, 0.18, 0.95))
		draw_rect(r, Color(0.9, 0.7, 0.5, 0.35), false, 1.0)
		var w: float = (size.x - 4.0) * clampf(value, 0.0, 1.0)
		if w > 2.0:
			var col: Color = Color(1.0, 0.45, 0.60).lerp(Color(1.0, 0.24, 0.34), clampf(value, 0.0, 1.0))
			draw_rect(Rect2(2.0, 2.0, w, size.y - 4.0), col)
		var f := ThemeDB.fallback_font
		draw_string(f, Vector2(10.0, size.y - 6.0), "快感  %d / 100" % int(round(value * 100.0)), HORIZONTAL_ALIGNMENT_LEFT, size.x - 20.0, 14, Color(1.0, 0.97, 0.92))


var main = null
var char_id := "linshuang"
var char_name := "凌霜"
var replay_mode := false
var und := 0
var arousal := AROUSAL_START
var enter_count := 0
var climax_count := 0
var pose_idx := 0
var t := 0.0
var cd := 0.0
var rhythm := 0.2
var rhythm_target := 0.2
var fx_t := 0.0
var _audio_cache: Dictionary = {}
var _line_cursor: Dictionary = {}
var _action_map: Dictionary = {}

var pump_level := 0
var beat_t := 0.0
var beats_total := 0
var _dirty_gap := 7
var _detail_i: Dictionary = {}
var _moan_cache: Dictionary = {}
var _shake := 0.0

var portrait: Control = null
var char_bg: TextureRect = null
var pose_bg: TextureRect = null
var pose_img: TextureRect = null
var _layer_tex: Dictionary = {}
var stage: Control = null
var panel: Panel = null
var heat_rect: ColorRect = null
var heat_mat: ShaderMaterial = null
var _pose_tex: Dictionary = {}
var fx: FxLayer = null
var voice: AudioStreamPlayer = null
var moan_player: AudioStreamPlayer = null
var bg_cg: TextureRect = null
var title_lbl: Label = null
var sub_lbl: Label = null
var bar: ArousalBar = null
var say_name: Label = null
var say_lbl: Label = null
var detail_lbl: Label = null
var pose_lbl: Label = null
var btn_strip: Button = null
var btn_dress: Button = null
var btn_end: Button = null
var action_btns: Dictionary = {}
var speed_btns: Array = []
var btn_skip: Button = null


func _ready() -> void:
	size = Vector2(UI.W, UI.H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	for a in ACTIONS:
		_action_map[str(a["id"])] = a
	_build()
	set_process(true)


func _build() -> void:
	var dim := ColorRect.new()
	dim.position = Vector2.ZERO
	dim.size = Vector2(UI.W, UI.H)
	dim.color = Color(0.02, 0.02, 0.05, 0.94)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	bg_cg = TextureRect.new()
	bg_cg.position = Vector2.ZERO
	bg_cg.size = Vector2(UI.W, UI.H)
	bg_cg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_cg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_cg.modulate = Color(1, 1, 1, 0.16)
	bg_cg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_cg)

	stage = Control.new()
	stage.position = Vector2(STAGE_X, STAGE_Y)
	stage.size = Vector2(STAGE_W, STAGE_H)
	stage.clip_contents = true
	stage.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(stage)

	# 舞台背景层（分层抠图：art/cut/char/<id>_<und>_bg.png；没有素材时退回纯色底）
	char_bg = TextureRect.new()
	char_bg.position = Vector2.ZERO
	char_bg.size = Vector2(STAGE_W, STAGE_H)
	char_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	char_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	char_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(char_bg)

	portrait = Char2D.new()
	portrait.position = Vector2.ZERO
	portrait.size = Vector2(STAGE_W, STAGE_H)
	portrait.interactive = true
	portrait.animate = true
	portrait.use_cutout = true
	stage.add_child(portrait)
	portrait.part_clicked.connect(_on_body_part)

	# 体位差分图（进「入」后覆盖立绘，切体位就换图；没有对应图时退回立绘动画）
	pose_bg = TextureRect.new()
	pose_bg.position = Vector2.ZERO
	pose_bg.size = Vector2(STAGE_W, STAGE_H)
	pose_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pose_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pose_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pose_bg.visible = false
	pose_bg.pivot_offset = Vector2(STAGE_W * 0.5, STAGE_H * 0.55)
	stage.add_child(pose_bg)
	pose_img = TextureRect.new()
	pose_img.position = Vector2.ZERO
	pose_img.size = Vector2(STAGE_W, STAGE_H)
	pose_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pose_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pose_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pose_img.visible = false
	pose_img.pivot_offset = Vector2(STAGE_W * 0.5, STAGE_H * 0.55)
	stage.add_child(pose_img)

	heat_rect = ColorRect.new()
	heat_rect.position = Vector2.ZERO
	heat_rect.size = Vector2(STAGE_W, STAGE_H)
	heat_rect.color = Color(1.0, 1.0, 1.0, 1.0)
	heat_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heat_mat = ShaderMaterial.new()
	heat_mat.shader = load("res://scripts/shaders/stage_heat.gdshader")
	heat_rect.material = heat_mat
	stage.add_child(heat_rect)

	# 左侧标题
	var tl := _label(self, STAGE_X, 14, 520, 34, "", 22, Color("#e8c877"))
	tl.name = "StageTitle"
	title_lbl = tl

	panel = Panel.new()
	panel.position = Vector2(532, 16)
	panel.size = Vector2(598, 690)
	panel.add_theme_stylebox_override("panel", _sb(Color(0.07, 0.07, 0.16, 0.95), Color(0.91, 0.78, 0.47, 0.6), 14, 1))
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)

	sub_lbl = _label(panel, 22, 10, 554, 24, "", 13, Color(1, 1, 1, 0.68))
	bar = ArousalBar.new()
	bar.position = Vector2(22, 38)
	bar.size = Vector2(554, 28)
	panel.add_child(bar)

	var say_panel := Panel.new()
	say_panel.position = Vector2(20, 74)
	say_panel.size = Vector2(558, 136)
	say_panel.add_theme_stylebox_override("panel", _sb(Color(0.04, 0.04, 0.10, 0.86), Color(0.91, 0.78, 0.47, 0.35), 10, 1))
	say_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(say_panel)
	say_name = _label(say_panel, 14, 6, 520, 20, "", 12, Color("#ff9ab2"))
	say_lbl = _label(say_panel, 14, 28, 530, 102, "", 16, Color("#ffe9c8"))
	say_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	say_lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP

	detail_lbl = _label(panel, 22, 214, 554, 22, "", 12, Color("#ffcf8a"))
	detail_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	detail_lbl.clip_text = true

	_label(panel, 22, 240, 554, 20, "动作（也可以直接点左边立绘：头=吻 / 胸口 / 衣服 / 腿）", 12, Color(1, 1, 1, 0.5))

	var grid := GridContainer.new()
	grid.columns = 4
	grid.position = Vector2(20, 264)
	grid.size = Vector2(556, 152)
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	panel.add_child(grid)
	var order := ["touch_head", "touch_chest", "touch_legs", "touch_secret", "kiss", "lick", "finger", "enter", "double"]
	for aid in order:
		var a: Dictionary = _action_map[aid]
		var b := _btn(grid, str(a["label"]), _do_action.bind(aid), false, 14)
		b.custom_minimum_size = Vector2(133, 44)
		action_btns[aid] = b
	btn_strip = _btn(grid, "脱一件", _strip, true, 14)
	btn_strip.custom_minimum_size = Vector2(133, 44)
	btn_dress = _btn(grid, "穿回来", _dress_all, false, 14)
	btn_dress.custom_minimum_size = Vector2(133, 44)

	_label(panel, 22, 432, 554, 20, "体位（取景与抽送节奏跟着变）", 12, Color(1, 1, 1, 0.5))
	var row := HBoxContainer.new()
	row.position = Vector2(20, 454)
	row.size = Vector2(556, 42)
	row.add_theme_constant_override("separation", 8)
	panel.add_child(row)
	var bprev := _btn(row, "◀", _pose_step.bind(-1), false, 16)
	bprev.custom_minimum_size = Vector2(56, 42)
	pose_lbl = _label(row, 0, 0, 420, 42, "", 16, Color("#ffe9c8"))
	pose_lbl.custom_minimum_size = Vector2(420, 42)
	pose_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pose_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var bnext := _btn(row, "▶", _pose_step.bind(1), false, 16)
	bnext.custom_minimum_size = Vector2(56, 42)

	var row2 := HBoxContainer.new()
	row2.position = Vector2(20, 500)
	row2.size = Vector2(556, 38)
	row2.add_theme_constant_override("separation", 6)
	panel.add_child(row2)
	var plbl := _label(row2, 0, 0, 62, 38, "抽送", 13, Color("#ffcf8a"))
	plbl.custom_minimum_size = Vector2(62, 38)
	plbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	for lv in range(PUMP_LEVELS.size()):
		var sb2 := _btn(row2, str(PUMP_LEVELS[lv]["name"]), _set_pump.bind(lv), lv == 0, 14)
		sb2.custom_minimum_size = Vector2(92, 38)
		speed_btns.append(sb2)

	var hint := _label(panel, 22, 540, 554, 20, "脱衣解锁：摸/吻 随时 · 秘处/舔 需外袍褪下 · 扣/入 需中衣 · 双穴 需寝衣且已入；狂档高潮会过载停抽", 10, Color(1, 1, 1, 0.5))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	btn_end = _btn(panel, "结束 · 结同心契", _on_end, true, 16)
	btn_end.position = Vector2(20, 572)
	btn_end.size = Vector2(360, 48)
	btn_skip = _btn(panel, "跳过互动", _on_end, false, 14)
	btn_skip.position = Vector2(392, 572)
	btn_skip.size = Vector2(186, 48)

	fx = FxLayer.new()
	fx.position = Vector2.ZERO
	fx.size = Vector2(UI.W, UI.H)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fx)

	voice = AudioStreamPlayer.new()
	voice.volume_db = 1.0
	add_child(voice)
	moan_player = AudioStreamPlayer.new()
	moan_player.volume_db = -3.0
	moan_player.max_polyphony = 3
	add_child(moan_player)


func start(main_ref, cid: String, replay: bool) -> void:
	main = main_ref
	char_id = cid
	replay_mode = replay
	var c: Dictionary = Data.CHARS.get(cid, {})
	char_name = str(c.get("name", cid))
	bg_cg.texture = _tex("res://cg/cg_dual_%s.png" % cid)
	und = clampi(int(main.st.undress.get(cid, 0)), 0, Char2D.max_und(cid))
	arousal = AROUSAL_START
	enter_count = 0
	climax_count = 0
	pose_idx = 0
	t = 0.0
	cd = 0.0
	pump_level = 0
	beat_t = 0.0
	beats_total = 0
	_dirty_gap = 7
	_shake = 0.0
	rhythm = 0.2
	rhythm_target = 0.2
	_audio_cache.clear()
	_moan_cache.clear()
	_pose_tex.clear()
	_layer_tex.clear()
	_line_cursor.clear()
	_detail_i.clear()
	if moan_player != null:
		moan_player.stop()
	if voice != null:
		voice.stop()
	if fx != null:
		fx.items.clear()
		fx.flash = 0.0
		fx.ring = 0.0
		fx.queue_redraw()
	portrait.set_look(cid, "shy" if und >= 2 else "idle", und)
	if portrait.has_method("set_talking"):
		portrait.set_talking(0.0)
	if portrait.has_method("set_arousal"):
		portrait.set_arousal(0.0)
	say_lbl.text = "「点她身上，或者用右边的动作——她说什么，你都能听见。」"
	say_name.text = char_name
	detail_lbl.text = "◈ 先摸摸看，再一层层来。"
	_update_pose_visual()
	_refresh_ui()


func _process(delta: float) -> void:
	t += delta
	cd = maxf(0.0, cd - delta)
	_shake = maxf(0.0, _shake - delta * 2.4)
	rhythm = move_toward(rhythm, rhythm_target, delta * 2.2)
	_sync_gates()
	_update_pose_transform()
	# 潮红：快感越高，脸越红、额头越湿
	var heat: float = clampf((arousal - 22.0) / 78.0, 0.0, 1.0)
	if main != null and main.audio != null:
		main.audio.set_dual_intensity(clampf(arousal / 100.0, 0.0, 1.0))
	if fx != null:
		fx.heat = heat
	# Live2D 模型（凌霜）：氛围 → 腮红/呼吸/泪汗；语音/喘声 → 嘴型开合（其他角色由 Char2D 自动忽略）
	if portrait != null and portrait.has_method("set_arousal"):
		portrait.set_arousal(heat)
		var talk: float = 0.0
		if voice != null and voice.playing:
			talk = 0.55 + 0.35 * sin(t * 21.0) * sin(t * 7.3)
		elif moan_player != null and moan_player.playing:
			talk = 0.55 + 0.35 * sin(t * 19.0 + 1.0)
		portrait.set_talking(clampf(talk, 0.0, 1.0))
	if heat_mat != null:
		heat_mat.set_shader_parameter("u_heat", heat)
		heat_mat.set_shader_parameter("u_time", t)
	# 全身参与的高潮与抽送震动
	var amp: float = _shake * 5.0 + rhythm * 1.8
	var ox: float = sin(t * 63.0) * amp
	var oy: float = cos(t * 71.0) * amp * 0.6
	if stage != null:
		stage.position = Vector2(STAGE_X, STAGE_Y) + Vector2(ox, oy)
	# 面板不参与震屏：只抖舞台，按钮位置保持稳定好点
	if panel != null:
		panel.position = Vector2(532, 16)
	# 抽送节拍：到点就出喘声、顶一下（delta 钳位，拖窗口/卡顿后不会补发一串节拍）
	if pump_level > 0:
		var lv: Dictionary = PUMP_LEVELS[pump_level]
		var bpm: float = float(POSES[pose_idx]["bpm"]) * float(lv["bpm"])
		beat_t += minf(delta, 0.05) * bpm / 60.0
		if beat_t >= 1.0:
			beat_t -= 1.0
			_on_beat()
	if rhythm > 0.35:
		fx_t += delta
		var gap: float = 0.17 - 0.06 * rhythm
		if fx_t > gap:
			fx_t = 0.0
			_spawn_rhythm_particle()


func _update_pose_transform() -> void:
	if portrait == null:
		return
	var p: Dictionary = POSES[pose_idx]
	var z: float = float(p["zoom"])
	var cx: float = float(p["cx"])
	var cy: float = float(p["cy"])
	var flip: float = -1.0 if bool(p["flip"]) else 1.0
	var push: float = _push_wave(t * float(p["bpm"]) / 120.0)   # 一个抽送周期 = 2 拍（bpm/120 Hz）
	var pv: Vector2 = Vector2(cx * STAGE_W, cy * STAGE_H)
	var shake_x: float = sin(t * 47.0) * 2.8 * rhythm + sin(t * 63.0) * 4.0 * _shake
	var lift: float = -push * float(p["amp"]) * (0.35 + 0.65 * rhythm) * (1.6 if rhythm > 0.9 else 1.0)
	# 背景层轻微视差 / 呼吸，人物层动得更多
	if char_bg != null and char_bg.visible:
		var bsc: float = 1.05 + 0.012 * sin(t * 0.8)
		char_bg.scale = Vector2(bsc, bsc)
		char_bg.position = Vector2(STAGE_W * 0.5, STAGE_H * 0.5) - Vector2(STAGE_W * 0.5, STAGE_H * 0.5) * bsc + Vector2(sin(t * 0.6) * 2.0, cos(t * 0.45) * 1.5)
	if pose_img != null and pose_img.visible:
		# 差分图已是成图取景：只做轻量呼吸/顶动，不再叠加 POSES 的立绘回退取景
		var pz: float = 1.01 + 0.004 * sin(t * 0.85) + 0.045 * push * rhythm
		pose_img.scale = Vector2(pz, pz)
		pose_img.rotation = 0.010 * sin(t * 1.1) + 0.004 * sin(t * 0.63) + 0.012 * sin(t * 8.6) * rhythm
		pose_img.position = Vector2(shake_x * 0.9, lift * 0.8)
		if pose_bg != null and pose_bg.visible:
			var bz: float = 1.005 + 0.022 * push * rhythm
			pose_bg.scale = Vector2(bz, bz)
			pose_bg.rotation = 0.005 * sin(t * 1.1) + 0.006 * sin(t * 8.6) * rhythm
			pose_bg.position = Vector2(shake_x * 0.5, lift * 0.45)
		return
	portrait.pivot_offset = pv
	var sc: float = z * (1.0 + 0.028 * push * rhythm)
	portrait.scale = Vector2(sc * flip, sc)
	portrait.rotation = float(p["rot"]) + 0.012 * sin(t * 1.3) + 0.03 * sin(t * 8.6) * rhythm
	portrait.position = Vector2(STAGE_W * 0.5, STAGE_H * 0.5) - pv + Vector2(shake_x, lift)


func _pose_tex_get() -> Texture2D:
	var key: String = "%s_%s" % [char_id, str(POSES[pose_idx]["id"])]
	if not _pose_tex.has(key):
		var cut_path: String = "%s%s_fg.png" % [CUT_POSE_DIR, key]
		var path: String = cut_path if ResourceLoader.exists(cut_path) else "%s%s.png" % [POSE_ART_DIR, key]
		_pose_tex[key] = load(path) if ResourceLoader.exists(path) else null
	return _pose_tex[key] as Texture2D


func _layer_tex_get(path: String) -> Texture2D:
	if not _layer_tex.has(path):
		_layer_tex[path] = load(path) if ResourceLoader.exists(path) else null
	return _layer_tex[path] as Texture2D


func _update_pose_visual() -> void:
	if pose_img == null:
		return
	var active: bool = enter_count > 0 and und >= 2
	var tex: Texture2D = _pose_tex_get() if active else null
	var show_pose: bool = active and tex != null
	# 前戏差分：已脱到中衣及以下、但还没「入」时，显示该角色的半褪内袍 / 贴身前戏图
	var pre_tex: Texture2D = null
	if not show_pose and enter_count == 0 and und >= 2:
		var prep: String = "%s%s_prelude.png" % [POSE_ART_DIR, char_id]
		if ResourceLoader.exists(prep):
			pre_tex = _layer_tex_get(prep)
	var show_prelude: bool = (not show_pose) and pre_tex != null
	var img_on: bool = show_pose or show_prelude
	if char_bg != null:
		var cbp: String = "%s%s_%d_bg.png" % [CUT_CHAR_DIR, char_id, und]
		var cbt: Texture2D = _layer_tex_get(cbp) if ResourceLoader.exists(cbp) else null
		char_bg.texture = cbt
		char_bg.visible = cbt != null and not img_on
	if show_pose:
		pose_img.texture = tex
		pose_img.visible = true
		if pose_bg != null:
			var pbp: String = "%s%s_%s_bg.png" % [CUT_POSE_DIR, char_id, str(POSES[pose_idx]["id"])]
			var pbt: Texture2D = _layer_tex_get(pbp) if ResourceLoader.exists(pbp) else null
			pose_bg.texture = pbt
			pose_bg.visible = pbt != null
	elif show_prelude:
		pose_img.texture = pre_tex
		pose_img.visible = true
		if pose_bg != null:
			pose_bg.texture = null
			pose_bg.visible = false
	else:
		pose_img.visible = false
		if pose_bg != null:
			pose_bg.visible = false
	if portrait != null:
		# 差分图 / 前戏图激活时隐藏底层立绘：既省一层重绘，也不会从边缘透出来
		if portrait.visible == img_on:
			portrait.visible = not img_on
		# 盖图时不接收点击（避免点到被缩放/旋转后的错位热区）
		var mf: int = Control.MOUSE_FILTER_IGNORE if img_on else Control.MOUSE_FILTER_STOP
		if portrait.mouse_filter != mf:
			portrait.mouse_filter = mf


# ------------------------------------------------------------ 动作
func _on_body_part(part: String) -> void:
	if part == "head":
		_do_action("kiss")
	elif part == "chest":
		_do_action("touch_chest")
	elif part == "legs":
		_do_action("touch_legs")
	elif part == "clothes":
		_strip()


func _can_do(a: Dictionary) -> bool:
	return und >= int(a["und"]) and enter_count >= int(a["enter"])


func _do_action(aid: String) -> void:
	if cd > 0.0 or not _action_map.has(aid):
		return
	var a: Dictionary = _action_map[aid]
	if not _can_do(a):
		if und < int(a["und"]):
			detail_lbl.text = "◈ 衣服还没脱够——先「脱一件」。"
		else:
			detail_lbl.text = "◈ 得先「入」过一次，才轮得到这里。"
		return
	cd = 0.30
	if aid == "enter":
		enter_count += 1
		if pump_level < 2:
			pump_level = 2
	elif aid == "double":
		if pump_level < 3:
			pump_level = 3
	arousal = minf(100.0, arousal + float(a["gain"]))
	rhythm_target = float(PUMP_LEVELS[pump_level]["rhythm"]) if pump_level > 0 else 0.3
	_sync_gates()
	portrait.expr = "shy"
	detail_lbl.text = "◈ 动作：" + _pick_detail(aid, a)
	if arousal >= 100.0:
		_climax()
	else:
		_say(str(a["cat"]))
	_spawn_fx(aid)
	_update_pose_visual()
	_refresh_ui()


func _pick_detail(aid: String, a: Dictionary) -> String:
	var arr: Array = a.get("details", [])
	if arr.is_empty():
		return str(a.get("detail", ""))
	var idx: int = int(_detail_i.get(aid, -1))
	idx = (idx + 1) % arr.size()
	_detail_i[aid] = idx
	return str(arr[idx])


# ------------------------------------------------------------ 抽送节拍
func _set_pump(lv: int) -> void:
	if lv > 0 and not _can_pump():
		detail_lbl.text = "◈ 得先脱到中衣、并且「入」过一次，才能开始抽送。"
		_refresh_ui()
		return
	pump_level = clampi(lv, 0, PUMP_LEVELS.size() - 1)
	beat_t = 0.0
	var p: Dictionary = PUMP_LEVELS[pump_level]
	rhythm_target = float(p["rhythm"])
	detail_lbl.text = "◈ 抽送：" + ("停手" if pump_level == 0 else "「%s」—— %s" % [str(p["name"]), ["", "慢慢磨，抽出来再送回去", "不紧不慢地顶，每一下都到底", "越顶越快，撞得她话都散了", "掐着她的腰往死里撞，毫不留情（狂档高潮会过载中断）"][pump_level]])
	if pump_level > 0 and moan_player != null and not voice.playing:
		_play_moan(0, float(p["moan_db"]) - 2.0)
	_refresh_ui()


func _on_beat() -> void:
	var lv: Dictionary = PUMP_LEVELS[pump_level]
	beats_total += 1
	if main != null and main.audio != null:
		main.audio.thrust(pump_level)
	if fx != null:
		fx.ring = maxf(fx.ring, 0.55 + 0.12 * pump_level)
	arousal = minf(100.0, arousal + float(lv["add"]))
	_refresh_ui()
	if arousal >= 100.0:
		_climax()
		return
	if voice != null and voice.playing:
		return
	# 偶尔插一句荤话 / 求饶
	if beats_total >= _dirty_gap and arousal >= 42.0:
		beats_total = 0
		_dirty_gap = 8 + randi() % 6
		_say("dirty")
		return
	var idx: int = 0
	if pump_level == 1:
		idx = 0
	elif pump_level == 2:
		idx = 1 if randf() < 0.6 else 2
	elif pump_level == 3:
		idx = 2 if randf() < 0.7 else 1
	else:
		idx = 3 if randf() < 0.45 else 2
	if moan_player != null and not moan_player.playing:
		_play_moan(idx, float(lv["moan_db"]))
		# 喘声飘字：和节拍一起往上冒
		if fx != null:
			var words := ["啊…", "嗯…", "哈啊…", "好深…", "不要…", "嗯啊…", "顶到了…", "啊嗯…"]
			_add_fx("text", Vector2(STAGE_X + STAGE_W * 0.5 + randf_range(-120, 120), STAGE_Y + randf_range(150, 330)), Vector2(randf_range(-18, 18), randf_range(-70, -36)), 0.85, randf_range(16, 26), -26.0, str(words[randi() % words.size()]))
	# 顶得深时飘出几滴水珠
	if fx != null and pump_level >= 3 and randf() < 0.6:
		_add_fx("drop", Vector2(STAGE_X + STAGE_W * 0.5 + randf_range(-60, 60), STAGE_Y + 420.0), Vector2(randf_range(-50, 50), randf_range(-110, -40)), 0.55, randf_range(3, 6), 180.0)


func _play_moan(idx: int, vdb: float) -> void:
	if moan_player == null:
		return
	var path: String = "%s%s/moan_%d.wav" % [VOICE_DIR, char_id, idx]
	if not _moan_cache.has(path):
		_moan_cache[path] = load(path) if ResourceLoader.exists(path) else null
	var st: AudioStream = _moan_cache[path] as AudioStream
	if st == null:
		return
	moan_player.volume_db = vdb
	moan_player.pitch_scale = randf_range(0.94, 1.07)
	moan_player.stream = st
	moan_player.play()


func _climax() -> void:
	if main != null and main.audio != null:
		main.audio.climax()
	var wild_overload: bool = pump_level >= 4
	climax_count += 1
	arousal = AROUSAL_CLIMAX
	cd = 2.2 if wild_overload else 0.8
	beats_total = 0
	if wild_overload:
		_stop_pump()
	_shake = 1.0
	portrait.expr = "happy"
	if fx != null:
		fx.flash = 1.0
		fx.ring = 1.0
	_say("climax")
	var cl: Array = ["她整个人弓起来，腿根抖得厉害，内壁一阵阵绞紧，把你绞得几乎动不了", "她仰起脖子叫出了声，腰一挺一挺地迎上来，湿得连大腿根都在发亮", "她撑不住了，整个人软下去，只剩下面还在一缩一缩地咬着你不放"]
	detail_lbl.text = "◈ 高潮：" + str(cl[(climax_count - 1) % cl.size()])
	if wild_overload:
		detail_lbl.text += "　（狂档过载：她抖得受不住，抽送被逼停，得缓一缓）"
	_spawn_burst()
	_refresh_ui()


func _strip() -> void:
	if cd > 0.0:
		return
	var cap: int = Char2D.max_und(char_id)
	if und >= cap:
		detail_lbl.text = "◈ 已经一层都不剩了。"
		return
	und += 1
	cd = 0.25
	if main != null:
		main.st.undress[char_id] = und
	portrait.set_look(char_id, "shy", und)
	detail_lbl.text = "◈ 衣装：" + Data.UNDRESS_NAMES[und]
	_sync_gates()
	_update_pose_visual()
	_refresh_ui()


func _dress_all() -> void:
	if cd > 0.0:
		return
	if und <= 0:
		return
	und = 0
	cd = 0.25
	if main != null:
		main.st.undress[char_id] = 0
	portrait.set_look(char_id, "shy", 0)
	detail_lbl.text = "◈ 衣装：正装"
	# 穿回正装后：停掉抽送节拍与喘息，避免“穿着衣服还在自动抽送/涨愉悦”
	_stop_pump()
	_update_pose_visual()
	_refresh_ui()


func _can_pump() -> bool:
	return und >= 2 and enter_count > 0


func _stop_pump() -> void:
	pump_level = 0
	rhythm_target = 0.2
	beat_t = 0.0
	beats_total = 0
	_dirty_gap = 7
	if moan_player != null:
		moan_player.stop()


func _sync_gates() -> void:
	## 门槛的唯一收口：脱衣层数或「入」次数不足时，节拍必须停（不管是从哪个入口改的状态）。
	if _can_pump():
		return
	if pump_level != 0 or rhythm_target > 0.2:
		_stop_pump()


func _pose_step(dir: int) -> void:
	pose_idx = (pose_idx + dir + POSES.size()) % POSES.size()
	var pz: Dictionary = POSES[pose_idx]
	detail_lbl.text = "◈ 体位：%s（第 %d 式）" % [str(pz["name"]), pose_idx + 1]
	if say_name != null:
		say_name.text = "体位 · " + str(pz["name"])
	if say_lbl != null:
		say_lbl.text = str(pz["desc"])
	_update_pose_visual()
	_refresh_ui()


func _on_end() -> void:
	finished.emit(replay_mode)


# ------------------------------------------------------------ 语音与字幕
func _say(cat: String) -> void:
	var by_cat: Dictionary = Lines.LINES.get(char_id, {})
	var arr: Array = by_cat.get(cat, [])
	if arr.is_empty():
		return
	var i: int = int(_line_cursor.get(cat, -1))
	i = (i + 1) % arr.size()
	_line_cursor[cat] = i
	if say_name != null:
		say_name.text = char_name
	say_lbl.text = "「" + str(arr[i]) + "」"
	_play_voice(cat, i)


func _play_voice(cat: String, i: int) -> void:
	if voice == null:
		return
	var path: String = "%s%s/%s_%d.wav" % [VOICE_DIR, char_id, cat, i]
	if not _audio_cache.has(path):
		_audio_cache[path] = load(path) if ResourceLoader.exists(path) else null
	var st: AudioStream = _audio_cache[path] as AudioStream
	if st == null:
		return
	if moan_player != null:
		moan_player.stop()
	voice.stream = st
	voice.play()


# ------------------------------------------------------------ 粒子特效
func _spawn_fx(aid: String) -> void:
	if fx == null:
		return
	var cx: float = STAGE_X + STAGE_W * 0.5
	var cy: float = STAGE_Y + STAGE_H * 0.45
	if aid == "kiss":
		for i in range(5):
			_add_fx("heart", Vector2(cx + randf_range(-90, 90), cy + randf_range(-120, 40)), Vector2(randf_range(-24, 24), randf_range(-70, -40)), 1.0, randf_range(9, 15), -10.0)
	elif aid == "lick":
		for i in range(6):
			_add_fx("drop", Vector2(cx + randf_range(-80, 80), cy + randf_range(-90, 80)), Vector2(randf_range(-30, 30), randf_range(-40, 10)), 0.7, randf_range(4, 7), 120.0)
	elif aid == "finger" or aid == "touch_secret":
		for i in range(6):
			_add_fx("drop", Vector2(cx + randf_range(-70, 70), cy + randf_range(-30, 110)), Vector2(randf_range(-34, 34), randf_range(-60, -10)), 0.8, randf_range(4, 7), 60.0)
		_add_fx("heart", Vector2(cx + 60, cy - 80), Vector2(randf_range(-10, 10), -56), 1.0, 12.0, -10.0)
	elif aid == "enter" or aid == "double":
		for i in range(8):
			_add_fx("spark", Vector2(cx + randf_range(-110, 110), cy + randf_range(-120, 140)), Vector2(randf_range(-30, 30), randf_range(-70, -20)), 0.55, randf_range(3, 6), 30.0)
		for i in range(3):
			_add_fx("heart", Vector2(cx + randf_range(-70, 70), cy + randf_range(-140, -60)), Vector2(randf_range(-16, 16), randf_range(-64, -40)), 1.0, randf_range(10, 14), -10.0)
	elif aid == "touch_chest" or aid == "touch_legs" or aid == "touch_head":
		for i in range(3):
			_add_fx("heart", Vector2(cx + randf_range(-80, 80), cy + randf_range(-90, -20)), Vector2(randf_range(-16, 16), randf_range(-54, -34)), 0.9, randf_range(9, 13), -10.0)
	else:
		for i in range(3):
			_add_fx("spark", Vector2(cx + randf_range(-80, 80), cy + randf_range(-80, 40)), Vector2(randf_range(-24, 24), randf_range(-50, -10)), 0.6, randf_range(3, 5), 0.0)


func _spawn_burst() -> void:
	if fx == null:
		return
	var cx: float = STAGE_X + STAGE_W * 0.5
	var cy: float = STAGE_Y + STAGE_H * 0.42
	for i in range(16):
		var ang: float = randf() * TAU
		var sp: float = randf_range(80, 220)
		_add_fx("heart" if i % 2 == 0 else "spark", Vector2(cx, cy), Vector2(cos(ang) * sp, sin(ang) * sp - 60.0), randf_range(0.8, 1.4), randf_range(9, 18), 130.0)


func _spawn_rhythm_particle() -> void:
	if fx == null:
		return
	var cx: float = STAGE_X + STAGE_W * 0.5 + randf_range(-120, 120)
	var cy: float = STAGE_Y + STAGE_H * randf_range(0.35, 0.8)
	_add_fx("spark" if randf() < 0.6 else "heart", Vector2(cx, cy), Vector2(randf_range(-20, 20), randf_range(-70, -30)), 0.55, randf_range(4, 9), -8.0)


func _add_fx(kind: String, pos: Vector2, vel: Vector2, life: float, size_px: float, grav: float, txt: String = "") -> void:
	fx.items.append({"kind": kind, "pos": pos, "vel": vel, "life": life, "max_life": life, "size": size_px, "grav": grav, "txt": txt})


# ------------------------------------------------------------ 界面刷新
func _refresh_ui() -> void:
	if title_lbl != null:
		title_lbl.text = "双修互动 · " + char_name
	if sub_lbl != null:
		sub_lbl.text = "衣装：%s ｜ 体位：%s ｜ 抽送：%s ｜ 已高潮 %d 次%s" % [Data.UNDRESS_NAMES[und], str(POSES[pose_idx]["name"]), str(PUMP_LEVELS[pump_level]["name"]), climax_count, " ｜ 重温" if replay_mode else ""]
	var can_p: bool = _can_pump()
	for i in range(speed_btns.size()):
		var sb: Button = speed_btns[i]
		sb.disabled = (i > 0 and not can_p)
		sb.modulate = Color(1.0, 0.86, 0.52) if i == pump_level else Color(0.82, 0.82, 0.9)
	if bar != null:
		bar.value = clampf(arousal / 100.0, 0.0, 1.0)
		bar.queue_redraw()
	if pose_lbl != null:
		pose_lbl.text = "第 %d / %d 式 ｜ %s" % [pose_idx + 1, POSES.size(), str(POSES[pose_idx]["name"])]
	for aid in action_btns.keys():
		var b: Button = action_btns[aid]
		b.disabled = not _can_do(_action_map[aid])
	if btn_strip != null:
		btn_strip.disabled = und >= Char2D.max_und(char_id)
	if btn_dress != null:
		btn_dress.disabled = und <= 0
	if btn_end != null:
		btn_end.text = "离开" if replay_mode else "结束 · 结同心契"
	if btn_skip != null:
		btn_skip.visible = not replay_mode


# ------------------------------------------------------------ 小工具
func _tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


func _sb(bg: Color, border: Color, radius: int, bw: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 6.0
	s.content_margin_right = 6.0
	s.content_margin_top = 4.0
	s.content_margin_bottom = 4.0
	return s


func _label(parent: Node, x: float, y: float, w: float, h: float, text: String, fs: int, col: Color) -> Label:
	var l := Label.new()
	l.position = Vector2(x, y)
	l.size = Vector2(w, h)
	l.text = text
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _btn(parent: Node, text: String, cb: Callable, primary: bool, fs: int = 14) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", fs)
	var nbg: Color = Color(0.42, 0.20, 0.34, 0.96) if primary else Color(0.16, 0.14, 0.28, 0.96)
	var hbg: Color = Color(0.55, 0.27, 0.42, 0.98) if primary else Color(0.24, 0.21, 0.40, 0.98)
	var pbg: Color = Color(0.32, 0.16, 0.27, 0.98) if primary else Color(0.12, 0.11, 0.22, 0.98)
	b.add_theme_stylebox_override("normal", _sb(nbg, Color(0.94, 0.80, 0.48, 0.65 if primary else 0.35), 9, 1))
	b.add_theme_stylebox_override("hover", _sb(hbg, Color(0.96, 0.84, 0.52, 0.85), 9, 1))
	b.add_theme_stylebox_override("pressed", _sb(pbg, Color(0.96, 0.84, 0.52, 0.9), 9, 1))
	b.add_theme_stylebox_override("disabled", _sb(Color(0.10, 0.10, 0.16, 0.7), Color(0.5, 0.5, 0.55, 0.22), 9, 1))
	b.add_theme_color_override("font_color", Color(1.0, 0.96, 0.9))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.94))
	b.add_theme_color_override("font_pressed_color", Color(1.0, 0.92, 0.8))
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.32))
	b.pressed.connect(cb)
	parent.add_child(b)
	return b
