extends RefCounted
## 游戏状态与规则（不碰 UI，方便无头测试）

const Data = preload("res://scripts/data.gd")
const Char2D = preload("res://scripts/char2d.gd")

const MAX_DAY := 30
const AP_PER_DAY := 3
const START_STAT := 30
const STAT_CAP := 100
const AFF_CAP := 100

var day := 1
var ap := 3
var stats := {}
var aff := {}
var mystery := 0                 # 妖丹线索 0..6
var visited_today := {}          # 今日已拜访
var visit_count := {}            # 累计拜访次数（用于轮换对话）
var dual_done := {}              # 已双修
var undress := {}                # 2D 角色卡已褪到第几层（0..3）
var seen_explore := {}           # 已看过的秘境事件
var seen_nights := {}            # 已见过的随机夜事件
var pet_pat_day := 0             # 桌宠戳一戳：上次计数是哪天
var pet_pat_today := 0           # 桌宠当天已戳出好感的次数（每天上限 3）
var ending := ""
var finished := false
var log_lines: Array = []

func new_game() -> void:
	day = 1
	ap = AP_PER_DAY
	stats = {}
	for s in Data.STATS:
		stats[s[0]] = START_STAT
	aff = {}
	for c in Data.CHAR_ORDER:
		aff[c] = 0
	mystery = 0
	visited_today = {}
	visit_count = {}
	dual_done = {}
	for c in Data.CHAR_ORDER:
		dual_done[c] = false
	undress = {}
	for c in Data.CHAR_ORDER:
		undress[c] = 0
	undress["youji"] = 0
	seen_explore = {}
	seen_nights = {}
	pet_pat_day = 0
	pet_pat_today = 0
	ending = ""
	finished = false
	log_lines = []
	add_log("第 1 天 · 妖丹在丹田里轻轻跳了一下。三十天倒计时开始。")

func add_log(t: String) -> void:
	log_lines.append(t)
	if log_lines.size() > 60:
		log_lines.pop_front()

func stat_add(k: String, v: int) -> void:
	if not stats.has(k):
		return   # 未登记属性键直接忽略（外部 eff 兜底）
	stats[k] = clampi(int(stats[k]) + v, 0, STAT_CAP)

func aff_add(id: String, v: int) -> void:
	if not aff.has(id):
		return   # 未登记角色 id 直接忽略（外部 eff 兜底）
	aff[id] = clampi(int(aff[id]) + v, 0, AFF_CAP)

func tier_of(id: String) -> int:
	var a: int = int(aff.get(id, 0))
	var t := 0
	for i in range(Data.TIER_AT.size()):
		if a >= int(Data.TIER_AT[i]):
			t = i
	return t

func days_left() -> int:
	return MAX_DAY - day + 1

func best_heroine() -> String:
	var best := Data.CHAR_ORDER[0]
	for id in Data.CHAR_ORDER:
		if int(aff.get(id, 0)) > int(aff.get(best, 0)):
			best = id
	return best

func best_aff() -> int:
	var m := 0
	for id in Data.CHAR_ORDER:
		m = maxi(m, int(aff.get(id, 0)))
	return m

func can_visit(id: String) -> bool:
	return ap > 0 and not visited_today.get(id, false)

func use_visit(id: String) -> Dictionary:
	## 返回这次拜访要展示的场景：{"kind":"dual"|"visit", ...}
	visited_today[id] = true
	ap -= 1
	var cnt: int = int(visit_count.get(id, 0))
	visit_count[id] = cnt + 1
	if int(aff.get(id, 0)) >= 80 and not dual_done.get(id, false):
		dual_done[id] = true
		var d: Dictionary = Data.DUAL.get(id, {})
		return {"kind": "dual", "char": id, "dual": d}
	# 已结同心契：先走结契后的专属拜访对话（有内容就不重复旧池）
	if dual_done.get(id, false):
		var post: Array = Data.POST_DUAL_VISITS.get(id, [])
		if not post.is_empty():
			var evp: Dictionary = post[cnt % post.size()]
			return {"kind": "visit", "char": id, "ev": evp}
	var pool: Array = Data.VISITS.get(id, [])
	var ev: Dictionary = pool[cnt % pool.size()]
	return {"kind": "visit", "char": id, "ev": ev}

func apply_eff(eff: Dictionary) -> void:
	if eff.has("stat"):
		for k in eff["stat"]:
			stat_add(k, int(eff["stat"][k]))
	if eff.has("aff"):
		for k in eff["aff"]:
			aff_add(k, int(eff["aff"][k]))
	if eff.has("mystery"):
		mystery = clampi(mystery + int(eff["mystery"]), 0, 6)
	if eff.has("ap"):
		ap = clampi(ap + int(eff["ap"]), 0, 9)

func check_need(opt: Dictionary) -> bool:
	if not opt.has("need"):
		return true
	var n: Array = opt["need"]
	return int(stats.get(n[0], 0)) >= int(n[1])

func night_event_for(d: int) -> Dictionary:
	## 当夜事件：固定主线夜优先，其余从随机池里按未见过优先取
	if Data.NIGHT_MAIN.has(d):
		var ev: Dictionary = Data.NIGHT_MAIN[d].duplicate(true)
		ev["day_fixed"] = true
		return ev
	var pool: Array = Data.NIGHT_POOL
	var start := (d * 7 + 3) % pool.size()
	for i in range(pool.size()):
		var idx: int = (start + i) % pool.size()
		if not seen_nights.get(str(idx), false):
			seen_nights[str(idx)] = true
			var ev2: Dictionary = pool[idx].duplicate(true)
			ev2["title"] = "第 %d 夜 · %s" % [d, str(ev2["title"]).replace("夜话 · ", "")]
			return ev2
	# 都看过了就按日期复用
	var idx2: int = start % pool.size()
	var ev3: Dictionary = pool[idx2].duplicate(true)
	ev3["title"] = "第 %d 夜 · %s" % [d, str(ev3["title"]).replace("夜话 · ", "")]
	return ev3

func explore_event() -> Dictionary:
	var pool: Array = Data.EXPLORE
	var cand: Array = []
	for i in range(pool.size()):
		if not seen_explore.get(str(i), false):
			cand.append(i)
	if cand.is_empty():
		seen_explore = {}
		for i in range(pool.size()):
			cand.append(i)
	var idx: int = int(cand[randi() % cand.size()])
	seen_explore[str(idx)] = true
	return pool[idx]

func finish_day() -> void:
	## 入夜并推进到第二天；day 30 结束后结算结局
	if day >= MAX_DAY:
		finish_game()
		return
	day += 1
	ap = AP_PER_DAY
	visited_today = {}

func finish_game() -> void:
	finished = true
	var best := best_heroine()
	if mystery >= 6 and int(stats.get("shi", 0)) >= 70 and int(stats.get("fu", 0)) >= 65:
		ending = "subdue"
	elif int(stats.get("wu", 0)) >= 80 and int(stats.get("shi", 0)) >= 80 and int(stats.get("gen", 0)) >= 70:
		ending = "ascend"
	elif int(aff.get(best, 0)) >= 80:
		ending = "love_" + best
	else:
		ending = "burst"

func ending_data() -> Dictionary:
	return Data.ENDINGS.get(ending, Data.ENDINGS["burst"])

func to_dict() -> Dictionary:
	return {
		"v": 1, "day": day, "ap": ap, "stats": stats.duplicate(), "aff": aff.duplicate(),
		"mystery": mystery, "visited_today": visited_today.duplicate(), "visit_count": visit_count.duplicate(),
		"dual_done": dual_done.duplicate(), "undress": undress.duplicate(),
		"seen_explore": str_keyed(seen_explore), "seen_nights": str_keyed(seen_nights), "pet_pat_day": pet_pat_day, "pet_pat_today": pet_pat_today,
		"ending": ending, "finished": finished,
		"log_lines": log_lines.duplicate(),
	}

static func str_keyed(d: Dictionary) -> Dictionary:
	## JSON 只支持字符串键：统一转成 str，读写都用 str 查询，避免 int/str 两份键
	var out := {}
	for k in d:
		out[str(k)] = d[k]
	return out


static func _as_dict(v: Variant) -> Dictionary:
	return v if v is Dictionary else {}


func from_dict(d: Dictionary) -> void:
	if int(d.get("v", 1)) != 1:
		push_warning("存档版本为 %s，当前按 v1 尽力兼容读取。" % str(d.get("v", 1)))
	day = clampi(int(d.get("day", 1)), 1, MAX_DAY)
	ap = clampi(int(d.get("ap", AP_PER_DAY)), 0, 9)
	var s_raw: Dictionary = _as_dict(d.get("stats", {}))
	stats = {}
	for s in Data.STATS:
		stats[s[0]] = clampi(int(s_raw.get(s[0], START_STAT)), 0, STAT_CAP)
	var a_raw: Dictionary = _as_dict(d.get("aff", {}))
	aff = {}
	for c in Data.CHAR_ORDER:
		aff[c] = clampi(int(a_raw.get(c, 0)), 0, AFF_CAP)
	mystery = clampi(int(d.get("mystery", 0)), 0, 6)
	# 外部输入（存档）只收登记角色 id（CHAR_ORDER + 幽姬），未登记/幽灵键直接丢弃
	var known_ids: Array = Data.CHAR_ORDER + ["youji"]
	var vt_raw: Dictionary = _as_dict(d.get("visited_today", {}))
	visited_today = {}
	for c in known_ids:
		if vt_raw.has(c):
			visited_today[c] = bool(vt_raw[c])
	var vc_raw: Dictionary = _as_dict(d.get("visit_count", {}))
	visit_count = {}
	for c in known_ids:
		if vc_raw.has(c):
			visit_count[c] = int(vc_raw[c])
	var dd_raw: Dictionary = _as_dict(d.get("dual_done", {}))
	dual_done = {}
	for c in Data.CHAR_ORDER:
		dual_done[c] = bool(dd_raw.get(c, false))
	undress = {}
	var ud_raw: Dictionary = _as_dict(d.get("undress", {}))
	for c in Data.CHAR_ORDER:
		undress[c] = clampi(int(ud_raw.get(c, 0)), 0, Char2D.max_und(c))
	undress["youji"] = clampi(int(ud_raw.get("youji", 0)), 0, Char2D.max_und("youji"))
	seen_explore = str_keyed(_as_dict(d.get("seen_explore", {})))
	seen_nights = str_keyed(_as_dict(d.get("seen_nights", {})))
	pet_pat_day = int(d.get("pet_pat_day", 0))
	pet_pat_today = clampi(int(d.get("pet_pat_today", 0)), 0, 99)
	ending = str(d.get("ending", ""))
	finished = bool(d.get("finished", false))
	var ll: Variant = d.get("log_lines", [])
	log_lines = (ll as Array).duplicate() if ll is Array else []
