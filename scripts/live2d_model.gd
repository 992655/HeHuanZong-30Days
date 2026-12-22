extends Node
## 合欢宗 · 2D 参数角色运行时（v6.4：凌霜 12 层 + 白芷 13 层，逐角色 RIGS 表）
##
## 用路线 C 从原画拆出的部件（art/live2d_parts/<char>_<und>/01_body.png …），
## 在 SubViewport 里按骨骼树逐层摆位——不再是「一张整卡刚性变换」，而是真正的分部件驱动：
##   身体骨骼  → 01_body（呼吸缩放 / 重心平移 / 侧倾 / 点击回弹）
##      ├ 剑骨 → 02_sword（仅凌霜；握点为轴，跟随身体的滞后轻摆）
##   后发骨    → 03/02_hair_back（束发处为轴，二阶弹簧滞后 + 微风摆动）
##   头骨      → face / brow / eye / mouth / 狐耳(白芷 ear_L/ear_R) / hair_front（绕颈根转头/歪头/点头）
##               · 眼层绕各自眼心垂直压扁 = 真·眨眼；表情 = 眼睑半垂 + 眉位移/转动 + 嘴形 + 视线
##               · 五官层相对前发有 ±2px 视差滑移（转头时的立体感）
##               · fx 特效层（腮红/泪/汗）挂在头骨里，跟着脸走
##   双手骨    → hand_L / hand_R（与身体同变换，绘制在最上）
##
## 逐角色的层表 / 支点 / 表情表在 RIGS；supports(id) 按 RIGS + 四档部件文件存在性判断，
## 缺任一层或目录不存在返回 false（调用方 Char2D 自动回退网格 shader，不会崩）。
## 动作层沿用 v5.0 的参数体系：各轴错周期待机、非对称呼吸、二阶阻尼弹簧（≤8ms 子步）、说话单向点头、
## 点击 squash & stretch、自动眨眼、后发/前发/剑 follow-through。对外接口与 v4.8–v6.3 一致。

class Spring:
	## 二阶阻尼弹簧：omega = 固有角频率(rad/s)，zeta = 阻尼比（<1 有回弹）
	var x := 0.0
	var v := 0.0

	func step(tgt: float, omega: float, zeta: float, dt: float) -> float:
		# 子步积分（≤8ms/步）：让 25fps 录屏与 60fps 实机的弹簧曲线一致，不因大 dt 砍掉峰值
		var n: int = maxi(1, int(ceil(dt / 0.008)))
		var h: float = dt / float(n)
		for i in range(n):
			var a: float = -2.0 * zeta * omega * v - omega * omega * (x - tgt)
			v += a * h
			x += v * h
		return x

	func snap(val: float) -> void:
		x = val
		v = 0.0

const CW := 864.0
const CH := 1184.0
const VW := 864
const VH := 1184
const PARTS_DIR_FMT := "res://art/live2d_parts/%s_%d/%s.png"
const FG_FMT := "res://art/cut/char/%s_%d_fg.png"
const SHADER_FX := "res://scripts/shaders/l2d_fx.gdshader"
const SHADER_GRADE := "res://scripts/shaders/l2d_grade.gdshader"

## 逐角色骨骼配置（v6.4）：
##   layers：按绘制顺序（底→顶）列 [层文件名, 部件种类]；种类决定挂哪根骨骼、用哪个 pivot
##   pivots：864×1184 画布坐标（从 art/live2d_parts/<id>_0 各层 alpha 包围盒实测）
## 凌霜 = 12 层（含 02_sword）；白芷 = 13 层（无剑；新增狐耳 09_ear_L / 10_ear_R，随头骨）。
const RIGS := {
	"linshuang": {
		"layers": [
			["01_body", "body"], ["02_sword", "sword"], ["03_hair_back", "hair"],
			["04_face", "face"], ["05_brow_L", "browL"], ["06_brow_R", "browR"],
			["07_eye_L", "eyeL"], ["08_eye_R", "eyeR"], ["09_mouth", "mouth"],
			["10_hair_front", "hair_front"], ["11_hand_L", "handL"], ["12_hand_R", "handR"],
		],
		"pivots": {
			"body": Vector2(432.0, 1040.0), "neck": Vector2(452.0, 425.0), "hair": Vector2(330.0, 150.0),
			"grip": Vector2(703.0, 800.0), "hair_front": Vector2(450.0, 190.0),
			"eyeL": Vector2(429.0, 299.5), "eyeR": Vector2(504.0, 305.0),
			"browL": Vector2(438.0, 288.0), "browR": Vector2(511.0, 291.0), "mouth": Vector2(463.0, 370.5),
		},
	},
	"baizhi": {
		"layers": [
			["01_body", "body"], ["02_hair_back", "hair"], ["03_face", "face"],
			["04_brow_L", "browL"], ["05_brow_R", "browR"], ["06_eye_L", "eyeL"], ["07_eye_R", "eyeR"],
			["08_mouth", "mouth"], ["09_ear_L", "ear"], ["10_ear_R", "ear"],
			["11_hair_front", "hair_front"], ["12_hand_L", "handL"], ["13_hand_R", "handR"],
		],
		"pivots": {
			"body": Vector2(432.0, 1040.0), "neck": Vector2(424.0, 425.0), "hair": Vector2(430.0, 140.0),
			"hair_front": Vector2(435.0, 130.0),
			"eyeL": Vector2(369.0, 322.0), "eyeR": Vector2(462.0, 300.0),
			"browL": Vector2(376.0, 299.0), "browR": Vector2(458.0, 286.0), "mouth": Vector2(430.0, 384.0),
		},
	},
}

static var _supports_cache: Dictionary = {}

# ── 幅度常量（像素 / 度 / 比例）
const R_BODY_X := 10.0         # 重心左右平移 px（每 1.0）
const R_BODY_TILT_X := 0.14    # 重心平移带的同向微倾（度）
const R_BODY_Z := 1.10         # 身体侧倾（度）
const R_BREATH_SY := 0.0065    # 呼吸：上身纵向伸缩（绕衣摆）
const R_BREATH_SX := 0.0030    # 呼吸：横向补偿
const R_HEAD_X := 7.0          # 转头：头组平移 px
const R_HEAD_Y := 9.0          # 抬头/低头：头组平移 px
const R_HEAD_TURN := 1.35      # 转头：头部随旋（度）
const R_HEAD_TILT := 2.30      # 歪头角（度）
const R_FEATURE_SLIDE := 2.2   # 转头时五官相对前发的视差滑移 px
const R_HAIR_X := 0.70         # 后发根跟随头部位移比例
const R_HAIR_ROT_X := 1.7      # 后发滞后摆（度 / 每 1.0 ang_x）
const R_HAIR_ROT_Z := 0.8      # 后发滞后摆（度 / 每 1.0 ang_z）
const R_HAIR_WIND := 0.55      # 后发微风摆动（度）
const R_HF_ROT_X := 0.95       # 前发滞后微旋（度 / 每 1.0 ang_x）
const R_HF_ROT_Z := 0.55       # 前发滞后微旋（度 / 每 1.0 ang_z）
const R_SWORD_WIND := 0.45
const R_BOUNCE_Y := 10.0       # 点击回弹：下沉 px
const R_BOUNCE_SX := 0.005     # 点击回弹：横向微扩
const R_BOUNCE_SY := 0.012     # 点击回弹：纵向微压
const M_HEAD_LAG_Y := 3.5      # 头比胸廓晚跟上呼吸的 overlap（px）
const M_NOD_Y := 9.0           # 说话点头：单向下压 px
const M_NOD_X := 1.2           # 说话次级轻摇 px
const G_GAZE_PX := Vector2(1.1, 0.8)  # 视线：眼层整体微移 px
const BLINK_SQUASH := 0.94     # 闭眼时眼层纵向压到 1-0.94

# 待机微动周期（≈ CubismBreath 默认周期，互不锁相）
const IDLE_T_SWAY := 6.53
const IDLE_T_BOB := 3.53
const IDLE_T_TILT := 5.53
const IDLE_T_BODY := 15.53
const IDLE_A_SWAY := 0.18
const IDLE_A_BOB := 0.10
const IDLE_A_TILT := 0.14
const IDLE_A_BODY := 0.10
const BREATH_PERIOD := 3.6
const INHALE_FRAC := 0.40

## 表情：姿态 / 视线 / 氛围（与 v5.0 同一张表）
const EXPR := {
	"idle": {"bias_x": 0.0, "bias_y": 0.0, "lean": 0.0, "cheek": 0.0, "tear": 0.0, "sweat": 0.0, "breath": 1.0},
	"happy": {"bias_x": 0.0, "bias_y": -0.16, "lean": 0.17, "cheek": 0.42, "tear": 0.0, "sweat": 0.0, "breath": 1.15},
	"shy": {"bias_x": -0.32, "bias_y": 0.26, "lean": -0.21, "cheek": 0.88, "tear": 0.14, "sweat": 0.0, "breath": 1.25},
	"angry": {"bias_x": 0.0, "bias_y": -0.08, "lean": 0.27, "cheek": 0.30, "tear": 0.0, "sweat": 0.10, "breath": 1.30},
	"sad": {"bias_x": 0.0, "bias_y": 0.36, "lean": -0.25, "cheek": 0.25, "tear": 0.75, "sweat": 0.0, "breath": 1.05},
	"tease": {"bias_x": 0.0, "bias_y": 0.12, "lean": 0.07, "cheek": 0.65, "tear": 0.15, "sweat": 0.10, "breath": 1.40},
	"moan": {"bias_x": 0.0, "bias_y": -0.20, "lean": 0.0, "cheek": 0.95, "tear": 0.50, "sweat": 0.50, "breath": 1.85},
}

## 表情：部件级形变（眉位移/转度、眼睑竖缩放、嘴竖缩放、头额外低头 px）
const RIG_EXPR := {
	"idle": {"browL_dy": 0.0, "browR_dy": 0.0, "browL_rot": 0.0, "browR_rot": 0.0, "eye_sy": 1.0, "mouth_sy": 1.0, "head_dy": 0.0},
	"happy": {"browL_dy": -1.6, "browR_dy": -1.6, "browL_rot": 3.0, "browR_rot": -3.0, "eye_sy": 0.86, "mouth_sy": 1.07, "head_dy": -1.5},
	"shy": {"browL_dy": 0.5, "browR_dy": 0.5, "browL_rot": -2.0, "browR_rot": 2.0, "eye_sy": 0.92, "mouth_sy": 0.98, "head_dy": 0.8},
	"angry": {"browL_dy": 2.2, "browR_dy": 2.2, "browL_rot": 8.0, "browR_rot": -8.0, "eye_sy": 0.90, "mouth_sy": 0.96, "head_dy": 1.2},
	"sad": {"browL_dy": 0.3, "browR_dy": 0.3, "browL_rot": -8.0, "browR_rot": 8.0, "eye_sy": 0.84, "mouth_sy": 0.97, "head_dy": 2.4},
	"tease": {"browL_dy": -1.0, "browR_dy": -2.2, "browL_rot": 2.0, "browR_rot": -5.0, "eye_sy": 0.88, "mouth_sy": 1.04, "head_dy": -0.6},
	"moan": {"browL_dy": -1.8, "browR_dy": -1.8, "browL_rot": -4.0, "browR_rot": 4.0, "eye_sy": 0.58, "mouth_sy": 1.14, "head_dy": -2.0},
}

static var _tex_cache: Dictionary = {}
static var _shader_cache: Dictionary = {}
static var _dummy_tex: Texture2D = null

var host: Control = null
var built := false
var active := false
var char_id := ""
var expr := "idle"
var undress := -1

# 参数状态（经平滑 / 弹簧）
var t := 0.0
var ang_x := 0.0
var ang_y := 0.0
var ang_z := 0.0
var body_x := 0.0
var body_z := 0.0
var breath := 0.2
var breath_phase := 0.6
var p_cheek := 0.0
var p_tear := 0.0
var p_sweat := 0.0
var p_gaze_x := 0.0
var p_gaze_y := 0.0
var p_lean := 0.0
var p_breath_speed := 1.0

# 惯性弹簧通道（二阶）
var _sp_sway := Spring.new()
var _sp_bob := Spring.new()
var _sp_tilt := Spring.new()
var _sp_bx := Spring.new()
var _sp_bz := Spring.new()
var _sp_gx := Spring.new()
var _sp_gy := Spring.new()
var _sp_hair := Spring.new()
var _sp_hf := Spring.new()
var _sp_sword := Spring.new()

# 输入
var _target_x := 0.0
var _target_y := 0.0
var _look_x := 0.0
var _look_y := 0.0
var _talk := 0.0
var _talk_hold := 0.0
var _arousal := 0.0
var _arousal_s := 0.0

# 整卡动作
var _wind := 1.0
var _bounce := 0.0
var _bounce_v := 0.0
var _gaze_px := Vector2.ZERO
var _nod_env := 0.0
var _nod_phase := 0.0
var _sac_t := 2.0
var _sac_x := 0.0
var _sac_y := 0.0

# 眨眼
var _blink_t := 2.4
var _blink_ph := -1.0
var _blink := 0.0

# 部件级表情平滑通道
var _rig_ch: Dictionary = {"browL_dy": 0.0, "browR_dy": 0.0, "browL_rot": 0.0, "browR_rot": 0.0,
	"eye_sy": 1.0, "mouth_sy": 1.0, "head_dy": 0.0}

# 预览手动覆写
var _manual := false
var _man := {}

var vp: SubViewport = null
var _rig_root: Control = null
var _rig: Dictionary = {}
var _rig_char := ""
var _r: Dictionary = {}         # 部件种类 -> TextureRect（body/sword/hair/face/browL/browR/eyeL/eyeR/mouth/ear/hair_front/handL/handR）
var body_bone: Control = null
var sword_bone: Control = null
var hair_bone: Control = null
var head_bone: Control = null
var hand_l_bone: Control = null
var hand_r_bone: Control = null
var rects: Dictionary = {}
var under_rect: TextureRect = null
var fx_rect: TextureRect = null
var fx_mat: ShaderMaterial = null
var grade_mat: ShaderMaterial = null


## 该角色所有层名（按绘制顺序）；未登记角色返回 []。
static func layer_names(id: String) -> Array:
	if not RIGS.has(id):
		return []
	var out: Array = []
	for pair in RIGS[id]["layers"]:
		out.append(pair[0])
	return out


static func supports(id: String) -> bool:
	## 判据：RIGS 已登记 + 四档衣装 × 全部层文件都能 load（缺任一张 → false，回退网格 shader）
	if _supports_cache.has(id):
		return bool(_supports_cache[id])
	var ok := RIGS.has(id)
	if ok:
		for u in range(4):
			for pair in RIGS[id]["layers"]:
				if not ResourceLoader.exists(PARTS_DIR_FMT % [id, u, pair[0]]):
					ok = false
					break
			if not ok:
				break
	_supports_cache[id] = ok
	return ok


func setup(host_ref: Control) -> void:
	host = host_ref
	if built:
		return
	built = true
	_dummy_tex = ImageTexture.create_from_image(Image.create(2, 2, false, Image.FORMAT_RGBA8))
	_load_shaders()
	vp = SubViewport.new()
	vp.size = Vector2i(VW, VH)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.handle_input_locally = false
	vp.gui_disable_input = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	# char_id 若在 setup 前已设（set_look 先调）则在此时补建骨骼
	if char_id != "" and supports(char_id):
		_ensure_rig(char_id)
	set_process(true)


func _ensure_rig(id: String) -> void:
	if _rig_char == id and _rig_root != null and is_instance_valid(_rig_root):
		return
	_build_rig(id)


func _build_rig(id: String) -> void:
	## 按 RIGS[id] 重建全部骨骼与层节点（可换角色重建：先释放旧的 _rig_root）
	_rig = RIGS[id]
	_rig_char = id
	var piv: Dictionary = _rig["pivots"]
	if _rig_root != null and is_instance_valid(_rig_root):
		vp.remove_child(_rig_root)
		_rig_root.queue_free()
	_rig_root = Control.new()
	_rig_root.position = Vector2.ZERO
	_rig_root.size = Vector2(CW, CH)
	_rig_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vp.add_child(_rig_root)
	rects.clear()
	_r.clear()
	body_bone = null
	sword_bone = null
	hair_bone = null
	head_bone = null
	hand_l_bone = null
	hand_r_bone = null
	under_rect = null
	fx_rect = null

	var head_layers: Array = []
	var hand_layers: Array = []
	body_bone = _bone(_rig_root, piv["body"])
	# 垫底整图（原画 fg）：只在部件相对错位的最小缝隙里露出，避免透出背景
	under_rect = _layer(body_bone, "")
	for pair in _rig["layers"]:
		var nm: String = pair[0]
		var kind: String = pair[1]
		if kind == "body":
			rects[nm] = _layer(body_bone, nm)
			_r["body"] = rects[nm]
		elif kind == "sword":
			sword_bone = _bone(body_bone, piv["grip"])
			rects[nm] = _layer(sword_bone, nm)
			_r["sword"] = rects[nm]
		elif kind == "hair":
			hair_bone = _bone(_rig_root, piv["hair"])
			rects[nm] = _layer(hair_bone, nm)
			_r["hair"] = rects[nm]
		elif kind == "handL" or kind == "handR":
			hand_layers.append(pair)
		else:
			head_layers.append(pair)

	# 头骨（颈根为轴）：脸 / 眉 / 眼 / 嘴 / 耳 / 前发 / 情绪特效，按 layers 顺序叠
	head_bone = _bone(_rig_root, piv["neck"])
	for pair in head_layers:
		var nm2: String = pair[0]
		var kind2: String = pair[1]
		rects[nm2] = _layer(head_bone, nm2)
		_r[kind2] = rects[nm2]
	fx_rect = _layer(head_bone, "")
	fx_rect.material = fx_mat
	fx_rect.texture = _dummy_tex

	# 双手（最上层，跟随身体变换）
	for pair in hand_layers:
		var nm3: String = pair[0]
		var kind3: String = pair[1]
		var hb: Control = _bone(_rig_root, piv["body"])
		if kind3 == "handL":
			hand_l_bone = hb
		else:
			hand_r_bone = hb
		rects[nm3] = _layer(hb, nm3)
		_r[kind3] = rects[nm3]

	# 各部件绕自身枢轴旋转/缩放
	(_r["browL"] as TextureRect).pivot_offset = piv["browL"]
	(_r["browR"] as TextureRect).pivot_offset = piv["browR"]
	(_r["eyeL"] as TextureRect).pivot_offset = piv["eyeL"]
	(_r["eyeR"] as TextureRect).pivot_offset = piv["eyeR"]
	(_r["mouth"] as TextureRect).pivot_offset = piv["mouth"]
	(_r["hair_front"] as TextureRect).pivot_offset = piv["hair_front"]


func _load_shaders() -> void:
	if _shader_cache.is_empty():
		_shader_cache["fx"] = load(SHADER_FX)
		_shader_cache["grade"] = load(SHADER_GRADE)
	grade_mat = ShaderMaterial.new()
	grade_mat.shader = _shader_cache["grade"]
	fx_mat = ShaderMaterial.new()
	fx_mat.shader = _shader_cache["fx"]
	fx_mat.set_shader_parameter("u_shift", Vector2.ZERO)
	fx_mat.set_shader_parameter("u_rot", 0.0)
	fx_mat.set_shader_parameter("u_scale", Vector2.ONE)
	fx_mat.set_shader_parameter("u_pivot", Vector2(432.0, 990.0))


func _bone(parent: Node, pivot: Vector2) -> Control:
	var b := Control.new()
	b.position = Vector2.ZERO
	b.size = Vector2(CW, CH)
	b.pivot_offset = pivot
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(b)
	return b


func _layer(parent: Node, _name: String) -> TextureRect:
	var r := TextureRect.new()
	r.position = Vector2.ZERO
	r.size = Vector2(CW, CH)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.texture = _dummy_tex
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if grade_mat != null:
		r.material = grade_mat
	parent.add_child(r)
	return r


static func _tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _tex_cache[path] as Texture2D


func get_output() -> Texture2D:
	if vp == null:
		return null
	return vp.get_texture()


func set_look(id: String, ex: String = "idle", und: int = 0) -> bool:
	if not supports(id):
		char_id = id
		active = false
		if vp != null:
			vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return false
	var changed := false
	if id != char_id or id != _rig_char:
		char_id = id
		if built:
			_ensure_rig(id)
			undress = -1
		changed = true
	var ex2: String = ex if EXPR.has(ex) else "idle"
	if ex2 != expr:
		expr = ex2
		changed = true
	var u: int = clampi(und, 0, 3)
	if u != undress:
		undress = u
		_apply_outfit(u)
		changed = true
	active = true
	if built and changed:
		_bounce_v += 3.0
	return true


func set_expr(ex: String) -> void:
	var ex2: String = ex if EXPR.has(ex) else "idle"
	if ex2 != expr:
		expr = ex2
		if built:
			_bounce_v += 3.0


func set_look_target(x: float, y: float) -> void:
	_target_x = clampf(x, -1.0, 1.0)
	_target_y = clampf(y, -1.0, 1.0)


func set_talking(amount: float) -> void:
	_talk = clampf(amount, 0.0, 1.0)
	_talk_hold = 0.16


func set_arousal(v: float) -> void:
	_arousal = clampf(v, 0.0, 1.0)


func set_bounce(strength: float = 1.0) -> void:
	if built:
		_bounce_v += 12.0 * clampf(strength, 0.0, 2.0)


func set_wind(w: float) -> void:
	_wind = clampf(w, 0.0, 1.5)


func _apply_outfit(u: int) -> void:
	if rects.is_empty():
		return
	for pair in RIGS[char_id]["layers"]:
		var n: String = pair[0]
		var tx: Texture2D = _tex(PARTS_DIR_FMT % [char_id, u, n])
		(rects[n] as TextureRect).texture = tx if tx != null else _dummy_tex
	if under_rect != null:
		var ut: Texture2D = _tex(FG_FMT % [char_id, u])
		under_rect.texture = ut if ut != null else _dummy_tex


func set_preview(overrides: Dictionary) -> void:
	if overrides.is_empty():
		clear_preview()
		return
	_manual = true
	_man = overrides.duplicate()


func clear_preview() -> void:
	_manual = false
	_man = {}


# ============================================================ 曲线
static func _br_curve(ph: float) -> float:
	# 非对称呼吸曲线：吸气占 INHALE_FRAC、呼气占其余，两端 cos 缓动；返回 0..1（0=呼尽，1=吸满）
	var u: float = fposmod(ph / TAU, 1.0)
	var x: float
	if u < INHALE_FRAC:
		x = u / INHALE_FRAC
	else:
		x = 1.0 - (u - INHALE_FRAC) / (1.0 - INHALE_FRAC)
	return 0.5 - 0.5 * cos(x * PI)


# ============================================================ 每帧
func _process(delta: float) -> void:
	if not built:
		return
	var vis: bool = host != null and is_instance_valid(host) and host is CanvasItem and (host as CanvasItem).is_visible_in_tree()
	if not active or not vis:
		if vp.render_target_update_mode != SubViewport.UPDATE_DISABLED:
			vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	if vp.render_target_update_mode != SubViewport.UPDATE_ALWAYS:
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var dt: float = minf(delta, 0.05)
	if dt <= 0.0:
		return
	t += dt
	_update_params(dt)
	_update_physics(dt)
	_apply_rig(dt)


func _sm(cur: float, tgt: float, rate: float, dt: float) -> float:
	return cur + (tgt - cur) * (1.0 - exp(-rate * dt))


func _update_params(dt: float) -> void:
	_arousal_s = _sm(_arousal_s, _arousal, 3.0, dt)
	if _manual:
		_talk = clampf(float(_man.get("talk", 0.0)), 0.0, 1.0)
	else:
		_talk_hold -= dt
		if _talk_hold <= 0.0:
			_talk = maxf(0.0, _talk - dt * 4.5)
	var T: Dictionary = EXPR.get(expr, EXPR["idle"])

	var tgt_cheek: float = clampf(float(T["cheek"]) + _arousal_s * 0.30, 0.0, 1.0)
	var tgt_tear: float = clampf(float(T["tear"]) + _arousal_s * 0.18, 0.0, 1.0)
	var tgt_sweat: float = clampf(float(T["sweat"]) + _arousal_s * 0.22, 0.0, 1.0)
	var bias_x: float = float(T["bias_x"])
	var bias_y: float = float(T["bias_y"])
	var tgt_lean: float = float(T["lean"])
	var tgt_breath_speed: float = float(T["breath"]) + _arousal_s * 0.9 + _talk * 0.35
	var man_angles: bool = false

	if _manual:
		tgt_cheek = float(_man.get("cheek", tgt_cheek))
		tgt_tear = float(_man.get("tear", tgt_tear))
		tgt_sweat = float(_man.get("sweat", tgt_sweat))
		tgt_breath_speed = 1.0
		man_angles = true

	p_cheek = _sm(p_cheek, clampf(tgt_cheek, 0.0, 1.0), 3.2, dt)
	p_tear = _sm(p_tear, clampf(tgt_tear, 0.0, 1.0), 3.6, dt)
	p_sweat = _sm(p_sweat, clampf(tgt_sweat, 0.0, 1.0), 3.6, dt)
	p_lean = _sm(p_lean, tgt_lean, 4.0, dt)
	p_breath_speed = _sm(p_breath_speed, tgt_breath_speed, 2.0, dt)

	_nod_env = _sm(_nod_env, _talk, 9.0, dt)
	if _nod_env < 0.002 and _talk <= 0.0:
		_nod_env = 0.0
	_nod_phase += dt * TAU * (1.55 + 0.50 * _arousal_s)

	if not man_angles:
		_look_x = _sm(_look_x, _target_x, 9.0, dt)
		_look_y = _sm(_look_y, _target_y, 9.0, dt)
		_sac_t -= dt
		if _sac_t <= 0.0:
			_sac_t = randf_range(2.6, 5.2)
			_sac_x = randf_range(-0.28, 0.28)
			_sac_y = randf_range(-0.18, 0.18)

		var w: float = _wind
		var idle_sway: float = w * IDLE_A_SWAY * sin(TAU * t / IDLE_T_SWAY)
		var idle_bob: float = w * IDLE_A_BOB * sin(TAU * t / IDLE_T_BOB + 0.7)
		var idle_tilt: float = w * IDLE_A_TILT * sin(TAU * t / IDLE_T_TILT + 1.9)
		var idle_body: float = w * IDLE_A_BODY * sin(TAU * t / IDLE_T_BODY + 0.4)

		var tgt_sway: float = _look_x * 0.75 + bias_x * 0.60 + idle_sway
		var tgt_bob: float = _look_y * 0.50 + bias_y * 0.90 + idle_bob
		var tgt_tilt: float = p_lean + idle_tilt
		ang_x = clampf(_sp_sway.step(tgt_sway, 5.0, 0.62, dt), -1.0, 1.5)
		ang_y = clampf(_sp_bob.step(tgt_bob, 5.5, 0.70, dt), -1.0, 1.0)
		ang_z = clampf(_sp_tilt.step(tgt_tilt, 3.8, 0.55, dt), -1.0, 1.0)
		body_x = clampf(_sp_bx.step(idle_body, 3.0, 0.80, dt), -1.0, 1.0)
		body_z = clampf(_sp_bz.step(0.0, 3.0, 0.80, dt), -1.0, 1.0)

		var gx: float = _look_x * 0.80 + bias_x * 0.95 + 0.06 * w * sin(TAU * t / 4.9 + 0.4) + _sac_x
		var gy: float = _look_y * 0.72 + bias_y * 1.00 + 0.04 * w * sin(TAU * t / 6.1 + 1.8) + _sac_y
		p_gaze_x = clampf(_sp_gx.step(clampf(gx, -1.0, 1.0), 16.0, 0.85, dt), -1.0, 1.0)
		p_gaze_y = clampf(_sp_gy.step(clampf(gy, -1.0, 1.0), 16.0, 0.85, dt), -1.0, 1.0)
	else:
		ang_x = clampf(_sp_sway.step(clampf(float(_man.get("angle_x", 0.0)), -1.0, 1.0), 14.0, 0.90, dt), -1.0, 1.5)
		ang_y = clampf(_sp_bob.step(clampf(float(_man.get("angle_y", 0.0)), -1.0, 1.0), 14.0, 0.90, dt), -1.0, 1.0)
		ang_z = clampf(_sp_tilt.step(clampf(float(_man.get("angle_z", 0.0)), -1.0, 1.0), 14.0, 0.90, dt), -1.0, 1.0)
		body_x = clampf(_sp_bx.step(clampf(float(_man.get("body_x", 0.0)), -1.0, 1.0), 14.0, 0.90, dt), -1.0, 1.0)
		body_z = clampf(_sp_bz.step(clampf(float(_man.get("body_z", 0.0)), -1.0, 1.0), 14.0, 0.90, dt), -1.0, 1.0)
		p_gaze_x = clampf(_sp_gx.step(clampf(float(_man.get("gaze_x", 0.0)), -1.0, 1.0), 14.0, 0.90, dt), -1.0, 1.0)
		p_gaze_y = clampf(_sp_gy.step(clampf(float(_man.get("gaze_y", 0.0)), -1.0, 1.0), 14.0, 0.90, dt), -1.0, 1.0)

	if _manual and _man.has("breath"):
		breath = _sm(breath, clampf(float(_man["breath"]), 0.0, 1.0), 10.0, dt)
	else:
		breath_phase += dt * p_breath_speed * TAU / BREATH_PERIOD
		var br: float = _br_curve(breath_phase)
		breath = 0.12 + 0.88 * br * (1.0 + 0.18 * _arousal_s + 0.08 * _talk)
		breath = clampf(breath, 0.0, 1.25)

	_gaze_px = Vector2(p_gaze_x * G_GAZE_PX.x, p_gaze_y * G_GAZE_PX.y)
	_update_blink(dt)
	# 部件级表情通道平滑
	var R: Dictionary = RIG_EXPR.get(expr, RIG_EXPR["idle"])
	for k in R.keys():
		_rig_ch[k] = _sm(float(_rig_ch[k]), float(R[k]), 6.0, dt)


func _update_blink(dt: float) -> void:
	if _manual:
		_blink = clampf(float(_man.get("blink", 0.0)), 0.0, 1.0)
		return
	if _blink_ph >= 0.0:
		_blink_ph += dt / 0.24
		var p: float = _blink_ph
		if p >= 1.0:
			_blink_ph = -1.0
			_blink = 0.0
			_blink_t = randf_range(1.9, 4.8) * (1.0 - 0.28 * _arousal_s)
		elif p < 0.36:
			_blink = smoothstep(0.0, 1.0, p / 0.36)
		elif p < 0.52:
			_blink = 1.0
		else:
			_blink = 1.0 - smoothstep(0.0, 1.0, (p - 0.52) / 0.48)
	else:
		_blink_t -= dt
		if _blink_t <= 0.0:
			_blink_ph = 0.0


func _update_physics(dt: float) -> void:
	# 点击/切装回弹弹簧：ω≈13 rad/s（≈2Hz），ζ≈0.33 → 一次明显的弹回再衰减（子步积分）
	var n: int = maxi(1, int(ceil(dt / 0.008)))
	var h: float = dt / float(n)
	for i in range(n):
		_bounce_v += (-170.0 * _bounce - 8.5 * _bounce_v) * h
		_bounce += _bounce_v * h
	_bounce = clampf(_bounce, -1.2, 1.2)


# ============================================================ 部件摆位
func _apply_rig(dt: float) -> void:
	var br: float = breath - 0.5
	# ── 身体（绕衣摆：重心平移 + 侧倾 + 呼吸缩放 + 点击回弹）
	var body_rot: float = deg_to_rad(body_z * R_BODY_Z + body_x * R_BODY_TILT_X)
	var body_pos := Vector2(body_x * R_BODY_X, _bounce * R_BOUNCE_Y)
	var body_sc := Vector2(1.0 + br * R_BREATH_SX + _bounce * R_BOUNCE_SX,
		1.0 + br * R_BREATH_SY - _bounce * R_BOUNCE_SY)
	for b in [body_bone, hand_l_bone, hand_r_bone]:
		if b != null:
			(b as Control).position = body_pos
			(b as Control).rotation = body_rot
			(b as Control).scale = body_sc

	# ── 剑：绕握点滞后轻摆（挂在身体骨骼下，继承身体变换）
	var s_tgt: float = -(body_z * 0.95 + body_x * 0.35) + _wind * R_SWORD_WIND * sin(TAU * t / 4.3 + 1.0)
	if sword_bone != null:
		sword_bone.rotation = deg_to_rad(_sp_sword.step(s_tgt, 4.5, 0.42, dt))

	# ── 头组（绕颈根：转头 / 歪头 / 抬头低头 / 点头 / 呼吸 overlap）
	var down: float = _br_curve(_nod_phase)
	var lag: float = _br_curve(breath_phase - 0.55) - 0.5
	var head_x: float = ang_x * R_HEAD_X + _nod_env * M_NOD_X * sin(_nod_phase * 0.5)
	var head_y: float = ang_y * R_HEAD_Y + float(_rig_ch["head_dy"]) + _nod_env * M_NOD_Y * down + lag * M_HEAD_LAG_Y
	if head_bone != null:
		head_bone.position = Vector2(head_x, head_y)
		head_bone.rotation = deg_to_rad(ang_x * R_HEAD_TURN + ang_z * R_HEAD_TILT)

	# ── 后发：束发处为轴，根跟随头、发梢滞后（二阶弹簧）+ 微风
	if hair_bone != null:
		hair_bone.position = Vector2(head_x * R_HAIR_X, head_y * 0.8)
		var h_tgt: float = ang_x * R_HAIR_ROT_X + ang_z * R_HAIR_ROT_Z + _wind * R_HAIR_WIND * sin(TAU * t / 4.7 + 0.6)
		hair_bone.rotation = deg_to_rad(_sp_hair.step(h_tgt, 4.2, 0.45, dt))

	# ── 前发：随头转，另有极轻的滞后微旋（狐耳随头骨整体动，无独立弹簧）
	if _r.has("hair_front"):
		var hf_tgt: float = ang_x * R_HF_ROT_X + ang_z * R_HF_ROT_Z
		(_r["hair_front"] as TextureRect).rotation = deg_to_rad(_sp_hf.step(hf_tgt, 5.2, 0.50, dt))

	# ── 五官：转头视差滑移 + 表情通道 + 眨眼 + 视线
	var fdx: float = ang_x * R_FEATURE_SLIDE
	if _r.has("face"):
		(_r["face"] as TextureRect).position = Vector2(fdx, 0.0)
	if _r.has("browL"):
		var bl := _r["browL"] as TextureRect
		bl.position = Vector2(fdx, float(_rig_ch["browL_dy"]))
		bl.rotation = deg_to_rad(float(_rig_ch["browL_rot"]))
	if _r.has("browR"):
		var brt := _r["browR"] as TextureRect
		brt.position = Vector2(fdx, float(_rig_ch["browR_dy"]))
		brt.rotation = deg_to_rad(float(_rig_ch["browR_rot"]))
	var eye_sy: float = maxf(0.05, float(_rig_ch["eye_sy"]) * (1.0 - BLINK_SQUASH * _blink))
	var eye_pos := Vector2(fdx + _gaze_px.x, _gaze_px.y)
	for ek in ["eyeL", "eyeR"]:
		if _r.has(ek):
			var e := _r[ek] as TextureRect
			e.position = eye_pos
			e.scale = Vector2(1.0, eye_sy)
	if _r.has("mouth"):
		var m := _r["mouth"] as TextureRect
		m.position = Vector2(fdx, 0.0)
		m.scale = Vector2(1.0 + 0.03 * _talk, float(_rig_ch["mouth_sy"]) * (1.0 + 0.16 * _talk))

	# ── 情绪特效层（挂在头骨内，坐标与脸同步）
	if fx_mat != null:
		fx_mat.set_shader_parameter("u_cheek", p_cheek)
		fx_mat.set_shader_parameter("u_tear", p_tear)
		fx_mat.set_shader_parameter("u_sweat", p_sweat)
		fx_mat.set_shader_parameter("u_time", t)
