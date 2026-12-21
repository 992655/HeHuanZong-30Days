extends Control
## 小游戏 3 · 辨药记忆（练神识、悟性）
## 4×2 共 8 张牌（4 对药材），翻出所有配对。最多 10 次翻牌、45 秒内完成算成功。

signal done(success: bool, score: int)

const W := 640.0
const H := 420.0
const TOTAL_TIME := 45.0
const MAX_MOVES := 10
const HERBS := ["人参", "灵芝", "当归", "茯苓", "枸杞", "雪莲", "朱果", "何首乌"]
const COLORS := [Color("#ff8a8a"), Color("#ffd166"), Color("#8dffb0"), Color("#9fd8ff"), Color("#e3a8ff"), Color("#ffb37b"), Color("#ff6b9c"), Color("#7ce8db")]

var active := false
var t := 0.0
var cards: Array = []        # {label, color, open, matched}
var rects: Array = []
var first := -1
var second := -1
var lock_t := 0.0
var moves := 0
var matched := 0
var fail_at := -1.0   # 最后一次翻牌配错后，等 0.85s 展示再判负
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
	first = -1
	second = -1
	lock_t = 0.0
	moves = 0
	matched = 0
	fail_at = -1.0
	# 抽 4 种药材
	var idxs: Array = []
	for i in range(HERBS.size()):
		idxs.append(i)
	idxs.shuffle()
	idxs = idxs.slice(0, 4)
	cards = []
	for k in idxs:
		cards.append({"label": HERBS[k], "color": COLORS[k], "open": false, "matched": false})
		cards.append({"label": HERBS[k], "color": COLORS[k], "open": false, "matched": false})
	cards.shuffle()
	rects = []
	for i in range(8):
		var col: int = i % 4
		var row: int = i / 4
		rects.append(Rect2(46 + col * 140, 96 + row * 146, 124, 126))
	set_process(true)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if not active or lock_t > 0.0 or not (event is InputEventMouseButton):
		return
	var mb: InputEventMouseButton = event
	if mb.button_index != MOUSE_BUTTON_LEFT or not mb.pressed:
		return
	for i in range(8):
		if rects[i].has_point(mb.position):
			_click(i)
			return

func _click(i: int) -> void:
	var c: Dictionary = cards[i]
	if c["open"] or c["matched"]:
		return
	c["open"] = true
	if first < 0:
		first = i
		queue_redraw()
		return
	second = i
	moves += 1
	if cards[first]["label"] == cards[second]["label"]:
		cards[first]["matched"] = true
		cards[second]["matched"] = true
		matched += 1
		first = -1
		second = -1
		if matched >= 4:
			_finish(true, int(maxf(0.0, TOTAL_TIME - t)))
			return
	else:
		lock_t = 0.75
	if moves >= MAX_MOVES and matched < 4:
		# 等翻回去后再判负（给 0.85 秒看清）；期间锁住输入防止抢翻
		fail_at = t + 0.85
		lock_t = 1.0
	queue_redraw()

func _process(delta: float) -> void:
	if not active:
		return
	t += delta
	if lock_t > 0.0:
		lock_t -= delta
		if lock_t <= 0.0 and first >= 0 and second >= 0:
			cards[first]["open"] = false
			cards[second]["open"] = false
			first = -1
			second = -1
			queue_redraw()
	if fail_at >= 0.0 and t >= fail_at:
		fail_at = -1.0
		_finish(false, moves)
		return
	if t >= TOTAL_TIME:
		_finish(false, moves)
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
	draw_rect(Rect2(0, 0, W, H), Color("#0f1c20"))
	draw_rect(Rect2(0, 0, W, 56), Color("#16292e"))
	draw_string(f, Vector2(18, 34), "静室悟道 · 找回四对药材", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#ffe9b0"))
	draw_string(f, Vector2(W - 240, 34), "剩 %.1f 秒  ·  翻牌 %d/%d" % [maxf(0.0, TOTAL_TIME - t), moves, MAX_MOVES], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#9fe8ff"))
	draw_string(f, Vector2(0, 82), "已配对 %d / 4" % matched, HORIZONTAL_ALIGNMENT_CENTER, W, 15, Color(1, 1, 1, 0.7))
	for i in range(8):
		var r: Rect2 = rects[i]
		var c: Dictionary = cards[i]
		if c["matched"]:
			draw_rect(r, Color(0.16, 0.35, 0.24))
			draw_rect(r, Color("#8dffb0"), false, 2.0)
			draw_string(f, r.position + Vector2(0, 72), str(c["label"]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 22, Color("#d8ffe4"))
		elif c["open"]:
			draw_rect(r, Color("#f2ecd9"))
			draw_rect(r, c["color"], false, 4.0)
			draw_string(f, r.position + Vector2(0, 72), str(c["label"]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 22, Color("#2b2030"))
		else:
			draw_rect(r, Color("#263f46"))
			draw_rect(r, Color("#5f8f9a"), false, 2.0)
			draw_string(f, r.position + Vector2(0, 76), "药", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 28, Color(0.7, 0.9, 0.95, 0.55))
	draw_rect(Rect2(0, 0, W, H), Color("#c9a15a"), false, 2.0)
