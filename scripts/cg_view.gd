extends Control
## 整屏 CG 播放器：静态 CG 缓慢推镜 + 动态 CG（cg/video/<id>/strip_XX.jpg，5×2 图集，24fps 环形缓存）
## main 通过 open()/close()/add_opt() 使用；选项按钮回调由调用方传入。

const UI = preload("res://scripts/ui_kit.gd")

# 动态 CG 图集布局（一处集中）：5×2=10 帧/条（FLIP_PER=FLIP_COLS*FLIP_ROWS），11 条共 106 帧；
# 与 cg/video/<id>/strip_XX.jpg 及图集尺寸（FLIP_W×FLIP_H）对应，改图集时同步改这里并跑 run_tests 的 CG 用例。
const FLIP_FPS := 24.0
const FLIP_W := 896.0
const FLIP_H := 512.0
const FLIP_COLS := 5
const FLIP_ROWS := 2
const FLIP_PER := 10   # 每条长图 10 帧（5×2）
const FLIP_TOTAL := 106
const FLIP_STRIPS := 11

var host: Node = null
var title_lbl: Label
var speaker_lbl: Label
var body_lbl: Label
var opts: HBoxContainer
var detail_lbl: Label
var image_rect: TextureRect
var _cg_t := 0.0
var _flip_on := false
var _flip_id := ""
var _flip_t := 0.0
var _flip_frame := -1
var _flip_tex: Dictionary = {}
var _atlas: AtlasTexture = null


func setup(host_ref: Node) -> void:
	host = host_ref
	position = Vector2.ZERO
	size = Vector2(UI.W, UI.H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build()


func _build() -> void:
	image_rect = TextureRect.new()
	image_rect.position = Vector2.ZERO
	image_rect.size = Vector2(UI.W, UI.H)
	image_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image_rect.pivot_offset = Vector2(UI.W * 0.5, UI.H * 0.5)
	add_child(image_rect)
	var top_shade := ColorRect.new()
	top_shade.position = Vector2.ZERO
	top_shade.size = Vector2(UI.W, 64)
	top_shade.color = Color(0, 0, 0, 0.30)
	top_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_shade)
	var panel := UI.panel(self, 40, 380, 1072, 324, Color(0.04, 0.04, 0.10, 0.84), Color(0.91, 0.78, 0.47, 0.55))
	title_lbl = UI.label(panel, 24, 8, 1024, 34, "", 23, UI.GOLD)
	speaker_lbl = UI.label(panel, 24, 42, 1024, 22, "", 13, Color("#c9a8ff"))
	body_lbl = Label.new()
	body_lbl.position = Vector2(24, 66)
	body_lbl.size = Vector2(1024, 196)
	body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_lbl.add_theme_font_size_override("font_size", 16)
	body_lbl.add_theme_color_override("font_color", Color(0.95, 0.93, 0.87))
	body_lbl.add_theme_constant_override("line_spacing", 5)
	panel.add_child(body_lbl)
	opts = HBoxContainer.new()
	opts.position = Vector2(24, 262)
	opts.size = Vector2(1024, 48)
	opts.add_theme_constant_override("separation", 14)
	panel.add_child(opts)
	detail_lbl = Label.new()
	detail_lbl.position = Vector2(24, 238)
	detail_lbl.size = Vector2(1024, 22)
	detail_lbl.add_theme_font_size_override("font_size", 13)
	detail_lbl.add_theme_color_override("font_color", Color("#ffcf8a"))
	detail_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	detail_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(detail_lbl)


func open(cg_id: String, title: String, speaker: String, body: String) -> void:
	if host != null:
		host.call("_close_dlg")
	_flip_stop()
	if cg_id != "" and _flip_start(cg_id):
		pass
	elif cg_id != "":
		image_rect.texture = host.call("_get_tex", "res://cg/%s.png" % cg_id)
	else:
		image_rect.texture = null
	_cg_t = 0.0
	detail_lbl.text = ""
	body_lbl.size = Vector2(1024, 196)
	title_lbl.text = title
	speaker_lbl.text = speaker
	body_lbl.text = body
	body_lbl.add_theme_font_size_override("font_size", 16)
	body_lbl.add_theme_constant_override("line_spacing", 5)
	clear_opts()
	visible = true
	move_to_front()


func close() -> void:
	visible = false
	clear_opts()
	_flip_stop()


func clear_opts() -> void:
	for c in opts.get_children():
		opts.remove_child(c)
		c.queue_free()


func add_opt(text: String, cb: Callable, primary: bool = true) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(380, 44)
	UI.style_btn(b, primary, 15)
	b.pressed.connect(cb)
	opts.add_child(b)
	return b


func set_detail(t: String) -> void:
	if detail_lbl != null:
		detail_lbl.text = t


func set_body_size(w: float, h: float) -> void:
	if body_lbl != null:
		body_lbl.size = Vector2(w, h)


func set_body_style(fs: int, spacing: int) -> void:
	if body_lbl != null:
		body_lbl.add_theme_font_size_override("font_size", fs)
		body_lbl.add_theme_constant_override("line_spacing", spacing)


func _process(delta: float) -> void:
	if not visible:
		return
	if _flip_on:
		# 动态 CG：按 24fps 推进帧序号，到 106 帧回卷（首尾已做交叉混合，循环无缝）
		_flip_t += delta
		var fi: int = int(_flip_t * FLIP_FPS) % FLIP_TOTAL
		_flip_set_frame(fi)
	else:
		# 静态 CG 缓慢推镜：以中心为轴轻微呼吸缩放
		_cg_t += delta
		var z: float = 1.03 + 0.012 * sin(_cg_t * 0.45)
		image_rect.scale = Vector2(z, z)


# ------------------------------------------------------------ 帧序列翻页
func _flip_start(cg_id: String) -> bool:
	var fid: String = cg_id.trim_prefix("cg_dual_")
	var p0 := "res://cg/video/%s/strip_00.jpg" % fid
	if not ResourceLoader.exists(p0):
		return false
	_flip_on = true
	_flip_id = fid
	_flip_t = 0.0
	_flip_frame = -1
	_flip_tex.clear()
	image_rect.scale = Vector2.ONE
	_flip_set_frame(0)
	return true


func _flip_stop() -> void:
	_flip_on = false
	_flip_id = ""
	_flip_frame = -1
	_flip_tex.clear()
	if image_rect != null:
		image_rect.scale = Vector2.ONE


func _flip_strip(si: int) -> Texture2D:
	if si < 0 or si >= FLIP_STRIPS:
		return null
	if _flip_tex.has(si):
		return _flip_tex[si] as Texture2D
	# 环形保留当前卷与前后两卷（末卷 strip_10 的下一卷是 strip_00），
	# 循环回到第 0 帧时不再驱逐 strip_00，接缝处无需同步重新 load/解码
	var prev: int = (si - 1 + FLIP_STRIPS) % FLIP_STRIPS
	var nxt: int = (si + 1) % FLIP_STRIPS
	for k in _flip_tex.keys():
		var ki: int = int(k)
		if ki != si and ki != prev and ki != nxt:
			_flip_tex.erase(k)
	var p := "res://cg/video/%s/strip_%02d.jpg" % [_flip_id, si]
	if not ResourceLoader.exists(p):
		return null
	var t: Texture2D = load(p)
	_flip_tex[si] = t
	return t


func _flip_set_frame(idx: int) -> void:
	if not _flip_on:
		return
	idx = clampi(idx, 0, FLIP_TOTAL - 1)
	if idx == _flip_frame:
		return
	var si: int = idx / FLIP_PER
	var tex: Texture2D = _flip_strip(si)
	if tex == null:
		return
	if _atlas == null:
		_atlas = AtlasTexture.new()
	_atlas.atlas = tex
	var j: int = idx % FLIP_PER
	var col: int = j % FLIP_COLS
	var row: int = j / FLIP_COLS
	_atlas.region = Rect2(float(col) * FLIP_W, float(row) * FLIP_H, FLIP_W, FLIP_H)
	image_rect.texture = _atlas
	_flip_frame = idx
	# 预取下一卷（末卷之后回到 strip_00），保持环形缓存完整
	_flip_strip((si + 1) % FLIP_STRIPS)
