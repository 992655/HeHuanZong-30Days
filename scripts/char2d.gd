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

const Live2DModel = preload("res://scripts/live2d_model.gd")

const DW := 360.0
const DH := 440.0
const ART_DIR := "res://art/char/"
const LIVE_CW := 864.0
const LIVE_CH := 1184.0
const GRID_X := 16
const GRID_Y := 22
const MAX_UND := {
	"linshuang": 3, "baizhi": 3, "xiaoman": 1,
	"canglan": 3, "youji": 3,
}
# 热区（设计画布 DW×DH=360×440 的分数表达；数值与原 112,166,136,100 / 66,252,228,96 / 96,348,168,88 一致；衣服与腿不重叠）
const RECT_CHEST := Rect2(DW * (112.0 / 360.0), DH * (166.0 / 440.0), DW * (136.0 / 360.0), DH * (100.0 / 440.0))
const RECT_CLOTHES := Rect2(DW * (66.0 / 360.0), DH * (252.0 / 440.0), DW * (228.0 / 360.0), DH * (96.0 / 440.0))
const RECT_LEGS := Rect2(DW * (96.0 / 360.0), DH * (348.0 / 440.0), DW * (168.0 / 360.0), DH * (88.0 / 440.0))

## 2.5D 流畅度 P0（2026-12-21）：删掉高频波纹与横向噪声，只留
##   呼吸（胸口带横向微张 + 上半身轻抬，脸部刚性 ×0.35）、
##   慢速主体弯曲（相位随高度滞后，像弯腰不是水波）、头顶发梢晚半拍；
##   时间由 GDScript 传 time（暂停/恢复不跳变），move 做平滑淡入淡出。
const SHADER_CODE := """
shader_type canvas_item;
uniform float phase = 0.0;
uniform float time = 0.0;
uniform float move = 1.0;
uniform float amp = 1.0;
uniform float freq = 1.0;

void vertex() {
	float up = 1.0 - UV.y;
	float tt = (time + phase) * freq;
	// 脸部椭圆权重（设计坐标 180,96 → UV 0.5,0.218）：五官尽量刚性
	float ed = length(vec2((UV.x - 0.5) / 0.16, (UV.y - 0.218) / 0.155));
	float face = 1.0 - smoothstep(0.82, 1.12, ed);
	float rigid = mix(1.0, 0.35, face);
	// 呼吸：只在胸口带（UV.y≈0.38~0.60）横向微张 + 上半身轻微抬升
	float chest = exp(-pow((UV.y - 0.49) / 0.14, 2.0));
	float br = sin(tt * 1.5);
	VERTEX.x += (UV.x - 0.5) * 0.007 * br * chest * move * rigid * amp;
	VERTEX.y += -0.0032 * br * (1.0 - smoothstep(0.42, 0.72, UV.y)) * rigid * move * amp;
	// 主体弯曲：相位随高度滞后（脚静止、腰微弯、头跟随）
	VERTEX.x += 0.005 * sin(tt * 0.9 - UV.y * 1.1) * up * up * move * rigid * amp;
	// 头顶 / 发梢区域再滞后跟随半拍
	float hair = (1.0 - smoothstep(0.18, 0.34, UV.y)) * (1.0 - face);
	VERTEX.x += 0.0035 * sin(tt * 0.9 - UV.y * 1.1 - 0.55) * hair * move * amp;
}

// v6.5 质感包：统一打光/调色（左上暖主光 ×1.06、右下冷影 ×0.94、顶部天光、对比/饱和 +3%~7%）
void fragment() {
	vec4 src = texture(TEXTURE, UV);
	vec3 c = src.rgb;
	vec2 d = UV - vec2(0.5, 0.45);
	float t = clamp(0.5 + dot(d, vec2(-0.55, -0.83)) * 1.15, 0.0, 1.0);
	c *= mix(0.94, 1.06, t);
	c += vec3(0.050, 0.028, -0.004) * (t - 0.5) * 2.0;
	c += vec3(-0.010, -0.006, 0.026) * (0.5 - t) * 1.2;
	c += vec3(1.0, 0.95, 0.86) * smoothstep(0.42, 0.0, UV.y) * 0.055;
	c = (c - 0.5) * 1.035 + 0.5;
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	c = mix(vec3(l), c, 1.07);
	COLOR = vec4(clamp(c, 0.0, 1.0) * COLOR.rgb, src.a * COLOR.a);
}
"""

## 每角色幅度 / 频率系数（不要五人一刀切；凌霜走 Live2DModel 已自带整卡动作，这里主要给其余 4 人）
const CHAR_PARAMS := {
	"linshuang": {"amp": 0.80, "freq": 1.00},
	"baizhi": {"amp": 1.15, "freq": 1.00},
	"xiaoman": {"amp": 1.30, "freq": 1.08},
	"canglan": {"amp": 1.00, "freq": 0.94},
	"youji": {"amp": 1.00, "freq": 0.92},
}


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
var expr := "idle":
	set(v):
		expr = v
		if _live != null:
			_live.set_expr(v)
var undress := 0
var interactive := false
var animate := true
var use_cutout := false   # true 时读 art/cut/char/<id>_<und>_fg.png（透明人物层），配合 _bg.png 叠放
var use_live2d := true    # 已接入部件分层的角色（凌霜/白芷）走 Live2DModel；其余角色走网格着色器
var _live: Node = null
var _live_tried := false
var _live_ready := false
var _live_active := false
var t := 0.0
var hover_part := ""
var _s := 1.0
var _ox := 0.0
var _oy := 0.0
var _press := 0.0
var _wob := 0.0
var _click_t := -100.0   # 点击发生的时刻（用 t 计时，振荡从零相位开始）
var _move_amt := 0.0     # 动效淡入淡出系数（跟随 animate 平滑过渡）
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


static func cut_bg_path(id: String, und: int) -> String:
	return "res://art/cut/char/%s_%d_bg.png" % [id, clampi(und, 0, max_und(id))]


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
	set_process(true)
	_update_tex()
	_sync_live()


func _ensure_live() -> void:
	if _live_tried:
		return
	_live_tried = true
	if not use_live2d or not Live2DModel.supports(char_id):
		return
	_live = Live2DModel.new()
	_live.name = "Live2D"
	add_child(_live)
	_live.setup(self)
	_live_ready = true


func _sync_live() -> void:
	if not use_live2d or not Live2DModel.supports(char_id):
		_live_active = false
		return
	_ensure_live()
	if _live_ready and _live != null:
		_live_active = bool(_live.set_look(char_id, expr, undress))
		if _live_active:
			_live.set_look_target(0.0, 0.0)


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
	_sync_live()
	queue_redraw()


func set_talking(v: float) -> void:
	if _live != null and _live_active:
		_live.set_talking(v)


func set_arousal(v: float) -> void:
	if _live != null and _live_active:
		_live.set_arousal(v)


func _update_tex() -> void:
	var key := "%s_%d" % [char_id, undress]
	var mode_key := ("c_" if use_cutout else "n_") + key
	if mode_key == _tex_key and _tex != null:
		return
	_tex_key = mode_key
	var path := ""
	if use_cutout:
		path = ART_DIR.replace("/char/", "/cut/char/") + key + "_fg.png"
		if not ResourceLoader.exists(path):
			path = ""
	if path == "":
		path = ART_DIR + key + ".png"
		if not ResourceLoader.exists(path):
			path = ART_DIR + "%s_0.png" % char_id
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path) if ResourceLoader.exists(path) else null
	_tex = _tex_cache[path]
	_phase = float(char_id.hash() % 628) / 100.0


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	t += minf(delta, 0.05)
	var target: float = 1.0 if animate else 0.0
	_move_amt += (target - _move_amt) * (1.0 - exp(-delta * 3.0))
	if absf(target - _move_amt) < 0.0008:
		_move_amt = target
	_phase_click_decay()
	# 动效关闭且已完全淡出时不再每帧重绘
	if animate or _move_amt > 0.0 or _click_fx_alive():
		queue_redraw()


func _phase_click_decay() -> void:
	# 保留旧字段给外部读取（不再驱动绘制）；点击生命周期内保持重绘
	if _press > 0.0:
		_press = maxf(0.0, _press - 0.04)
	if _wob > 0.0:
		_wob = maxf(0.0, _wob - 0.04)


func _click_fx_alive() -> bool:
	var ct: float = t - _click_t
	return ct >= 0.0 and ct < 1.5


static func params_of(id: String) -> Dictionary:
	return CHAR_PARAMS.get(id, {"amp": 1.0, "freq": 1.0})


func _gui_input(event: InputEvent) -> void:
	if not interactive:
		return
	if event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		var p := _part_at(mm.position)
		if p != hover_part:
			hover_part = p
			queue_redraw()
		if _live_active and _has_xf:
			# 鼠标跟随：局部坐标 → 贴图 UV → 头部/视线目标
			var uv: Vector2 = _last_xf.affine_inverse() * mm.position
			_live.set_look_target(clampf((uv.x - 0.5) * 2.4, -1.0, 1.0), clampf((uv.y * LIVE_CH - 300.0) / 300.0, -1.0, 1.0))
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var part := _part_at(mb.position)
			if part != "":
				_click_t = t
				if _live_active:
					_live.set_bounce(1.0)
				part_clicked.emit(part)
				queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		if hover_part != "":
			hover_part = ""
			queue_redraw()
		if _live_active:
			_live.set_look_target(0.0, 0.0)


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
	if _live_active and _live != null:
		_draw_live()
		return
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
	# 点击：按点击后经过的时间做衰减振荡（sin(ct*15)*exp(-ct*4)），从零相位发力、约 1.5s 内回稳
	var ct: float = t - _click_t
	var click_rot := 0.0
	var click_scale := 1.0
	if ct >= 0.0 and ct < 1.5:
		click_rot = sin(ct * 15.0) * exp(-ct * 4.0) * 0.018
		click_scale = 1.0 + 0.03 * (1.0 - exp(-ct * 16.0)) * exp(-ct * 3.0)
	# 待机：脚底钉住，绕底边中点做纵向呼吸缩放 + 极小旋转；happy 用 sin² 平滑跳动
	var par: Dictionary = params_of(char_id)
	var amp: float = float(par.get("amp", 1.0)) * _move_amt
	var breathe_y: float = 1.0 + 0.003 * sin(t * 1.5 + _phase) * amp
	if expr == "happy":
		breathe_y += 0.010 * pow(sin(t * 3.2 + _phase), 2.0) * amp
	var rot: float = sin(t * 0.9 + _phase) * 0.004 * amp + click_rot
	var s2: float = _s * click_scale
	var th_base: float = DH * s2
	var th: float = th_base * breathe_y
	var cx: float = _ox + DW * _s * 0.5
	var bottom_y: float = _oy + DH * _s   # 脚底位置固定，点击/呼吸都不飘
	var tw: float = th * (float(_tex.get_width()) / maxf(1.0, float(_tex.get_height())))
	# 以底边中点作支点旋转：头顶和上半身动，脚底不飘
	var pivot := Vector2(cx, bottom_y)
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
	var par: Dictionary = params_of(char_id)
	_mat.set_shader_parameter("time", t)
	_mat.set_shader_parameter("move", _move_amt)
	_mat.set_shader_parameter("phase", _phase)
	_mat.set_shader_parameter("amp", float(par.get("amp", 1.0)))
	_mat.set_shader_parameter("freq", float(par.get("freq", 1.0)))
	ci.draw_mesh(_grid, _tex, _last_xf)


func _draw_live() -> void:
	# Live2D 式模型：SubViewport 输出的整张透明人物层按 864:1184 等比铺进 360×440 设计框，
	# 呼吸/歪头/发丝/口型都在模型内部完成，本节点只负责贴图、特效与点击热区。
	if _view != null and _view.visible:
		_view.visible = false
	var out_tex: Texture2D = _live.get_output()
	if out_tex == null:
		_has_xf = false
		return
	var th: float = DH * _s
	var tw: float = th * (LIVE_CW / LIVE_CH)
	var x0: float = _ox + (DW * _s - tw) * 0.5
	var y0: float = _oy
	_last_xf = Transform2D(Vector2(tw, 0.0), Vector2(0.0, th), Vector2(x0, y0))
	_has_xf = true
	draw_texture_rect(out_tex, Rect2(x0, y0, tw, th), false)
	_draw_fx()
	if interactive and hover_part != "":
		_draw_hover_hint()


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
