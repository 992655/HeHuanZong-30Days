extends RefCounted
## 存档 / 读档 / 图鉴 / 玩法说明 等子系统面板逻辑
## 宿主为 main.gd；面板节点由 MainUI.build 创建，读写走 host.st。

const UI = preload("res://scripts/ui_kit.gd")
const Data = preload("res://scripts/data.gd")
const Char2D = preload("res://scripts/char2d.gd")
const SaveService = preload("res://scripts/save_service.gd")

const W := 1152.0
const H := 720.0
const GOLD := Color("#e8c877")

var host = null

func _slot_path(slot: String) -> String:
	return SaveService.slot_path(slot)

func _save_slot(slot: String, silent: bool = false) -> void:
	var data := {
		"state": host.st.to_dict(),
		"host.focus": host.focus,
		"saved_at": Time.get_datetime_string_from_system(false, true),
		"summary": "第 %d 天 ｜ 最高好感 %d ｜ 线索 %d/6" % [host.st.day, host.st.best_aff(), host.st.mystery],
	}
	# 原子写：先写 .tmp，再把上一份好档复制成 .bak，最后重命名替换（写到一半断电/崩了还能从 .bak 读回）
	if SaveService.write_json(_slot_path(slot), data):
		if not silent:
			host._toast("已保存到存档 " + slot)
	elif not silent:
		host._toast("存档写入失败，请检查磁盘空间。")

func _try_load(slot: String, silent: bool = false) -> bool:
	var p := _slot_path(slot)
	if not FileAccess.file_exists(p) and not FileAccess.file_exists(p + ".bak"):
		if not silent:
			host._toast("这个存档位是空的。")
		return false
	var data: Variant = SaveService.read_json(p)
	if not (data is Dictionary):
		data = SaveService.read_json(p + ".bak")   # 正式档损坏/半截时自动回退到备份
	if not (data is Dictionary) or not ((data as Dictionary).get("state", {}) is Dictionary):
		if not silent:
			host._toast("存档损坏或版本不兼容，已尝试读取备份。")
		return false
	var d: Dictionary = data
	host.st.from_dict(d.get("state", {}))
	host.focus = str(d.get("host.focus", "linshuang"))
	if not Data.CHARS.has(host.focus) and host.focus != "youji":
		host.focus = "linshuang"
	host._refresh_all()
	if not silent:
		host._toast("已读取存档：" + str(d.get("summary", "")))
	return true

func _open_saves(mode: String) -> void:
	host._open_sub("存档" if mode == "save" else "读档")
	# 直接展示四行：自动 / 1 / 2 / 3
	var slots := [["auto", "自动存档"], ["1", "存档位 1"], ["2", "存档位 2"], ["3", "存档位 3"]]
	var y := 10.0
	for s in slots:
		var path := _slot_path(s[0])
		var info := "（空）"
		var raw: Variant = SaveService.read_json(path)
		if not (raw is Dictionary):
			raw = SaveService.read_json(path + ".bak")
		if raw is Dictionary:
			info = "%s ｜ %s" % [str((raw as Dictionary).get("summary", "")), str((raw as Dictionary).get("saved_at", ""))]
		var row := UI.panel(host.sub_content, 0, y, 780, 92, Color(0.10, 0.10, 0.20, 0.9))
		UI.label(row, 16, 8, 300, 28, s[1], 17, GOLD)
		var il := UI.label(row, 16, 38, 520, 44, info, 13, Color(1, 1, 1, 0.78))
		il.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if mode == "save" and s[0] != "auto":
			UI.button(row, 610, 26, 74, 40, "保存", _slot_save_pressed.bind(str(s[0])), false, 14)
		if FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak"):
			UI.button(row, 690, 26, 74, 40, "读取", _slot_load_pressed.bind(str(s[0])), true, 14)
		y += 102.0
	UI.label(host.sub_content, 0, 500, 780, 22, "每个夜晚结束会自动存一次；想手动留档就选 1~3 号位。", 12, Color(1, 1, 1, 0.5))

func _slot_save_pressed(slot: String) -> void:
	_save_slot(slot)
	_open_saves("save")

func _slot_load_pressed(slot: String) -> void:
	host._close_sub()
	host._close_dlg()
	if _try_load(slot) and host.st.finished:
		host._show_ending()

func _open_gallery() -> void:
	host._open_sub("道侣图鉴")
	var idx := 0
	for id in Data.CHAR_ORDER:
		var c: Dictionary = Data.CHARS[id]
		var col := idx % 2
		var row_i := idx / 2
		var card := UI.panel(host.sub_content, col * 394, row_i * 258, 386, 250, Color(0.10, 0.09, 0.19, 0.94))
		card.clip_contents = true
		var pic = Char2D.new()
		pic.position = Vector2(4, 4)
		pic.size = Vector2(158, 210)
		pic.animate = false
		pic.interactive = false
		pic.set_look(id, "idle", int(host.st.undress.get(id, 0)))
		card.add_child(pic)
		var tier: int = host.st.tier_of(id)
		UI.label(card, 166, 4, 210, 26, "%s" % c["name"], 19, Color(str(c["color"])))
		UI.label(card, 166, 30, 210, 18, str(c["title"]), 12, Color(1, 1, 1, 0.6))
		UI.label(card, 166, 48, 210, 20, "好感 %d · %s" % [int(host.st.aff[id]), Data.TIER_NAMES[tier]], 13, GOLD)
		var bar := UI.bar(card, 166, 70, 206, 7, Color(str(c["color"])))
		bar.value = int(host.st.aff[id])
		var line := UI.label(card, 166, 80, 210, 44, str(c["tier_line"][tier]), 12, Color("#ffe9c8"))
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		var desc := UI.label(card, 166, 126, 210, 84, "%s  ｜ 偏爱：%s" % [c["desc"], c["fav_name"]], 11, Color(1, 1, 1, 0.62))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		UI.label(card, 8, 218, 286, 24, "已结同心契（双修）" if host.st.dual_done.get(id, false) else "尚未结同心契", 12, Color("#ff9a8a") if host.st.dual_done.get(id, false) else Color(1, 1, 1, 0.4))
		UI.button(card, 300, 214, 78, 28, "♥ 互动", host._open_char_view_for.bind(id), false, 12)
		idx += 1
	UI.label(host.sub_content, 0, 516, 780, 18, "好感 ≥80 时拜访她即可结同心契（双修）；第三十夜最高好感 ≥80 可触发续命结局。", 11, Color(1, 1, 1, 0.5))

func _open_help() -> void:
	host._open_sub("玩法说明")
	var t := "【目标】三十天内找到道侣续命。第 30 夜结算：4 类结局——结契续命（按对象 4 种 CG）、爆体、隐藏「独身飞升」与隐藏「反向双修」。\n"
	t += "【每天】3 点行动点。可用：\n"
	t += "  · 御剑修行（小游戏）→ 根骨 / 身法\n  · 丹房炼丹（小游戏）→ 悟性 / 福缘\n  · 静室悟道（小游戏）→ 神识 / 悟性\n"
	t += "  · 拜访道侣（每人每天一次）→ 好感；选项里的【判定】要看属性够不够\n  · 秘境探索 → 属性、福缘与「妖丹线索」\n"
	t += "【入夜】点「结束今日·入夜」触发当夜剧情，选项会影响属性与好感。每个夜晚结束会自动存档。\n"
	t += "【好感】陌生 → 相识 → 心动 → 情动 → 可结契（≥80）。好感 ≥80 后拜访会触发双修剧情。\n"
	t += "【结局优先级】反向双修（线索≥6 且 神识≥70 福缘≥65）→ 独身飞升（悟性≥80 神识≥80 根骨≥70）→ 续命（最高好感≥80）→ 爆体。\n"
	t += "【隐藏引导】左侧「妖丹线索」下方会随进度提示；每 3 天夜里幽姬会留一句低语。反向双修要秘境集齐 6 条线索并养足神识/福缘；独身飞升要把悟性、神识、根骨堆到门槛。\n"
	t += "【2D 角色卡】主界面角色卡、♥ 互动页、桌宠与双修舞台都接入了分层抠图（背景层 + 人物层分别叠放），共 4 档衣装：正装→外袍褪下→素白中衣→薄纱寝衣，小满只有 1 档（外袍褪下）。直接点立绘：头=摸头、心口/腿=戳一戳、衣服=褪一层；「♥ 互动」可放大、换装、切换 4 位道侣与幽姬；结契后再次拜访触发专属对话。\n"
	t += "【画面与声音】9 张场景背景随事件切换；双修与 7 个结局各有整屏 CG（双修 CG 为循环帧序列）。双修舞台有 BGM、随快感上升的呼吸底噪与抽送节拍音效；按 M 键随时开关音乐/音效。\n"
	t += "【桌宠模式】点顶栏「桌宠模式」，窗口变成透明置顶的小桌宠：左键戳她、拖动移动、右键菜单（回到游戏 / 说句话（接 AI）/ 换一位道侣 / 退出）。\n"
	t += "【AI 聊天】桌宠右键「说句话」调用 api_config.json 里的 OpenAI 兼容接口（默认指向本机 Qwen 8080），不走网络也能正常玩。"
	var l := UI.label(host.sub_content, 6, 4, 768, 466, t, 13, Color(0.94, 0.92, 0.86))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.add_theme_constant_override("line_spacing", 4)
	UI.button(host.sub_content, 6, 486, 190, 44, "重新开始（清当前局）", _ask_restart, false, 14)
	UI.button(host.sub_content, 206, 486, 190, 44, "清空全部存档", _ask_clear_saves, false, 14)

func _ask_restart() -> void:
	host._close_sub()
	host._confirm("重新开始", "确定放弃当前这一局，从第 1 天重新开始吗？（不会删掉手动存档）", "重开", "算了", host._open_new_game)

func _ask_clear_saves() -> void:
	host._confirm("清空存档", "会删掉自动存档和 1~3 号存档，且无法恢复。确定吗？", "全部清空", "算了", _do_clear_saves)

func _do_clear_saves() -> void:
	for sl in ["auto", "1", "2", "3"]:
		var p := _slot_path(sl)
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	host._toast("存档已清空。")
	host._close_sub()
	host._open_new_game()

# ============================================================ 桌宠模式