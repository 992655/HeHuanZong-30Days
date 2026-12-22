extends RefCounted
## 公共 UI 样式与小部件：颜色、圆角面板、按钮、进度条、夜空背景层
## 只画界面，不碰游戏状态；main / dual_play / 各模块统一从这里取样式。

const W := 1152.0
const H := 720.0
const GOLD := Color("#e8c877")
const DIMTEXT := Color(1, 1, 1, 0.62)
const BG_PANEL := Color(0.07, 0.07, 0.14, 0.90)
const BG_PANEL2 := Color(0.09, 0.08, 0.17, 0.94)
const FONT_COLOR := Color("#f0ead8")
const GOLD_BORDER := Color(0.91, 0.78, 0.47, 0.35)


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
	var t := 0.0

	func _ready() -> void:
		set_process(true)

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		# 天空渐变（上深蓝 → 下暗紫）
		var pts := PackedVector2Array([Vector2(0, 0), Vector2(W, 0), Vector2(W, H), Vector2(0, H)])
		var cols := PackedColorArray([Color("#070b1c"), Color("#0b1030"), Color("#2a1436"), Color("#3a1a30")])
		draw_polygon(pts, cols)
		# 月亮（v6.5：月晕呼吸）
		draw_circle(Vector2(W * 0.80, 118), 78.0 + 5.0 * sin(t * 0.55), Color(1.0, 0.94, 0.78, 0.10 + 0.035 * sin(t * 0.55 + 0.6)))
		draw_circle(Vector2(W * 0.80, 118), 54.0, Color(1.0, 0.95, 0.82, 0.85))
		draw_circle(Vector2(W * 0.815, 108), 46.0, Color("#0b1030"))
		# 星（v6.5：闪烁）
		var rng := RandomNumberGenerator.new()
		rng.seed = 20261220
		for i in range(90):
			var p := Vector2(rng.randf() * W, rng.randf() * H * 0.55)
			var r := rng.randf_range(0.6, 1.8)
			var a0 := rng.randf_range(0.15, 0.6)
			var ph := rng.randf() * TAU
			var sp := rng.randf_range(0.6, 1.9)
			a0 *= 0.62 + 0.38 * sin(t * sp + ph)
			draw_circle(p, r, Color(1, 1, 1, maxf(a0, 0.05)))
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
		# v6.5 浮尘光点（暖色缓慢上升 + 闪烁，让静态背景有呼吸）
		var rng2 := RandomNumberGenerator.new()
		rng2.seed = 9917
		for i in range(26):
			var bx := rng2.randf() * W
			var by := rng2.randf() * H
			var sp2 := rng2.randf_range(4.0, 12.0)
			var ph2 := rng2.randf() * TAU
			var rr := rng2.randf_range(1.2, 2.8)
			var yy := fposmod(by - t * sp2, H)
			var xx := bx + sin(t * 0.5 + ph2) * 14.0
			var fy := yy / H
			var fade := smoothstep(0.0, 0.14, fy) * (1.0 - smoothstep(0.82, 1.0, fy))
			var a := maxf(0.0, 0.30 + 0.30 * sin(t * 1.3 + ph2)) * fade
			draw_circle(Vector2(xx, yy), rr, Color(1.0, 0.90, 0.72, a * 0.85))


static func sb(bg: Color, border: Color, radius: int = 10, bw: int = 1) -> StyleBoxFlat:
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


static func panel(parent: Node, x: float, y: float, w: float, h: float, bg: Color = BG_PANEL, border: Color = GOLD_BORDER) -> Panel:
	var p := Panel.new()
	p.position = Vector2(x, y)
	p.size = Vector2(w, h)
	p.add_theme_stylebox_override("panel", sb(bg, border, 10, 1))
	parent.add_child(p)
	return p


static func label(parent: Node, x: float, y: float, w: float, h: float, text: String, fs: int = 14, color: Color = FONT_COLOR, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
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


static func style_btn(b: Button, primary: bool = false, fs: int = 15) -> void:
	var normal := sb(Color("#5a2a2f") if primary else Color("#232345"), Color("#e8c877") if primary else Color("#7a6aa8"), 8, 1)
	var hover := sb(Color("#7a3438") if primary else Color("#2e2e5a"), Color("#ffe08a"), 8, 2)
	var pressed := sb(Color("#3f1c20") if primary else Color("#1a1a36"), Color("#ffe08a"), 8, 2)
	var disabled := sb(Color(0.16, 0.16, 0.24, 0.6), Color(0.4, 0.4, 0.5, 0.5), 8, 1)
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


static func button(parent: Node, x: float, y: float, w: float, h: float, text: String, cb: Callable, primary: bool = false, fs: int = 15) -> Button:
	var b := Button.new()
	b.position = Vector2(x, y)
	b.size = Vector2(w, h)
	b.text = text
	style_btn(b, primary, fs)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


static func bar(parent: Node, x: float, y: float, w: float, h: float, color: Color, maxv: float = 100.0) -> Bar:
	var b := Bar.new()
	b.position = Vector2(x, y)
	b.size = Vector2(w, h)
	b.custom_minimum_size = Vector2(w, h)
	b.color = color
	b.maxv = maxv
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(b)
	return b
