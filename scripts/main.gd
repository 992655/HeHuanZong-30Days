extends Node
## 主控（协调层）：持有状态与 UI 节点，组装各模块并把事件转发出去；具体职责见 ui_kit / main_ui / flow / screens / cg_view / char_view / pet_mode。

const Data = preload("res://scripts/data.gd")
const GameState = preload("res://scripts/game_state.gd")
const Char2D = preload("res://scripts/char2d.gd")
const UI = preload("res://scripts/ui_kit.gd")
const CGView = preload("res://scripts/cg_view.gd")
const CharView = preload("res://scripts/char_view.gd")
const GalleryMode = preload("res://scripts/gallery_mode.gd")
const PetMode = preload("res://scripts/pet_mode.gd")
const MainUI = preload("res://scripts/main_ui.gd")
const Flow = preload("res://scripts/flow.gd")
const Screens = preload("res://scripts/screens.gd")
const AudioDirector = preload("res://scripts/audio_director.gd")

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
var mystery_bar: UI.Bar = null
var center_log: Label
var center_title: Label
var portrait_2d: Control
var portrait_bg: TextureRect = null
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

# 桌宠模式（独立子节点）
var pet: Control = null
# 场景背景 / CG / 2D 互动
var cur_bg := ""
var dlg_bg: TextureRect
var cg_view: Control = null
var char_view: Control = null
var gallery_mode: Control = null
var dual_play: Control = null
var flow: RefCounted = null
var audio: Node = null
var screens: RefCounted = null
var mood_expr := ""
var mood_t := 0.0

func _ready() -> void:
	randomize()
	st.new_game()
	focus = "linshuang"
	flow = Flow.new()
	flow.host = self
	screens = Screens.new()
	screens.host = self
	_build_ui()
	_build_post_fx()
	_init_cg_view()
	_init_char_view()
	_init_gallery_mode()
	_init_pet_view()
	audio = AudioDirector.new()
	add_child(audio)
	audio.setup(self)
	audio.play_main()
	# 续上次的自动存档（没有就开新局）
	if not _try_load("auto", true):
		_open_new_game()
	else:
		_refresh_all()
		if st.finished:
			_show_ending()

# ============================================================ 主界面
func _build_ui() -> void:
	MainUI.build(self)


# ============================================================ 全屏后处理（质感包 v6.5）
var post_fx_rect: ColorRect = null


func _build_post_fx() -> void:
	# CanvasLayer 50：盖在 bg/ui 之上，对所有内容（人物 / 舞台 / 弹窗）统一做柔光、调色、暗角、颗粒
	var layer := CanvasLayer.new()
	layer.layer = 50
	layer.name = "PostFX"
	add_child(layer)
	var rect := ColorRect.new()
	rect.name = "PostFXRect"
	rect.position = Vector2.ZERO
	rect.size = Vector2(UI.W, UI.H)
	rect.color = Color(1, 1, 1, 1)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/shaders/post_fx.gdshader")
	rect.material = mat
	layer.add_child(rect)
	post_fx_rect = rect


func _stat_name(k: String) -> String:
	return MainUI.stat_name(k)


func _refresh_all() -> void:
	MainUI.refresh(self)


func _toast(text: String, dur: float = 2.6) -> void:
	toast_label.text = text
	toast_label.modulate.a = 1.0
	toast_t = dur

func _process(delta: float) -> void:
	if toast_t > 0.0:
		toast_t -= delta
		if toast_t < 0.5:
			toast_label.modulate.a = maxf(0.0, toast_t / 0.5)
	if mood_t > 0.0:
		mood_t -= delta
		if mood_t <= 0.0 and not pet.is_active:
			_refresh_char_expr()
# ============================================================ 对话弹窗（转发到 main_ui.gd）
func _clear_opts() -> void:
	MainUI.clear_opts(self)


func _open_dlg(title: String, speaker: String, body: String, bg: String = "") -> void:
	MainUI.open_dlg(self, title, speaker, body, bg)


func _close_dlg() -> void:
	MainUI.close_dlg(self)


func _dlg_add_opt(text: String, cb: Callable, disabled: bool = false, primary: bool = false, fs: int = 15) -> Button:
	return MainUI.add_opt(self, text, cb, disabled, primary, fs)


func _show_pages(pages: Array, idx: int, on_done: Callable) -> void:
	MainUI.show_pages(self, pages, idx, on_done)


func _show_result(title: String, speaker: String, text: String, on_continue: Callable, btn_text: String = "继续 ▸") -> void:
	MainUI.show_result(self, title, speaker, text, on_continue, btn_text)


func _continue_after_result(on_continue: Callable) -> void:
	MainUI.continue_after_result(self, on_continue)


func _noop() -> void:
	pass


func _confirm(title: String, text: String, yes_text: String, no_text: String, on_yes: Callable, on_no: Callable = Callable()) -> void:
	MainUI.confirm(self, title, text, yes_text, no_text, on_yes, on_no)


func _confirm_yes(on_yes: Callable) -> void:
	MainUI.confirm_yes(self, on_yes)


func _confirm_no(on_no: Callable) -> void:
	MainUI.confirm_no(self, on_no)


# ============================================================ flow delegates
func _open_new_game() -> void:
	flow._open_new_game()


func _start_mini(kind: String) -> void:
	flow._start_mini(kind)


func _mini_give_up() -> void:
	flow._mini_give_up()


func _open_visit_menu() -> void:
	flow._open_visit_menu()


func _do_explore() -> void:
	flow._do_explore()


func _end_day_pressed() -> void:
	flow._end_day_pressed()


func _show_ending() -> void:
	flow._show_ending()


func _open_dual_replay() -> void:
	flow._open_dual_replay()


func _apply_and_report(eff: Dictionary, extra: String = "") -> String:
	return flow._apply_and_report(eff, extra)


func _fmt_eff(eff: Dictionary) -> String:
	return flow._fmt_eff(eff)



# ============================================================ 存档
func _open_sub(title: String) -> void:
	MainUI.open_sub(self, title)


func _close_sub() -> void:
	MainUI.close_sub(self)
# ============================================================ screens delegates
func _slot_path(slot: String) -> String:
	return screens._slot_path(slot)


func _save_slot(slot: String, silent: bool = false) -> void:
	screens._save_slot(slot, silent)


func _try_load(slot: String, silent: bool = false) -> bool:
	return screens._try_load(slot, silent)


func _open_saves(mode: String) -> void:
	screens._open_saves(mode)


func _open_gallery() -> void:
	screens._open_gallery()


func _open_help() -> void:
	screens._open_help()


# ============================================================ 桌宠模式
func _init_pet_view() -> void:
	pet = PetMode.new()
	add_child(pet)
	pet.setup(self)


func _enter_pet_mode() -> void:
	if pet != null:
		pet.enter()


func _pet_refresh() -> void:
	if pet != null:
		pet.refresh()


func _extract_ai_text(raw_in: String) -> String:
	if pet != null:
		return pet.extract_ai_text(raw_in)
	return ""


# ============================================================ 场景背景 / CG / 2D 互动
func _refresh_portrait_bg(id: String, und: int) -> void:
	if portrait_bg == null:
		return
	var p: String = Char2D.cut_bg_path(id, und)
	var t: Texture2D = _get_tex(p) if ResourceLoader.exists(p) else null
	portrait_bg.texture = t
	portrait_bg.visible = t != null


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
	if char_view != null and char_view.visible and char_view.id == id:
		char_view.art.expr = ex


func _refresh_char_expr() -> void:
	if portrait_2d != null:
		var fid: String = focus if (focus == "youji" or Data.CHARS.has(focus)) else "linshuang"
		portrait_2d.set_look(fid, _base_expr(fid), int(st.undress.get(fid, 0)))
	if char_view != null and char_view.visible:
		char_view.refresh()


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
	if char_view != null and char_view.visible and char_view.id == id:
		char_view.set_say(line)
		char_view.refresh()
	else:
		_toast(line, 3.4)
	_refresh_all()
	_pet_refresh()
	_save_slot("auto", true)


func _char_dress(delta: int) -> void:
	var id := str(char_view.id)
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
	if char_view != null:
		char_view.set_say(text)
	_refresh_all()
	if char_view != null:
		char_view.refresh()
	_pet_refresh()
	_save_slot("auto", true)


func _init_cg_view() -> void:
	cg_view = CGView.new()
	ui.add_child(cg_view)
	cg_view.setup(self)


func _open_cg(cg_id: String, title: String, speaker: String, body: String) -> void:
	cg_view.open(cg_id, title, speaker, body)


func _close_cg() -> void:
	if cg_view != null:
		cg_view.close()


func _cg_add_opt(text: String, cb: Callable, primary: bool = true) -> Button:
	return cg_view.add_opt(text, cb, primary)


func _close_cg_and_refresh() -> void:
	_close_cg()
	_refresh_all()
	_pet_refresh()
	_save_slot("auto", true)


func _init_char_view() -> void:
	char_view = CharView.new()
	ui.add_child(char_view)
	char_view.setup(self)


func _open_char_view() -> void:
	if char_view != null:
		char_view.open_default()


func _open_char_view_for(id: String) -> void:
	if char_view != null:
		char_view.open_for(id)


func _close_char_view() -> void:
	if char_view != null:
		char_view.close_view()


# ============================================================ 鉴赏模式（角色页，v6.5）
func _init_gallery_mode() -> void:
	gallery_mode = GalleryMode.new()
	ui.add_child(gallery_mode)
	gallery_mode.setup(self)


func _open_gallery_mode(cid: String = "") -> void:
	if gallery_mode != null:
		gallery_mode.open_for(cid)


func _open_dual_from_gallery(id: String) -> void:
	# 鉴赏页的双修互动：直接 replay 模式进入，不检查 dual_done（幽姬在 gallery_mode 里已禁用）
	if gallery_mode != null:
		gallery_mode.visible = false
	flow._open_dual_play(id, true)


func _refresh_char_view() -> void:
	if char_view != null and char_view.visible:
		char_view.refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		# 右上角 × / Alt+F4 关闭也保底存一次自动档（随后由引擎按默认行为退出）
		if not st.finished and st.day >= 1:
			_save_slot("auto", true)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke: InputEventKey = event
		if ke.pressed and not ke.echo and ke.keycode == KEY_M:
			if audio != null:
				audio.toggle()
			get_viewport().set_input_as_handled()


func _quit_game() -> void:
	if not st.finished and st.day >= 1:
		_save_slot("auto", true)
	get_tree().quit()
