extends RefCounted
## 游戏流程：开局 / 每日事件 / 小游戏调度 / 拜访与双修剧情 / 秘境 / 入夜 / 结局
## 宿主为 main.gd；状态存 host.st 与 host.focus，界面交互通过 host._* 方法调用。

const Data = preload("res://scripts/data.gd")
const GameState = preload("res://scripts/game_state.gd")
const MiniDodge = preload("res://scripts/mini_dodge.gd")
const MiniAlchemy = preload("res://scripts/mini_alchemy.gd")
const MiniMemory = preload("res://scripts/mini_memory.gd")
const Char2D = preload("res://scripts/char2d.gd")
const DualPlay = preload("res://scripts/dual_play.gd")
const UI = preload("res://scripts/ui_kit.gd")


const CHAR_BG := {"linshuang": "bg_practice", "baizhi": "bg_shop", "xiaoman": "bg_bamboo", "canglan": "bg_boat"}
const DUAL_CG := {"linshuang": "cg_dual_linshuang", "baizhi": "cg_dual_baizhi", "xiaoman": "cg_dual_xiaoman", "canglan": "cg_dual_canglan"}
const ENDING_CG := {
	"love_linshuang": "cg_end_love_linshuang", "love_baizhi": "cg_end_love_baizhi",
	"love_xiaoman": "cg_end_love_xiaoman", "love_canglan": "cg_end_love_canglan",
	"ascend": "cg_end_ascend", "subdue": "cg_end_subdue", "burst": "cg_end_burst",
}

var host = null

func _fmt_eff(eff: Dictionary) -> String:
	var parts: Array = []
	if eff.has("aff"):
		for k in eff["aff"]:
			var v: int = int(eff["aff"][k])
			if v != 0:
				parts.append("%s 好感 %+d" % [_char_name(k), v])
	if eff.has("stat"):
		for k in eff["stat"]:
			var v2: int = int(eff["stat"][k])
			if v2 != 0:
				parts.append("%s %+d" % [host._stat_name(k), v2])
	if eff.has("mystery"):
		var m: int = int(eff["mystery"])
		if m != 0:
			parts.append("妖丹线索 %+d" % m)
	return "  ".join(parts)


func _apply_and_report(eff: Dictionary, extra: String = "") -> String:
	# 记录好感度升级
	var before := {}
	for id in Data.CHAR_ORDER:
		before[id] = host.st.tier_of(id)
	var before_m: int = host.st.mystery
	host.st.apply_eff(eff)
	var parts: Array = []
	if eff.has("aff"):
		for k in eff["aff"]:
			var v: int = int(eff["aff"][k])
			if v != 0:
				parts.append("%s 好感 %+d" % [_char_name(k), v])
			if host.st.tier_of(k) > int(before.get(k, 0)):
				parts.append("♥ 与%s的关系 → %s" % [_char_name(k), Data.TIER_NAMES[host.st.tier_of(k)]])
				if host.st.tier_of(k) == 4 and not host.st.dual_done.get(k, false):
					parts.append("（下次拜访她即可结同心契·双修）")
	if eff.has("stat"):
		for k in eff["stat"]:
			var v2: int = int(eff["stat"][k])
			if v2 != 0:
				parts.append("%s %+d" % [host._stat_name(k), v2])
	if host.st.mystery > before_m:
		parts.append("妖丹线索 %d/6" % host.st.mystery)
	if extra != "":
		parts.append(extra)
	return "  ".join(parts)

func _char_name(id: String) -> String:
	## 角色名查表：eff/存档里出现未登记角色 id 时回退为 id 本身，不崩
	var c: Dictionary = Data.CHARS.get(id, {})
	return str(c.get("name", id))


# ============================================================ 开局 / 事件通用

# ============================================================ 对话弹窗
func _open_new_game() -> void:
	host.st.new_game()
	host.focus = "linshuang"
	host._refresh_all()
	host._show_pages(Data.INTRO, 0, _after_intro)

func _after_intro() -> void:
	host.st.add_log("第 1 天 · 你住进了天剑宗后山的小杂院，兜里只有三十天。")
	host._save_slot("auto", true)
	host._refresh_all()
	host._toast("三十天倒计时开始——今天有 3 点行动点。", 3.2)

func _present_event(ev: Dictionary, with_art: bool, on_done: Callable) -> void:
	## 通用事件：展示文本 + 选项（带属性/条件判定），选完显示结果，再继续
	var speaker: String = str(ev.get("speaker", ""))
	if with_art and ev.has("art") and str(ev["art"]) != "":
		host.focus = str(ev["art"])
		host._refresh_all()
	var bg: String = str(ev["bg"]) if ev.has("bg") else host._bg_for_title(str(ev.get("title", "")))
	host._open_dlg(str(ev.get("title", "")), speaker, str(ev.get("text", "")), bg)
	for i in range(ev["opts"].size()):
		var opt: Dictionary = ev["opts"][i]
		var ok: bool = host.st.check_need(opt)
		var label: String = str(opt["text"])
		if opt.has("need"):
			var n: Array = opt["need"]
			label += "    【%s≥%d %s】" % [host._stat_name(n[0]), int(n[1]), "✓" if ok else "✗"]
		host._dlg_add_opt(label, _on_event_opt.bind(ev, opt, label, on_done), not ok, i == 0)

func _on_event_opt(ev: Dictionary, opt: Dictionary, label: String, on_done: Callable) -> void:
	var eff: Dictionary = {}
	if opt.has("eff"):
		eff = (opt["eff"] as Dictionary).duplicate(true)
	var report: String = _apply_and_report(eff)
	var res_text: String = str(opt.get("result", ""))
	host.st.add_log("【%s】%s" % [ev.get("title", "事件"), label.strip_edges()])
	if report != "":
		host.st.add_log("　→ " + report)
	host._refresh_all()
	host._save_slot("auto", true)
	host._show_result(str(ev.get("title", "")), "", res_text + ("\n\n" + report if report != "" else ""), on_done)

# ============================================================ 行动：小游戏
func _start_mini(kind: String) -> void:
	if host.st.finished or host.st.ap <= 0:
		host._toast("今天没有行动点了，先入夜吧。")
		return
	var titles := {"dodge": "御剑修行 · 撑过 15 秒", "alchemy": "丹房炼丹 · 炼成三炉", "memory": "静室悟道 · 四对药材"}
	host.mini_title.text = str(titles.get(kind, ""))
	host.mini_dim.visible = true
	if host.mini_node != null:
		host.mini_node.queue_free()
		host.mini_node = null
	var node: Control = null
	if kind == "dodge":
		node = MiniDodge.new()
	elif kind == "alchemy":
		node = MiniAlchemy.new()
	else:
		node = MiniMemory.new()
	host.mini_slot.add_child(node)
	host.mini_node = node
	node.done.connect(_on_mini_done.bind(kind))
	node.call("begin")

func _mini_give_up() -> void:
	if host.mini_node != null and host.mini_node.get("active"):
		host.mini_node.call("_finish", false, 0)

func _on_mini_done(success: bool, score: int, kind: String) -> void:
	host.st.ap = maxi(0, host.st.ap - 1)
	host.mini_dim.visible = false
	if host.mini_node != null:
		host.mini_node.queue_free()
		host.mini_node = null
	var eff := {}
	var title := ""
	var desc := ""
	if kind == "dodge":
		title = "御剑修行"
		if success:
			eff = {"stat": {"gen": 6, "shen": 5}}
			desc = "你踩着飞剑在林间穿梭，衣角都没被火球燎到。收剑落地时，连呼吸都稳得像老手。"
		else:
			eff = {"stat": {"gen": 2, "shen": 2}}
			desc = "被火球追着打了几个滚。虽然狼狈，但摔下来的时候你护住了要害——这份挨揍的经验也算修行。"
	elif kind == "alchemy":
		title = "丹房炼丹"
		if success:
			eff = {"stat": {"wu": 6, "fu": 5}}
			desc = "三炉丹成，丹香飘出了丹房。连看守丹炉的老道都探进头来，问你师从何人。"
		else:
			eff = {"stat": {"wu": 2, "fu": 2}}
			desc = "炸了两炉。不过炸炉也是门学问：你至少记住了这几种药材凑一起会冒烟。"
	else:
		title = "静室悟道"
		if success:
			eff = {"stat": {"shi": 6, "wu": 4}}
			desc = "你把满桌药材记了个七七八八。闭上眼时，连墙角蚂蚁爬过的声音都听得一清二楚。"
		else:
			eff = {"stat": {"shi": 2, "wu": 2}}
			desc = "记岔了两味药，越翻越乱。但脑子里的那根弦，倒是被磨得又细了一点。"
	var report: String = _apply_and_report(eff)
	host.st.add_log("【%s】%s　→ %s" % [title, "成功！" if success else "失手了", report])
	host._refresh_all()
	host._save_slot("auto", true)
	host._show_result(title, "", desc + "\n\n" + report, host._noop)

# ============================================================ 行动：拜访
func _open_visit_menu() -> void:
	if host.st.finished or host.st.ap <= 0:
		host._toast("今天没有行动点了。")
		return
	host._open_dlg("拜访道侣", "选择今日拜访的人（每位道侣每天只能拜访一次）", "")
	for id in Data.CHAR_ORDER:
		var c: Dictionary = Data.CHARS.get(id, {})
		var visited: bool = host.st.visited_today.get(id, false)
		var ok: bool = host.st.can_visit(id) and not visited
		var label := "%s · %s  ｜ 好感 %d（%s） ｜ 偏爱 %s" % [c.get("name", id), c.get("title", ""), int(host.st.aff.get(id, 0)), Data.TIER_NAMES[host.st.tier_of(id)], c.get("fav_name", "")]
		if visited:
			label += "  ｜ 今日已拜访"
		elif int(host.st.aff.get(id, 0)) >= 80 and not host.st.dual_done.get(id, false):
			label += "  ｜ ♥ 可结同心契（双修）"
		host._dlg_add_opt(label, _visit_char.bind(id), not ok, false, 14)
	host._dlg_add_opt("算了，再想想", host._close_dlg, false, false, 14)

func _visit_char(id: String) -> void:
	if not host.st.can_visit(id):
		host._toast("今日已拜访过，或行动点不足。")
		return
	host.focus = id
	var res: Dictionary = host.st.use_visit(id)
	host._refresh_all()
	if res["kind"] == "dual":
		# 双修场景：整屏 CG + 分页剧情（带分支），最后一页结算 +8 好感
		host._close_dlg()
		_dual_open_page(id, 0)
		return
	# 普通拜访
	var ev: Dictionary = res["ev"]
	var c_vis: Dictionary = Data.CHARS.get(id, {})
	host._open_dlg("拜访 · " + str(c_vis.get("name", id)), str(c_vis.get("title", "")), str(ev.get("text", "")), str(CHAR_BG.get(id, "bg_room")))
	for i in range(ev["opts"].size()):
		var opt: Dictionary = ev["opts"][i]
		var ok: bool = true
		var label: String = str(opt["text"])
		if opt.has("need"):
			var n: Array = opt["need"]
			ok = int(host.st.stats.get(n[0], 0)) >= int(n[1])
			label += "    【%s≥%d %s】" % [host._stat_name(n[0]), int(n[1]), "✓" if ok else "✗"]
		host._dlg_add_opt(label, _on_visit_opt.bind(id, opt, label), not ok, i == 0)

func _dual_open_page(id: String, page_idx: int) -> void:
	# 双修分页剧情：Data.DUAL[id].pages 是数组，每页 {"text", "opts"?}；
	# 没有 opts 的页显示「继续 ▸」；最后一页显示「……（继续）」进入结算。
	# 没有 pages 的旧格式（小满）走 text + result 单屏。
	var d: Dictionary = Data.DUAL.get(id, {})
	var c: Dictionary = Data.CHARS.get(id, {})
	var cid: String = str(c.get("name", ""))
	var cgid: String = str(DUAL_CG.get(id, ""))
	var pages: Array = d.get("pages", [])
	var dets: Array = Data.DUAL_DETAIL.get(id, [])
	if pages.is_empty():
		host._open_cg(cgid, "双修 · %s · 同心契" % cid, "%s ｜ 同心契" % cid, str(d.get("text", "")))
		if dets.size() > 0:
			host.cg_view.set_detail("◈ 动作细节：" + str(dets[0]))
		host.cg_view.set_body_size(1024, 170)
		host._cg_add_opt("……（继续）", _dual_continue.bind(id, str(d.get("result", ""))), true)
		return
	page_idx = clampi(page_idx, 0, pages.size() - 1)
	var pg: Dictionary = pages[page_idx]
	var title: String = str(pg.get("title", "双修 · %s · 同心契" % cid))
	var speaker: String = str(pg.get("speaker", "%s ｜ 同心契" % cid))
	host._open_cg(cgid, title, speaker, str(pg.get("text", "")))
	host.cg_view.set_body_size(1024, 170)
	if page_idx < dets.size():
		host.cg_view.set_detail("◈ 动作细节：" + str(dets[page_idx]))
	var opts: Array = pg.get("opts", [])
	if opts.is_empty():
		if page_idx >= pages.size() - 1:
			if id != "xiaoman" and Data.DUAL.has(id):
				host._cg_add_opt("进入双修互动 ▸", _open_dual_play.bind(id, false), true)
			else:
				host._cg_add_opt("……（继续）", _dual_continue.bind(id, str(d.get("result", ""))), true)
		else:
			var next_idx: int = clampi(int(pg.get("next", page_idx + 1)), page_idx + 1, pages.size() - 1)
			host._cg_add_opt("继续 ▸", _dual_open_page.bind(id, next_idx), true)
	else:
		for i in range(opts.size()):
			var o: Dictionary = opts[i]
			host._cg_add_opt(str(o.get("text", "……")), _dual_open_page.bind(id, int(o.get("next", page_idx + 1))), i == 0)


func _open_dual_play(id: String, replay: bool) -> void:
	host._close_cg()
	if host.dual_play != null:
		host.dual_play.queue_free()
		host.dual_play = null
	host.dual_play = DualPlay.new()
	host.dual_play.size = Vector2(UI.W, UI.H)
	host.ui.add_child(host.dual_play)
	host.dual_play.finished.connect(_on_dual_play_finished)
	if host.audio != null:
		host.audio.play_dual()
	host.dual_play.start(host, id, replay)


func _on_dual_play_finished(replay: bool) -> void:
	if host.audio != null:
		host.audio.leave_dual()
	var id := "linshuang"
	if host.dual_play != null:
		id = str(host.dual_play.char_id)
		host.dual_play.queue_free()
		host.dual_play = null
	if replay:
		host._refresh_all()
		host._pet_refresh()
		host._save_slot("auto", true)
	else:
		_dual_continue(id, str(Data.DUAL.get(id, {}).get("result", "")))


func _open_dual_replay() -> void:
	var id := str(host.char_view.id)
	if not host.st.dual_done.get(id, false) or id == "xiaoman" or id == "youji":
		return
	host._close_char_view()
	_open_dual_play(id, true)


func _dual_continue(id: String, result_text: String) -> void:
	var eff := {"aff": {id: 8}}
	var report: String = _apply_and_report(eff, "同心契已结")
	host.st.add_log("【双修·%s】同心契初成。" % _char_name(id))
	host._refresh_all()
	host._save_slot("auto", true)
	host._open_cg(str(DUAL_CG.get(id, "")), "双修 · " + _char_name(id) + " · 同心契", "同心契 · 初成", result_text + "\n\n" + report)
	host.cg_view.set_detail("◈ 余韵：" + str(Data.DUAL_RESULT_DETAIL.get(id, "")))
	host.cg_view.set_body_size(1024, 170)
	host._cg_add_opt("继续 ▸", host._close_cg_and_refresh, true)

func _on_visit_opt(id: String, opt: Dictionary, label: String) -> void:
	var eff := {}
	if opt.has("aff"):
		eff["aff"] = {id: int(opt["aff"])}
		if opt.has("bonus") and opt.has("bonus_val"):
			eff["stat"] = {str(opt["bonus"]): int(opt["bonus_val"])}
	var report: String = _apply_and_report(eff)
	host.st.add_log("【拜访·%s】%s　→ %s" % [_char_name(id), label.strip_edges(), report])
	host._refresh_all()
	host._save_slot("auto", true)
	host._show_result("拜访 · " + _char_name(id), "", str(opt.get("result", "")) + "\n\n" + report, host._noop)

# ============================================================ 行动：秘境
func _do_explore() -> void:
	if host.st.finished or host.st.ap <= 0:
		host._toast("今天没有行动点了。")
		return
	host.st.ap -= 1
	host.focus = "youji" if randf() < 0.25 else host.focus
	var ev: Dictionary = host.st.explore_event()
	host._refresh_all()
	_present_event(ev, false, host._noop)

# ============================================================ 入夜 / 结局
func _end_day_pressed() -> void:
	if host.st.finished:
		host._confirm("再来一局", "这一局已经结束了。要放弃当前结局、从第 1 天重新开始吗？（手动存档不会动）", "再来一局", "算了", _open_new_game)
		return
	if host.st.ap > 0:
		host._confirm("入夜", "今天还有 %d 点行动点没用。确定直接入夜吗？" % host.st.ap, "确定入夜", "再想想", _start_night)
	else:
		_start_night()

func _start_night() -> void:
	var ev: Dictionary = host.st.night_event_for(host.st.day)
	ev["title"] = "第 %d 夜 · %s" % [host.st.day, str(ev.get("title", ""))] if not str(ev.get("title", "")).begins_with("第") else str(ev["title"])
	_present_event(ev, true, _after_night)

func _after_night() -> void:
	if host.st.day >= GameState.MAX_DAY:
		host.st.finish_game()
		host._save_slot("auto", true)
		host._refresh_all()
		_show_ending()
		return
	host.st.finish_day()
	if host.st.best_aff() > 0:
		host.focus = host.st.best_heroine()
	var lines: Array = Data.MISC_LINES["day_start"]
	host.st.add_log("—— " + str(lines[(host.st.day - 1) % lines.size()]).format({"day": host.st.day, "left": host.st.days_left()}) + " ——")
	if host.st.day % 3 == 0:
		var whisper: String = _secret_whisper()
		if whisper != "":
			host.st.add_log("【幽姬的轻笑】" + whisper)
	host._save_slot("auto", true)
	host._refresh_all()
	host._toast("第 %d 天开始，行动点已恢复。" % host.st.day, 2.2)


func _secret_whisper() -> String:
	## 隐藏结局 / 结契的弱引导：每 3 天由幽姬“路过”留一句话，条件按当前面板实时判断
	var st = host.st
	var wu: int = int(st.stats.get("wu", 0))
	var shi: int = int(st.stats.get("shi", 0))
	var gen: int = int(st.stats.get("gen", 0))
	var fu: int = int(st.stats.get("fu", 0))
	if int(st.mystery) >= 6:
		if shi >= 70 and fu >= 65:
			return "「线索齐了，神识福缘也压得住……小郎君，你该不会真想反过来打本座的主意吧？」"
		return "「线索倒是齐了，可惜神识 %d/70、福缘 %d/65——还压不住本座呢。」" % [shi, fu]
	if wu >= 80 and shi >= 80 and gen >= 70:
		return "「不借道侣、以自身道心破封？……哼，倒要看看你飞不飞得起来。」"
	if wu >= 60 and shi >= 60 and gen >= 55:
		return "「悟性、神识、根骨都在涨。再进一步，说不定真能独身飞升。」"
	if int(st.mystery) >= 3:
		return "「妖丹线索 %d/6 了。集齐它，再养足神识与福缘，本座可就要头疼咯。」" % int(st.mystery)
	if st.best_aff() >= 60 and int(st.day) >= 12:
		return "「好感快到 80 了吧？到了就再去见她一面——同心契，要当面结的。」"
	if int(st.day) >= 10 and int(st.mystery) == 0:
		return "「别只围着姑娘转，秘境里那几页残卷，才藏着本座的秘密。」"
	return ""

func _show_ending() -> void:
	var ed: Dictionary = host.st.ending_data()
	var summary := "\n—— 三十日结算 ——\n"
	var st_parts: Array = []
	for s in Data.STATS:
		st_parts.append("%s %d" % [s[1], int(host.st.stats.get(s[0], 0))])
	summary += "  ".join(st_parts) + "\n"
	var aff_parts: Array = []
	for id in Data.CHAR_ORDER:
		aff_parts.append("%s %d" % [_char_name(id), int(host.st.aff.get(id, 0))])
	summary += "  ".join(aff_parts) + "  ｜ 妖丹线索 %d/6" % host.st.mystery
	host.st.add_log("【结局】" + str(ed["title"]))
	host._open_cg(str(ENDING_CG.get(host.st.ending, "cg_end_burst")), str(ed["title"]), "第三十天 · 终", str(ed["text"]) + summary)
	host.cg_view.set_body_style(14, 4)
	host.focus = "youji"
	host._refresh_all()
	host._cg_add_opt("再来一局", _ending_again, true)
	host._cg_add_opt("关闭（之后可点右下角「再来一局」）", host._close_cg, false)

func _ending_again() -> void:
	host._close_cg()
	_open_new_game()
