extends Control
## 桌宠模式：透明置顶小窗、戳一戳加好感、拖动、右键菜单、本地 LLM 说句话
## 宿主为 main.gd；进入时隐藏主界面，退出时恢复窗口尺寸/位置。

const UI = preload("res://scripts/ui_kit.gd")
const Data = preload("res://scripts/data.gd")
const GameState = preload("res://scripts/game_state.gd")
const Char2D = preload("res://scripts/char2d.gd")

const BG_SHADER := """
shader_type canvas_item;
uniform float radius = 0.07;
void fragment() {
	vec2 uv = UV;
	vec2 p = abs(uv - 0.5) - vec2(0.5 - radius, 0.5 - radius);
	float d = length(max(p, 0.0)) - radius;
	float a = 1.0 - smoothstep(-0.004, 0.002, d);
	vec4 c = texture(TEXTURE, UV);
	COLOR = vec4(c.rgb, c.a * a);
}
"""

const PET_W := 300
const PET_H := 360
const SCREEN_W := 1152
const SCREEN_H := 720

var host = null
var is_active := false
var saved_rect := Rect2i()

var bubble: Panel = null
var bubble_lbl: Label = null
var portrait: Control = null
var backdrop: TextureRect = null
var name_lbl: Label = null
var line_lbl: Label = null
var hint_lbl: Label = null
var menu: PopupMenu = null

var bubble_t := 0.0
var drag := false
var drag_moved := false
var drag_off := Vector2i.ZERO
var click_cd := 0.0
var mood := ""
var mood_t := 0.0

var http: HTTPRequest = null
var ai_cfg := {}
var ai_busy := false
var ai_req_char := ""


func setup(host_ref) -> void:
	host = host_ref
	position = Vector2.ZERO
	size = Vector2(PET_W, PET_H)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_on_pet_input)
	_build()
	_load_ai_cfg()
	http = HTTPRequest.new()
	http.timeout = float(ai_cfg.get("timeout_sec", 20.0))
	add_child(http)
	http.request_completed.connect(_on_ai_done)


func _build() -> void:
	bubble = Panel.new()
	bubble.position = Vector2(8, 6)
	bubble.size = Vector2(284, 82)
	bubble.add_theme_stylebox_override("panel", UI.sb(Color(0.12, 0.11, 0.24, 0.92), Color(0.91, 0.78, 0.47, 0.6), 12, 1))
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bubble)
	bubble_lbl = Label.new()
	bubble_lbl.position = Vector2(10, 6)
	bubble_lbl.size = Vector2(264, 70)
	bubble_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bubble_lbl.add_theme_font_size_override("font_size", 13)
	bubble_lbl.add_theme_color_override("font_color", Color("#fff3d9"))
	bubble_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bubble_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bubble.add_child(bubble_lbl)
	bubble.visible = false

	backdrop = TextureRect.new()
	backdrop.position = Vector2(75.6, 92.0)
	backdrop.size = Vector2(148.9, 204.0)
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_SCALE
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bmat := ShaderMaterial.new()
	var bs := Shader.new()
	bs.code = BG_SHADER
	bmat.shader = bs
	backdrop.material = bmat
	add_child(backdrop)
	portrait = Char2D.new()
	portrait.position = Vector2(60, 92)
	portrait.size = Vector2(180, 204)
	portrait.interactive = false
	portrait.use_cutout = true
	add_child(portrait)
	portrait.pivot_offset = portrait.size * 0.5

	name_lbl = UI.label(self, 0, 300, PET_W, 22, "", 15, UI.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	line_lbl = UI.label(self, 8, 322, PET_W - 16, 20, "", 11, Color("#ffe9c8"), HORIZONTAL_ALIGNMENT_CENTER)
	hint_lbl = UI.label(self, 0, 341, PET_W, 16, "左键戳 · 拖动 · 右键菜单", 10, Color(1, 1, 1, 0.45), HORIZONTAL_ALIGNMENT_CENTER)

	menu = PopupMenu.new()
	menu.add_item("回到游戏", 1)
	menu.add_item("说句话（AI）", 2)
	menu.add_item("换一位道侣", 3)
	menu.add_separator()
	menu.add_item("退出游戏", 4)
	menu.id_pressed.connect(_on_menu)
	add_child(menu)


func _pet_char() -> String:
	var focus: String = str(host.focus)
	if focus == "youji" or not Data.CHARS.has(focus):
		return "linshuang"
	return focus


func refresh() -> void:
	if portrait == null:
		return
	var id := _pet_char()
	var c: Dictionary = Data.CHARS[id]
	var st = host.st
	var pex: String = str(host.call("_base_expr", id)) if mood_t <= 0.0 else mood
	portrait.set_look(id, pex, int(st.undress.get(id, 0)))
	var und: int = int(st.undress.get(id, 0))
	if backdrop != null:
		var bp: String = Char2D.cut_bg_path(id, und)
		var bt: Texture2D = null
		if ResourceLoader.exists(bp):
			bt = load(bp) as Texture2D
		backdrop.texture = bt
		backdrop.visible = bt != null
	name_lbl.text = "%s · %s" % [c["name"], Data.TIER_NAMES[st.tier_of(id)]]
	var left: int = st.days_left()
	line_lbl.text = "距爆体 %d 天 ｜ 好感 %d ｜ 妖丹线索 %d/6" % [left, int(st.aff.get(id, 0)), st.mystery]


func say(text: String, dur: float = 3.2) -> void:
	bubble_lbl.text = text
	bubble.visible = true
	bubble_t = dur


func enter() -> void:
	if is_active:
		return
	host.call("_close_dlg")
	host.call("_close_sub")
	host.call("_close_cg")
	if host.char_view != null:
		host.char_view.visible = false
	if host.mini_node != null:
		host.mini_node.queue_free()
		host.mini_node = null
	host.mini_dim.visible = false
	if host.dual_play != null:
		host.dual_play.queue_free()
		host.dual_play = null
	is_active = true
	var win: Window = get_window()
	saved_rect = Rect2i(win.position, win.size)
	var st = host.st
	if not st.finished and st.day >= 1:
		host.call("_save_slot", "auto", true)
	host.ui.visible = false
	if host.bg_layer != null:
		host.bg_layer.visible = false
	visible = true
	# 切窗口：透明、无边框、置顶、小尺寸
	win.borderless = true
	win.always_on_top = true
	win.transparent = true
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_TRANSPARENT, true)
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	win.size = Vector2i(PET_W, PET_H)
	size = Vector2(PET_W, PET_H)
	var scr: int = DisplayServer.window_get_current_screen()
	var r: Rect2i = DisplayServer.screen_get_usable_rect(scr)
	if r.size.x > PET_W and r.size.y > PET_H:
		win.position = Vector2i(r.position.x + r.size.x - PET_W - 24, r.position.y + r.size.y - PET_H - 24)
	get_viewport().transparent_bg = true
	RenderingServer.set_default_clear_color(Color(0, 0, 0, 0))
	bubble.visible = false
	click_cd = 0.0
	refresh()
	portrait.scale = Vector2.ONE
	say("叫我干嘛呀～", 2.2)


func exit_pet() -> void:
	if not is_active:
		return
	is_active = false
	var win: Window = get_window()
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	win.content_scale_size = Vector2i(SCREEN_W, SCREEN_H)
	win.borderless = false
	win.always_on_top = false
	win.transparent = false
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_TRANSPARENT, false)
	get_viewport().transparent_bg = false
	RenderingServer.set_default_clear_color(Color(0.043, 0.055, 0.13, 1))
	var has_saved: bool = saved_rect.size.x >= 640 and saved_rect.size.y >= 360
	win.size = saved_rect.size if has_saved else Vector2i(SCREEN_W, SCREEN_H)
	if has_saved:
		# 副屏在主屏左侧/上方时坐标为负，必须无条件恢复
		win.position = saved_rect.position
	visible = false
	if host.bg_layer != null:
		host.bg_layer.visible = true
	host.ui.visible = true
	refresh()
	host.call("_refresh_all")


func _process(delta: float) -> void:
	if not is_active:
		return
	click_cd = maxf(0.0, click_cd - delta)
	# 拖拽中松键事件落在窗口外时，主动释放拖拽状态
	if drag and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		drag = false
		drag_moved = false
	if mood_t > 0.0:
		mood_t -= delta
		if mood_t <= 0.0:
			mood = ""
			refresh()
	if bubble_t > 0.0:
		bubble_t -= delta
		if bubble_t <= 0.0:
			bubble.visible = false


func _on_pet_input(event: InputEvent) -> void:
	if not is_active:
		return
	var win: Window = get_window()
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				drag = true
				drag_moved = false
				drag_off = DisplayServer.mouse_get_position() - win.position
			else:
				if drag and not drag_moved:
					_pet_clicked()
				drag = false
				drag_moved = false
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			menu.position = DisplayServer.mouse_get_position()
			menu.popup()
	elif event is InputEventMouseMotion and drag:
		var mp: Vector2i = DisplayServer.mouse_get_position()
		var target: Vector2i = mp - drag_off
		if absi(target.x - win.position.x) + absi(target.y - win.position.y) > 4:
			drag_moved = true
		win.position = target


func _pet_clicked() -> void:
	if click_cd > 0.0:
		return
	click_cd = 1.0
	var id := _pet_char()
	var st = host.st
	var pool: Array = []
	for k in Data.MISC_LINES["pet_lines"]:
		if k == "default":
			pool.append_array(Data.MISC_LINES["pet_lines"][k])
		elif k == id:
			pool.append_array(Data.MISC_LINES["pet_lines"][k])
	if pool.is_empty():
		pool = Data.MISC_LINES["pet_lines"]["default"]
	var can_gain: bool = not st.finished and int(st.aff.get(id, 0)) < GameState.AFF_CAP
	if int(st.pet_pat_day) != st.day:
		st.pet_pat_day = st.day
		st.pet_pat_today = 0
	var tail := ""
	if can_gain and int(st.pet_pat_today) < 3:
		st.aff_add(id, 1)
		st.pet_pat_today = int(st.pet_pat_today) + 1
		refresh()
		tail = "\n（好感 +1，今日还可戳 %d 次）" % (3 - int(st.pet_pat_today))
	elif can_gain:
		tail = "\n（今天戳够 3 次啦，明天再来～）"
	say(str(pool[randi() % pool.size()]) + tail, 2.4)
	mood = "happy"
	mood_t = 1.2
	if portrait != null:
		portrait.expr = "happy"
	# 小弹跳
	var tw := create_tween()
	portrait.scale = Vector2(1.06, 0.94)
	tw.tween_property(portrait, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_menu(id: int) -> void:
	match id:
		1:
			exit_pet()
		2:
			_pet_ai_chat()
		3:
			# 换到下一位
			var cur := _pet_char()
			var idx: int = Data.CHAR_ORDER.find(cur)
			host.focus = Data.CHAR_ORDER[(idx + 1) % Data.CHAR_ORDER.size()]
			refresh()
			say("换成 %s 陪你啦～" % str(Data.CHARS.get(host.focus, {}).get("name", str(host.focus))), 2.0)
		4:
			host.call("_quit_game")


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
		say("AI 聊天关着，检查 api_config.json。", 2.6)
		return
	var id := _pet_char()
	ai_req_char = id
	var st = host.st
	var c: Dictionary = Data.CHARS[id]
	var sys := "你在扮演修仙游戏《合欢宗老祖逼我三十天脱单》里的角色「%s」（%s）。性格与口吻参考：%s。玩家是男主角，被种了妖丹，距离爆体还有 %d 天，当前你对他好感 %d。请用一句不超过 40 字的台词回应，保持角色口吻，不出戏，不要解释。" % [c["name"], c["title"], c["desc"], st.days_left(), int(st.aff.get(id, 0))]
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
	bubble_lbl.text = "……（%s 正在想怎么回你）" % c["name"]
	bubble.visible = true
	bubble_t = 60.0
	var err := http.request(url, headers, HTTPClient.METHOD_POST, JSON.stringify(body))
	if err != OK:
		ai_busy = false
		_pet_say_fallback(id)


func extract_ai_text(raw_in: String) -> String:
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
					got = extract_ai_text(str((msg_v as Dictionary).get("content", "")))
	if got == "":
		_pet_say_fallback(id)
	else:
		if got.length() > 90:
			got = got.substr(0, 90) + "…"
		say(got, 5.0)


func _pet_say_fallback(id: String) -> void:
	var pool: Array = []
	for k in Data.MISC_LINES["pet_lines"]:
		if k == "default":
			pool.append_array(Data.MISC_LINES["pet_lines"][k])
		elif k == id:
			pool.append_array(Data.MISC_LINES["pet_lines"][k])
	if pool.is_empty():
		say("……", 2.0)
		return
	say(str(pool[randi() % pool.size()]) + "\n（AI 没连上，先凑合听）", 4.0)
