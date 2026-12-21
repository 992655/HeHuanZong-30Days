extends Control
## 2D 立绘角色卡：AI 厚涂立绘（art/char/{id}_{und}.png），圆角透明
## 4 位道侣 + 幽姬，逐层换装 0→3（外袍褪下 / 素白中衣 / 薄纱寝衣），
## 点击头/心口/衣服/腿触发 part_clicked 信号。设计画布 360×440，自动等比缩放。
## 小满（师妹）观感偏幼，只做保守的 1 层换装，上限见 MAX_UND。
## 动效（2026-12-21 评审后修订）：
##   · 只有内嵌子节点 MeshView 挂顶点着色器（呼吸 / 摇曳 / 点击弹跳），
##     本节点不挂 material，所以 _draw_fx 的特效与悬浮提示文字不再被 shader 扭曲；
##   · 命中判定用绘制时的真实变换逆推（贴图宽高比 / 旋转 / 缩放 / 呼吸位移），
##     不再按 360×440 固定画布硬算；热区：头 / 心口 / 衣服 / 腿互不遮挡。

signal part_clicked(part: String)

const DW := 360.0
const DH := 440.0
const ART_DIR := "res://art/char/"
const GRID_X := 16
const GRID_Y := 22
const MAX_UND := {
	"linshuang": 3, "baizhi": 3, "xiaoman": 1,
	"canglan": 3, "youji": 3,
}
# 热区（设计坐标 360×440；衣服与腿不再重叠）
const RECT_CHEST := Rect2(112, 166, 136, 100)
const RECT_CLOTHES := Rect2(66, 252, 228, 96)
const RECT_LEGS := Rect2(96, 348, 168, 88)

const SHADER_CODE := """
shader_type canvas_item;
uniform float phase = 0.0;
uniform float move = 1.0;

void vertex() {
	float h = clamp(UV.y, 0.0, 1.0);
	float top = 1.0 - h;
	float tt = TIME + phase;
	// 呼吸：上半身轻轻抬起，胸口处横向微微张开（约 3 秒一息）
	float b = sin(tt * 1.95);
	VERTEX.y += -0.0085 * move * b * top * (0.35 + 0.65 * top);
	VERTEX.x += (UV.x - 0.5) * 0.013 * move * b * top;
	// 摇曳：越靠上摆幅越大，像头和发丝在轻轻晃
	float s1 = sin(tt * 1.15 + h * 2.4);
	VERTEX.x += 0.016 * move * s1 * top * top;
	// 二次小摆动：发梢、衣袖的细碎晃动
	VERTEX.x += 0.005 * move * sin(tt * 2.6 + h * 6.0) * top * top * top;
	VERTEX.y += 0.003 * move * sin(tt * 1.7 + UV.x * 5.0) * top;
}
"""


class MeshView extends Control:
	## 只负责画网格立绘（挂着色器材质）；特效与提示由父节点 Char2D 直接绘制
	var host: Control = null

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE

	func _draw() -> void:
		if host != null:
			host._draw_mesh(self)


static var _shader: Shader = null
static var _grid: ArrayMesh = null
static var _tex_cache: Dictionary = {}

var char_id := "linshuang"
var expr := "idle"
var undress := 0
var interactive := false
var animate := true
var t := 0.0
var hover_part := ""
var _s := 1.0
var _ox := 0.0
var _oy := 0.0
var _press := 0.0
var _wob := 0.0
var _phase := 0.0
var _mat: ShaderMaterial = null
var _tex: Texture2D = null
var _tex_key := ""
var _view: MeshView = null
var _last_xf := Transform2D.IDENTITY
var _has_xf := false


func _init() -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER_CODE
	_mat = ShaderMaterial.new()
	_mat.shader = _shader


static func max_und(id: String) -> int:
	return int(MAX_UND.get(id, 3))


static func _ensure_grid() -> void:
	if _grid != null:
		return
	var verts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for j in range(GRID_Y + 1):
		var v: float = float(j) / float(GRID_Y)
		for i in range(GRID_X + 1):
			var u: float = float(i) / float(GRID_X)
			verts.append(Vector2(u, v))
			uvs.append(Vector2(u, v))
	for j in range(GRID_Y):
		for i in range(GRID_X):
			var a: int = j * (GRID_X + 1) + i
			var b: int = a + 1
			var c: int = a + GRID_X + 1
			var d: int = c + 1
			idx.append(a)
			idx.append(b)
			idx.append(c)
			idx.append(b)
			idx.append(d)
			idx.append(c)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	_grid = ArrayMesh.new()
	_grid.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE
	_ensure_view()
	set_process(animate)
	_update_tex()


func _ensure_view() -> void:
	if _view != null:
		return
	_view = MeshView.new()
	_view.host = self
	_view.material = _mat
	_view.position = Vector2.ZERO
	_view.size = size
	add_child(_view)


func set_look(id: String, ex: String = "idle", und: int = 0) -> void:
	char_id = id if MAX_UND.has(id) else "linshuang"
	expr = ex
	undress = clampi(und, 0, max_und(char_id))
	_update_tex()
	queue_redraw()


func _update_tex() -> void:
	var key := "%s_%d" % [char_id, undress]
	if key == _tex_key and _tex != null:
		return
	_tex_key = key
	var path: String = ART_DIR + key + ".png"
	if not ResourceLoader.exists(path):
		path = ART_DIR + "%s_0.png" % char_id
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path) if ResourceLoader.exists(path) else null
	_tex = _tex_cache[path]
	_phase = float(char_id.hash() % 628) / 100.0


func _process(delta: float) -> void:
	if not animate or not is_visible_in_tree():
		return
	t += delta
	_press = maxf(0.0, _press - delta * 4.0)
	_wob = maxf(0.0, _wob - delta * 3.2)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not interactive:
		return
	if event is InputEventMouseMotion:
		var p := _part_at((event as InputEventMouseMotion).position)
		if p != hover_part:
			hover_part = p
			queue_redraw()
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var part := _part_at(mb.position)
			if part != "":
				_press = 1.0
				_wob = 1.0
				part_clicked.emit(part)
				queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		if hover_part != "":
			hover_part = ""
			queue_redraw()


func _part_at(local: Vector2) -> String:
	if _s <= 0.001 or not _has_xf:
		return ""
	# 用上一帧绘制的真实变换逆推回贴图 UV（含旋转 / 缩放 / 呼吸位移 / 宽高比）
	var uv: Vector2 = _last_xf.affine_inverse() * local
	if uv.x < 0.0 or uv.x > 1.0 or uv.y < 0.0 or uv.y > 1.0:
		return ""
	var v: Vector2 = Vector2(uv.x * DW, uv.y * DH)
	# 头（椭圆，按立绘头部位置）
	var dx: float = (v.x - 180.0) / 58.0
	var dy: float = (v.y - 96.0) / 68.0
	if dx * dx + dy * dy <= 1.0:
		return "head"
	if RECT_CHEST.has_point(v):
		return "chest"
	if undress < max_und(char_id) and RECT_CLOTHES.has_point(v):
		return "clothes"
	if RECT_LEGS.has_point(v):
		return "legs"
	return ""


# ============================================================ 绘制
func _draw() -> void:
	if size.x < 2.0 or size.y < 2.0:
		return
	_s = minf(size.x / DW, size.y / DH)
	_ox = (size.x - DW * _s) * 0.5
	_oy = (size.y - DH * _s) * 0.5
	if _tex == null:
		_has_xf = false
		if _view != null and _view.visible:
			_view.visible = false
		return
	_ensure_grid()
	_ensure_view()
	if not _view.visible:
		_view.visible = true
	_view.size = size
	var bob: float = 0.0
	var rot: float = 0.0
	if animate:
		bob = sin(t * 2.1) * 1.4 * _s
		if expr == "happy":
			bob -= absf(sin(t * 3.6)) * 3.4 * _s
		rot = sin(t * 1.15 + _phase) * 0.011 + sin(t * 24.0) * 0.05 * _wob
	var ps: float = 1.0 + 0.028 * _press
	var s2: float = _s * ps
	var cx: float = _ox + DW * _s * 0.5
	var cy: float = _oy + DH * _s * 0.5 + bob
	var th: float = DH * s2
	var tw: float = th * (float(_tex.get_width()) / maxf(1.0, float(_tex.get_height())))
	# 以底边中点作支点旋转：头顶和上半身动，脚底不飘
	var pivot := Vector2(cx, cy + th * 0.5)
	var bx: Vector2 = Vector2(cos(rot), sin(rot)) * tw
	var by: Vector2 = Vector2(-sin(rot), cos(rot)) * th
	var origin: Vector2 = pivot - bx * 0.5 - by
	_last_xf = Transform2D(bx, by, origin)
	_has_xf = true
	# 网格立绘交给子节点（挂着色器），本节点随后画无 shader 的特效与提示
	_view.queue_redraw()
	_draw_fx()
	if interactive and hover_part != "":
		_draw_hover_hint()


func _draw_mesh(ci: CanvasItem) -> void:
	if _tex == null or _mat == null:
		return
	_mat.set_shader_parameter("move", 1.0 if animate else 0.0)
	_mat.set_shader_parameter("phase", _phase)
	ci.draw_mesh(_grid, _tex, _last_xf)


func _p(x: float, y: float) -> Vector2:
	return Vector2(_ox + x * _s, _oy + y * _s)


func _to_local_design(v: Vector2) -> Vector2:
	return _last_xf * Vector2(v.x / DW, v.y / DH)


func _heart(c: Vector2, r: float, col: Color) -> void:
	draw_circle(c + Vector2(-r * 0.52, -r * 0.22) * _s, r * 0.62 * _s, col)
	draw_circle(c + Vector2(r * 0.52, -r * 0.22) * _s, r * 0.62 * _s, col)
	var pts := PackedVector2Array([
		c + Vector2(-r * 1.05, 0.0) * _s,
		c + Vector2(r * 1.05, 0.0) * _s,
		c + Vector2(0.0, r * 1.18) * _s,
	])
	draw_colored_polygon(pts, col)


func _draw_fx() -> void:
	var f := ThemeDB.fallback_font
	if expr == "happy":
		for i in range(3):
			var ph: float = fmod(t * 0.8 + i * 0.37, 1.0)
			var c := _p(262.0 + sin(ph * TAU + i) * 12.0, 78.0 - ph * 44.0)
			_heart(c, 6.5 + 2.0 * ph, Color(1.0, 0.52, 0.66, (1.0 - ph) * 0.9))
	elif expr == "angry":
		var a := _p(268.0, 56.0)
		for side in [-1.0, 1.0]:
			draw_polyline(PackedVector2Array([
				a + Vector2(0.0, 0.0),
				a + Vector2(side * 9.0, 0.0) * _s,
				a + Vector2(side * 9.0, -9.0) * _s,
			]), Color("#ff4a5a"), 3.0 * _s, true)
	elif expr == "shy":
		for i in range(2):
			var ph2: float = fmod(t * 0.7 + i * 0.5, 1.0)
			_heart(_p(256.0 + i * 13.0, 86.0 - ph2 * 34.0), 4.6, Color(1.0, 0.48, 0.62, (1.0 - ph2) * 0.75))
	elif expr == "sad":
		var c2 := _p(214.0, 108.0)
		draw_circle(c2, 3.2 * _s, Color(0.62, 0.84, 1.0, 0.85))
	elif expr == "sleep":
		var zc := Color(0.86, 0.90, 1.0, 0.85)
		draw_string(f, _p(246.0, 76.0), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, int(20 * _s), zc)
		draw_string(f, _p(264.0, 58.0), "Z", HORIZONTAL_ALIGNMENT_LEFT, -1, int(26 * _s), zc)
	if undress >= 3:
		for i in range(3):
			var ph3: float = fmod(t * 0.55 + i * 0.33, 1.0)
			_heart(_p(236.0 + i * 13.0, 104.0 - ph3 * 52.0), 5.2, Color(1.0, 0.5, 0.66, (1.0 - ph3) * 0.8))


func _draw_hover_hint() -> void:
	var r := Rect2()
	var label := ""
	if hover_part == "head":
		r = Rect2(120, 28, 120, 132)
		label = "摸摸头"
	elif hover_part == "chest":
		r = RECT_CHEST
		label = "戳一戳"
	elif hover_part == "clothes":
		r = RECT_CLOTHES
		label = "褪一件"
	elif hover_part == "legs":
		r = RECT_LEGS
		label = "戳一戳"
	if r.size == Vector2.ZERO or not _has_xf:
		return
	var p0: Vector2 = _to_local_design(Vector2(r.position.x, r.position.y))
	var p1: Vector2 = _to_local_design(Vector2(r.position.x + r.size.x, r.position.y))
	var p2: Vector2 = _to_local_design(Vector2(r.position.x + r.size.x, r.position.y + r.size.y))
	var p3: Vector2 = _to_local_design(Vector2(r.position.x, r.position.y + r.size.y))
	var a: float = 0.55 + 0.25 * sin(t * 6.0)
	draw_colored_polygon(PackedVector2Array([p0, p1, p2, p3]), Color(1, 1, 1, 0.06))
	draw_polyline(PackedVector2Array([p0, p1, p2, p3, p0]), Color(1, 0.9, 0.62, a), 2.0, true)
	var top_y: float = minf(minf(p0.y, p1.y), minf(p2.y, p3.y))
	var cx: float = (p0.x + p1.x + p2.x + p3.x) * 0.25
	draw_string(ThemeDB.fallback_font, Vector2(cx - 100.0, top_y - 6.0), label, HORIZONTAL_ALIGNMENT_CENTER, 200.0, 15, Color(1.0, 0.94, 0.75, 0.95))
