extends RefCounted
## 主界面与通用弹窗（纯 UI 层）：构建主界面节点、刷新数值/立绘、对话弹窗、子面板
## 所有方法都接收 host（main.gd），状态读写走 host.st / host.focus / host.mood_*。

const UI = preload("res://scripts/ui_kit.gd")
const Data = preload("res://scripts/data.gd")
const GameState = preload("res://scripts/game_state.gd")
const Char2D = preload("res://scripts/char2d.gd")

const GOLD := Color("#e8c877")
const BG_PANEL := Color(0.07, 0.07, 0.14, 0.90)
const BG_PANEL2 := Color(0.09, 0.08, 0.17, 0.94)


# ============================================================ 主界面
static func build(host) -> void:
	var bg_layer: Control = UI.BgLayer.new()
	bg_layer.set("W", UI.W)
	bg_layer.set("H", UI.H)
	bg_layer.size = Vector2(UI.W, UI.H)
	bg_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(bg_layer)
	host.set("bg_layer", bg_layer)

	var ui := Control.new()
	ui.size = Vector2(UI.W, UI.H)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(ui)
	host.set("ui", ui)

	# ---- 顶栏 ----
	var top := UI.panel(ui, 12, 8, UI.W - 24, 48, Color(0.06, 0.06, 0.13, 0.86))
	host.set("lbl_day", UI.label(top, 14, 6, 190, 36, "第 1 / 30 天", 19, GOLD))
	host.set("lbl_count", UI.label(top, 196, 6, 240, 36, "距爆体 30 天", 17, Color("#ff9a8a")))
	host.set("lbl_ap", UI.label(top, 430, 6, 230, 36, "行动点 ●●●", 16, Color("#9fe8ff")))
	var btn_actions: Dictionary = host.get("btn_actions")
	btn_actions["gallery"] = UI.button(top, 664, 7, 56, 34, "图鉴", host._open_gallery, false, 14)
	btn_actions["save"] = UI.button(top, 726, 7, 56, 34, "存档", func(): host._open_saves("save"), false, 14)
	btn_actions["load"] = UI.button(top, 788, 7, 56, 34, "读档", func(): host._open_saves("load"), false, 14)
	btn_actions["gallery_mode"] = UI.button(top, 850, 7, 56, 34, "鉴赏", host._open_gallery_mode, false, 14)
	btn_actions["pet"] = UI.button(top, 912, 7, 88, 34, "桌宠模式", host._enter_pet_mode, false, 14)
	btn_actions["help"] = UI.button(top, 1006, 7, 56, 34, "说明", host._open_help, false, 14)
	btn_actions["quit"] = UI.button(top, 1068, 7, 50, 34, "退出", host._quit_game, false, 14)

	# ---- 左侧属性面板 ----
	var left := UI.panel(ui, 12, 62, 302, 560, BG_PANEL)
	UI.label(left, 14, 8, 200, 28, "◆ 修为属性", 17, GOLD)
	var stat_labels: Dictionary = host.get("stat_labels")
	var stat_bars: Dictionary = host.get("stat_bars")
	var sy := 42.0
	for s in Data.STATS:
		var k: String = s[0]
		stat_labels[k] = UI.label(left, 14, sy, 90, 22, s[1], 15, Color("#f0ead8"))
		UI.label(left, 206, sy, 82, 22, "30", 14, Color("#ffe9b0"), HORIZONTAL_ALIGNMENT_RIGHT)
		stat_labels[k + "_v"] = left.get_child(left.get_child_count() - 1)
		stat_bars[k] = UI.bar(left, 14, sy + 24, 274, 10, Color("#e8c877"))
		sy += 46.0
	var hints_lbl := UI.label(left, 14, sy, 274, 34, "", 11, Color(1, 1, 1, 0.46))
	hints_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hints_lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	hints_lbl.add_theme_constant_override("line_spacing", 2)
	host.set("lbl_hints", hints_lbl)
	sy += 40.0
	# 妖丹线索
	UI.label(left, 14, sy, 150, 22, "◆ 妖丹线索", 15, Color("#c9a8ff"))
	host.set("lbl_mystery", UI.label(left, 190, sy, 98, 22, "0 / 6", 14, Color("#ffe9b0"), HORIZONTAL_ALIGNMENT_RIGHT))
	host.set("mystery_bar", UI.bar(left, 14, sy + 24, 274, 8, Color("#a57bff"), 6.0))
	sy += 44.0
	# 道侣好感
	UI.label(left, 14, sy, 200, 26, "◆ 道侣好感", 16, GOLD)
	sy += 30.0
	var aff_labels: Dictionary = host.get("aff_labels")
	var aff_bars: Dictionary = host.get("aff_bars")
	for id in Data.CHAR_ORDER:
		var c: Dictionary = Data.CHARS[id]
		var col := Color(str(c["color"]))
		aff_labels[id] = UI.label(left, 14, sy, 200, 22, "%s · 陌生" % c["name"], 14, Color("#f0ead8"))
		aff_labels[id + "_v"] = UI.label(left, 214, sy, 74, 22, "0", 13, Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_RIGHT)
		aff_bars[id] = UI.bar(left, 14, sy + 22, 274, 7, col)
		sy += 36.0

	# ---- 中间播报面板 ----
	var mid := UI.panel(ui, 326, 62, 506, 560, BG_PANEL2)
	host.set("center_title", UI.label(mid, 16, 10, 470, 28, "山居手札", 17, GOLD))
	var sep := ColorRect.new()
	sep.position = Vector2(16, 42)
	sep.size = Vector2(474, 1)
	sep.color = Color(0.91, 0.78, 0.47, 0.22)
	mid.add_child(sep)
	var center_log := Label.new()
	center_log.position = Vector2(16, 52)
	center_log.size = Vector2(474, 474)
	center_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	center_log.add_theme_font_size_override("font_size", 14)
	center_log.add_theme_color_override("font_color", Color(0.94, 0.92, 0.86))
	center_log.add_theme_constant_override("line_spacing", 5)
	mid.add_child(center_log)
	host.set("center_log", center_log)

	# ---- 右侧 2D 角色卡（AI 厚涂立绘 + 着色器动效，可点击/褪衣）----
	var frame := UI.panel(ui, 846, 62, 294, 404, Color(0.05, 0.05, 0.11, 0.9), Color(0.91, 0.78, 0.47, 0.6))
	frame.clip_contents = true
	# 分层背景层（人物在底层 Char2D 之上，同一取景框对齐；由 refresh 同步贴图）
	var portrait_bg := TextureRect.new()
	portrait_bg.name = "PortraitBg"
	portrait_bg.position = Vector2(21.2, 28.7)
	portrait_bg.size = Vector2(251.6, 344.7)
	portrait_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_bg.modulate = Color(1, 1, 1, 0.92)
	frame.add_child(portrait_bg)
	host.set("portrait_bg", portrait_bg)
	var portrait_2d: Control = Char2D.new()
	portrait_2d.position = Vector2(6, 2)
	portrait_2d.size = Vector2(282, 398)
	portrait_2d.interactive = true
	portrait_2d.use_cutout = true
	frame.add_child(portrait_2d)
	host.set("portrait_2d", portrait_2d)
	portrait_2d.part_clicked.connect(host._on_portrait_part)
	UI.button(frame, 196, 8, 88, 28, "♥ 互动", host._open_char_view, true, 13)
	UI.label(frame, 8, 8, 182, 22, "点击她：摸头 / 戳 / 脱衣", 10, Color(1, 1, 1, 0.55))
	var plate := UI.panel(ui, 846, 472, 294, 150, BG_PANEL2)
	host.set("portrait_name", UI.label(plate, 14, 8, 266, 30, "", 21, GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	host.set("portrait_sub", UI.label(plate, 14, 40, 266, 24, "", 13, Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_CENTER))
	var plate_line := UI.label(plate, 14, 66, 266, 76, "", 13, Color("#ffe9c8"))
	plate_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	plate_line.name = "Line"

	# ---- 底部行动栏 ----
	var bar := UI.panel(ui, 12, 632, UI.W - 24, 76, Color(0.05, 0.05, 0.12, 0.92))
	var acts := [
		["dodge", "御剑修行 · 根骨身法", func(): host._start_mini("dodge")],
		["alchemy", "丹房炼丹 · 悟性福缘", func(): host._start_mini("alchemy")],
		["memory", "静室悟道 · 神识悟性", func(): host._start_mini("memory")],
		["visit", "拜访道侣", host._open_visit_menu],
		["explore", "秘境探索", host._do_explore],
		["night", "结束今日 · 入夜", host._end_day_pressed],
	]
	var bx := 8.0
	for a in acts:
		var b := UI.button(bar, bx, 10, 180, 56, a[1], a[2], a[0] == "night", 14)
		btn_actions[a[0]] = b
		bx += 188.0

	# ---- 提示气泡（toast） ----
	var toast_label := Label.new()
	toast_label.position = Vector2(342, 532)
	toast_label.size = Vector2(474, 38)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast_label.add_theme_font_size_override("font_size", 15)
	toast_label.add_theme_color_override("font_color", Color("#ffe9a8"))
	toast_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	toast_label.add_theme_constant_override("outline_size", 6)
	toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(toast_label)
	host.set("toast_label", toast_label)

	# ---- 对话 / 事件弹窗 ----
	var dlg_dim := ColorRect.new()
	dlg_dim.color = Color(0, 0, 0, 0.72)
	dlg_dim.position = Vector2.ZERO
	dlg_dim.size = Vector2(UI.W, UI.H)
	dlg_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dlg_dim.visible = false
	ui.add_child(dlg_dim)
	host.set("dlg_dim", dlg_dim)
	var dlg_bg := TextureRect.new()
	dlg_bg.position = Vector2.ZERO
	dlg_bg.size = Vector2(UI.W, UI.H)
	dlg_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dlg_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	dlg_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dlg_bg.visible = false
	dlg_dim.add_child(dlg_bg)
	host.set("dlg_bg", dlg_bg)
	var dlg_panel := UI.panel(dlg_dim, 166, 76, 820, 568, Color(0.07, 0.07, 0.15, 0.98), Color("#e8c877"))
	host.set("dlg_panel", dlg_panel)
	host.set("dlg_title", UI.label(dlg_panel, 26, 14, 768, 32, "", 20, GOLD))
	host.set("dlg_speaker", UI.label(dlg_panel, 26, 46, 768, 22, "", 13, Color("#c9a8ff")))
	var dlg_body := Label.new()
	dlg_body.position = Vector2(26, 74)
	dlg_body.size = Vector2(768, 252)
	dlg_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dlg_body.add_theme_font_size_override("font_size", 17)
	dlg_body.add_theme_color_override("font_color", Color(0.95, 0.93, 0.87))
	dlg_body.add_theme_constant_override("line_spacing", 7)
	dlg_panel.add_child(dlg_body)
	host.set("dlg_body", dlg_body)
	var dlg_sep := ColorRect.new()
	dlg_sep.position = Vector2(26, 334)
	dlg_sep.size = Vector2(768, 1)
	dlg_sep.color = Color(0.91, 0.78, 0.47, 0.25)
	dlg_panel.add_child(dlg_sep)
	host.set("dlg_sep", dlg_sep)
	var dlg_opts := VBoxContainer.new()
	dlg_opts.position = Vector2(26, 346)
	dlg_opts.size = Vector2(768, 208)
	dlg_opts.add_theme_constant_override("separation", 8)
	dlg_panel.add_child(dlg_opts)
	host.set("dlg_opts", dlg_opts)

	# ---- 小游戏遮罩 ----
	var mini_dim := ColorRect.new()
	mini_dim.color = Color(0, 0, 0, 0.82)
	mini_dim.position = Vector2.ZERO
	mini_dim.size = Vector2(UI.W, UI.H)
	mini_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	mini_dim.visible = false
	ui.add_child(mini_dim)
	host.set("mini_dim", mini_dim)
	var mini_panel := UI.panel(mini_dim, 246, 100, 660, 520, Color(0.06, 0.06, 0.13, 0.98), Color("#e8c877"))
	host.set("mini_panel", mini_panel)
	host.set("mini_title", UI.label(mini_panel, 16, 8, 628, 30, "", 17, GOLD))
	var mini_slot := Control.new()
	mini_slot.position = Vector2(10, 46)
	mini_slot.size = Vector2(640, 420)
	mini_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mini_panel.add_child(mini_slot)
	host.set("mini_slot", mini_slot)
	UI.button(mini_panel, 16, 474, 170, 36, "放弃 (-1 行动点)", func(): host._mini_give_up(), false, 13)

	# ---- 子系统面板（图鉴/存档/说明） ----
	var sub_dim := ColorRect.new()
	sub_dim.color = Color(0, 0, 0, 0.72)
	sub_dim.position = Vector2.ZERO
	sub_dim.size = Vector2(UI.W, UI.H)
	sub_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	sub_dim.visible = false
	ui.add_child(sub_dim)
	host.set("sub_dim", sub_dim)
	var sub_panel := UI.panel(sub_dim, 166, 66, 820, 604, Color(0.07, 0.07, 0.15, 0.98), Color("#e8c877"))
	host.set("sub_panel", sub_panel)
	host.set("sub_title", UI.label(sub_panel, 26, 12, 600, 32, "", 20, GOLD))
	UI.button(sub_panel, 740, 12, 60, 32, "关闭", func(): close_sub(host), false, 14)
	var sub_content := Control.new()
	sub_content.position = Vector2(20, 54)
	sub_content.size = Vector2(780, 540)
	sub_panel.add_child(sub_content)
	host.set("sub_content", sub_content)

	refresh(host)


static func stat_name(k: String) -> String:
	for s in Data.STATS:
		if s[0] == k:
			return s[1]
	return k


## 左侧「妖丹线索」下方的弱引导：按当前进度提示隐藏结局 / 结契条件
static func progress_hint(st) -> String:
	var best: int = st.best_aff()
	var wu: int = int(st.stats.get("wu", 0))
	var shi: int = int(st.stats.get("shi", 0))
	var gen: int = int(st.stats.get("gen", 0))
	var fu: int = int(st.stats.get("fu", 0))
	if int(st.mystery) >= 6:
		if shi >= 70 and fu >= 65:
			return "线索已齐，神识/福缘达标：第三十夜可走「反向双修」"
		return "线索已齐：还差 神识 %d/70 · 福缘 %d/65，可反向双修" % [shi, fu]
	if wu >= 80 and shi >= 80 and gen >= 70:
		return "悟性/神识/根骨已达标：第三十夜可「独身飞升」"
	if wu >= 62 and shi >= 62 and gen >= 56:
		return "道心渐明：悟性 %d/80 · 神识 %d/80 · 根骨 %d/70 → 独身飞升" % [wu, shi, gen]
	if int(st.mystery) >= 3 and int(st.day) >= 8:
		return "妖丹线索 %d/6：秘境可补；集齐后需 神识70 · 福缘65" % int(st.mystery)
	if int(st.day) >= 15 and best < 80:
		return "终局将至：把一位道侣的好感养到 80，再拜访即可结契"
	if int(st.day) >= 8 and int(st.mystery) == 0:
		return "秘境探索能摸到妖丹线索；线索与神识/福缘关系着隐藏结局"
	return "属性越高，事件里的【判定】选项才可选"


static func refresh(host) -> void:
	var st = host.st
	# 顶栏
	host.lbl_day.text = "第 %d / %d 天" % [st.day, GameState.MAX_DAY]
	var left: int = st.days_left()
	host.lbl_count.text = "距爆体 %d 天" % left if left > 1 else "最后一天！"
	host.lbl_count.add_theme_color_override("font_color", Color("#ff9a8a") if left > 3 else Color("#ff5d5d"))
	var pips := ""
	for i in range(GameState.AP_PER_DAY):
		pips += "●" if i < st.ap else "○"
	host.lbl_ap.text = "行动点 " + pips
	# 属性
	for s in Data.STATS:
		var k: String = s[0]
		var v: int = int(st.stats.get(k, 0))
		host.stat_labels[k + "_v"].text = str(v)
		host.stat_bars[k].value = v
	host.lbl_hints.text = progress_hint(st)
	host.lbl_mystery.text = "%d / 6" % st.mystery
	if host.mystery_bar != null:
		host.mystery_bar.value = float(st.mystery)
	# 好感
	for id in Data.CHAR_ORDER:
		var c: Dictionary = Data.CHARS[id]
		var a: int = int(st.aff.get(id, 0))
		var mark := "♥ " if st.dual_done.get(id, false) else ""
		host.aff_labels[id].text = "%s%s · %s" % [mark, c["name"], Data.TIER_NAMES[st.tier_of(id)]]
		host.aff_labels[id + "_v"].text = str(a)
		host.aff_bars[id].value = a
	# 中间播报：最近日志
	var lines: Array = st.log_lines.slice(maxi(0, st.log_lines.size() - 9))
	host.center_log.text = "\n".join(lines)
	# 右侧 2D 角色卡（分层抠图：背景层 + 人物层）
	var focus: String = str(host.focus)
	if focus != "youji" and not Data.CHARS.has(focus):
		focus = "linshuang"   # 外部/坏存档里的未登记 focus 不参与查表
	if focus == "youji":
		var yex: String = str(host._base_expr("youji")) if host.mood_t <= 0.0 else str(host.mood_expr)
		var yund: int = int(st.undress.get("youji", 0))
		host.portrait_2d.set_look("youji", yex, yund)
		if host.has_method("_refresh_portrait_bg"):
			host._refresh_portrait_bg("youji", yund)
		host.portrait_name.text = str(Data.YOUJI["name"])
		host.portrait_sub.text = str(Data.YOUJI["title"])
		var yline: Label = host.portrait_sub.get_parent().get_node_or_null("Line") as Label
		if yline != null:
			yline.text = str(Data.YOUJI.get("line", ""))
	else:
		var c2: Dictionary = Data.CHARS[focus]
		var ex: String = str(host._base_expr(focus)) if host.mood_t <= 0.0 else str(host.mood_expr)
		var und: int = int(st.undress.get(focus, 0))
		host.portrait_2d.set_look(focus, ex, und)
		if host.has_method("_refresh_portrait_bg"):
			host._refresh_portrait_bg(focus, und)
		host.portrait_name.text = c2["name"]
		host.portrait_sub.text = "%s ｜ 偏爱 %s ｜ %s" % [c2["title"], c2["fav_name"], Data.TIER_NAMES[st.tier_of(focus)]]
		var line: Label = host.portrait_sub.get_parent().get_node_or_null("Line") as Label
		if line != null:
			line.text = c2["tier_line"][st.tier_of(focus)]
	# 按钮可用性
	var no_ap: bool = st.ap <= 0 or st.finished
	for k in ["dodge", "alchemy", "memory", "visit", "explore"]:
		(host.btn_actions[k] as Button).disabled = no_ap
	(host.btn_actions["night"] as Button).disabled = false
	(host.btn_actions["night"] as Button).text = "再来一局" if st.finished else "结束今日 · 入夜"


# ============================================================ 对话弹窗
static func clear_opts(host) -> void:
	for c in host.dlg_opts.get_children():
		host.dlg_opts.remove_child(c)
		c.queue_free()


static func open_dlg(host, title: String, speaker: String, body: String, bg: String = "") -> void:
	host._close_cg()
	host.cur_bg = bg
	host.dlg_dim.visible = true
	host.dlg_dim.move_to_front()
	if bg != "":
		var btex: Texture2D = host._get_tex("res://bg/%s.png" % bg)
		if btex != null:
			host.dlg_bg.texture = btex
			host.dlg_bg.visible = true
			host.dlg_dim.color = Color(0, 0, 0, 0.38)
		else:
			host.dlg_bg.visible = false
			host.dlg_dim.color = Color(0, 0, 0, 0.72)
	else:
		host.dlg_bg.visible = false
		host.dlg_dim.color = Color(0, 0, 0, 0.72)
	host.dlg_title.text = title
	host.dlg_speaker.text = speaker
	host.dlg_body.text = body
	host.dlg_body.size = Vector2(768, 252)
	host.dlg_sep.position = Vector2(26, 334)
	host.dlg_opts.position = Vector2(26, 346)
	host.dlg_body.add_theme_font_size_override("font_size", 17)
	host.dlg_body.add_theme_constant_override("line_spacing", 7)
	clear_opts(host)


static func close_dlg(host) -> void:
	host.dlg_dim.visible = false
	clear_opts(host)


static func add_opt(host, text: String, cb: Callable, disabled: bool = false, primary: bool = false, fs: int = 15) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(768, 42 if fs >= 15 else 36)
	b.clip_text = true
	UI.style_btn(b, primary, fs)
	b.disabled = disabled
	b.pressed.connect(cb)
	host.dlg_opts.add_child(b)
	return b


static func show_pages(host, pages: Array, idx: int, on_done: Callable) -> void:
	if idx >= pages.size():
		close_dlg(host)
		on_done.call()
		return
	var pg: Dictionary = pages[idx]
	open_dlg(host, str(pg.get("title", "")), str(pg.get("speaker", "")), str(pg.get("text", "")), str(pg.get("bg", "")))
	var last: bool = idx >= pages.size() - 1
	var btn_text: String = str(pg.get("btn", "开始第一天 ▸" if last else "继续 ▸"))
	add_opt(host, btn_text, func(): show_pages(host, pages, idx + 1, on_done), false, true)


static func show_result(host, title: String, speaker: String, text: String, on_continue: Callable, btn_text: String = "继续 ▸") -> void:
	open_dlg(host, title, speaker, text, str(host.cur_bg))
	add_opt(host, btn_text, continue_after_result.bind(host, on_continue), false, true)


static func continue_after_result(host, on_continue: Callable) -> void:
	close_dlg(host)
	on_continue.call()


static func confirm(host, title: String, text: String, yes_text: String, no_text: String, on_yes: Callable, on_no: Callable = Callable()) -> void:
	open_dlg(host, title, "", text)
	add_opt(host, yes_text, confirm_yes.bind(host, on_yes), false, true)
	add_opt(host, no_text, confirm_no.bind(host, on_no))


static func confirm_yes(host, on_yes: Callable) -> void:
	close_dlg(host)
	on_yes.call()


static func confirm_no(host, on_no: Callable) -> void:
	close_dlg(host)
	if on_no.is_valid():
		on_no.call()


# ============================================================ 子系统面板
static func open_sub(host, title: String) -> void:
	host.sub_dim.visible = true
	host.sub_dim.move_to_front()
	host.sub_title.text = title
	for c in host.sub_content.get_children():
		host.sub_content.remove_child(c)
		c.queue_free()


static func close_sub(host) -> void:
	host.sub_dim.visible = false
