extends Control
## 小游戏 2 · 炼丹配比（练悟性、福缘）
## 三炉丹：把药材数值凑成目标药力，点药材选中/取消，点「入炉」提交。40 秒内炼成三炉算成功。

signal done(success: bool, score: int)

const W := 640.0
const H := 420.0
const TOTAL_TIME := 40.0
const ROUNDS := 3
const HERBS := ["人参", "灵芝", "当归", "茯苓", "枸杞", "雪莲", "何首乌", "朱果", "龙涎草"]

var active := false
var t := 0.0
var round_idx := 0
var target := 0
var values: Array = []
var selected: Array = []
var rects: Array = []
var herb_names: Array = []
var confirm_rect := Rect2(0, 0, 0, 0)
var msg := ""
var msg_t := 0.0
var msg_good := true
var _sent := false

func _ready() -> void:
	custom_minimum_size = Vector2(W, H)
	size = Vector2(W, H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_process(false)

func begin() -> void:
	active = true
	_sent = false
	t = 0.0
	round_idx = 0
	msg = ""
	msg_t = 0.0
	_setup_round()
	set_process(true)
	queue_redraw()

func _setup_round() -> void:
	values = []
	selected = []
	rects = []
	herb_names = []
	# 造 2~3 味药、和恰好等于目标的有效组合；全程有界重试，不再无上限递归
	var ok: bool = false
	for _attempt in range(60):
		var t_try: int = randi_range(15, 27)
		var pick_n: int = randi_range(2, 3)
		if t_try < pick_n * 3 or t_try > pick_n * 11:
			continue
		var pool_vals: Array = []
		for _i in range(pick_n):
			pool_vals.append(3)
		var remaining: int = t_try - pick_n * 3
		var guard: int = 0
		while remaining > 0 and guard < 400:
			guard += 1
			var idx_pick: int = randi() % pick_n
			if int(pool_vals[idx_pick]) < 11:
				pool_vals[idx_pick] = int(pool_vals[idx_pick]) + 1
				remaining -= 1
		if remaining != 0:
			continue
		target = t_try
		values = pool_vals.duplicate()
		while values.size() < 6:
			values.append(randi_range(2, 13))
		values.shuffle()
		selected.resize(6)
		for i in range(6):
			selected[i] = false
		if _has_solution():
			ok = true
			break
	if not ok:
		# 兜底（理论上走不到）：固定一组合法值 3+5+7=15
		target = 15
		values = [3, 5, 7, 2, 4, 6]
		values.shuffle()
		selected.resize(6)
		for i in range(6):
			selected[i] = false
	# 六格从 9 种药材里随机取 6 种，避免后 3 味永远不登场
	var idxs: Array = []
	for i in range(HERBS.size()):
		idxs.append(i)
	idxs.shuffle()
	for i in range(6):
		herb_names.append(HERBS[int(idxs[i])])
	# 布局
	for i in range(6):
		var col: int = i % 3
		var row: int = i / 3
		rects.append(Rect2(58 + col * 180, 128 + row * 84, 160, 64))
	confirm_rect = Rect2(W * 0.5 - 110, 320, 220, 52)

func _has_solution() -> bool:
	for mask in range(1, 64):
		var s := 0
		for i in range(6):
			if mask & (1 << i):
				s += int(values[i])
		if s == target:
			return true
	return false

func _sum(a: Array) -> int:
	var s := 0
	for v in a:
		s += int(v)
	return s

func _sel_sum() -> int:
	var s := 0
	for i in range(6):
		if selected[i]:
			s += int(values[i])
	return s

func _gui_input(event: InputEvent) -> void:
	if not active or not (event is InputEventMouseButton):
		return
	var mb: InputEventMouseButton = event
	if mb.button_index != MOUSE_BUTTON_LEFT or not mb.pressed:
		return
	var pos: Vector2 = mb.position
	if confirm_rect.has_point(pos):
		_confirm()
		return
	for i in range(6):
		if rects[i].has_point(pos):
			selected[i] = not selected[i]
			queue_redraw()
			return

func _confirm() -> void:
	if _sel_sum() == target:
		round_idx += 1
		msg = "成丹！" if round_idx < ROUNDS else "三炉皆成！"
		msg_good = true
		msg_t = 0.8
		if round_idx >= ROUNDS:
			_finish(true, int(maxf(0.0, TOTAL_TIME - t)))
			return
		_setup_round()
	else:
		msg = "药力 %d ≠ %d，炸炉！ (-5 秒)" % [_sel_sum(), target]
		msg_good = false
		msg_t = 1.0
		t += 5.0
		selected.fill(false)
		if t >= TOTAL_TIME:
			_finish(false, 0)
			return
	queue_redraw()

func _process(delta: float) -> void:
	if not active:
		return
	t += delta
	msg_t = maxf(0.0, msg_t - delta)
	if t >= TOTAL_TIME:
		_finish(false, 0)
		return
	queue_redraw()

func _finish(success: bool, score: int) -> void:
	if _sent:
		return
	_sent = true
	active = false
	set_process(false)
	queue_redraw()
	done.emit(success, score)

func _draw() -> void:
	var f := get_theme_default_font()
	draw_rect(Rect2(0, 0, W, H), Color("#1a1026"))
	draw_rect(Rect2(0, 0, W, 56), Color("#241433"))
	draw_string(f, Vector2(18, 34), "丹房炼丹 · 炼成三炉", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#ffe9b0"))
	draw_string(f, Vector2(W - 150, 34), "剩 %.1f 秒" % maxf(0.0, TOTAL_TIME - t), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#9fe8ff"))
	for i in range(ROUNDS):
		var c := Color("#ffd166") if i < round_idx else (Color("#ff9c5a") if i == round_idx else Color(1, 1, 1, 0.25))
		draw_circle(Vector2(W * 0.5 - 24 + i * 24, 76), 7.0, c)
	# 目标
	draw_string(f, Vector2(0, 120), "本炉目标药力：%d        已选：%d" % [target, _sel_sum()], HORIZONTAL_ALIGNMENT_CENTER, W, 19, Color("#fff3d6"))
	# 药材按钮
	for i in range(6):
		var r: Rect2 = rects[i]
		var on: bool = selected[i]
		var bg := Color("#3a2454") if not on else Color("#7a4a1f")
		draw_rect(r, bg)
		draw_rect(r, Color("#ffd166") if on else Color("#6b5a86"), false, 2.0)
		var hname: String = str(herb_names[i]) if i < herb_names.size() else str(HERBS[i])
		draw_string(f, r.position + Vector2(0, 27), hname, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 15, Color(1, 1, 1, 0.85))
		draw_string(f, r.position + Vector2(0, 52), "药力 %d" % int(values[i]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 17, Color("#ffd166") if on else Color("#e8dcff"))
	# 入炉按钮
	draw_rect(confirm_rect, Color("#b3452f") if _sel_sum() > 0 else Color("#4a3a3a"))
	draw_rect(confirm_rect, Color("#ffd166"), false, 2.0)
	draw_string(f, confirm_rect.position + Vector2(0, 34), "入 炉", HORIZONTAL_ALIGNMENT_CENTER, confirm_rect.size.x, 20, Color("#fff3d6"))
	# 提示消息
	if msg_t > 0.0:
		var c2: Color = Color("#8dffb0") if msg_good else Color("#ff7b7b")
		draw_string(f, Vector2(0, 402), msg, HORIZONTAL_ALIGNMENT_CENTER, W, 17, c2)
	else:
		draw_string(f, Vector2(0, 402), "点药材选中/取消，使药力之和等于目标，再点「入炉」", HORIZONTAL_ALIGNMENT_CENTER, W, 13, Color(1, 1, 1, 0.5))
	draw_rect(Rect2(0, 0, W, H), Color("#c9a15a"), false, 2.0)
