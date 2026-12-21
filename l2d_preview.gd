extends Control
## 合欢宗 · 凌霜 2D 参数台（独立预览场景，v4.8 素颜统一版）
## 运行：Godot --path E:\Games\HeHuanZong res://l2d_preview.tscn
## 人物只用原画人物层 + 程序化腮红/泪/汗，不再贴任何 AI 换眼/换嘴贴片（五官始终是原画）。
## 拖右侧滑块 = 手动模式；点表情按钮 = 回到预设；鼠标移到左边人物上 = 整卡轻移/轻转 + 视线跟随。

const Live2DModel = preload("res://scripts/live2d_model.gd")
const UI = preload("res://scripts/ui_kit.gd")

const W := 1152.0
const H := 720.0
const STAGE_RECT := Rect2(20.0, 14.0, 480.0, 657.7)
const EXPR_BTN := [
	["待机 idle", "idle"], ["开心 happy", "happy"], ["害羞 shy", "shy"], ["生气 angry", "angry"],
	["难过 sad", "sad"], ["撩拨 tease", "tease"], ["高潮 moan", "moan"],
]
const UND_NAMES := ["正装", "外袍褪下", "素白中衣", "薄纱寝衣"]
const SLIDERS := [
	["angle_x", "向左·向右", -1.0, 1.0, 0.0],
	["angle_y", "抬头·低头", -1.0, 1.0, 0.0],
	["angle_z", "歪头", -1.0, 1.0, 0.0],
	["body_x", "身体·左右", -1.0, 1.0, 0.0],
	["body_z", "身体·侧倾", -1.0, 1.0, 0.0],
	["breath", "呼吸", 0.0, 1.0, 0.5],
	["cheek", "腮红", 0.0, 1.0, 0.0],
	["tear", "泪光", 0.0, 1.0, 0.0],
	["sweat", "汗珠", 0.0, 1.0, 0.0],
	["gaze_x", "视线 X", -1.0, 1.0, 0.0],
	["gaze_y", "视线 Y", -1.0, 1.0, 0.0],
	["talk", "说话点头", 0.0, 1.0, 0.0],
	["blink", "闭眼（眨眼）", 0.0, 1.0, 0.0],
]

class Stage extends Control:
	var actor: Node = null
	var on_move: Callable = Callable()

	func _draw() -> void:
		if actor == null:
			return
		var tex: Texture2D = actor.get_output()
		if tex != null:
			draw_texture_rect(tex, Rect2(20.0, 14.0, 480.0, 657.7), false)

	func _gui_input(event: InputEvent) -> void:
		if actor == null:
			return
		if event is InputEventMouseMotion:
			on_move.call((event as InputEventMouseMotion).position)
		elif event is InputEventMouseButton:
			var mb: InputEventMouseButton = event
			if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
				on_move.call(mb.position)


var actor: Node = null
var stage: Stage = null
var bg_rect: TextureRect = null
var _und := 0
var _expr := "idle"
var _manual_on := false
var _sliders: Dictionary = {}
var _val_lbls: Dictionary = {}
var _undo_setup := false


func _ready() -> void:
	# 背景
	var base := ColorRect.new()
	base.position = Vector2.ZERO
	base.size = Vector2(W, H)
	base.color = Color(0.035, 0.035, 0.07)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)
	bg_rect = TextureRect.new()
	bg_rect.position = Vector2(0, 0)
	bg_rect.size = Vector2(540, H)
	bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_rect.modulate = Color(0.92, 0.94, 1.0, 1.0)
	add_child(bg_rect)
	var veil := ColorRect.new()
	veil.position = Vector2(0, 0)
	veil.size = Vector2(540, H)
	veil.color = Color(0.02, 0.02, 0.06, 0.28)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)

	# 模型（节点树里挂在根下；SubViewport 输出由 Stage 画出）
	actor = Live2DModel.new()
	actor.name = "LinshuangModel"
	add_child(actor)
	actor.setup(self)
	stage = Stage.new()
	stage.actor = actor
	stage.on_move = _on_stage_move
	stage.position = Vector2.ZERO
	stage.size = Vector2(540, H)
	stage.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(stage)

	UI.label(self, 24, 680, 516, 28, "左：凌霜 2D 参数角色（v6.0 部件分层：12 层骨骼 + 眨眼 + 后发滞后 + 腮红/泪/汗）｜鼠标移到人物上试跟随", 12, Color(1, 1, 1, 0.72))

	# 右侧参数面板
	var p := UI.panel(self, 554, 8, 584, 704, Color(0.06, 0.06, 0.13, 0.96), Color(0.91, 0.78, 0.47, 0.45))
	UI.label(p, 16, 8, 380, 30, "♥ 凌霜 2D 参数台", 20, UI.GOLD)
	UI.label(p, 300, 14, 268, 22, "素颜统一：不换眼 · 不换嘴 · 不扭曲", 11, Color(1, 1, 1, 0.5), HORIZONTAL_ALIGNMENT_RIGHT)

	# 衣装
	var ux := 16.0
	for k in range(4):
		var b := Button.new()
		b.text = "%d %s" % [k, UND_NAMES[k]]
		b.position = Vector2(ux + k * 138.0, 42)
		b.size = Vector2(132, 32)
		UI.style_btn(b, false, 13)
		b.pressed.connect(_on_und.bind(k))
		p.add_child(b)

	# 表情预设
	for i in range(EXPR_BTN.size()):
		var b := Button.new()
		b.text = str(EXPR_BTN[i][0])
		b.position = Vector2(16 + (i % 4) * 138.0, 82 + (i / 4) * 36.0)
		b.size = Vector2(132, 30)
		UI.style_btn(b, i == 0, 12)
		b.pressed.connect(_on_expr.bind(str(EXPR_BTN[i][1])))
		p.add_child(b)

	# 开关 / 重置
	var cb_wind := CheckBox.new()
	cb_wind.text = "微风（呼吸式轻摆）"
	cb_wind.position = Vector2(12, 156)
	cb_wind.size = Vector2(196, 26)
	cb_wind.button_pressed = true
	cb_wind.add_theme_color_override("font_color", Color(0.94, 0.92, 0.86))
	cb_wind.add_theme_font_size_override("font_size", 12)
	cb_wind.toggled.connect(func(on: bool): actor.set_wind(1.0 if on else 0.0))
	p.add_child(cb_wind)
	var b_reset := Button.new()
	b_reset.text = "回到预设"
	b_reset.position = Vector2(230, 155)
	b_reset.size = Vector2(96, 28)
	UI.style_btn(b_reset, false, 12)
	b_reset.pressed.connect(_on_back_to_expr)
	p.add_child(b_reset)
	var b_zero := Button.new()
	b_zero.text = "滑块归零"
	b_zero.position = Vector2(334, 155)
	b_zero.size = Vector2(96, 28)
	UI.style_btn(b_zero, false, 12)
	b_zero.pressed.connect(_on_zero_sliders)
	p.add_child(b_zero)

	# 滑块
	var y := 194.0
	for row in SLIDERS:
		var key: String = str(row[0])
		UI.label(p, 16, y, 100, 22, str(row[1]), 12, Color(0.94, 0.92, 0.86))
		var s := HSlider.new()
		s.position = Vector2(120, y + 2)
		s.size = Vector2(320, 20)
		s.min_value = float(row[2])
		s.max_value = float(row[3])
		s.step = 0.01
		s.value = float(row[4])
		s.add_theme_color_override("font_color", Color(0.94, 0.92, 0.86))
		s.value_changed.connect(_on_slider.bind(key))
		p.add_child(s)
		_sliders[key] = s
		var vl := UI.label(p, 448, y, 56, 22, "%.2f" % float(row[4]), 12, UI.GOLD)
		_val_lbls[key] = vl
		y += 29.0

	UI.label(p, 16, y + 4, 552, 52, "v6.0 部件分层：身体/剑/后发/头组(脸·眉·眼·嘴·前发)/双手 12 层骨骼驱动；眼层压扁=眨眼，眉转=情绪。\n拖滑块进入手动模式（闭眼滑块=手动眨眼）；点表情按钮回到预设（自动眨眼+各轴弹簧待机）。\n整卡仍不扭曲：所有层只做平移/绕各自支点旋转/等比缩放，五官像素 100% 原画。", 11, Color(1, 1, 1, 0.55))
	_apply_outfit(0, false)
	actor.set_look("linshuang", "idle", 0)


func _apply_outfit(k: int, refresh: bool = true) -> void:
	_und = k
	var path := "res://art/cut/char/linshuang_%d_bg.png" % k
	bg_rect.texture = load(path) if ResourceLoader.exists(path) else null
	if refresh:
		actor.set_look("linshuang", _expr, _und)


func _on_und(k: int) -> void:
	_apply_outfit(k)
	_manual_on = false
	actor.clear_preview()


func _on_expr(ex: String) -> void:
	_expr = ex
	_manual_on = false
	actor.clear_preview()
	actor.set_look("linshuang", ex, _und)


func _on_back_to_expr() -> void:
	_manual_on = false
	actor.clear_preview()
	actor.set_look("linshuang", _expr, _und)
	_undo_setup = true
	for row in SLIDERS:
		var key: String = str(row[0])
		(_sliders[key] as HSlider).value = float(row[4])
		(_val_lbls[key] as Label).text = "%.2f" % float(row[4])
	_undo_setup = false


func _on_zero_sliders() -> void:
	for row in SLIDERS:
		var key: String = str(row[0])
		(_sliders[key] as HSlider).value = float(row[4])
	_on_slider(0.0, "angle_x")


func _on_slider(v: float, key: String) -> void:
	(_val_lbls[key] as Label).text = "%.2f" % v
	if _undo_setup:
		return
	_manual_on = true
	var d := {}
	for k in _sliders.keys():
		d[k] = (_sliders[k] as HSlider).value
	actor.set_preview(d)


func _on_stage_move(pos: Vector2) -> void:
	if _manual_on:
		return
	var uvx: float = (pos.x - STAGE_RECT.position.x) / STAGE_RECT.size.x
	var uvy_px: float = (pos.y - STAGE_RECT.position.y) / STAGE_RECT.size.y * 1184.0
	actor.set_look_target(clampf((uvx - 0.5) * 2.4, -1.0, 1.0), clampf((uvy_px - 300.0) / 300.0, -1.0, 1.0))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_tree().quit()
