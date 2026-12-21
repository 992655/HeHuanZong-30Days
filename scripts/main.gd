extends Node
## 《合欢宗老祖逼我三十天脱单》—— 主控：界面 / 流程 / 存档 / 小游戏 / 桌宠模式

const Data = preload("res://scripts/data.gd")
const GameState = preload("res://scripts/game_state.gd")
const MiniDodge = preload("res://scripts/mini_dodge.gd")
const MiniAlchemy = preload("res://scripts/mini_alchemy.gd")
const MiniMemory = preload("res://scripts/mini_memory.gd")
const Char2D = preload("res://scripts/char2d.gd")
const DualPlay = preload("res://scripts/dual_play.gd")
const SaveService = preload("res://scripts/save_service.gd")

const W := 1152.0
const H := 720.0
const GOLD := Color("#e8c877")
const DIMTEXT := Color(1, 1, 1, 0.62)
const BG_PANEL := Color(0.07, 0.07, 0.14, 0.90)
const BG_PANEL2 := Color(0.09, 0.08, 0.17, 0.94)
const PET_W := 300
const PET_H := 360
const CHAR_BG := {"linshuang": "bg_practice", "baizhi": "bg_shop", "xiaoman": "bg_bamboo", "canglan": "bg_boat"}
const DUAL_CG := {"linshuang": "cg_dual_linshuang", "baizhi": "cg_dual_baizhi", "xiaoman": "cg_dual_xiaoman", "canglan": "cg_dual_canglan"}
const ENDING_CG := {
	"love_linshuang": "cg_end_love_linshuang", "love_baizhi": "cg_end_love_baizhi",
	"love_xiaoman": "cg_end_love_xiaoman", "love_canglan": "cg_end_love_canglan",
	"ascend": "cg_end_ascend", "subdue": "cg_end_subdue", "burst": "cg_end_burst",
}
const UNDRESS_NAMES := ["正装", "外袍褪下", "素白中衣", "薄纱寝衣"]
const VIEW_ORDER := ["linshuang", "baizhi", "xiaoman", "canglan", "youji"]
# CG 动态画面：生图视频裁成 896x512 帧序列，10 帧一条长图（cg/video/<id>/strip_XX.jpg），24fps 循环
# 图集布局 5×2（4480×1024）：单张宽度不超过 8192 纹理上限，老核显 / GL Compatibility 也能跑
# 布局由 tools/repack_cg_strips.py 从 10×1 无损重排得到（可 --to-10x1 还原）
const FLIP_FPS := 24.0
const FLIP_W := 896.0
const FLIP_H := 512.0
const FLIP_COLS := 5
const FLIP_ROWS := 2
const FLIP_PER := 10   # 每条长图 10 帧（5×2）
const FLIP_TOTAL := 106
const FLIP_STRIPS := 11

var st = GameState.new()
var focus := "linshuang"
var tex_cache := {}

# UI nodes
var ui: Control
var bg_layer: Control
var lbl_day: Label
var lbl_count: Label
var lbl_ap: Label
var lbl_mystery: Label
var lbl_hints: Label
var stat_labels := {}
var stat_bars := {}
var aff_labels := {}
var aff_bars := {}
var mystery_bar: Bar = null
var center_log: Label
var center_title: Label
var portrait_2d: Control
var portrait_name: Label
var portrait_sub: Label
var btn_actions := {}
var toast_label: Label
var toast_t := 0.0

# dialog
var dlg_dim: ColorRect
var dlg_panel: Panel
var dlg_title: Label
var dlg_speaker: Label
var dlg_body: Label
var dlg_opts: VBoxContainer
var dlg_sep: ColorRect

# minigame overlay
var mini_dim: ColorRect
var mini_panel: Panel
var mini_title: Label
var mini_slot: Control
var mini_node: Control = null

# sub panel
var sub_dim: ColorRect
var sub_panel: Panel
var sub_title: Label
var sub_content: Control

# pet
var pet_root: Control
var pet_bubble: Panel
var pet_bubble_lbl: Label
var pet_portrait: Control
var pet_name: Label
var pet_line: Label
var pet_time: Label
var pet_hint: Label
var pet_menu: PopupMenu
var pet_bubble_t := 0.0
var pet_drag := false
var pet_drag_moved := false
var pet_drag_off := Vector2i.ZERO
var pet_click_cd := 0.0
# pet mode window state
var pet_mode := false
var saved_rect := Rect2i()
var http: HTTPRequest
var ai_cfg := {}
var ai_busy := false
var ai_req_char := ""
# 场景背景 / CG / 2D 互动
var cur_bg := ""
var dlg_bg: TextureRect
var cg_root: Control
var cg_image: TextureRect
var cg_title: Label
var cg_speaker: Label
var cg_body: Label
var cg_opts: HBoxContainer
var cg_detail: Label
var cg_t := 0.0
var cg_flip_on := false
var cg_flip_id := ""
var cg_flip_t := 0.0
var cg_flip_frame := -1
var cg_flip_tex: Dictionary = {}
var cg_atlas: AtlasTexture = null
var char_dim: ColorRect
var char_view_char: Control
var char_view_id := "linshuang"
var char_view_title: Label
var char_view_sub: Label
var char_view_say: Label
var char_view_und: Label
var char_view_btn_strip: Button
var char_view_btn_dress: Button
var char_view_btn_all: Button
var char_view_btn_dual: Button = null
var dual_play: Control = null
var mood_expr := ""
var mood_t := 0.0
var pet_mood := ""
var pet_mood_t := 0.0

class Bar extends Control:
	var value := 0.0:
		set(v):
			value = v
			queue_redraw()
	var maxv := 100.0:
		set(v):
			maxv = v
			queue_redraw()
	var color := Color("#e8c877"):
		set(v):
			color = v
			queue_redraw()
	var _bg_box: StyleBoxFlat = null
	var _fg_box: StyleBoxFlat = null

	func _draw() -> void:
		var rad: int = int(minf(size.y * 0.5, 5.0))
		if _bg_box == null:
			_bg_box = StyleBoxFlat.new()
			_bg_box.bg_color = Color(1, 1, 1, 0.10)
			_bg_box.set_corner_radius_all(rad)
		if _fg_box == null:
			_fg_box = StyleBoxFlat.new()
			_fg_box.set_corner_radius_all(rad)
		draw_style_box(_bg_box, Rect2(Vector2.ZERO, size))
		if value > 0.0 and maxv > 0.0:
			var w: float = clampf(float(value) / maxv, 0.0, 1.0) * size.x
			w = maxf(w, size.y)
			_fg_box.bg_color = color
			draw_style_box(_fg_box, Rect2(0, 0, w, size.y))

class BgLayer extends Control:
	var W := 1152.0
	var H := 720.0
	func _draw() -> void:
		# 天空渐变（上深蓝 → 下暗紫）
		var pts := PackedVector2Array([Vector2(0, 0), Vector2(W, 0), Vector2(W, H), Vector2(0, H)])
		var cols := PackedColorArray([Color("#070b1c"), Color("#0b1030"), Color("#2a1436"), Color("#3a1a30")])
		draw_polygon(pts, cols)
		# 月亮
		draw_circle(Vector2(W * 0.80, 118), 78.0, Color(1.0, 0.94, 0.78, 0.10))
		draw_circle(Vector2(W * 0.80, 118), 54.0, Color(1.0, 0.95, 0.82, 0.85))
		draw_circle(Vector2(W * 0.815, 108), 46.0, Color("#0b1030"))
		# 星
		var rng := RandomNumberGenerator.new()
		rng.seed = 20261220
		for i in range(90):
			var p := Vector2(rng.randf() * W, rng.randf() * H * 0.55)
			var r := rng.randf_range(0.6, 1.8)
			draw_circle(p, r, Color(1, 1, 1, rng.randf_range(0.15, 0.6)))
		# 远山剪影
		for layer in range(3):
			var base_y: float = H * (0.62 + layer * 0.08)
			var c: Color = [Color("#0d1230"), Color("#14102c"), Color("#1d1230")][layer]
			var poly := PackedVector2Array()
			poly.append(Vector2(0, H))
			poly.append(Vector2(0, base_y + 40))
			var x := 0.0
			var seed_v := 17 + layer * 31
			while x <= W:
				var y := base_y - sin(x * 0.006 + seed_v) * (70.0 - layer * 16.0) - sin(x * 0.017 + seed_v * 2.0) * 18.0
				poly.append(Vector2(x, y))
				x += 24.0
			poly.append(Vector2(W, H))
			draw_colored_polygon(poly, c)
		# 底部暗角
		draw_rect(Rect2(0, H - 110, W, 110), Color(0, 0, 0, 0.25))

func _ready() -> void:
	randomize()
	_load_ai_cfg()
	st.new_game()
	focus = "linshuang"
	_build_ui()
	_build_pet_ui()
	http = HTTPRequest.new()
	http.timeout = float(ai_cfg.get("timeout_sec", 20.0))
	add_child(http)
	http.request_completed.connect(_on_ai_done)
	# 续上次的自动存档（没有就开新局）
	if not _try_load("auto", true):
		_open_new_game()
	else:
		_refresh_all()
		if st.finished:
			_show_ending()

# ============================================================ 通用样式
func _sb(bg: Color, border: Color, radius: int = 10, bw: int = 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 8
	s.content_margin_right = 8
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	return s

func _make_panel(parent: Node, x: float, y: float, w: float, h: float, bg: Color = BG_PANEL, border: Color = Color(0.91, 0.78, 0.47, 0.35)) -> Panel:
	var p := Panel.new()
	p.position = Vector2(x, y)
	p.size = Vector2(w, h)
	p.add_theme_stylebox_override("panel", _sb(bg, border, 10, 1))
	parent.add_child(p)
	return p

func _make_label(parent: Node, x: float, y: float, w: float, h: float, text: String, fs: int = 14, color: Color = Color("#f0ead8"), align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.position = Vector2(x, y)
	l.size = Vector2(w, h)
	l.text = text
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align as HorizontalAlignment
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func _style_btn(b: Button, primary: bool = false, fs: int = 15) -> void:
	var normal := _sb(Color("#5a2a2f") if primary else Color("#232345"), Color("#e8c877") if primary else Color("#7a6aa8"), 8, 1)
	var hover := _sb(Color("#7a3438") if primary else Color("#2e2e5a"), Color("#ffe08a"), 8, 2)
	var pressed := _sb(Color("#3f1c20") if primary else Color("#1a1a36"), Color("#ffe08a"), 8, 2)
	var disabled := _sb(Color(0.16, 0.16, 0.24, 0.6), Color(0.4, 0.4, 0.5, 0.5), 8, 1)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("disabled", disabled)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", Color("#fdf4dd"))
	b.add_theme_color_override("font_hover_color", Color("#fff8e0"))
	b.add_theme_color_override("font_pressed_color", Color("#ffe9b0"))
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.35))
	b.add_theme_font_size_override("font_size", fs)
	b.focus_mode = Control.FOCUS_NONE

func _make_button(parent: Node, x: float, y: float, w: float, h: float, text: String, cb: Callable, primary: bool = false, fs: int = 15) -> Button:
	var b := Button.new()
	b.position = Vector2(x, y)
	b.size = Vector2(w, h)
	b.text = text
	_style_btn(b, primary, fs)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func _make_bar(parent: Node, x: float, y: float, w: float, h: float, color: Color, maxv: float = 100.0) -> Bar:
	var bar := Bar.new()
	bar.position = Vector2(x, y)
	bar.size = Vector2(w, h)
	bar.custom_minimum_size = Vector2(w, h)
	bar.color = color
	bar.maxv = maxv
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bar)
	return bar

# ============================================================ 主界面
func _build_ui() -> void:
	bg_layer = BgLayer.new()
	bg_layer.W = W
	bg_layer.H = H
	bg_layer.size = Vector2(W, H)
	bg_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_layer)

	ui = Control.new()
	ui.size = Vector2(W, H)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui)

	# ---- 顶栏 ----
	var top := _make_panel(ui, 12, 8, W - 24, 48, Color(0.06, 0.06, 0.13, 0.86))
	lbl_day = _make_label(top, 14, 6, 190, 36, "第 1 / 30 天", 19, GOLD)
	lbl_count = _make_label(top, 196, 6, 240, 36, "距爆体 30 天", 17, Color("#ff9a8a"))
	lbl_ap = _make_label(top, 430, 6, 230, 36, "行动点 ●●●", 16, Color("#9fe8ff"))
	btn_actions["gallery"] = _make_button(top, 664, 7, 74, 34, "图鉴", _open_gallery, false, 14)
	btn_actions["save"] = _make_button(top, 742, 7, 74, 34, "存档", func(): _open_saves("save"), false, 14)
	btn_actions["load"] = _make_button(top, 820, 7, 74, 34, "读档", func(): _open_saves("load"), false, 14)
	btn_actions["pet"] = _make_button(top, 898, 7, 90, 34, "桌宠模式", _enter_pet_mode, false, 14)
	btn_actions["help"] = _make_button(top, 992, 7, 62, 34, "说明", _open_help, false, 14)
	btn_actions["quit"] = _make_button(top, 1058, 7, 60, 34, "退出", _quit_game, false, 14)

	# ---- 左侧属性面板 ----
	var left := _make_panel(ui, 12, 62, 302, 560, BG_PANEL)
	_make_label(left, 14, 8, 200, 28, "◆ 修为属性", 17, GOLD)
	var sy := 42.0
	for s in Data.STATS:
		var k: String = s[0]
		stat_labels[k] = _make_label(left, 14, sy, 90, 22, s[1], 15, Color("#f0ead8"))
		_make_label(left, 206, sy, 82, 22, "30", 14, Color("#ffe9b0"), HORIZONTAL_ALIGNMENT_RIGHT)
		stat_labels[k + "_v"] = left.get_child(left.get_child_count() - 1)
		stat_bars[k] = _make_bar(left, 14, sy + 24, 274, 10, Color("#e8c877"))
		sy += 46.0
	lbl_hints = _make_label(left, 14, sy, 274, 18, "", 11, Color(1, 1, 1, 0.42))
	sy += 22.0
	# 妖丹线索
	_make_label(left, 14, sy, 150, 22, "◆ 妖丹线索", 15, Color("#c9a8ff"))
	lbl_mystery = _make_label(left, 190, sy, 98, 22, "0 / 6", 14, Color("#ffe9b0"), HORIZONTAL_ALIGNMENT_RIGHT)
	mystery_bar = _make_bar(left, 14, sy + 24, 274, 8, Color("#a57bff"), 6.0)
	sy += 44.0
	# 道侣好感
	_make_label(left, 14, sy, 200, 26, "◆ 道侣好感", 16, GOLD)
	sy += 30.0
	for id in Data.CHAR_ORDER:
		var c: Dictionary = Data.CHARS[id]
		var col := Color(str(c["color"]))
		aff_labels[id] = _make_label(left, 14, sy, 200, 22, "%s · 陌生" % c["name"], 14, Color("#f0ead8"))
		aff_labels[id + "_v"] = _make_label(left, 214, sy, 74, 22, "0", 13, Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_RIGHT)
		aff_bars[id] = _make_bar(left, 14, sy + 22, 274, 7, col)
		sy += 36.0

	# ---- 中间播报面板 ----
	var mid := _make_panel(ui, 326, 62, 506, 560, BG_PANEL2)
	center_title = _make_label(mid, 16, 10, 470, 28, "山居手札", 17, GOLD)
	var sep := ColorRect.new()
	sep.position = Vector2(16, 42)
	sep.size = Vector2(474, 1)
	sep.color = Color(0.91, 0.78, 0.47, 0.22)
	mid.add_child(sep)
	center_log = Label.new()
	center_log.position = Vector2(16, 52)
	center_log.size = Vector2(474, 474)
	center_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	center_log.add_theme_font_size_override("font_size", 14)
	center_log.add_theme_color_override("font_color", Color(0.94, 0.92, 0.86))
	center_log.add_theme_constant_override("line_spacing", 5)
	mid.add_child(center_log)

	# ---- 右侧 2D 角色卡（AI 厚涂立绘 + 着色器动效，可点击/褪衣）----
	var frame := _make_panel(ui, 846, 62, 294, 404, Color(0.05, 0.05, 0.11, 0.9), Color(0.91, 0.78, 0.47, 0.6))
	frame.clip_contents = true
	portrait_2d = Char2D.new()
	portrait_2d.position = Vector2(6, 2)
	portrait_2d.size = Vector2(282, 398)
	portrait_2d.interactive = true
	frame.add_child(portrait_2d)
	portrait_2d.part_clicked.connect(_on_portrait_part)
	_make_button(frame, 196, 8, 88, 28, "♥ 互动", _open_char_view, true, 13)
	_make_label(frame, 8, 8, 182, 22, "点击她：摸头 / 戳 / 脱衣", 10, Color(1, 1, 1, 0.55))
	var plate := _make_panel(ui, 846, 472, 294, 150, BG_PANEL2)
	portrait_name = _make_label(plate, 14, 8, 266, 30, "", 21, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	portrait_sub = _make_label(plate, 14, 40, 266, 24, "", 13, Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
	var plate_line := _make_label(plate, 14, 66, 266, 76, "", 13, Color("#ffe9c8"))
	plate_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	plate_line.name = "Line"

	# ---- 底部行动栏 ----
	var bar := _make_panel(ui, 12, 632, W - 24, 76, Color(0.05, 0.05, 0.12, 0.92))
	var acts := [
		["dodge", "御剑修行 · 根骨身法", func(): _start_mini("dodge")],
		["alchemy", "丹房炼丹 · 悟性福缘", func(): _start_mini("alchemy")],
		["memory", "静室悟道 · 神识悟性", func(): _start_mini("memory")],
		["visit", "拜访道侣", _open_visit_menu],
		["explore", "秘境探索", _do_explore],
		["night", "结束今日 · 入夜", _end_day_pressed],
	]
	var bx := 8.0
	for a in acts:
		var b := _make_button(bar, bx, 10, 180, 56, a[1], a[2], a[0] == "night", 14)
		btn_actions[a[0]] = b
		bx += 188.0

	# ---- 提示气泡（toast） ----
	toast_label = Label.new()
	toast_label.position = Vector2(342, 532)
	toast_label.size = Vector2(474, 38)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast_label.add_theme_font_size_override("font_size", 15)
	toast_label.add_theme_color_override("font_color", Color("#ffe9a8"))
	toast_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	toast_label.add_theme_constant_override("outline_size", 6)
	toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(toast_label)

	# ---- 对话 / 事件弹窗 ----
	dlg_dim = ColorRect.new()
	dlg_dim.color = Color(0, 0, 0, 0.72)
	dlg_dim.position = Vector2.ZERO
	dlg_dim.size = Vector2(W, H)
	dlg_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dlg_dim.visible = false
	ui.add_child(dlg_dim)
	dlg_bg = TextureRect.new()
	dlg_bg.position = Vector2.ZERO
	dlg_bg.size = Vector2(W, H)
	dlg_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dlg_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	dlg_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dlg_bg.visible = false
	dlg_dim.add_child(dlg_bg)
	dlg_panel = _make_panel(dlg_dim, 166, 76, 820, 568, Color(0.07, 0.07, 0.15, 0.98), Color("#e8c877"))
	dlg_title = _make_label(dlg_panel, 26, 14, 768, 32, "", 20, GOLD)
	dlg_speaker = _make_label(dlg_panel, 26, 46, 768, 22, "", 13, Color("#c9a8ff"))
	dlg_body = Label.new()
	dlg_body.position = Vector2(26, 74)
	dlg_body.size = Vector2(768, 252)
	dlg_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dlg_body.add_theme_font_size_override("font_size", 17)
	dlg_body.add_theme_color_override("font_color", Color(0.95, 0.93, 0.87))
	dlg_body.add_theme_constant_override("line_spacing", 7)
	dlg_panel.add_child(dlg_body)
	dlg_sep = ColorRect.new()
	dlg_sep.position = Vector2(26, 334)
	dlg_sep.size = Vector2(768, 1)
	dlg_sep.color = Color(0.91, 0.78, 0.47, 0.25)
	dlg_panel.add_child(dlg_sep)
	dlg_opts = VBoxContainer.new()
	dlg_opts.position = Vector2(26, 346)
	dlg_opts.size = Vector2(768, 208)
	dlg_opts.add_theme_constant_override("separation", 8)
	dlg_panel.add_child(dlg_opts)

	# ---- 小游戏遮罩 ----
	mini_dim = ColorRect.new()
	mini_dim.color = Color(0, 0, 0, 0.82)
	mini_dim.position = Vector2.ZERO
	mini_dim.size = Vector2(W, H)
	mini_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	mini_dim.visible = false
	ui.add_child(mini_dim)
	mini_panel = _make_panel(mini_dim, 246, 100, 660, 520, Color(0.06, 0.06, 0.13, 0.98), Color("#e8c877"))
	mini_title = _make_label(mini_panel, 16, 8, 628, 30, "", 17, GOLD)
	mini_slot = Control.new()
	mini_slot.position = Vector2(10, 46)
	mini_slot.size = Vector2(640, 420)
	mini_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mini_panel.add_child(mini_slot)
	_make_button(mini_panel, 16, 474, 170, 36, "放弃 (-1 行动点)", func(): _mini_give_up(), false, 13)

	# ---- 子系统面板（图鉴/存档/说明） ----
	sub_dim = ColorRect.new()
	sub_dim.color = Color(0, 0, 0, 0.72)
	sub_dim.position = Vector2.ZERO
	sub_dim.size = Vector2(W, H)
	sub_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	sub_dim.visible = false
	ui.add_child(sub_dim)
	sub_panel = _make_panel(sub_dim, 166, 66, 820, 604, Color(0.07, 0.07, 0.15, 0.98), Color("#e8c877"))
	sub_title = _make_label(sub_panel, 26, 12, 600, 32, "", 20, GOLD)
	_make_button(sub_panel, 740, 12, 60, 32, "关闭", _close_sub, false, 14)
	sub_content = Control.new()
	sub_content.position = Vector2(20, 54)
	sub_content.size = Vector2(780, 540)
	sub_panel.add_child(sub_content)

	_build_cg_ui()
	_build_char_view_ui()
	_refresh_all()

func _stat_name(k: String) -> String:
	for s in Data.STATS:
		if s[0] == k:
			return s[1]
	return k

func _refresh_all() -> void:
	# 顶栏
	lbl_day.text = "第 %d / %d 天" % [st.day, GameState.MAX_DAY]
	var left := st.days_left()
	lbl_count.text = "距爆体 %d 天" % left if left > 1 else "最后一天！"
	lbl_count.add_theme_color_override("font_color", Color("#ff9a8a") if left > 3 else Color("#ff5d5d"))
	var pips := ""
	for i in range(GameState.AP_PER_DAY):
		pips += "●" if i < st.ap else "○"
	lbl_ap.text = "行动点 " + pips
	# 属性
	var hint_lines := []
	for s in Data.STATS:
		var k: String = s[0]
		var v: int = int(st.stats[k])
		stat_labels[k + "_v"].text = str(v)
		stat_bars[k].value = v
		hint_lines.append("%s·%s" % [s[1], s[2]])
	lbl_hints.text = "属性越高，事件里的【判定】选项才可选"
	lbl_mystery.text = "%d / 6" % st.mystery
	if mystery_bar != null:
		mystery_bar.value = float(st.mystery)
	# 好感
	for id in Data.CHAR_ORDER:
		var c: Dictionary = Data.CHARS[id]
		var a: int = int(st.aff[id])
		var mark := "♥ " if st.dual_done.get(id, false) else ""
		aff_labels[id].text = "%s%s · %s" % [mark, c["name"], Data.TIER_NAMES[st.tier_of(id)]]
		aff_labels[id + "_v"].text = str(a)
		aff_bars[id].value = a
	# 中间播报：最近日志
	var lines: Array = st.log_lines.slice(maxi(0, st.log_lines.size() - 9))
	center_log.text = "\n".join(lines)
	# 右侧 2D 角色卡
	if focus == "youji":
		var yex: String = _base_expr("youji") if mood_t <= 0.0 else mood_expr
		portrait_2d.set_look("youji", yex, int(st.undress.get("youji", 0)))
		portrait_name.text = Data.YOUJI["name"]
		portrait_sub.text = Data.YOUJI["title"]
		var yline: Label = portrait_sub.get_parent().get_node_or_null("Line") as Label
		if yline != null:
			yline.text = str(Data.YOUJI.get("line", ""))
	else:
		var c2: Dictionary = Data.CHARS[focus]
		var ex: String = _base_expr(focus) if mood_t <= 0.0 else mood_expr
		portrait_2d.set_look(focus, ex, int(st.undress.get(focus, 0)))
		portrait_name.text = c2["name"]
		var fav: String = c2["fav"]
		portrait_sub.text = "%s ｜ 偏爱 %s ｜ %s" % [c2["title"], c2["fav_name"], Data.TIER_NAMES[st.tier_of(focus)]]
		var line: Label = portrait_sub.get_parent().get_node_or_null("Line") as Label
		if line != null:
			line.text = c2["tier_line"][st.tier_of(focus)]
	# 按钮可用性
	var no_ap: bool = st.ap <= 0 or st.finished
	for k in ["dodge", "alchemy", "memory", "visit", "explore"]:
		(btn_actions[k] as Button).disabled = no_ap
	(btn_actions["night"] as Button).disabled = false
	(btn_actions["night"] as Button).text = "再来一局" if st.finished else "结束今日 · 入夜"

# ============================================================ toast
func _toast(text: String, dur: float = 2.6) -> void:
	toast_label.text = text
	toast_label.modulate.a = 1.0
	toast_t = dur

func _process(delta: float) -> void:
	if cg_root != null and cg_root.visible:
		if cg_flip_on:
			# 动态 CG：按 24fps 推进帧序号，到 106 帧回卷（首尾已做交叉混合，循环无缝）
			cg_flip_t += delta
			var fi: int = int(cg_flip_t * FLIP_FPS) % FLIP_TOTAL
			_flip_set_frame(fi)
		else:
			# 静态 CG 缓慢推镜：以中心为轴轻微呼吸缩放
			cg_t += delta
			var z: float = 1.03 + 0.012 * sin(cg_t * 0.45)
			cg_image.scale = Vector2(z, z)
	if toast_t > 0.0:
		toast_t -= delta
		if toast_t < 0.5:
			toast_label.modulate.a = maxf(0.0, toast_t / 0.5)
	if mood_t > 0.0:
		mood_t -= delta
		if mood_t <= 0.0 and not pet_mode:
			_refresh_char_expr()
	if pet_mode:
		pet_click_cd = maxf(0.0, pet_click_cd - delta)
		# 拖拽中松键事件落在窗口外时，主动释放拖拽状态
		if pet_drag and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			pet_drag = false
			pet_drag_moved = false
		if pet_mood_t > 0.0:
			pet_mood_t -= delta
			if pet_mood_t <= 0.0:
				pet_mood = ""
				_pet_refresh()
		if pet_bubble_t > 0.0:
			pet_bubble_t -= delta
			if pet_bubble_t <= 0.0:
				pet_bubble.visible = false

# ============================================================ 对话弹窗
func _clear_opts() -> void:
	for c in dlg_opts.get_children():
		dlg_opts.remove_child(c)
		c.queue_free()

func _open_dlg(title: String, speaker: String, body: String, bg: String = "") -> void:
	_close_cg()
	cur_bg = bg
	dlg_dim.visible = true
	dlg_dim.move_to_front()
	if bg != "":
		var btex: Texture2D = _get_tex("res://bg/%s.png" % bg)
		if btex != null:
			dlg_bg.texture = btex
			dlg_bg.visible = true
			dlg_dim.color = Color(0, 0, 0, 0.38)
		else:
			dlg_bg.visible = false
			dlg_dim.color = Color(0, 0, 0, 0.72)
	else:
		dlg_bg.visible = false
		dlg_dim.color = Color(0, 0, 0, 0.72)
	dlg_title.text = title
	dlg_speaker.text = speaker
	dlg_body.text = body
	dlg_body.size = Vector2(768, 252)
	dlg_sep.position = Vector2(26, 334)
	dlg_opts.position = Vector2(26, 346)
	dlg_body.add_theme_font_size_override("font_size", 17)
	dlg_body.add_theme_constant_override("line_spacing", 7)
	_clear_opts()

func _close_dlg() -> void:
	dlg_dim.visible = false
	_clear_opts()

func _dlg_add_opt(text: String, cb: Callable, disabled: bool = false, primary: bool = false, fs: int = 15) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(768, 42 if fs >= 15 else 36)
	b.clip_text = true
	_style_btn(b, primary, fs)
	b.disabled = disabled
	b.pressed.connect(cb)
	dlg_opts.add_child(b)
	return b

func _show_pages(pages: Array, idx: int, on_done: Callable) -> void:
	if idx >= pages.size():
		_close_dlg()
		on_done.call()
		return
	var pg: Dictionary = pages[idx]
	_open_dlg(str(pg.get("title", "")), str(pg.get("speaker", "")), str(pg.get("text", "")), str(pg.get("bg", "")))
	var last: bool = idx >= pages.size() - 1
	var btn_text: String = str(pg.get("btn", "开始第一天 ▸" if last else "继续 ▸"))
	_dlg_add_opt(btn_text, func(): _show_pages(pages, idx + 1, on_done), false, true)

func _show_result(title: String, speaker: String, text: String, on_continue: Callable, btn_text: String = "继续 ▸") -> void:
	_open_dlg(title, speaker, text, cur_bg)
	_dlg_add_opt(btn_text, _continue_after_result.bind(on_continue), false, true)

func _continue_after_result(on_continue: Callable) -> void:
	_close_dlg()
	on_continue.call()

func _noop() -> void:
	pass

func _confirm(title: String, text: String, yes_text: String, no_text: String, on_yes: Callable, on_no: Callable = Callable()) -> void:
	_open_dlg(title, "", text)
	_dlg_add_opt(yes_text, _confirm_yes.bind(on_yes), false, true)
	_dlg_add_opt(no_text, _confirm_no.bind(on_no))

func _confirm_yes(on_yes: Callable) -> void:
	_close_dlg()
	on_yes.call()

func _confirm_no(on_no: Callable) -> void:
	_close_dlg()
	if on_no.is_valid():
		on_no.call()

func _fmt_eff(eff: Dictionary) -> String:
	var parts: Array = []
	if eff.has("aff"):
		for k in eff["aff"]:
			var v: int = int(eff["aff"][k])
			if v != 0:
				parts.append("%s 好感 %+d" % [Data.CHARS[k]["name"], v])
	if eff.has("stat"):
		for k in eff["stat"]:
			var v2: int = int(eff["stat"][k])
			if v2 != 0:
				parts.append("%s %+d" % [_stat_name(k), v2])
	if eff.has("mystery"):
		var m: int = int(eff["mystery"])
		if m != 0:
			parts.append("妖丹线索 %+d" % m)
	return "  ".join(parts)

func _apply_and_report(eff: Dictionary, extra: String = "") -> String:
	# 记录好感度升级
	var before := {}
	for id in Data.CHAR_ORDER:
		before[id] = st.tier_of(id)
	var before_m: int = st.mystery
	st.apply_eff(eff)
	var parts: Array = []
	if eff.has("aff"):
		for k in eff["aff"]:
			var v: int = int(eff["aff"][k])
			if v != 0:
				parts.append("%s 好感 %+d" % [Data.CHARS[k]["name"], v])
			if st.tier_of(k) > int(before[k]):
				parts.append("♥ 与%s的关系 → %s" % [Data.CHARS[k]["name"], Data.TIER_NAMES[st.tier_of(k)]])
				if st.tier_of(k) == 4 and not st.dual_done.get(k, false):
					parts.append("（下次拜访她即可结同心契·双修）")
	if eff.has("stat"):
		for k in eff["stat"]:
			var v2: int = int(eff["stat"][k])
			if v2 != 0:
				parts.append("%s %+d" % [_stat_name(k), v2])
	if st.mystery > before_m:
		parts.append("妖丹线索 %d/6" % st.mystery)
	if extra != "":
		parts.append(extra)
	return "  ".join(parts)

# ============================================================ 开局 / 事件通用
func _open_new_game() -> void:
	st.new_game()
	focus = "linshuang"
	_refresh_all()
	_show_pages(Data.INTRO, 0, _after_intro)

func _after_intro() -> void:
	st.add_log("第 1 天 · 你住进了天剑宗后山的小杂院，兜里只有三十天。")
	_save_slot("auto", true)
	_refresh_all()
	_toast("三十天倒计时开始——今天有 3 点行动点。", 3.2)

func _present_event(ev: Dictionary, with_art: bool, on_done: Callable) -> void:
	## 通用事件：展示文本 + 选项（带属性/条件判定），选完显示结果，再继续
	var speaker: String = str(ev.get("speaker", ""))
	if with_art and ev.has("art") and str(ev["art"]) != "":
		focus = str(ev["art"])
		_refresh_all()
	var bg: String = str(ev["bg"]) if ev.has("bg") else _bg_for_title(str(ev.get("title", "")))
	_open_dlg(str(ev.get("title", "")), speaker, str(ev.get("text", "")), bg)
	for i in range(ev["opts"].size()):
		var opt: Dictionary = ev["opts"][i]
		var ok: bool = st.check_need(opt)
		var label: String = str(opt["text"])
		if opt.has("need"):
			var n: Array = opt["need"]
			label += "    【%s≥%d %s】" % [_stat_name(n[0]), int(n[1]), "✓" if ok else "✗"]
		_dlg_add_opt(label, _on_event_opt.bind(ev, opt, label, on_done), not ok, i == 0)

func _on_event_opt(ev: Dictionary, opt: Dictionary, label: String, on_done: Callable) -> void:
	var eff: Dictionary = {}
	if opt.has("eff"):
		eff = (opt["eff"] as Dictionary).duplicate(true)
	var report: String = _apply_and_report(eff)
	var res_text: String = str(opt.get("result", ""))
	st.add_log("【%s】%s" % [ev.get("title", "事件"), label.strip_edges()])
	if report != "":
		st.add_log("　→ " + report)
	_refresh_all()
	_save_slot("auto", true)
	_show_result(str(ev.get("title", "")), "", res_text + ("\n\n" + report if report != "" else ""), on_done)

# ============================================================ 行动：小游戏
func _start_mini(kind: String) -> void:
	if st.finished or st.ap <= 0:
		_toast("今天没有行动点了，先入夜吧。")
		return
	var titles := {"dodge": "御剑修行 · 撑过 15 秒", "alchemy": "丹房炼丹 · 炼成三炉", "memory": "静室悟道 · 四对药材"}
	mini_title.text = str(titles.get(kind, ""))
	mini_dim.visible = true
	if mini_node != null:
		mini_node.queue_free()
		mini_node = null
	var node: Control = null
	if kind == "dodge":
		node = MiniDodge.new()
	elif kind == "alchemy":
		node = MiniAlchemy.new()
	else:
		node = MiniMemory.new()
	mini_slot.add_child(node)
	mini_node = node
	node.done.connect(_on_mini_done.bind(kind))
	node.call("begin")

func _mini_give_up() -> void:
	if mini_node != null and mini_node.get("active"):
		mini_node.call("_finish", false, 0)

func _on_mini_done(success: bool, score: int, kind: String) -> void:
	st.ap = maxi(0, st.ap - 1)
	mini_dim.visible = false
	if mini_node != null:
		mini_node.queue_free()
		mini_node = null
	var eff := {}
	var title := ""
	var desc := ""
	if kind == "dodge":
		title = "御剑修行"
		if success:
			eff = {"stat": {"gen": 6, "shen": 5}}
			desc = "你踩着飞剑在林间穿梭，衣角都没被火球燎到。收剑落地时，连呼吸都稳得像老手。"
		else:
			eff = {"stat": {"gen": 2, "shen": 2}}
			desc = "被火球追着打了几个滚。虽然狼狈，但摔下来的时候你护住了要害——这份挨揍的经验也算修行。"
	elif kind == "alchemy":
		title = "丹房炼丹"
		if success:
			eff = {"stat": {"wu": 6, "fu": 5}}
			desc = "三炉丹成，丹香飘出了丹房。连看守丹炉的老道都探进头来，问你师从何人。"
		else:
			eff = {"stat": {"wu": 2, "fu": 2}}
			desc = "炸了两炉。不过炸炉也是门学问：你至少记住了这几种药材凑一起会冒烟。"
	else:
		title = "静室悟道"
		if success:
			eff = {"stat": {"shi": 6, "wu": 4}}
			desc = "你把满桌药材记了个七七八八。闭上眼时，连墙角蚂蚁爬过的声音都听得一清二楚。"
		else:
			eff = {"stat": {"shi": 2, "wu": 2}}
			desc = "记岔了两味药，越翻越乱。但脑子里的那根弦，倒是被磨得又细了一点。"
	var report: String = _apply_and_report(eff)
	st.add_log("【%s】%s　→ %s" % [title, "成功！" if success else "失手了", report])
	_refresh_all()
	_save_slot("auto", true)
	_show_result(title, "", desc + "\n\n" + report, _noop)

# ============================================================ 行动：拜访
func _open_visit_menu() -> void:
	if st.finished or st.ap <= 0:
		_toast("今天没有行动点了。")
		return
	_open_dlg("拜访道侣", "选择今日拜访的人（每位道侣每天只能拜访一次）", "")
	for id in Data.CHAR_ORDER:
		var c: Dictionary = Data.CHARS[id]
		var visited: bool = st.visited_today.get(id, false)
		var ok: bool = st.can_visit(id) and not visited
		var label := "%s · %s  ｜ 好感 %d（%s） ｜ 偏爱 %s" % [c["name"], c["title"], int(st.aff[id]), Data.TIER_NAMES[st.tier_of(id)], c["fav_name"]]
		if visited:
			label += "  ｜ 今日已拜访"
		elif int(st.aff[id]) >= 80 and not st.dual_done.get(id, false):
			label += "  ｜ ♥ 可结同心契（双修）"
		_dlg_add_opt(label, _visit_char.bind(id), not ok, false, 14)
	_dlg_add_opt("算了，再想想", _close_dlg, false, false, 14)

func _visit_char(id: String) -> void:
	if not st.can_visit(id):
		_toast("今日已拜访过，或行动点不足。")
		return
	focus = id
	var res: Dictionary = st.use_visit(id)
	_refresh_all()
	if res["kind"] == "dual":
		# 双修场景：整屏 CG + 分页剧情（带分支），最后一页结算 +8 好感
		_close_dlg()
		_dual_open_page(id, 0)
		return
	# 普通拜访
	var ev: Dictionary = res["ev"]
	_open_dlg("拜访 · " + str(Data.CHARS[id]["name"]), str(Data.CHARS[id]["title"]), str(ev["text"]), str(CHAR_BG.get(id, "bg_room")))
	for i in range(ev["opts"].size()):
		var opt: Dictionary = ev["opts"][i]
		var ok: bool = true
		var label: String = str(opt["text"])
		if opt.has("need"):
			var n: Array = opt["need"]
			ok = int(st.stats[n[0]]) >= int(n[1])
			label += "    【%s≥%d %s】" % [_stat_name(n[0]), int(n[1]), "✓" if ok else "✗"]
		_dlg_add_opt(label, _on_visit_opt.bind(id, opt, label), not ok, i == 0)

func _dual_open_page(id: String, page_idx: int) -> void:
	# 双修分页剧情：Data.DUAL[id].pages 是数组，每页 {"text", "opts"?}；
	# 没有 opts 的页显示「继续 ▸」；最后一页显示「……（继续）」进入结算。
	# 没有 pages 的旧格式（小满）走 text + result 单屏。
	var d: Dictionary = Data.DUAL.get(id, {})
	var c: Dictionary = Data.CHARS.get(id, {})
	var cid: String = str(c.get("name", ""))
	var cgid: String = str(DUAL_CG.get(id, ""))
	var pages: Array = d.get("pages", [])
	var dets: Array = Data.DUAL_DETAIL.get(id, [])
	if pages.is_empty():
		_open_cg(cgid, "双修 · %s · 同心契" % cid, "%s ｜ 同心契" % cid, str(d.get("text", "")))
		if cg_detail != null and dets.size() > 0:
			cg_detail.text = "◈ 动作细节：" + str(dets[0])
			cg_body.size = Vector2(1024, 170)
		_cg_add_opt("……（继续）", _dual_continue.bind(id, str(d.get("result", ""))), true)
		return
	page_idx = clampi(page_idx, 0, pages.size() - 1)
	var pg: Dictionary = pages[page_idx]
	var title: String = str(pg.get("title", "双修 · %s · 同心契" % cid))
	var speaker: String = str(pg.get("speaker", "%s ｜ 同心契" % cid))
	_open_cg(cgid, title, speaker, str(pg.get("text", "")))
	if cg_detail != null:
		cg_body.size = Vector2(1024, 170)
		if page_idx < dets.size():
			cg_detail.text = "◈ 动作细节：" + str(dets[page_idx])
	var opts: Array = pg.get("opts", [])
	if opts.is_empty():
		if page_idx >= pages.size() - 1:
			if id != "xiaoman" and Data.DUAL.has(id):
				_cg_add_opt("进入双修互动 ▸", _open_dual_play.bind(id, false), true)
			else:
				_cg_add_opt("……（继续）", _dual_continue.bind(id, str(d.get("result", ""))), true)
		else:
			var next_idx: int = clampi(int(pg.get("next", page_idx + 1)), page_idx + 1, pages.size() - 1)
			_cg_add_opt("继续 ▸", _dual_open_page.bind(id, next_idx), true)
	else:
		for i in range(opts.size()):
			var o: Dictionary = opts[i]
			_cg_add_opt(str(o.get("text", "……")), _dual_open_page.bind(id, int(o.get("next", page_idx + 1))), i == 0)


func _open_dual_play(id: String, replay: bool) -> void:
	_close_cg()
	if dual_play != null:
		dual_play.queue_free()
		dual_play = null
	dual_play = DualPlay.new()
	dual_play.size = Vector2(W, H)
	ui.add_child(dual_play)
	dual_play.finished.connect(_on_dual_play_finished)
	dual_play.start(self, id, replay)


func _on_dual_play_finished(replay: bool) -> void:
	var id := "linshuang"
	if dual_play != null:
		id = str(dual_play.char_id)
		dual_play.queue_free()
		dual_play = null
	if replay:
		_refresh_all()
		_pet_refresh()
		_save_slot("auto", true)
	else:
		_dual_continue(id, str(Data.DUAL[id].get("result", "")))


func _open_dual_replay() -> void:
	var id := char_view_id
	if not st.dual_done.get(id, false) or id == "xiaoman" or id == "youji":
		return
	_close_char_view()
	_open_dual_play(id, true)


func _dual_continue(id: String, result_text: String) -> void:
	var eff := {"aff": {id: 8}}
	var report: String = _apply_and_report(eff, "同心契已结")
	st.add_log("【双修·%s】同心契初成。" % Data.CHARS[id]["name"])
	_refresh_all()
	_save_slot("auto", true)
	_open_cg(str(DUAL_CG.get(id, "")), "双修 · " + str(Data.CHARS[id]["name"]) + " · 同心契", "同心契 · 初成", result_text + "\n\n" + report)
	if cg_detail != null:
		cg_detail.text = "◈ 余韵：" + str(Data.DUAL_RESULT_DETAIL.get(id, ""))
		cg_body.size = Vector2(1024, 170)
	_cg_add_opt("继续 ▸", _close_cg_and_refresh, true)

func _on_visit_opt(id: String, opt: Dictionary, label: String) -> void:
	var eff := {}
	if opt.has("aff"):
		eff["aff"] = {id: int(opt["aff"])}
		if opt.has("bonus") and opt.has("bonus_val"):
			eff["stat"] = {str(opt["bonus"]): int(opt["bonus_val"])}
	var report: String = _apply_and_report(eff)
	st.add_log("【拜访·%s】%s　→ %s" % [Data.CHARS[id]["name"], label.strip_edges(), report])
	_refresh_all()
	_save_slot("auto", true)
	_show_result("拜访 · " + str(Data.CHARS[id]["name"]), "", str(opt["result"]) + "\n\n" + report, _noop)

# ============================================================ 行动：秘境
func _do_explore() -> void:
	if st.finished or st.ap <= 0:
		_toast("今天没有行动点了。")
		return
	st.ap -= 1
	focus = "youji" if randf() < 0.25 else focus
	var ev: Dictionary = st.explore_event()
	_refresh_all()
	_present_event(ev, false, _noop)

# ============================================================ 入夜 / 结局
func _end_day_pressed() -> void:
	if st.finished:
		_confirm("再来一局", "这一局已经结束了。要放弃当前结局、从第 1 天重新开始吗？（手动存档不会动）", "再来一局", "算了", _open_new_game)
		return
	if st.ap > 0:
		_confirm("入夜", "今天还有 %d 点行动点没用。确定直接入夜吗？" % st.ap, "确定入夜", "再想想", _start_night)
	else:
		_start_night()

func _start_night() -> void:
	var ev: Dictionary = st.night_event_for(st.day)
	ev["title"] = "第 %d 夜 · %s" % [st.day, str(ev.get("title", ""))] if not str(ev.get("title", "")).begins_with("第") else str(ev["title"])
	_present_event(ev, true, _after_night)

func _after_night() -> void:
	if st.day >= GameState.MAX_DAY:
		st.finish_game()
		_save_slot("auto", true)
		_refresh_all()
		_show_ending()
		return
	st.finish_day()
	if st.best_aff() > 0:
		focus = st.best_heroine()
	var lines: Array = Data.MISC_LINES["day_start"]
	st.add_log("—— " + str(lines[(st.day - 1) % lines.size()]).format({"day": st.day, "left": st.days_left()}) + " ——")
	_save_slot("auto", true)
	_refresh_all()
	_toast("第 %d 天开始，行动点已恢复。" % st.day, 2.2)

func _show_ending() -> void:
	var ed: Dictionary = st.ending_data()
	var summary := "\n—— 三十日结算 ——\n"
	var st_parts: Array = []
	for s in Data.STATS:
		st_parts.append("%s %d" % [s[1], int(st.stats[s[0]])])
	summary += "  ".join(st_parts) + "\n"
	var aff_parts: Array = []
	for id in Data.CHAR_ORDER:
		aff_parts.append("%s %d" % [Data.CHARS[id]["name"], int(st.aff[id])])
	summary += "  ".join(aff_parts) + "  ｜ 妖丹线索 %d/6" % st.mystery
	st.add_log("【结局】" + str(ed["title"]))
	_open_cg(str(ENDING_CG.get(st.ending, "cg_end_burst")), str(ed["title"]), "第三十天 · 终", str(ed["text"]) + summary)
	cg_body.add_theme_font_size_override("font_size", 14)
	cg_body.add_theme_constant_override("line_spacing", 4)
	focus = "youji"
	_refresh_all()
	_cg_add_opt("再来一局", _ending_again, true)
	_cg_add_opt("关闭（之后可点右下角「再来一局」）", _close_cg, false)

func _ending_again() -> void:
	_close_cg()
	_open_new_game()

# ============================================================ 存档
func _slot_path(slot: String) -> String:
	return SaveService.slot_path(slot)

func _save_slot(slot: String, silent: bool = false) -> void:
	var data := {
		"state": st.to_dict(),
		"focus": focus,
		"saved_at": Time.get_datetime_string_from_system(false, true),
		"summary": "第 %d 天 ｜ 最高好感 %d ｜ 线索 %d/6" % [st.day, st.best_aff(), st.mystery],
	}
	# 原子写：先写 .tmp，再把上一份好档复制成 .bak，最后重命名替换（写到一半断电/崩了还能从 .bak 读回）
	if SaveService.write_json(_slot_path(slot), data):
		if not silent:
			_toast("已保存到存档 " + slot)
	elif not silent:
		_toast("存档写入失败，请检查磁盘空间。")

func _try_load(slot: String, silent: bool = false) -> bool:
	var p := _slot_path(slot)
	if not FileAccess.file_exists(p) and not FileAccess.file_exists(p + ".bak"):
		if not silent:
			_toast("这个存档位是空的。")
		return false
	var data: Variant = SaveService.read_json(p)
	if not (data is Dictionary):
		data = SaveService.read_json(p + ".bak")   # 正式档损坏/半截时自动回退到备份
	if not (data is Dictionary) or not ((data as Dictionary).get("state", {}) is Dictionary):
		if not silent:
			_toast("存档损坏或版本不兼容，已尝试读取备份。")
		return false
	var d: Dictionary = data
	st.from_dict(d.get("state", {}))
	focus = str(d.get("focus", "linshuang"))
	if not Data.CHARS.has(focus) and focus != "youji":
		focus = "linshuang"
	_refresh_all()
	if not silent:
		_toast("已读取存档：" + str(d.get("summary", "")))
	return true

func _open_saves(mode: String) -> void:
	_open_sub("存档" if mode == "save" else "读档")
	# 直接展示四行：自动 / 1 / 2 / 3
	var slots := [["auto", "自动存档"], ["1", "存档位 1"], ["2", "存档位 2"], ["3", "存档位 3"]]
	var y := 10.0
	for s in slots:
		var path := _slot_path(s[0])
		var info := "（空）"
		var raw: Variant = SaveService.read_json(path)
		if not (raw is Dictionary):
			raw = SaveService.read_json(path + ".bak")
		if raw is Dictionary:
			info = "%s ｜ %s" % [str((raw as Dictionary).get("summary", "")), str((raw as Dictionary).get("saved_at", ""))]
		var row := _make_panel(sub_content, 0, y, 780, 92, Color(0.10, 0.10, 0.20, 0.9))
		_make_label(row, 16, 8, 300, 28, s[1], 17, GOLD)
		var il := _make_label(row, 16, 38, 520, 44, info, 13, Color(1, 1, 1, 0.78))
		il.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if mode == "save" and s[0] != "auto":
			_make_button(row, 610, 26, 74, 40, "保存", _slot_save_pressed.bind(str(s[0])), false, 14)
		if FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak"):
			_make_button(row, 690, 26, 74, 40, "读取", _slot_load_pressed.bind(str(s[0])), true, 14)
		y += 102.0
	_make_label(sub_content, 0, 500, 780, 22, "每个夜晚结束会自动存一次；想手动留档就选 1~3 号位。", 12, Color(1, 1, 1, 0.5))

func _slot_save_pressed(slot: String) -> void:
	_save_slot(slot)
	_open_saves("save")

func _slot_load_pressed(slot: String) -> void:
	_close_sub()
	_close_dlg()
	if _try_load(slot) and st.finished:
		_show_ending()

func _open_sub(title: String) -> void:
	sub_dim.visible = true
	sub_dim.move_to_front()
	sub_title.text = title
	for c in sub_content.get_children():
		sub_content.remove_child(c)
		c.queue_free()

func _close_sub() -> void:
	sub_dim.visible = false

# ============================================================ 图鉴
func _open_gallery() -> void:
	_open_sub("道侣图鉴")
	var idx := 0
	for id in Data.CHAR_ORDER:
		var c: Dictionary = Data.CHARS[id]
		var col := idx % 2
		var row_i := idx / 2
		var card := _make_panel(sub_content, col * 394, row_i * 258, 386, 250, Color(0.10, 0.09, 0.19, 0.94))
		card.clip_contents = true
		var pic = Char2D.new()
		pic.position = Vector2(4, 4)
		pic.size = Vector2(158, 210)
		pic.animate = false
		pic.interactive = false
		pic.set_look(id, "idle", int(st.undress.get(id, 0)))
		card.add_child(pic)
		var tier: int = st.tier_of(id)
		_make_label(card, 166, 4, 210, 26, "%s" % c["name"], 19, Color(str(c["color"])))
		_make_label(card, 166, 30, 210, 18, str(c["title"]), 12, Color(1, 1, 1, 0.6))
		_make_label(card, 166, 48, 210, 20, "好感 %d · %s" % [int(st.aff[id]), Data.TIER_NAMES[tier]], 13, GOLD)
		var bar := _make_bar(card, 166, 70, 206, 7, Color(str(c["color"])))
		bar.value = int(st.aff[id])
		var line := _make_label(card, 166, 80, 210, 44, str(c["tier_line"][tier]), 12, Color("#ffe9c8"))
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		var desc := _make_label(card, 166, 126, 210, 84, "%s  ｜ 偏爱：%s" % [c["desc"], c["fav_name"]], 11, Color(1, 1, 1, 0.62))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		_make_label(card, 8, 218, 286, 24, "已结同心契（双修）" if st.dual_done.get(id, false) else "尚未结同心契", 12, Color("#ff9a8a") if st.dual_done.get(id, false) else Color(1, 1, 1, 0.4))
		_make_button(card, 300, 214, 78, 28, "♥ 互动", _open_char_view_for.bind(id), false, 12)
		idx += 1
	_make_label(sub_content, 0, 516, 780, 18, "好感 ≥80 时拜访她即可结同心契（双修）；第三十夜最高好感 ≥80 可触发续命结局。", 11, Color(1, 1, 1, 0.5))

func _open_help() -> void:
	_open_sub("玩法说明")
	var t := "【目标】三十天内找到道侣续命。第 30 夜结算：4 类结局——结契续命（按对象 4 种 CG）、爆体、隐藏「独身飞升」与隐藏「反向双修」。\n\n"
	t += "【每天】3 点行动点。可用：\n"
	t += "  · 御剑修行（小游戏）→ 根骨 / 身法\n  · 丹房炼丹（小游戏）→ 悟性 / 福缘\n  · 静室悟道（小游戏）→ 神识 / 悟性\n"
	t += "  · 拜访道侣（每人每天一次）→ 好感；选项里的【判定】要看属性够不够\n  · 秘境探索 → 属性、福缘与「妖丹线索」\n\n"
	t += "【入夜】点「结束今日·入夜」触发当夜剧情，选项会影响属性与好感。每个夜晚结束会自动存档。\n\n"
	t += "【好感】陌生 → 相识 → 心动 → 情动 → 可结契（≥80）。好感 ≥80 后拜访会触发双修剧情。\n\n"
	t += "【结局优先级】反向双修（线索≥6 且 神识≥70 福缘≥65）→ 独身飞升（悟性≥80 神识≥80 根骨≥70）→ 续命（最高好感≥80）→ 爆体。\n\n"
	t += "【2D 角色卡】右侧立绘、图鉴卡片、桌宠用的都是 AI 厚涂立绘（带呼吸/摇曳动效），共 4 档衣装：正装→外袍褪下→素白中衣→薄纱寝衣，小满只有 1 档（外袍褪下）。直接点立绘：头=摸头、心口/腿=戳一戳、衣服=褪一层；点右上「♥ 互动」放大查看，可逐层换装、切换 4 位道侣与幽姬，衣装进度自动存档。\n\n"
	t += "【画面】9 张场景背景（演武场/药铺/竹林/画舫/夜宴/灯会/洞穴/静室/庭院）会随事件切换；双修与 7 个结局各有整屏 CG（双修 CG 为循环帧序列）。\n\n"
	t += "【桌宠模式】点顶栏「桌宠模式」，窗口变成透明置顶的小桌宠：左键戳她、拖动移动、右键菜单（回到游戏 / 说句话（接 AI）/ 换一位道侣 / 退出）。\n\n"
	t += "【AI 聊天】桌宠右键「说句话」调用 api_config.json 里的 OpenAI 兼容接口（默认指向本机 Qwen 8080），不走网络也能正常玩。"
	var l := _make_label(sub_content, 6, 4, 768, 420, t, 14, Color(0.94, 0.92, 0.86))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.add_theme_constant_override("line_spacing", 5)
	_make_button(sub_content, 6, 448, 190, 44, "重新开始（清当前局）", _ask_restart, false, 14)
	_make_button(sub_content, 206, 448, 190, 44, "清空全部存档", _ask_clear_saves, false, 14)

func _ask_restart() -> void:
	_close_sub()
	_confirm("重新开始", "确定放弃当前这一局，从第 1 天重新开始吗？（不会删掉手动存档）", "重开", "算了", _open_new_game)

func _ask_clear_saves() -> void:
	_confirm("清空存档", "会删掉自动存档和 1~3 号存档，且无法恢复。确定吗？", "全部清空", "算了", _do_clear_saves)

func _do_clear_saves() -> void:
	for sl in ["auto", "1", "2", "3"]:
		var p := _slot_path(sl)
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	_toast("存档已清空。")
	_close_sub()
	_open_new_game()

# ============================================================ 桌宠模式
func _build_pet_ui() -> void:
	pet_root = Control.new()
	pet_root.position = Vector2.ZERO
	pet_root.size = Vector2(PET_W, PET_H)
	pet_root.visible = false
	pet_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(pet_root)
	pet_root.gui_input.connect(_on_pet_input)

	pet_bubble = Panel.new()
	pet_bubble.position = Vector2(8, 6)
	pet_bubble.size = Vector2(284, 82)
	pet_bubble.add_theme_stylebox_override("panel", _sb(Color(0.12, 0.11, 0.24, 0.92), Color(0.91, 0.78, 0.47, 0.6), 12, 1))
	pet_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pet_root.add_child(pet_bubble)
	pet_bubble_lbl = Label.new()
	pet_bubble_lbl.position = Vector2(10, 6)
	pet_bubble_lbl.size = Vector2(264, 70)
	pet_bubble_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pet_bubble_lbl.add_theme_font_size_override("font_size", 13)
	pet_bubble_lbl.add_theme_color_override("font_color", Color("#fff3d9"))
	pet_bubble_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pet_bubble_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pet_bubble.add_child(pet_bubble_lbl)
	pet_bubble.visible = false

	pet_portrait = Char2D.new()
	pet_portrait.position = Vector2(60, 92)
	pet_portrait.size = Vector2(180, 204)
	pet_portrait.interactive = false
	pet_root.add_child(pet_portrait)
	pet_portrait.pivot_offset = pet_portrait.size * 0.5

	pet_name = _make_label(pet_root, 0, 300, PET_W, 22, "", 15, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	pet_line = _make_label(pet_root, 8, 322, PET_W - 16, 20, "", 11, Color("#ffe9c8"), HORIZONTAL_ALIGNMENT_CENTER)
	pet_hint = _make_label(pet_root, 0, 341, PET_W, 16, "左键戳 · 拖动 · 右键菜单", 10, Color(1, 1, 1, 0.45), HORIZONTAL_ALIGNMENT_CENTER)

	pet_menu = PopupMenu.new()
	pet_menu.add_item("回到游戏", 1)
	pet_menu.add_item("说句话（AI）", 2)
	pet_menu.add_item("换一位道侣", 3)
	pet_menu.add_separator()
	pet_menu.add_item("退出游戏", 4)
	pet_menu.id_pressed.connect(_on_pet_menu)
	add_child(pet_menu)

func _pet_char() -> String:
	if focus == "youji" or not Data.CHARS.has(focus):
		return "linshuang"
	return focus

func _pet_refresh() -> void:
	var id := _pet_char()
	var c: Dictionary = Data.CHARS[id]
	var pex: String = _base_expr(id) if pet_mood_t <= 0.0 else pet_mood
	pet_portrait.set_look(id, pex, int(st.undress.get(id, 0)))
	pet_name.text = "%s · %s" % [c["name"], Data.TIER_NAMES[st.tier_of(id)]]
	var left := st.days_left()
	pet_line.text = "距爆体 %d 天 ｜ 好感 %d ｜ 妖丹线索 %d/6" % [left, int(st.aff[id]), st.mystery]

func _pet_say(text: String, dur: float = 3.2) -> void:
	pet_bubble_lbl.text = text
	pet_bubble.visible = true
	pet_bubble_t = dur

func _enter_pet_mode() -> void:
	if pet_mode:
		return
	_close_dlg()
	_close_sub()
	_close_cg()
	if char_dim != null:
		char_dim.visible = false
	if mini_node != null:
		mini_node.queue_free()
		mini_node = null
	mini_dim.visible = false
	if dual_play != null:
		dual_play.queue_free()
		dual_play = null
	pet_mode = true
	var win := get_window()
	saved_rect = Rect2i(win.position, win.size)
	if not st.finished and st.day >= 1:
		_save_slot("auto", true)
	ui.visible = false
	if bg_layer != null:
		bg_layer.visible = false
	pet_root.visible = true
	# 切窗口：透明、无边框、置顶、小尺寸
	win.borderless = true
	win.always_on_top = true
	win.transparent = true
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_TRANSPARENT, true)
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	win.size = Vector2i(PET_W, PET_H)
	pet_root.size = Vector2(PET_W, PET_H)
	var scr: int = DisplayServer.window_get_current_screen()
	var r: Rect2i = DisplayServer.screen_get_usable_rect(scr)
	if r.size.x > PET_W and r.size.y > PET_H:
		win.position = Vector2i(r.position.x + r.size.x - PET_W - 24, r.position.y + r.size.y - PET_H - 24)
	get_viewport().transparent_bg = true
	RenderingServer.set_default_clear_color(Color(0, 0, 0, 0))
	pet_bubble.visible = false
	pet_click_cd = 0.0
	_pet_refresh()
	pet_portrait.scale = Vector2.ONE
	_pet_say("叫我干嘛呀～", 2.2)

func _exit_pet_mode() -> void:
	if not pet_mode:
		return
	pet_mode = false
	var win := get_window()
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	win.content_scale_size = Vector2i(int(W), int(H))
	win.borderless = false
	win.always_on_top = false
	win.transparent = false
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_TRANSPARENT, false)
	get_viewport().transparent_bg = false
	RenderingServer.set_default_clear_color(Color(0.043, 0.055, 0.13, 1))
	var has_saved: bool = saved_rect.size.x >= 640 and saved_rect.size.y >= 360
	win.size = saved_rect.size if has_saved else Vector2i(int(W), int(H))
	if has_saved:
		# 副屏在主屏左侧/上方时坐标为负，必须无条件恢复
		win.position = saved_rect.position
	pet_root.visible = false
	if bg_layer != null:
		bg_layer.visible = true
	ui.visible = true
	_pet_refresh()
	_refresh_all()

func _on_pet_input(event: InputEvent) -> void:
	if not pet_mode:
		return
	var win := get_window()
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				pet_drag = true
				pet_drag_moved = false
				pet_drag_off = DisplayServer.mouse_get_position() - win.position
			else:
				if pet_drag and not pet_drag_moved:
					_pet_clicked()
				pet_drag = false
				pet_drag_moved = false
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			pet_menu.position = DisplayServer.mouse_get_position()
			pet_menu.popup()
	elif event is InputEventMouseMotion and pet_drag:
		var mp: Vector2i = DisplayServer.mouse_get_position()
		var target: Vector2i = mp - pet_drag_off
		if absi(target.x - win.position.x) + absi(target.y - win.position.y) > 4:
			pet_drag_moved = true
		win.position = target

func _pet_clicked() -> void:
	if pet_click_cd > 0.0:
		return
	pet_click_cd = 1.0
	var id := _pet_char()
	var pool: Array = []
	for k in Data.MISC_LINES["pet_lines"]:
		if k == "default":
			pool.append_array(Data.MISC_LINES["pet_lines"][k])
		elif k == id:
			pool.append_array(Data.MISC_LINES["pet_lines"][k])
	if pool.is_empty():
		pool = Data.MISC_LINES["pet_lines"]["default"]
	var can_gain: bool = not st.finished and int(st.aff[id]) < GameState.AFF_CAP
	if int(st.pet_pat_day) != st.day:
		st.pet_pat_day = st.day
		st.pet_pat_today = 0
	var tail := ""
	if can_gain and int(st.pet_pat_today) < 3:
		st.aff_add(id, 1)
		st.pet_pat_today = int(st.pet_pat_today) + 1
		_pet_refresh()
		tail = "\n（好感 +1，今日还可戳 %d 次）" % (3 - int(st.pet_pat_today))
	elif can_gain:
		tail = "\n（今天戳够 3 次啦，明天再来～）"
	_pet_say(str(pool[randi() % pool.size()]) + tail, 2.4)
	pet_mood = "happy"
	pet_mood_t = 1.2
	if pet_portrait != null:
		pet_portrait.expr = "happy"
	# 小弹跳
	var tw := create_tween()
	pet_portrait.scale = Vector2(1.06, 0.94)
	tw.tween_property(pet_portrait, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_pet_menu(id: int) -> void:
	match id:
		1:
			_exit_pet_mode()
		2:
			_pet_ai_chat()
		3:
			# 换到下一位
			var cur := _pet_char()
			var idx := Data.CHAR_ORDER.find(cur)
			focus = Data.CHAR_ORDER[(idx + 1) % Data.CHAR_ORDER.size()]
			_pet_refresh()
			_pet_say("换成 %s 陪你啦～" % Data.CHARS[focus]["name"], 2.0)
		4:
			_quit_game()

func _load_ai_cfg() -> void:
	ai_cfg = {"enabled": true, "base_url": "http://127.0.0.1:8080/v1", "api_key": "local", "model": "swift-qwen4-35b-a3b-iq3_s", "temperature": 0.9, "max_tokens": 512, "timeout_sec": 20.0}
	# 导出包优先读 exe 同级的 api_config.json（PCK 内 res:// 是虚拟路径，globalize_path 不指向真实文件）
	var cands: Array = []
	var exe_dir: String = OS.get_executable_path().get_base_dir()
	if exe_dir != "":
		cands.append(exe_dir.path_join("api_config.json"))
	cands.append(ProjectSettings.globalize_path("res://api_config.json"))
	var raw: Variant = null
	for p in cands:
		if not FileAccess.file_exists(p):
			continue
		var f := FileAccess.open(p, FileAccess.READ)
		if f == null:
			continue
		var txt: String = f.get_as_text()
		f.close()
		var parsed: Variant = JSON.parse_string(txt)
		if parsed is Dictionary:
			raw = parsed
			break
	if raw is Dictionary:
		for k in ai_cfg.keys():
			if (raw as Dictionary).has(k):
				ai_cfg[k] = raw[k]


func _pet_ai_chat() -> void:
	if ai_busy:
		return
	if not bool(ai_cfg.get("enabled", true)):
		_pet_say("AI 聊天关着，检查 api_config.json。", 2.6)
		return
	var id := _pet_char()
	ai_req_char = id
	var c: Dictionary = Data.CHARS[id]
	var sys := "你在扮演修仙游戏《合欢宗老祖逼我三十天脱单》里的角色「%s」（%s）。性格与口吻参考：%s。玩家是男主角，被种了妖丹，距离爆体还有 %d 天，当前你对他好感 %d。请用一句不超过 40 字的台词回应，保持角色口吻，不出戏，不要解释。" % [c["name"], c["title"], c["desc"], st.days_left(), int(st.aff[id])]
	var user := "（玩家戳了戳你，期待你说点什么）"
	var body := {
		"model": str(ai_cfg.get("model", "default")),
		"messages": [{"role": "system", "content": sys}, {"role": "user", "content": user}],
		"temperature": float(ai_cfg.get("temperature", 0.9)),
		"max_tokens": int(ai_cfg.get("max_tokens", 180)),
		"stream": false,
	}
	var url: String = str(ai_cfg.get("base_url", "")).strip_edges()
	if url.ends_with("/"):
		url = url.substr(0, url.length() - 1)
	url += "/chat/completions"
	var headers := PackedStringArray(["Content-Type: application/json", "Authorization: Bearer " + str(ai_cfg.get("api_key", "local"))])
	ai_busy = true
	http.timeout = float(ai_cfg.get("timeout_sec", 20.0))
	pet_bubble_lbl.text = "……（%s 正在想怎么回你）" % c["name"]
	pet_bubble.visible = true
	pet_bubble_t = 60.0
	var err := http.request(url, headers, HTTPClient.METHOD_POST, JSON.stringify(body))
	if err != OK:
		ai_busy = false
		_pet_say_fallback(id)

func _extract_ai_text(raw_in: String) -> String:
	## 只剥离明确已知的思考标签；未闭合的思考（max_tokens 截断）整段丢弃，交给兜底台词
	var got: String = raw_in.strip_edges()
	var open_t: String = "<" + "think" + ">"
	var close_t: String = "</" + "think" + ">"
	var i_close: int = got.find(close_t)
	if i_close >= 0:
		got = got.substr(i_close + close_t.length()).strip_edges()
	elif got.find(open_t) >= 0:
		return ""
	var tags: Array = [open_t, close_t, "<" + "reasoning" + ">", "</" + "reasoning" + ">", "💭>"]
	var changed: bool = true
	while changed:
		changed = false
		for tg in tags:
			if got.begins_with(str(tg)):
				got = got.substr(str(tg).length()).strip_edges()
				changed = true
	return got.strip_edges()


func _on_ai_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if not ai_busy:
		return
	ai_busy = false
	var id: String = ai_req_char if ai_req_char != "" else _pet_char()
	var got := ""
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		var raw: Variant = JSON.parse_string(body.get_string_from_utf8())
		if raw is Dictionary:
			var choices_v: Variant = (raw as Dictionary).get("choices", [])
			var choices: Array = choices_v if choices_v is Array else []
			if choices.size() > 0 and choices[0] is Dictionary:
				var msg_v: Variant = (choices[0] as Dictionary).get("message", {})
				if msg_v is Dictionary:
					got = _extract_ai_text(str((msg_v as Dictionary).get("content", "")))
	if got == "":
		_pet_say_fallback(id)
	else:
		if got.length() > 90:
			got = got.substr(0, 90) + "…"
		_pet_say(got, 5.0)

func _pet_say_fallback(id: String) -> void:
	var pool: Array = []
	for k in Data.MISC_LINES["pet_lines"]:
		if k == "default":
			pool.append_array(Data.MISC_LINES["pet_lines"][k])
		elif k == id:
			pool.append_array(Data.MISC_LINES["pet_lines"][k])
	if pool.is_empty():
		_pet_say("……", 2.0)
		return
	_pet_say(str(pool[randi() % pool.size()]) + "\n（AI 没连上，先凑合听）", 4.0)


# ============================================================ 场景背景 / CG / 2D 互动
func _get_tex(path: String) -> Texture2D:
	if tex_cache.has(path):
		return tex_cache[path]
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		t = load(path)
	tex_cache[path] = t
	return t


func _bg_for_title(t: String) -> String:
	if t.find("夜宴") >= 0:
		return "bg_banquet"
	if t.find("药圃") >= 0 or t.find("药铺") >= 0 or t.find("卖药") >= 0:
		return "bg_shop"
	if t.find("试剑") >= 0 or t.find("剑穗") >= 0:
		return "bg_practice"
	if t.find("妖穴") >= 0 or t.find("裂隙") >= 0 or t.find("落难") >= 0:
		return "bg_cave"
	if t.find("灯会") >= 0:
		return "bg_lantern"
	if t.find("江心月") >= 0:
		return "bg_boat"
	if t.find("跟丢") >= 0 or t.find("棋局") >= 0 or t.find("灵泉") >= 0:
		return "bg_bamboo"
	if t.find("到期") >= 0:
		return "bg_courtyard"
	if t.find("妖丹") >= 0 or t.find("老祖") >= 0 or t.find("真相") >= 0 or t.find("偷酒") >= 0:
		return "bg_room"
	return "bg_room"


func _base_expr(id: String) -> String:
	var u: int = int(st.undress.get(id, 0))
	if u >= 3 or (Char2D.max_und(id) == 1 and u >= 1):
		return "shy"
	if id != "youji" and st.dual_done.get(id, false):
		return "happy"
	return "idle"


func _pick_line(v: Variant) -> String:
	if v is Array:
		var arr: Array = v
		if arr.is_empty():
			return "……"
		return str(arr[randi() % arr.size()])
	return str(v)


func _set_mood(id: String, ex: String) -> void:
	mood_expr = ex
	mood_t = 3.2
	if portrait_2d != null and focus == id:
		portrait_2d.expr = ex
	if char_dim != null and char_dim.visible and char_view_id == id and char_view_char != null:
		char_view_char.expr = ex


func _refresh_char_expr() -> void:
	if portrait_2d != null:
		var fid: String = focus if (focus == "youji" or Data.CHARS.has(focus)) else "linshuang"
		portrait_2d.set_look(fid, _base_expr(fid), int(st.undress.get(fid, 0)))
	if char_dim != null and char_dim.visible and char_view_char != null:
		char_view_char.expr = _base_expr(char_view_id)


func _on_portrait_part(part: String) -> void:
	var id: String = focus if (focus == "youji" or Data.CHARS.has(focus)) else "linshuang"
	_char_part_action(id, part)


func _char_part_action(id: String, part: String) -> void:
	var lines: Dictionary = Data.TOUCH.get(id, {})
	var und: int = int(st.undress.get(id, 0))
	var line := ""
	var ex := "idle"
	if part == "clothes":
		var cap: int = Char2D.max_und(id)
		if und >= cap:
			line = "再掀就不合适啦……赶紧把衣裳拢好。" if cap <= 1 else "已经一层都不剩了……再点也没得脱啦。"
			ex = "shy"
		else:
			und += 1
			st.undress[id] = und
			ex = "shy"
			line = str(lines.get("strip_%d" % und, "……"))
	elif part == "head":
		ex = "happy"
		line = _pick_line(lines.get("head", ["……"]))
	elif part == "chest":
		ex = "shy"
		line = _pick_line(lines.get("chest", ["……"]))
	elif part == "legs":
		ex = "shy"
		line = _pick_line(lines.get("legs", ["……"]))
	else:
		ex = "idle"
		line = "……"
	_set_mood(id, ex)
	if char_dim != null and char_dim.visible and char_view_id == id:
		char_view_say.text = line
		_refresh_char_view()
	else:
		_toast(line, 3.4)
	_refresh_all()
	_pet_refresh()
	_save_slot("auto", true)


func _char_dress(delta: int) -> void:
	var id := char_view_id
	var old: int = int(st.undress.get(id, 0))
	var und: int = clampi(old + delta, 0, Char2D.max_und(id))
	if und == old:
		return
	st.undress[id] = und
	var lines: Dictionary = Data.TOUCH.get(id, {})
	var text := ""
	if und == 0:
		text = str(lines.get("dress", "重新把衣服穿好了。"))
	else:
		text = str(lines.get("dress_back", "把衣服穿回一层。"))
	_set_mood(id, _base_expr(id))
	char_view_say.text = text
	_refresh_all()
	_refresh_char_view()
	_pet_refresh()
	_save_slot("auto", true)


func _build_cg_ui() -> void:
	cg_root = Control.new()
	cg_root.position = Vector2.ZERO
	cg_root.size = Vector2(W, H)
	cg_root.mouse_filter = Control.MOUSE_FILTER_STOP
	cg_root.visible = false
	ui.add_child(cg_root)
	cg_image = TextureRect.new()
	cg_image.position = Vector2.ZERO
	cg_image.size = Vector2(W, H)
	cg_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cg_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	cg_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cg_image.pivot_offset = Vector2(W * 0.5, H * 0.5)
	cg_root.add_child(cg_image)
	var top_shade := ColorRect.new()
	top_shade.position = Vector2.ZERO
	top_shade.size = Vector2(W, 64)
	top_shade.color = Color(0, 0, 0, 0.30)
	top_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cg_root.add_child(top_shade)
	var panel := _make_panel(cg_root, 40, 380, 1072, 324, Color(0.04, 0.04, 0.10, 0.84), Color(0.91, 0.78, 0.47, 0.55))
	cg_title = _make_label(panel, 24, 8, 1024, 34, "", 23, GOLD)
	cg_speaker = _make_label(panel, 24, 42, 1024, 22, "", 13, Color("#c9a8ff"))
	cg_body = Label.new()
	cg_body.position = Vector2(24, 66)
	cg_body.size = Vector2(1024, 196)
	cg_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cg_body.add_theme_font_size_override("font_size", 16)
	cg_body.add_theme_color_override("font_color", Color(0.95, 0.93, 0.87))
	cg_body.add_theme_constant_override("line_spacing", 5)
	panel.add_child(cg_body)
	cg_opts = HBoxContainer.new()
	cg_opts.position = Vector2(24, 262)
	cg_opts.size = Vector2(1024, 48)
	cg_opts.add_theme_constant_override("separation", 14)
	panel.add_child(cg_opts)
	cg_detail = Label.new()
	cg_detail.position = Vector2(24, 238)
	cg_detail.size = Vector2(1024, 22)
	cg_detail.add_theme_font_size_override("font_size", 13)
	cg_detail.add_theme_color_override("font_color", Color("#ffcf8a"))
	cg_detail.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cg_detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(cg_detail)


func _clear_cg_opts() -> void:
	for c in cg_opts.get_children():
		cg_opts.remove_child(c)
		c.queue_free()


func _open_cg(cg_id: String, title: String, speaker: String, body: String) -> void:
	_close_dlg()
	_flip_stop()
	if cg_id != "" and _flip_start(cg_id):
		pass
	elif cg_id != "":
		cg_image.texture = _get_tex("res://cg/%s.png" % cg_id)
	else:
		cg_image.texture = null
	cg_t = 0.0
	if cg_detail != null:
		cg_detail.text = ""
	if cg_body != null:
		cg_body.size = Vector2(1024, 196)
	cg_title.text = title
	cg_speaker.text = speaker
	cg_body.text = body
	cg_body.add_theme_font_size_override("font_size", 16)
	cg_body.add_theme_constant_override("line_spacing", 5)
	_clear_cg_opts()
	cg_root.visible = true
	cg_root.move_to_front()


func _close_cg() -> void:
	if cg_root != null:
		cg_root.visible = false
		_clear_cg_opts()
	_flip_stop()


# ============================================================ CG 动态画面（帧序列翻页）
func _flip_start(cg_id: String) -> bool:
	var fid: String = cg_id.trim_prefix("cg_dual_")
	var p0 := "res://cg/video/%s/strip_00.jpg" % fid
	if not ResourceLoader.exists(p0):
		return false
	cg_flip_on = true
	cg_flip_id = fid
	cg_flip_t = 0.0
	cg_flip_frame = -1
	cg_flip_tex.clear()
	cg_image.scale = Vector2.ONE
	_flip_set_frame(0)
	return true


func _flip_stop() -> void:
	cg_flip_on = false
	cg_flip_id = ""
	cg_flip_frame = -1
	cg_flip_tex.clear()
	if cg_image != null:
		cg_image.scale = Vector2.ONE


func _flip_strip(si: int) -> Texture2D:
	if si < 0 or si >= FLIP_STRIPS:
		return null
	if cg_flip_tex.has(si):
		return cg_flip_tex[si] as Texture2D
	# 环形保留当前卷与前后两卷（末卷 strip_10 的下一卷是 strip_00），
	# 循环回到第 0 帧时不再驱逐 strip_00，接缝处无需同步重新 load/解码
	var prev: int = (si - 1 + FLIP_STRIPS) % FLIP_STRIPS
	var nxt: int = (si + 1) % FLIP_STRIPS
	for k in cg_flip_tex.keys():
		var ki: int = int(k)
		if ki != si and ki != prev and ki != nxt:
			cg_flip_tex.erase(k)
	var p := "res://cg/video/%s/strip_%02d.jpg" % [cg_flip_id, si]
	if not ResourceLoader.exists(p):
		return null
	var t: Texture2D = load(p)
	cg_flip_tex[si] = t
	return t


func _flip_set_frame(idx: int) -> void:
	if not cg_flip_on or cg_image == null:
		return
	idx = clampi(idx, 0, FLIP_TOTAL - 1)
	if idx == cg_flip_frame:
		return
	var si: int = idx / FLIP_PER
	var tex: Texture2D = _flip_strip(si)
	if tex == null:
		return
	if cg_atlas == null:
		cg_atlas = AtlasTexture.new()
	cg_atlas.atlas = tex
	var j: int = idx % FLIP_PER
	var col: int = j % FLIP_COLS
	var row: int = j / FLIP_COLS
	cg_atlas.region = Rect2(float(col) * FLIP_W, float(row) * FLIP_H, FLIP_W, FLIP_H)
	cg_image.texture = cg_atlas
	cg_flip_frame = idx
	# 预取下一卷（末卷之后回到 strip_00），保持环形缓存完整
	_flip_strip((si + 1) % FLIP_STRIPS)


func _cg_add_opt(text: String, cb: Callable, primary: bool = true) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(380, 44)
	_style_btn(b, primary, 15)
	b.pressed.connect(cb)
	cg_opts.add_child(b)
	return b


func _close_cg_and_refresh() -> void:
	_close_cg()
	_refresh_all()
	_pet_refresh()
	_save_slot("auto", true)


func _build_char_view_ui() -> void:
	char_dim = ColorRect.new()
	char_dim.color = Color(0.03, 0.03, 0.08, 0.94)
	char_dim.position = Vector2.ZERO
	char_dim.size = Vector2(W, H)
	char_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	char_dim.visible = false
	ui.add_child(char_dim)
	var bgt := TextureRect.new()
	bgt.position = Vector2.ZERO
	bgt.size = Vector2(W, H)
	bgt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bgt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bgt.texture = _get_tex("res://bg/bg_courtyard.png")
	bgt.modulate = Color(1, 1, 1, 0.25)
	bgt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	char_dim.add_child(bgt)
	_make_label(char_dim, 40, 16, 420, 32, "♥ 道侣互动 · 2D 换装", 20, GOLD)
	char_view_char = Char2D.new()
	char_view_char.position = Vector2(84, 46)
	char_view_char.size = Vector2(440, 648)
	char_view_char.interactive = true
	char_dim.add_child(char_view_char)
	char_view_char.part_clicked.connect(_on_char_view_part)
	var p := _make_panel(char_dim, 560, 54, 548, 612, Color(0.07, 0.07, 0.16, 0.94), Color(0.91, 0.78, 0.47, 0.6))
	char_view_title = _make_label(p, 24, 12, 500, 34, "", 24, GOLD)
	char_view_sub = _make_label(p, 24, 46, 500, 22, "", 13, Color(1, 1, 1, 0.66))
	char_view_und = _make_label(p, 24, 72, 500, 24, "", 15, Color("#ff9ab2"))
	var say_panel := _make_panel(p, 20, 106, 508, 178, Color(0.04, 0.04, 0.10, 0.86), Color(0.91, 0.78, 0.47, 0.35))
	char_view_say = _make_label(say_panel, 16, 10, 476, 158, "点她试试：摸头、戳一戳、或者……掀她一层衣服。", 16, Color("#ffe9c8"))
	char_view_say.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	char_view_say.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	var grid := GridContainer.new()
	grid.columns = 2
	grid.position = Vector2(20, 300)
	grid.size = Vector2(508, 248)
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	p.add_child(grid)
	_char_grid_btn(grid, "摸摸头", func(): _char_part_action(char_view_id, "head"), false)
	_char_grid_btn(grid, "戳一戳", func(): _char_part_action(char_view_id, "chest"), false)
	char_view_btn_strip = _char_grid_btn(grid, "脱一件", func(): _char_part_action(char_view_id, "clothes"), true)
	char_view_btn_dress = _char_grid_btn(grid, "穿回一件", func(): _char_dress(-1), false)
	char_view_btn_all = 	_char_grid_btn(grid, "全部穿好", func(): _char_dress(-3), false)
	_char_grid_btn(grid, "换一位", _char_view_switch, false)
	char_view_btn_dual = _char_grid_btn(grid, "双修互动", _open_dual_replay, false)
	_char_grid_btn(grid, "关闭", _close_char_view, false)
	var vhint := _make_label(p, 20, 556, 508, 46, "直接点左边立绘也行：头 / 心口 / 衣服 / 腿。衣服每点一次褪一层（正装→外袍褪下→素白中衣→薄纱寝衣；小满只到外袍褪下）。「换一位」切换 4 位道侣与幽姬。", 11, Color(1, 1, 1, 0.5))
	vhint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vhint.vertical_alignment = VERTICAL_ALIGNMENT_TOP


func _char_grid_btn(grid: GridContainer, text: String, cb: Callable, primary: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(244, 52)
	_style_btn(b, primary, 16)
	b.pressed.connect(cb)
	grid.add_child(b)
	return b


func _open_char_view() -> void:
	var id: String = focus if VIEW_ORDER.has(focus) else "linshuang"
	_open_char_view_for(id)


func _open_char_view_for(id: String) -> void:
	_close_dlg()
	_close_sub()
	_close_cg()
	mood_t = 0.0
	char_dim.visible = true
	char_dim.move_to_front()
	char_view_id = id if VIEW_ORDER.has(id) else "linshuang"
	focus = char_view_id
	_refresh_all()
	char_view_say.text = "点她试试：摸头、戳一戳、或者……掀她一层衣服。"
	_refresh_char_view()


func _refresh_char_view() -> void:
	if char_view_char == null:
		return
	var id := char_view_id
	var cap: int = Char2D.max_und(id)
	var und: int = clampi(int(st.undress.get(id, 0)), 0, cap)
	if int(st.undress.get(id, 0)) != und:
		st.undress[id] = und
	var ex: String = _base_expr(id) if mood_t <= 0.0 else mood_expr
	char_view_char.set_look(id, ex, und)
	if id == "youji":
		char_view_title.text = Data.YOUJI["name"]
		char_view_sub.text = "%s ｜ 好感 ——" % Data.YOUJI["title"]
	else:
		var c: Dictionary = Data.CHARS[id]
		char_view_title.text = str(c["name"])
		char_view_sub.text = "%s ｜ 偏爱 %s ｜ 好感 %d（%s）" % [c["title"], c["fav_name"], int(st.aff[id]), Data.TIER_NAMES[st.tier_of(id)]]
	char_view_und.text = "衣装状态：%s（%d / %d 层）" % [UNDRESS_NAMES[und], und, cap]
	char_view_btn_strip.disabled = und >= cap
	char_view_btn_dress.disabled = und <= 0
	char_view_btn_all.disabled = und <= 0
	if char_view_btn_dual != null:
		var can_dual: bool = bool(st.dual_done.get(id, false)) and id != "xiaoman" and id != "youji"
		char_view_btn_dual.disabled = not can_dual
		if can_dual:
			char_view_btn_dual.text = "双修互动"
		elif id == "youji":
			char_view_btn_dual.text = "双修互动（不可用）"
		elif id == "xiaoman":
			char_view_btn_dual.text = "双修互动（仅剧情）"
		else:
			char_view_btn_dual.text = "双修互动（未结契）"


func _on_char_view_part(part: String) -> void:
	_char_part_action(char_view_id, part)


func _char_view_switch() -> void:
	var idx: int = VIEW_ORDER.find(char_view_id)
	char_view_id = VIEW_ORDER[(idx + 1) % VIEW_ORDER.size()]
	mood_t = 0.0
	char_view_say.text = "点她试试：摸头、戳一戳、或者……掀她一层衣服。"
	_refresh_char_view()


func _close_char_view() -> void:
	char_dim.visible = false
	_refresh_all()
	_pet_refresh()
	_save_slot("auto", true)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		# 右上角 × / Alt+F4 关闭也保底存一次自动档（随后由引擎按默认行为退出）
		if not st.finished and st.day >= 1:
			_save_slot("auto", true)


func _quit_game() -> void:
	if not st.finished and st.day >= 1:
		_save_slot("auto", true)
	get_tree().quit()
