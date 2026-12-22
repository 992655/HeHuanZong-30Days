extends Control
## 鉴赏模式（v6.5，只做「角色」页）：5 位角色 × 衣装 × 7 表情 自由浏览。
## 只读：不改 st.undress / 不动存档 / 不走剧情；「双修互动」直接以 replay 模式进入双修舞台，
## 不检查是否已结同心契（只有幽姬因无互动素材保持禁用）。
## 场景 / CG / 体位差分页留待后续，不在本页范围内。

const UI = preload("res://scripts/ui_kit.gd")
const Data = preload("res://scripts/data.gd")
const Char2D = preload("res://scripts/char2d.gd")

const CHAR_IDS := ["linshuang", "baizhi", "xiaoman", "canglan", "youji"]
const EXPR_IDS := ["idle", "happy", "shy", "angry", "sad", "tease", "moan"]
const EXPR_NAMES := {
	"idle": "平静", "happy": "开心", "shy": "害羞", "angry": "生气",
	"sad": "难过", "tease": "挑逗", "moan": "喘息",
}
## 可进双修互动的角色（有双修 CG/体位素材）；幽姬没有 → 禁用
const DUAL_OK := ["linshuang", "baizhi", "xiaoman", "canglan"]

var host: Node = null
var art: Control = null
var layer_bg: TextureRect = null
var cid := "linshuang"
var expr := "idle"
var und := 0
var title_lbl: Label = null
var info_lbl: Label = null
var char_btns := {}
var und_btns: Array = []
var expr_btns := {}
var btn_dual: Button = null
var btn_close: Button = null
var _char_group: ButtonGroup = null
var _und_group: ButtonGroup = null
var _expr_group: ButtonGroup = null
var _built := false


func setup(host_ref: Node) -> void:
	host = host_ref
	position = Vector2.ZERO
	size = Vector2(UI.W, UI.H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var dim := ColorRect.new()
	dim.position = Vector2.ZERO
	dim.size = Vector2(UI.W, UI.H)
	dim.color = Color(0.03, 0.03, 0.08, 0.96)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_build()
	_built = true


func _build() -> void:
	var bg_rect := TextureRect.new()
	bg_rect.position = Vector2.ZERO
	bg_rect.size = Vector2(UI.W, UI.H)
	bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if host.has_method("_get_tex"):
		bg_rect.texture = host.call("_get_tex", "res://bg/bg_courtyard.png")
	bg_rect.modulate = Color(1, 1, 1, 0.22)
	bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_rect)
	UI.label(self, 40, 14, 520, 32, "鉴赏模式 · 角色", 20, UI.GOLD)
	UI.label(self, 40, 46, 520, 22, "5 位角色 × 衣装 × 7 表情 ｜ 只读浏览，不改存档", 12, Color(1, 1, 1, 0.55))
	layer_bg = TextureRect.new()
	layer_bg.position = Vector2(107.8, 101.1)
	layer_bg.size = Vector2(392.4, 537.8)
	layer_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layer_bg.stretch_mode = TextureRect.STRETCH_SCALE
	layer_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer_bg)
	art = Char2D.new()
	art.position = Vector2(84, 46)
	art.size = Vector2(440, 648)
	art.interactive = false
	art.animate = true
	art.use_cutout = true
	add_child(art)
	var p := UI.panel(self, 570, 40, 546, 640, Color(0.07, 0.07, 0.16, 0.94), Color(0.91, 0.78, 0.47, 0.6))
	title_lbl = UI.label(p, 22, 10, 500, 34, "", 24, UI.GOLD)
	info_lbl = UI.label(p, 22, 44, 500, 22, "", 13, Color(1, 1, 1, 0.66))

	UI.label(p, 22, 74, 200, 22, "角色", 14, UI.GOLD)
	_char_group = ButtonGroup.new()
	var cg := GridContainer.new()
	cg.columns = 5
	cg.position = Vector2(22, 100)
	cg.add_theme_constant_override("h_separation", 8)
	p.add_child(cg)
	for id in CHAR_IDS:
		var b := _toggle_btn(cg, str(_char_name(id)), _char_group, Vector2(94, 34), 14)
		b.pressed.connect(_set_char.bind(id))
		char_btns[id] = b

	UI.label(p, 22, 146, 200, 22, "衣装", 14, UI.GOLD)
	_und_group = ButtonGroup.new()
	var ug := GridContainer.new()
	ug.columns = 4
	ug.position = Vector2(22, 172)
	ug.add_theme_constant_override("h_separation", 8)
	p.add_child(ug)
	for i in range(Data.UNDRESS_NAMES.size()):
		var b2 := _toggle_btn(ug, str(Data.UNDRESS_NAMES[i]), _und_group, Vector2(118, 38), 14)
		b2.pressed.connect(_set_und.bind(i))
		und_btns.append(b2)

	UI.label(p, 22, 220, 200, 22, "表情", 14, UI.GOLD)
	_expr_group = ButtonGroup.new()
	var eg := GridContainer.new()
	eg.columns = 4
	eg.position = Vector2(22, 246)
	eg.add_theme_constant_override("h_separation", 8)
	eg.add_theme_constant_override("v_separation", 8)
	p.add_child(eg)
	for ex in EXPR_IDS:
		var b3 := _toggle_btn(eg, str(EXPR_NAMES.get(ex, ex)), _expr_group, Vector2(118, 36), 14)
		b3.pressed.connect(_set_expr.bind(str(ex)))
		expr_btns[ex] = b3

	btn_dual = UI.button(p, 22, 340, 240, 46, "双修互动 ▶", _open_dual, true, 16)
	btn_close = UI.button(p, 300, 340, 180, 46, "关闭", close_mode, false, 16)
	var hint := UI.label(p, 22, 400, 502, 100,
		"操作说明：\n· 点上方「角色」切换 5 位（含幽姬、小满）；\n· 「衣装」按该角色实际上限开放（小满只有外袍褪下 1 档）；\n· 「表情」7 档为手动切换；凌霜/白芷可见自动眨眼与呼吸，其余走立绘网格动效；\n· 「双修互动」直接进入双修舞台的回放模式，不看是否已结同心契，也不会写入存档进度；幽姬没有互动素材所以禁用。",
		12, Color(1, 1, 1, 0.62))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	hint.add_theme_constant_override("line_spacing", 3)


func _toggle_btn(parent: Node, text: String, group: ButtonGroup, sz: Vector2, fs: int) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.button_group = group
	b.custom_minimum_size = sz
	UI.style_btn(b, false, fs)
	parent.add_child(b)
	return b


func _char_name(id: String) -> String:
	if id == "youji":
		return str(Data.YOUJI["name"])
	var c: Dictionary = Data.CHARS.get(id, {})
	return str(c.get("name", id))


func open_for(id: String = "") -> void:
	if host != null:
		if host.has_method("_close_dlg"):
			host.call("_close_dlg")
		if host.has_method("_close_sub"):
			host.call("_close_sub")
		if host.has_method("_close_cg"):
			host.call("_close_cg")
		if host.has_method("_close_char_view"):
			host.call("_close_char_view")
		host.set("mood_t", 0.0)
	visible = true
	move_to_front()
	var want: String = str(id)
	if not CHAR_IDS.has(want):
		var f: String = str(host.get("focus")) if host != null else ""
		want = f if CHAR_IDS.has(f) else "linshuang"
	cid = want
	und = 0
	expr = "idle"
	refresh()


func _set_char(id: String) -> void:
	if not CHAR_IDS.has(id):
		return
	cid = id
	und = clampi(und, 0, Char2D.max_und(cid))
	refresh()


func _set_und(u: int) -> void:
	und = clampi(u, 0, Char2D.max_und(cid))
	refresh()


func _set_expr(ex: String) -> void:
	expr = ex if EXPR_IDS.has(ex) else "idle"
	refresh()


func refresh() -> void:
	if not _built or art == null:
		return
	var cap: int = Char2D.max_und(cid)
	und = clampi(und, 0, cap)
	if not EXPR_IDS.has(expr):
		expr = "idle"
	# 只驱动预览节点，不写 st.undress / 不存档
	art.set_look(cid, expr, und)
	art.animate = true
	var bg_path: String = Char2D.cut_bg_path(cid, und)
	var bg_tex: Texture2D = null
	if ResourceLoader.exists(bg_path) and host != null and host.has_method("_get_tex"):
		bg_tex = host.call("_get_tex", bg_path)
	layer_bg.texture = bg_tex
	layer_bg.visible = bg_tex != null
	var ttl := ""
	if cid == "youji":
		ttl = str(Data.YOUJI.get("title", ""))
	else:
		ttl = str(Data.CHARS.get(cid, {}).get("title", ""))
	title_lbl.text = "%s · %s" % [_char_name(cid), ttl]
	info_lbl.text = "衣装：%s（%d / %d 档） ｜ 表情：%s ｜ 只读预览" % [
		str(Data.UNDRESS_NAMES[und]), und, cap, str(EXPR_NAMES.get(expr, expr))]
	for k in char_btns.keys():
		(char_btns[k] as Button).set_pressed_no_signal(str(k) == cid)
	for i in range(und_btns.size()):
		var b: Button = und_btns[i]
		b.disabled = i > cap
		b.set_pressed_no_signal(i == und)
	for k in expr_btns.keys():
		(expr_btns[k] as Button).set_pressed_no_signal(str(k) == expr)
	if btn_dual != null:
		var can_dual: bool = DUAL_OK.has(cid)
		btn_dual.disabled = not can_dual
		btn_dual.text = "双修互动 ▶" if can_dual else "双修互动（幽姬暂无素材）"


func _open_dual() -> void:
	if not DUAL_OK.has(cid):
		return
	visible = false
	if host != null and host.has_method("_open_dual_from_gallery"):
		host.call("_open_dual_from_gallery", cid)


func close_mode() -> void:
	visible = false
	if host != null:
		if host.has_method("_refresh_all"):
			host.call("_refresh_all")
