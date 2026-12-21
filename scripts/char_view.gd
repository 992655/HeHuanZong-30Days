extends Control
## ♥ 道侣互动全屏页：放大立绘、逐层换装、部位互动、切换角色、双修互动入口

const UI = preload("res://scripts/ui_kit.gd")
const Data = preload("res://scripts/data.gd")
const Char2D = preload("res://scripts/char2d.gd")

const W := 1152.0
const H := 720.0
const UNDRESS_NAMES := ["正装", "外袍褪下", "素白中衣", "薄纱寝衣"]
const VIEW_ORDER := ["linshuang", "baizhi", "xiaoman", "canglan", "youji"]
const DEFAULT_SAY := "点她试试：摸头、戳一戳、或者……掀她一层衣服。"

var host: Node = null
var art: Control = null
var bg_rect: TextureRect = null
var layer_bg: TextureRect = null
var id := "linshuang"
var title_lbl: Label = null
var sub_lbl: Label = null
var und_lbl: Label = null
var say_lbl: Label = null
var btn_strip: Button = null
var btn_dress: Button = null
var btn_all: Button = null
var btn_dual: Button = null


func setup(host_ref: Node) -> void:
	host = host_ref
	position = Vector2.ZERO
	size = Vector2(W, H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var dim := ColorRect.new()
	dim.position = Vector2.ZERO
	dim.size = Vector2(W, H)
	dim.color = Color(0.03, 0.03, 0.08, 0.94)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_build()


func _build() -> void:
	bg_rect = TextureRect.new()
	bg_rect.position = Vector2.ZERO
	bg_rect.size = Vector2(W, H)
	bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_rect.texture = host.call("_get_tex", "res://bg/bg_courtyard.png")
	bg_rect.modulate = Color(1, 1, 1, 0.25)
	bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_rect)
	UI.label(self, 40, 16, 420, 32, "♥ 道侣互动 · 2D 换装", 20, UI.GOLD)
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
	art.interactive = true
	art.use_cutout = true
	add_child(art)
	art.part_clicked.connect(func(part: String): host.call("_char_part_action", id, part))
	var p := UI.panel(self, 560, 54, 548, 612, Color(0.07, 0.07, 0.16, 0.94), Color(0.91, 0.78, 0.47, 0.6))
	title_lbl = UI.label(p, 24, 12, 500, 34, "", 24, UI.GOLD)
	sub_lbl = UI.label(p, 24, 46, 500, 22, "", 13, Color(1, 1, 1, 0.66))
	und_lbl = UI.label(p, 24, 72, 500, 24, "", 15, Color("#ff9ab2"))
	var say_panel := UI.panel(p, 20, 106, 508, 178, Color(0.04, 0.04, 0.10, 0.86), Color(0.91, 0.78, 0.47, 0.35))
	say_lbl = UI.label(say_panel, 16, 10, 476, 158, DEFAULT_SAY, 16, Color("#ffe9c8"))
	say_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	say_lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	var grid := GridContainer.new()
	grid.columns = 2
	grid.position = Vector2(20, 300)
	grid.size = Vector2(508, 248)
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	p.add_child(grid)
	_grid_btn(grid, "摸摸头", func(): host.call("_char_part_action", id, "head"), false)
	_grid_btn(grid, "戳一戳", func(): host.call("_char_part_action", id, "chest"), false)
	btn_strip = _grid_btn(grid, "脱一件", func(): host.call("_char_part_action", id, "clothes"), true)
	btn_dress = _grid_btn(grid, "穿回一件", func(): host.call("_char_dress", -1), false)
	btn_all = _grid_btn(grid, "全部穿好", func(): host.call("_char_dress", -3), false)
	_grid_btn(grid, "换一位", switch_char, false)
	btn_dual = _grid_btn(grid, "双修互动", func(): host.call("_open_dual_replay"), false)
	_grid_btn(grid, "关闭", close_view, false)
	var vhint := UI.label(p, 20, 556, 508, 46, "直接点左边立绘也行：头 / 心口 / 衣服 / 腿。衣服每点一次褪一层（正装→外袍褪下→素白中衣→薄纱寝衣；小满只到外袍褪下）。「换一位」切换 4 位道侣与幽姬。", 11, Color(1, 1, 1, 0.5))
	vhint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vhint.vertical_alignment = VERTICAL_ALIGNMENT_TOP


func _grid_btn(grid: GridContainer, text: String, cb: Callable, primary: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(244, 52)
	UI.style_btn(b, primary, 16)
	b.pressed.connect(cb)
	grid.add_child(b)
	return b


func open_default() -> void:
	var fid: String = str(host.get("focus"))
	open_for(fid if VIEW_ORDER.has(fid) else "linshuang")


func open_for(cid: String) -> void:
	host.call("_close_dlg")
	host.call("_close_sub")
	host.call("_close_cg")
	host.set("mood_t", 0.0)
	visible = true
	move_to_front()
	id = cid if VIEW_ORDER.has(cid) else "linshuang"
	host.set("focus", id)
	host.call("_refresh_all")
	say_lbl.text = DEFAULT_SAY
	refresh()


func refresh() -> void:
	if art == null:
		return
	var st: Variant = host.get("st")
	var cap: int = Char2D.max_und(id)
	var und_raw: int = int(st.undress.get(id, 0))
	var und: int = clampi(und_raw, 0, cap)
	if und_raw != und:
		st.undress[id] = und
	var mood_t: float = float(host.get("mood_t"))
	var ex: String = str(host.call("_base_expr", id)) if mood_t <= 0.0 else str(host.get("mood_expr"))
	art.set_look(id, ex, und)
	var bg_path: String = Char2D.cut_bg_path(id, und)
	var bg_tex: Texture2D = null
	if ResourceLoader.exists(bg_path):
		bg_tex = host.call("_get_tex", bg_path)
	layer_bg.texture = bg_tex
	layer_bg.visible = bg_tex != null
	if id == "youji":
		title_lbl.text = str(Data.YOUJI["name"])
		sub_lbl.text = "%s ｜ 好感 ——" % str(Data.YOUJI["title"])
	else:
		var c: Dictionary = Data.CHARS[id]
		title_lbl.text = str(c["name"])
		sub_lbl.text = "%s ｜ 偏爱 %s ｜ 好感 %d（%s）" % [c["title"], c["fav_name"], int(st.aff[id]), Data.TIER_NAMES[st.tier_of(id)]]
	und_lbl.text = "衣装状态：%s（%d / %d 层）" % [UNDRESS_NAMES[und], und, cap]
	btn_strip.disabled = und >= cap
	btn_dress.disabled = und <= 0
	btn_all.disabled = und <= 0
	if btn_dual != null:
		var can_dual: bool = bool(st.dual_done.get(id, false)) and id != "xiaoman" and id != "youji"
		btn_dual.disabled = not can_dual
		if can_dual:
			btn_dual.text = "双修互动"
		elif id == "youji":
			btn_dual.text = "双修互动（不可用）"
		elif id == "xiaoman":
			btn_dual.text = "双修互动（仅剧情）"
		else:
			btn_dual.text = "双修互动（未结契）"


func set_say(text: String) -> void:
	if say_lbl != null:
		say_lbl.text = text


func switch_char() -> void:
	var idx: int = VIEW_ORDER.find(id)
	id = VIEW_ORDER[(idx + 1) % VIEW_ORDER.size()]
	host.set("mood_t", 0.0)
	say_lbl.text = DEFAULT_SAY
	refresh()


func close_view() -> void:
	visible = false
	host.call("_refresh_all")
	host.call("_pet_refresh")
	host.call("_save_slot", "auto", true)
