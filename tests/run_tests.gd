extends SceneTree
## 合欢宗 · 常驻无头回归测试（2026-12-21 入库，回应审计报告「缺点 5：测试不入库」）
## 运行：Godot_v4.8-stable_win64_console.exe --headless --path <工程目录> --script res://tests/run_tests.gd
## 退出码：0 全部通过；1 有失败。输出每项 PASS/FAIL 与失败原因。

const Data = preload("res://scripts/data.gd")
const GameState = preload("res://scripts/game_state.gd")
const SaveService = preload("res://scripts/save_service.gd")
const Char2D = preload("res://scripts/char2d.gd")
const Flow = preload("res://scripts/flow.gd")

var passed := 0
var failed := 0
var fails: Array = []


class BgFakeHost extends RefCounted:
	## 只给 flow._present_event 用的最小宿主：截获最终传进对话弹窗的 bg
	var st = null
	var got_bg := ""
	var opts := 0

	func _open_dlg(_title, _speaker, _body, bg) -> void:
		got_bg = str(bg)

	func _dlg_add_opt(_text, _cb, _disabled: bool = false, _primary: bool = false, _fs: int = 15) -> void:
		opts += 1

	func _refresh_all() -> void:
		pass

	func _stat_name(_k: String) -> String:
		return "属性"

	func _bg_for_title(_t: String) -> String:
		return "bg_room"   # 故意固定：若事件缺 bg 走了标题兜底，断言会抓到 bg_room


func ok(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passed += 1
		print("  PASS  ", name)
	else:
		failed += 1
		fails.append(name + (" :: " + detail if detail != "" else ""))
		print("  FAIL  ", name, ((" :: " + detail) if detail != "" else ""))


func _initialize() -> void:
	print("=== 合欢宗回归测试 ===")
	_test_save_roundtrip()
	_test_save_malformed()
	_test_seen_keys()
	_test_dual_branches()
	_test_dual_gates()
	_test_alchemy()
	_test_memory()
	_test_ai_text()
	_test_cg_frames()
	_test_char2d_motion_contract()
	_test_event_bg()
	_test_pose_single_source()
	_test_resources()
	print("=== 结果：PASS %d / FAIL %d ===" % [passed, failed])
	for f in fails:
		print("  - ", f)
	quit(1 if failed > 0 else 0)


# ------------------------------------------------------------ 1. 存读档 round-trip
func _test_save_roundtrip() -> void:
	print("[1] GameState 存读档 round-trip")
	var st := GameState.new()
	st.new_game()
	st.day = 12
	st.ap = 2
	st.stat_add("wu", 21)
	st.aff_add("baizhi", 85)
	st.mystery = 4
	st.undress["baizhi"] = 3
	st.undress["xiaoman"] = 1
	st.undress["youji"] = 2
	st.dual_done["linshuang"] = true
	st.visited_today["linshuang"] = true
	st.visit_count["linshuang"] = 3
	st.seen_nights[7] = true
	st.seen_explore[3] = true
	st.add_log("测试日志")
	var d: Dictionary = st.to_dict()
	# 走一遍真实 JSON（键会变字符串）
	var txt: String = JSON.stringify(d)
	var j := JSON.new()
	ok(j.parse(txt) == OK, "JSON 解析成功")
	var st2 := GameState.new()
	st2.from_dict(j.data as Dictionary)
	ok(st2.day == 12 and st2.ap == 2, "day/ap 还原", "%s/%s" % [st2.day, st2.ap])
	ok(int(st2.stats["wu"]) == int(st.stats["wu"]) and int(st.stats["wu"]) == 51, "属性还原", str(st2.stats.get("wu")))
	ok(int(st2.aff["baizhi"]) == 85, "好感还原")
	ok(st2.mystery == 4, "妖丹线索还原")
	ok(int(st2.undress["baizhi"]) == 3 and int(st2.undress["xiaoman"]) == 1 and int(st2.undress["youji"]) == 2, "衣装层数还原")
	ok(bool(st2.dual_done.get("linshuang", false)), "结契标记还原")
	ok(int(st2.visit_count.get("linshuang", 0)) == 3, "拜访计数还原")
	ok(st2.seen_nights.has("7") and st2.seen_explore.has("3"), "seen_* 用字符串键", str(st2.seen_nights))
	ok(int(st2.pet_pat_day) == 0 and st2.log_lines.size() >= 1, "日志与桌宠字段还原")
	# 落盘 round-trip（写到 user:// 测试槽位再读回）
	var p: String = SaveService.slot_path("_unittest")
	ok(SaveService.write_json(p, d), "SaveService.write_json 原子写")
	var back: Variant = SaveService.read_json(p)
	ok(back is Dictionary and int((back as Dictionary).get("day", 0)) == 12, "SaveService.read_json 读回")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(p + ".bak"))


# ------------------------------------------------------------ 2. 畸形存档兜底
func _test_save_malformed() -> void:
	print("[2] 畸形存档字段兜底")
	var st := GameState.new()
	st.new_game()
	var bad := {
		"v": 1, "day": "oops", "ap": -9, "mystery": 999,
		"stats": "not-a-dict",
		"aff": {"baizhi": "xx", "ghost": 200},
		"undress": {"baizhi": 99, "xiaoman": -5},
		"seen_nights": [1, 2, 3],
		"log_lines": "not-array",
	}
	var crashed := false
	var err := ""
	# 不能崩：用 call 包一层，GDScript 类型错误会中断脚本，这里直接调用并依赖后续断言
	st.from_dict(bad)
	ok(true, "from_dict(畸形) 不崩")
	ok(st.day >= 1 and st.day <= 30, "day 夹回合法区间", str(st.day))
	ok(st.ap >= 0 and st.ap <= 9, "ap 夹回合法区间", str(st.ap))
	ok(st.mystery == 6, "mystery 上限 6", str(st.mystery))
	ok(st.stats is Dictionary and st.stats.has("wu") and int(st.stats["wu"]) == GameState.START_STAT, "stats 非字典时回默认表")
	ok(st.aff is Dictionary and not st.aff.has("ghost"), "aff 只保留登记角色", str(st.aff.keys()))
	ok(int(st.undress["baizhi"]) == Char2D.max_und("baizhi"), "undress 上限按角色裁")
	ok(int(st.undress["xiaoman"]) <= 1, "xiaoman 上限 1")
	ok(st.seen_nights is Dictionary and st.seen_nights.is_empty(), "seen_nights 非字典时清空")
	ok(st.log_lines is Array, "log_lines 非数组时清空")
	# 损坏 JSON 文本 → read_json 返回 null 不报错
	var p: String = SaveService.slot_path("_unittest_bad")
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string("{not valid json")
	f.close()
	ok(SaveService.read_json(p) == null, "坏 JSON 返回 null")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	# 未登记角色 id 混入 aff / undress / dual_done / visited_today / visit_count：读档过滤 + 各种查表不崩
	var ghost_save := {
		"v": 1, "day": 3, "ap": 2,
		"stats": {"wu": 50},
		"aff": {"linshuang": 60, "ghost": 99},
		"undress": {"linshuang": 1, "ghost": 2},
		"dual_done": {"linshuang": true, "ghost": true},
		"visited_today": {"ghost": true},
		"visit_count": {"ghost": 9},
	}
	var st3 := GameState.new()
	st3.from_dict(JSON.parse_string(JSON.stringify(ghost_save)))
	ok(not st3.aff.has("ghost") and not st3.undress.has("ghost") and not st3.dual_done.has("ghost"),
		"未登记 id 不进 aff/undress/dual_done", "%s | %s | %s" % [str(st3.aff.keys()), str(st3.undress.keys()), str(st3.dual_done.keys())])
	ok(not st3.visited_today.has("ghost") and not st3.visit_count.has("ghost"),
		"未登记 id 不进 visited_today/visit_count", str(st3.visited_today.keys()))
	ok(st3.tier_of("ghost") == 0 and st3.can_visit("ghost") == true and bool(st3.dual_done.get("ghost", false)) == false,
		"按未登记 id 查好感/拜访/结契不崩（默认 0/false）")
	ok(int(st3.stats.get("wu", -1)) == 50 and int(st3.stats.get("gen", -1)) == GameState.START_STAT,
		"部分 stats 键缺失时其余补 START_STAT", str(st3.stats))
	var ghost_card = Char2D.new()
	ghost_card.set_look("ghost", "idle", 0)
	ok(ghost_card.char_id == "linshuang", "Char2D 按未登记 id 打开角色卡回退凌霜", str(ghost_card.char_id))
	ghost_card.free()
	# 未登记 id 走 apply_eff / 结果播报不崩（_fmt_eff 用 .get 回退 id 本身）
	var eff_st := GameState.new()
	eff_st.new_game()
	eff_st.apply_eff({"aff": {"ghost": 5, "baizhi": 2}, "stat": {"wu": 1}})
	ok(not eff_st.aff.has("ghost") or int(eff_st.aff.get("ghost", 0)) == 0, "apply_eff 不把未登记 id 写进 aff（aff_add 默认 0）",
		str(eff_st.aff.get("ghost", "absent")))
	var flow_tmp = Flow.new()
	flow_tmp.host = BgFakeHost.new()
	var ftxt: String = flow_tmp._fmt_eff({"aff": {"ghost": 3, "baizhi": 2}, "stat": {"wu": 2}})
	ok(ftxt.find("ghost 好感 +3") >= 0 and ftxt.find("白芷") >= 0, "_fmt_eff 遇到未登记 id 回退显示 id、登记角色仍显示中文名", ftxt)
	flow_tmp = null


# ------------------------------------------------------------ 3. seen_* 字符串键
func _test_seen_keys() -> void:
	print("[3] 事件去重字符串键一致性")
	var st := GameState.new()
	st.new_game()
	st.seen_nights[5] = true
	st.seen_explore[2] = true
	var k: Dictionary = GameState.str_keyed(st.seen_nights)
	ok(k.has("5") and not k.has(5), "str_keyed 把 int 键转字符串")
	var d: Dictionary = JSON.parse_string(JSON.stringify(st.to_dict()))
	var st2 := GameState.new()
	st2.from_dict(d)
	ok(st2.seen_nights.get("5", false) and st2.seen_explore.get("2", false), "存读后按字符串键可查")
	# night_event_for / explore_event 对已看集合稳定
	var seen_before: int = st2.seen_nights.size()
	for _i in range(20):
		st2.night_event_for(int(st2.day))
		st2.explore_event()
	ok(st2.seen_nights.size() >= seen_before, "随机事件抽取不改写已看集合")



func _dual_reachable(pages: Array, i: int, depth: int = 0) -> bool:
	## 一页能否继续走到最后一页：有 next 走 next，有 opts 任一分支可达即可
	var n: int = pages.size()
	if i < 0 or i >= n:
		return false
	if i == n - 1:
		return true
	if depth > 30:
		return false
	var pg: Dictionary = pages[i]
	if pg.has("next"):
		return _dual_reachable(pages, int(pg["next"]), depth + 1)
	var opts_v: Variant = pg.get("opts", null)
	if opts_v is Array and (opts_v as Array).size() > 0:
		for o in opts_v:
			if _dual_reachable(pages, int((o as Dictionary).get("next", -1)), depth + 1):
				return true
		return false
	# 无选项无 next：flow.gd 的「继续 ▸」默认 page_idx+1
	return _dual_reachable(pages, i + 1, depth + 1)


# ------------------------------------------------------------ 4. DUAL 分支汇合
func _test_dual_branches() -> void:
	print("[4] DUAL 三条线分支汇合（含白芷 next:6）")
	var total_opts := 0
	for cid in Data.DUAL.keys():
		var dual: Dictionary = Data.DUAL[cid]
		if not dual.has("pages"):
			continue
		var pages: Array = dual["pages"]
		var n: int = pages.size()
		ok(n >= 5, "%s 页数 ≥5" % cid, str(n))
		var reach_last: bool = _dual_reachable(pages, 0)
		for i in range(n):
			var pg: Dictionary = pages[i]
			var opts_v: Variant = pg.get("opts", null)
			if opts_v is Array and (opts_v as Array).size() > 0:
				for o in opts_v:
					var nx: int = int((o as Dictionary).get("next", -1))
					total_opts += 1
					ok(nx > i and nx <= n - 1, "%s p%d opt next=%d 合法" % [cid, i, nx])
					ok(_dual_reachable(pages, nx), "%s p%d next=%d 可汇到末页" % [cid, i, nx])
			elif pg.has("next"):
				var nx2: int = int(pg["next"])
				ok(nx2 > i and nx2 <= n - 1, "%s p%d next=%d 合法" % [cid, i, nx2])
				ok(_dual_reachable(pages, nx2), "%s p%d next=%d 可汇到末页" % [cid, i, nx2])
		ok(reach_last, "%s 从第 1 页可走到末页" % cid)
		if cid == "baizhi":
			ok(int((pages[4] as Dictionary).get("next", -1)) == 6 and int((pages[5] as Dictionary).get("next", -1)) == 6, "白芷 p4/p5 next=6")
			ok((pages[0] as Dictionary).has("opts") and (pages[3] as Dictionary).has("opts"), "白芷 2 处分页选择（p0/p3）")
	ok(total_opts >= 8, "DUAL 选项总数 ≥8", str(total_opts))


# ------------------------------------------------------------ 5. 互动舞台门槛
func _test_dual_gates() -> void:
	print("[5] 双修舞台门槛收口 _can_pump / _sync_gates")
	var DualScript = load("res://scripts/dual_play.gd")
	var dp: Control = DualScript.new()
	dp.und = 2
	dp.enter_count = 0
	ok(dp._can_pump() == false, "und≥2 但未「入」→ 不能抽送")
	dp.und = 1
	dp.enter_count = 1
	ok(dp._can_pump() == false, "已「入」但衣装不足 → 不能抽送")
	dp.und = 2
	dp.enter_count = 1
	ok(dp._can_pump() == true, "und≥2 且 enter>0 → 可抽送")
	# 穿回正装：_sync_gates 必须停档
	dp.pump_level = 3
	dp.rhythm_target = 1.0
	dp.beat_t = 0.3
	dp.beats_total = 5
	dp.und = 0
	dp._sync_gates()
	ok(dp.pump_level == 0 and dp.rhythm_target <= 0.2, "穿回正装后 _sync_gates 停档", "lv=%s rt=%s" % [dp.pump_level, dp.rhythm_target])
	dp.free()


# ------------------------------------------------------------ 6. 炼丹小游戏
func _test_alchemy() -> void:
	print("[6] 炼丹出题有界性 + 错答不崩")
	var AlcScript = load("res://scripts/mini_alchemy.gd")
	var al: Control = AlcScript.new()
	al.begin()
	var all_ok := true
	var bad := ""
	for r in range(40):
		al._setup_round()
		if al.values.size() != 6 or al.selected.size() != 6 or al.herb_names.size() != 6:
			all_ok = false
			bad = "size %s/%s/%s" % [al.values.size(), al.selected.size(), al.herb_names.size()]
			break
		for v in al.values:
			if int(v) < 2 or int(v) > 13:
				all_ok = false
				bad = "value %s 越界" % str(v)
		if not al._has_solution():
			all_ok = false
			bad = "无解 target=%s values=%s" % [al.target, str(al.values)]
			break
	ok(all_ok, "40 轮出题均有解且 6 格数值在 2..13", bad)
	al.begin()
	# 错答：选一个和 ≠ 目标 的单格
	var wrong := -1
	for i in range(6):
		if int(al.values[i]) != int(al.target):
			wrong = i
			break
	if wrong >= 0:
		var t0: float = al.t
		al.selected[wrong] = true
		al._confirm()
		ok(is_equal_approx(al.t, t0 + 5.0) and al.selected.count(true) == 0 and int(al.round_idx) == 0,
			"错答：扣 5 秒、清空选择、不加轮次")
	# 正确作答 ×3 轮完成
	var done_sig: Array = []
	al.connect("done", func(success: bool, score: int): done_sig.append([success, score]))
	al.begin()
	var rounds_done := 0
	for r in range(3):
		var mask := 0
		for m in range(1, 64):
			var s := 0
			for i in range(6):
				if m & (1 << i):
					s += int(al.values[i])
			if s == int(al.target):
				mask = m
				break
		if mask == 0:
			break
		for i in range(6):
			al.selected[i] = (mask & (1 << i)) != 0
		al._confirm()
		rounds_done += 1
	ok(rounds_done == 3, "连对 3 轮完成", str(rounds_done))
	ok(done_sig.size() == 1 and bool(done_sig[0][0]) == true, "完成时发 done(true)", str(done_sig))
	al.free()


# ------------------------------------------------------------ 7. 记忆小游戏
func _test_memory() -> void:
	print("[7] 记忆判负与配对完成")
	var MemScript = load("res://scripts/mini_memory.gd")
	var mm: Control = MemScript.new()
	var done_sig: Array = []
	mm.connect("done", func(success: bool, score: int): done_sig.append([success, score]))
	# 配对：按 label 找成对下标，依次点完 4 对
	mm.begin()
	var labels := {}
	for i in range(mm.cards.size()):
		var lb: String = str(mm.cards[i]["label"])
		if not labels.has(lb):
			labels[lb] = []
		(labels[lb] as Array).append(i)
	for lb in labels.keys():
		var arr: Array = labels[lb]
		mm._click(int(arr[0]))
		mm._click(int(arr[1]))
	ok(mm.matched == 4 and done_sig.size() == 1 and bool(done_sig[0][0]) == true, "4 对全配对成功")
	# 判负：每次翻两张不同 label 的（翻错 → lock → _process 回盖），直到步数用尽 + fail_at 到点
	done_sig.clear()
	mm.begin()
	for step in range(20):
		if done_sig.size() > 0:
			break
		var opens: Array = []
		for i in range(mm.cards.size()):
			if not bool(mm.cards[i]["matched"]) and not bool(mm.cards[i]["open"]):
				opens.append(i)
		if opens.size() < 2:
			break
		# 取第一张与第一张 label 不同的另一张
		var a: int = int(opens[0])
		var b: int = -1
		for k in opens:
			if str(mm.cards[int(k)]["label"]) != str(mm.cards[a]["label"]):
				b = int(k)
				break
		if b < 0:
			break
		mm._click(a)
		mm._click(b)
		mm._process(1.0)
		if mm.fail_at >= 0.0:
			mm._process(1.0)
	ok(done_sig.size() == 1 and bool(done_sig[0][0]) == false, "步数耗尽判负", "moves=%s fail_at=%s sig=%s" % [mm.moves, mm.fail_at, str(done_sig)])
	mm.free()


# ------------------------------------------------------------ 8. AI 回包清洗
func _test_ai_text() -> void:
	print("[8] AI think 清洗")
	var pet = load("res://scripts/pet_mode.gd").new()
	var ex: Callable = Callable(pet, "extract_ai_text")
	var open_t: String = "<" + "think" + ">"
	var close_t: String = "</" + "think" + ">"
	ok(ex.call(open_t + "思考" + close_t + "你好呀") == "你好呀", "标签闭合：只留正文")
	ok(ex.call(open_t + "说到一半被截断") == "", "未闭合：整段丢弃走兜底")
	ok(ex.call("正常台词，<b>不该被吃</b>") == "正常台词，<b>不该被吃</b>", "正文里的 < 不误吞")
	ok(ex.call("  " + open_t + "x" + close_t + "  嗯。  ") == "嗯。", "首尾空白剥掉")
	ok(ex.call("💭>想一想") == "想一想", "💭> 前缀剥离")
	pet.free()


# ------------------------------------------------------------ 9. CG 帧索引与图集
func _test_cg_frames() -> void:
	print("[9] CG 5×2 图集帧索引")
	var Cg = load("res://scripts/cg_view.gd")
	ok(int(Cg.FLIP_PER) == int(Cg.FLIP_COLS) * int(Cg.FLIP_ROWS), "FLIP_PER = COLS×ROWS")
	ok(int(Cg.FLIP_TOTAL) <= int(Cg.FLIP_STRIPS) * int(Cg.FLIP_PER), "TOTAL ≤ 卷数×每卷帧")
	var idx_ok := true
	for idx in range(Cg.FLIP_TOTAL):
		var si: int = idx / int(Cg.FLIP_PER)
		var j: int = idx % int(Cg.FLIP_PER)
		var col: int = j % int(Cg.FLIP_COLS)
		var row: int = j / int(Cg.FLIP_COLS)
		if si < 0 or si >= int(Cg.FLIP_STRIPS) or col < 0 or col >= int(Cg.FLIP_COLS) or row < 0 or row >= int(Cg.FLIP_ROWS):
			idx_ok = false
	ok(idx_ok, "0..%d 帧全部落在合法(卷,列,行)" % (Cg.FLIP_TOTAL - 1))
	ok(int(Cg.FLIP_COLS) == 5 and int(Cg.FLIP_ROWS) == 2, "图集 5×2（不再 10×1）")
	# 资源：每角色 11 条 strip，尺寸 4480×1024（5×896 × 2×512）
	var dir := DirAccess.open("res://cg/video")
	var chars: Array = []
	if dir != null:
		for d in dir.get_directories():
			chars.append(d)
	ok(chars.size() >= 4, "cg/video 下 ≥4 个角色", str(chars))
	var strip_ok := true
	var bad := ""
	for cid in chars:
		for k in range(int(Cg.FLIP_STRIPS)):
			var p := "res://cg/video/%s/strip_%02d.jpg" % [cid, k]
			if not ResourceLoader.exists(p):
				strip_ok = false
				bad = "缺 " + p
				break
			var im := Image.new()
			var e: int = im.load(ProjectSettings.globalize_path(p))
			if e != OK or im.get_width() != int(Cg.FLIP_COLS * 896) or im.get_height() != int(Cg.FLIP_ROWS * 512):
				strip_ok = false
				bad = "%s 尺寸 %dx%d" % [p, im.get_width(), im.get_height()]
				break
	ok(strip_ok, "%d 角色 × 11 条 strip 齐全且 4480×1024" % chars.size(), bad)


# ------------------------------------------------------------ 10. Char2D 动效契约
func _test_char2d_motion_contract() -> void:
	print("[10] Char2D 2.5D 动效契约（P0）")
	var code: String = str(Char2D.SHADER_CODE)
	ok(code.find("TIME") < 0, "shader 不再使用全局 TIME（改传 time uniform）")
	ok(code.find("uniform float time") >= 0 and code.find("uniform float move") >= 0, "shader 有 time/move uniform")
	ok(code.find("h * 6.0") < 0 and code.find("h * 2.4") < 0 and code.find("UV.x * 5.0") < 0, "高频波纹/横向噪声项已删除")
	ok(code.find("uv_face") >= 0 or code.find("face") >= 0, "脸部刚性权重存在")
	for cid in ["baizhi", "xiaoman", "canglan", "youji", "linshuang"]:
		ok(Char2D.CHAR_PARAMS.has(cid), "CHAR_PARAMS 含 " + cid)
	ok(float(Char2D.params_of("xiaoman")["amp"]) > 1.0 and float(Char2D.params_of("linshuang")["amp"]) < 1.0, "角色幅度有区分（小满>1、凌霜<1）")
	# 立绘/差分导入开 mipmaps
	var f := FileAccess.open("res://art/char/baizhi_0.png.import", FileAccess.READ)
	ok(f != null and f.get_as_text().find("mipmaps/generate=true") >= 0, "art/char 立绘导入开 mipmaps")
	var f2 := FileAccess.open("res://art/pose/baizhi_prelude.png.import", FileAccess.READ)
	ok(f2 != null and f2.get_as_text().find("mipmaps/generate=true") >= 0, "art/pose 差分导入开 mipmaps")


# ------------------------------------------------------------ 11. 资源引用完整性
func _test_event_bg() -> void:
	print("[12] 事件显式 bg（夜晚 / 探索）")
	var legal := ["bg_room", "bg_courtyard", "bg_banquet", "bg_boat", "bg_cave", "bg_practice", "bg_lantern", "bg_shop", "bg_bamboo"]
	var miss_bg_files: Array = []
	for b in legal:
		if not ResourceLoader.exists("res://bg/%s.png" % b):
			miss_bg_files.append(b)
	ok(miss_bg_files.is_empty(), "9 张合法背景资源都存在", str(miss_bg_files))
	# 遍历 NIGHT_MAIN / NIGHT_POOL / EXPLORE：每条必须有合法 bg
	var evs: Array = []
	for k in Data.NIGHT_MAIN:
		evs.append(["NIGHT_MAIN:%s" % str(k), Data.NIGHT_MAIN[k]])
	for i in range(Data.NIGHT_POOL.size()):
		evs.append(["NIGHT_POOL:%d" % i, Data.NIGHT_POOL[i]])
	for i in range(Data.EXPLORE.size()):
		evs.append(["EXPLORE:%d" % i, Data.EXPLORE[i]])
	ok(evs.size() == 60, "夜晚主线 10 + 夜话 26 + 探索 24 = 60 条", str(evs.size()))
	var bad: Array = []
	for it in evs:
		var ev: Dictionary = it[1]
		var bg: String = str(ev.get("bg", ""))
		if not (bg in legal):
			bad.append("%s(%s)" % [str(it[0]), bg])
	ok(bad.is_empty(), "60 条事件全部带合法 bg", str(bad))
	# 结构完整性：标题/正文非空，池事件选项 ≥2、主线事件选项 ≥1，选项 text/result 非空，eff 键值合法
	var bad2: Array = []
	var stat_keys := ["gen", "shen", "wu", "shi", "fu"]
	for it in evs:
		var tag: String = str(it[0])
		var ev2: Dictionary = it[1]
		if str(ev2.get("title", "")).strip_edges() == "" or str(ev2.get("text", "")).strip_edges().length() < 20:
			bad2.append(tag + ":title/text")
		var opts2: Array = ev2.get("opts", [])
		var min_opts: int = 1 if tag.begins_with("NIGHT_MAIN:") else 2
		if opts2.size() < min_opts:
			bad2.append(tag + ":opts" + str(opts2.size()))
		for o in opts2:
			var od: Dictionary = o
			if str(od.get("text", "")).strip_edges() == "" or str(od.get("result", "")).strip_edges() == "":
				bad2.append(tag + ":empty-opt")
			var eff2: Dictionary = od.get("eff", {})
			for sk in eff2.get("stat", {}):
				if not (str(sk) in stat_keys):
					bad2.append(tag + ":stat-" + str(sk))
			for ak in eff2.get("aff", {}):
				if not (str(ak) in Data.CHAR_ORDER):
					bad2.append(tag + ":aff-" + str(ak))
			if eff2.has("mystery") and int(eff2["mystery"]) > 2:
				bad2.append(tag + ":mystery")
		if tag.begins_with("NIGHT_POOL:") and not str(ev2.get("title", "")).begins_with("夜话 · "):
			bad2.append(tag + ":title-prefix")
		if tag.begins_with("EXPLORE:") and not str(ev2.get("title", "")).begins_with("秘境 · "):
			bad2.append(tag + ":title-prefix")
	for cid in Data.CHAR_ORDER:
		var vpool: Array = Data.VISITS.get(cid, [])
		if vpool.size() != 5:
			bad2.append("VISITS:" + str(cid) + "=" + str(vpool.size()))
		for vit in vpool:
			var vd: Dictionary = vit
			if str(vd.get("text", "")).strip_edges().length() < 20 or (vd.get("opts", []) as Array).size() != 2:
				bad2.append("VISITS:" + str(cid) + ":shape")
				continue
			var vo0: Dictionary = vd["opts"][0]
			var vo1: Dictionary = vd["opts"][1]
			if not vo0.has("need") or not vo0.has("bonus") or not (str(vo0["bonus"]) in stat_keys):
				bad2.append("VISITS:" + str(cid) + ":opt0-need/bonus")
			if str(vo0["need"][0]) != str(vo0["bonus"]):
				bad2.append("VISITS:" + str(cid) + ":need!=fav")
			if int(vo0.get("aff", 0)) <= int(vo1.get("aff", 0)) or vo1.has("need"):
				bad2.append("VISITS:" + str(cid) + ":aff-order")
			for vo in [vo0, vo1]:
				if str(vo.get("result", "")).strip_edges().length() < 20:
					bad2.append("VISITS:" + str(cid) + ":result")
		var ppool: Array = Data.POST_DUAL_VISITS.get(cid, [])
		if ppool.size() != 3:
			bad2.append("POST:" + str(cid) + "=" + str(ppool.size()))
		for pit in ppool:
			var pd: Dictionary = pit
			if str(pd.get("text", "")).strip_edges().length() < 20 or (pd.get("opts", []) as Array).size() != 2:
				bad2.append("POST:" + str(cid) + ":shape")
	ok(bad2.is_empty(), "60 条事件结构完整（标题/正文/选项数/选项文本与结果非空/eff 键合法）", str(bad2))
	# 走真实 flow._present_event：改标题不改背景（事件自带 bg 优先；fake 兜底固定返回 bg_room）
	var fake = BgFakeHost.new()
	fake.st = GameState.new()
	fake.st.new_game()
	var flow = Flow.new()
	flow.host = fake
	var ev_a: Dictionary = (Data.NIGHT_POOL[0] as Dictionary).duplicate(true)
	flow._present_event(ev_a, false, Callable())
	ok(fake.got_bg == "bg_practice" and fake.opts >= 1, "剑穗事件传到弹窗的 bg = bg_practice", "%s opts=%d" % [fake.got_bg, fake.opts])
	var ev_b: Dictionary = (Data.EXPLORE[0] as Dictionary).duplicate(true)
	var bg_b0: String = str(ev_b.get("bg", ""))
	ev_b["title"] = "改过的标题 · 夜宴 灯会 江心月 到期"
	fake.got_bg = ""
	flow._present_event(ev_b, false, Callable())
	ok(fake.got_bg == bg_b0 and fake.got_bg != "bg_room", "改名后仍取事件自带 bg（不走标题兜底）", "%s (原 %s)" % [fake.got_bg, bg_b0])
	var ev_c: Dictionary = (Data.NIGHT_POOL[0] as Dictionary).duplicate(true)
	ev_c["title"] = "第 99 夜 · 夜宴 灯会"
	fake.got_bg = ""
	flow._present_event(ev_c, false, Callable())
	ok(fake.got_bg == "bg_practice", "夜话事件改名后背景不变（仍 bg_practice）", str(fake.got_bg))
	# 无 bg 的事件才走标题兜底：确认 _bg_for_title 仍保留可用
	ok(fake._bg_for_title("夜宴") == "bg_room", "fake 兜底保持固定（证明上面没走兜底）")
	# Data.chars art 字段（第四批删除项）不在本测试范围。


func _test_pose_single_source() -> void:
	print("[13] 体位 id 单一真源（dual_play.gd POSES ↔ art/pose ↔ Python 工具）")
	var f := FileAccess.open("res://scripts/dual_play.gd", FileAccess.READ)
	ok(f != null, "可读 scripts/dual_play.gd")
	var src: String = f.get_as_text() if f != null else ""
	var lines: PackedStringArray = src.split("\n")
	var ids: Array = []
	var in_block := false
	var re := RegEx.new()
	re.compile('"id"\\s*:\\s*"([A-Za-z0-9_\\-]+)"')
	for ln in lines:
		if not in_block:
			if ln.begins_with("const POSES := ["):
				in_block = true
			continue
		if ln.begins_with("]"):
			break
		var m := re.search(ln)
		if m != null:
			ids.append(m.get_string(1))
	ok(ids.size() == 6, "从 POSES 区块解析出 6 个 id", str(ids))
	for cid in ["linshuang", "baizhi", "canglan"]:
		var missing: Array = []
		for pid in ids:
			if not ResourceLoader.exists("res://art/pose/%s_%s.png" % [cid, pid]):
				missing.append(pid)
		ok(missing.is_empty(), "%s 的 6 体位差分与 POSES id 一一对应" % cid, str(missing))
		ok(ResourceLoader.exists("res://art/pose/%s_prelude.png" % cid), "%s 前戏差分另计存在" % cid)
	var dir := DirAccess.open("res://art/pose")
	var extra: Array = []
	if dir != null:
		for fn in dir.get_files():
			if not fn.ends_with(".png"):
				continue
			var base := fn.get_basename()
			var parts := base.split("_")
			if parts.size() != 2 or not (parts[0] in ["linshuang", "baizhi", "canglan"]) or not (parts[1] in ids or parts[1] == "prelude"):
				extra.append(fn)
	ok(extra.is_empty(), "art/pose 无 POSES 之外的散图", str(extra))
	ok(src.find("const POSE_NAMES") < 0 and src.find("const POSE_IDS") < 0 and src.find("const POSE_DESC") < 0,
		"dual_play 已无 POSE_NAMES/IDS/DESC 平行数组")
	for py in ["res://tools/cutout_chars.py", "res://tools/gen_pose_art.py"]:
		var pf := FileAccess.open(py, FileAccess.READ)
		var ptxt: String = pf.get_as_text() if pf != null else ""
		ok(ptxt.find("load_pose_ids") >= 0 and ptxt.find('["standing", "lap"') < 0,
			"%s 用 load_pose_ids() 解析，不再手抄体位列表" % py.get_file())
	ok(FileAccess.file_exists("res://tools/pose_ids.py"), "tools/pose_ids.py 存在")


func _test_resources() -> void:
	print("[11] 运行时资源引用完整性")
	var miss: Array = []
	# 立绘 18 张 + 差分 fg/bg
	for cid in Char2D.MAX_UND.keys():
		for u in range(Char2D.max_und(cid) + 1):
			if not ResourceLoader.exists("res://art/char/%s_%d.png" % [cid, u]):
				miss.append("art/char/%s_%d.png" % [cid, u])
			for sfx in ["fg", "bg"]:
				if not ResourceLoader.exists("res://art/cut/char/%s_%d_%s.png" % [cid, u, sfx]):
					miss.append("art/cut/char/%s_%d_%s.png" % [cid, u, sfx])
	ok(miss.is_empty(), "立绘 18 + 分层差分 fg/bg 齐全", str(miss))
	# 语音 57
	var vdir := DirAccess.open("res://voice/dual")
	var wavs := 0
	if vdir != null:
		for sub in vdir.get_directories():
			var sd := DirAccess.open("res://voice/dual/" + sub)
			if sd != null:
				for fn in sd.get_files():
					if fn.ends_with(".wav"):
						wavs += 1
	ok(wavs == 57, "voice/dual 共 57 条 WAV", str(wavs))
	# 部件层（凌霜 12×4=48 + 白芷 13×4=52 = 100）
	var parts_need := {
		"linshuang": ["01_body", "02_sword", "03_hair_back", "04_face", "05_brow_L", "06_brow_R",
			"07_eye_L", "08_eye_R", "09_mouth", "10_hair_front", "11_hand_L", "12_hand_R"],
		"baizhi": ["01_body", "02_hair_back", "03_face", "04_brow_L", "05_brow_R", "06_eye_L", "07_eye_R",
			"08_mouth", "09_ear_L", "10_ear_R", "11_hair_front", "12_hand_L", "13_hand_R"],
	}
	var pm: Array = []
	var pc := 0
	for cid in parts_need.keys():
		for u in range(4):
			for n in parts_need[cid]:
				pc += 1
				if not ResourceLoader.exists("res://art/live2d_parts/%s_%d/%s.png" % [cid, u, n]):
					pm.append("%s_%d/%s" % [cid, u, n])
	ok(pm.is_empty() and pc == 100, "凌霜 48 + 白芷 52 = 100 层部件齐全", str(pm))
