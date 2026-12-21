extends Control
## 小游戏 1 · 御剑躲避（练根骨、身法）
## 鼠标左右移动御剑，躲开坠落的火球，撑过 15 秒。3 条命。

signal done(success: bool, score: int)

const W := 640.0
const H := 420.0
const DURATION := 15.0
const PLAYER_Y := 360.0
const BODY_R := 13.0

var active := false
var t := 0.0
var lives := 3
var invuln := 0.0
var px := 320.0
var target_px := 320.0
var rocks: Array = []      # {x, y, r, vy, hue}
var spawn_cd := 0.0
var stars: Array = []
var shake := 0.0
var flash := 0.0
var _sent := false

func _ready() -> void:
	custom_minimum_size = Vector2(W, H)
	size = Vector2(W, H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_process(false)
	for i in range(40):
		stars.append(Vector2(randf() * W, randf() * H * 0.8))

func begin() -> void:
	active = true
	_sent = false
	t = 0.0
	lives = 3
	invuln = 1.0
	rocks = []
	spawn_cd = 0.5
	px = W * 0.5
	target_px = px
	shake = 0.0
	flash = 0.0
	set_process(true)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventMouseMotion:
		target_px = clampf((event as InputEventMouseMotion).position.x, 22.0, W - 22.0)

func _process(delta: float) -> void:
	if not active:
		return
	t += delta
	# 鼠标移出小游戏矩形后也继续操控（否则光标一出边界剑就停住）
	target_px = clampf(get_local_mouse_position().x, 22.0, W - 22.0)
	invuln = maxf(0.0, invuln - delta)
	shake = maxf(0.0, shake - delta * 3.0)
	flash = maxf(0.0, flash - delta * 3.0)
	px = lerpf(px, target_px, clampf(delta * 14.0, 0.0, 1.0))
	# 生成
	spawn_cd -= delta
	if spawn_cd <= 0.0:
		spawn_cd = maxf(0.16, 0.46 - t * 0.018)
		var r: float = randf_range(13.0, 24.0)
		var rx: float = randf_range(r + 6.0, W - r - 6.0)
		var vy: float = randf_range(150.0, 210.0) + t * 9.0
		rocks.append({"x": rx, "y": -r, "r": r, "vy": vy, "hue": randf()})
	# 移动与碰撞
	var py := PLAYER_Y
	var keep: Array = []
	for rk in rocks:
		rk["y"] += float(rk["vy"]) * delta
		if float(rk["y"]) - float(rk["r"]) > H + 10.0:
			continue
		if invuln <= 0.0:
			var dx: float = float(rk["x"]) - px
			var dy: float = float(rk["y"]) - py
			if sqrt(dx * dx + dy * dy) < float(rk["r"]) + BODY_R:
				lives -= 1
				invuln = 1.2
				shake = 1.0
				flash = 1.0
				if lives <= 0:
					_finish(false, int(t))
					return
				continue
		keep.append(rk)
	rocks = keep
	if t >= DURATION:
		_finish(true, lives)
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
	var off := Vector2.ZERO
	if shake > 0.0:
		off = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 8.0 * shake
	# 背景
	draw_rect(Rect2(0, 0, W, H), Color("#0a0f24"))
	draw_rect(Rect2(0, H * 0.62, W, H * 0.38), Color("#111a3a"))
	for s in stars:
		draw_circle(s + Vector2(0, sin(t * 2.0 + s.x) * 2.0), 1.2, Color(1, 1, 1, 0.45))
	# 顶部 HUD
	draw_string(get_theme_default_font(), Vector2(16, 28), "御剑躲避 · 撑过 15 秒", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#ffe9b0"))
	var left: float = maxf(0.0, DURATION - t)
	draw_string(get_theme_default_font(), Vector2(W - 150, 28), "%.1f 秒" % left, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#9fe8ff"))
	for i in range(lives):
		draw_circle(Vector2(W - 32 - i * 26, 50), 8.0, Color("#ff5d73"))
	# 火球
	for rk in rocks:
		var c := Vector2(float(rk["x"]), float(rk["y"])) + off
		var rr: float = float(rk["r"])
		var hue: float = float(rk["hue"])
		draw_circle(c, rr + 4.0, Color(1.0, 0.45 + hue * 0.2, 0.1, 0.25))
		draw_circle(c, rr, Color("#ff7b39"))
		draw_circle(c, rr * 0.62, Color("#ffd166"))
	# 玩家（小剑）
	var pc := Vector2(px, PLAYER_Y) + off
	if invuln > 0.0 and int(invuln * 12.0) % 2 == 0:
		draw_circle(pc, BODY_R + 8.0, Color(0.6, 0.9, 1.0, 0.25))
	draw_circle(pc, BODY_R + 5.0, Color(0.55, 0.85, 1.0, 0.30))
	draw_circle(pc, BODY_R, Color("#e8f6ff"))
	draw_line(pc + Vector2(0, 16), pc + Vector2(0, 32), Color("#7fd6ff"), 4.0)
	draw_line(pc + Vector2(-8, 20), pc + Vector2(8, 20), Color("#c9a15a"), 4.0)
	# 受击闪红
	if flash > 0.0:
		draw_rect(Rect2(0, 0, W, H), Color(1, 0.2, 0.25, 0.22 * flash))
	# 提示
	draw_string(get_theme_default_font(), Vector2(16, H - 14), "移动鼠标 → 御剑左右腾挪", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.55))
	# 边框
	draw_rect(Rect2(0, 0, W, H), Color("#c9a15a"), false, 2.0)
