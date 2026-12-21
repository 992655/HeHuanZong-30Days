extends Node
## 音频总控：主界面 / 双修 BGM 交叉淡入淡出、呼吸底噪随快感增强、抽送 / 高潮音效
## 所有素材为 tools/gen_audio.py 程序化合成的 WAV；缺失时静默降级，不影响游戏流程。

const BGM_MAIN := "res://audio/bgm_main.wav"
const BGM_DUAL := "res://audio/bgm_dual.wav"
const AMB_BREATH := "res://audio/breath_loop.wav"
const SFX_SOFT := "res://audio/sfx_thrust_soft.wav"
const SFX_HARD := "res://audio/sfx_thrust_hard.wav"
const SFX_CLIMAX := "res://audio/sfx_climax.wav"

const BGM_MAIN_DB := -19.0
const BGM_DUAL_DB := -15.0
const AMB_MIN_DB := -36.0
const AMB_MAX_DB := -15.0

var host = null
var enabled := true
var _bgm_a: AudioStreamPlayer = null
var _bgm_b: AudioStreamPlayer = null
var _amb: AudioStreamPlayer = null
var _sfx: AudioStreamPlayer = null
var _active: AudioStreamPlayer = null
var _inactive: AudioStreamPlayer = null
var _active_db := -60.0
var _inactive_db := -60.0
var _active_target := BGM_MAIN_DB
var _streams: Dictionary = {}
var _cur_bgm := ""
var _dual_active := false
var _intensity := 0.0
var _amb_db := -60.0


func setup(host_ref) -> void:
	host = host_ref
	if _bgm_a != null:
		return
	_bgm_a = _make_player("BgmA")
	_bgm_b = _make_player("BgmB")
	_amb = _make_player("Amb")
	_sfx = _make_player("Sfx")
	_sfx.max_polyphony = 4
	_streams[BGM_MAIN] = _load_loop(BGM_MAIN)
	_streams[BGM_DUAL] = _load_loop(BGM_DUAL)
	_streams[AMB_BREATH] = _load_loop(AMB_BREATH)
	_streams[SFX_SOFT] = _load_once(SFX_SOFT)
	_streams[SFX_HARD] = _load_once(SFX_HARD)
	_streams[SFX_CLIMAX] = _load_once(SFX_CLIMAX)
	_active = _bgm_a
	_inactive = _bgm_b


func _make_player(n: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = n
	add_child(p)
	return p


func _load_loop(path: String) -> AudioStream:
	if not ResourceLoader.exists(path):
		return null
	var st: AudioStream = load(path)
	if st is AudioStreamWAV:
		var w: AudioStreamWAV = st
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(round(w.get_length() * float(w.mix_rate)))
	return st


func _load_once(path: String) -> AudioStream:
	if not ResourceLoader.exists(path):
		return null
	return load(path) as AudioStream


func play_main() -> void:
	_switch_bgm(BGM_MAIN, BGM_MAIN_DB)


func play_dual() -> void:
	_dual_active = true
	_switch_bgm(BGM_DUAL, BGM_DUAL_DB)


func leave_dual() -> void:
	_dual_active = false
	_switch_bgm(BGM_MAIN, BGM_MAIN_DB)


func set_dual_intensity(v: float) -> void:
	_intensity = clampf(v, 0.0, 1.0)


func _switch_bgm(path: String, target_db: float) -> void:
	if not enabled or _bgm_a == null:
		_cur_bgm = path
		return
	if _cur_bgm == path and _active != null and _active.playing:
		_active_target = target_db
		return
	_cur_bgm = path
	var st: AudioStream = _streams.get(path)
	var old := _active
	# 把旧的当前播放器降为 inactive，另一台接管新曲目
	var nxt := _inactive
	_inactive = old
	_active = nxt
	_active_target = target_db
	if nxt != null and st != null:
		nxt.stream = st
		nxt.volume_db = -60.0
		_active_db = -60.0
		nxt.play()
	_inactive_db = maxf(_inactive_db, -40.0) if old != null and old.playing else -60.0


func toggle() -> void:
	enabled = not enabled
	if not enabled:
		_active_target = -60.0
		_inactive_db = _inactive_db
		if _amb != null:
			_amb.stop()
		if _sfx != null:
			_sfx.stop()
		_amb_db = -60.0
	else:
		_switch_bgm(_cur_bgm if _cur_bgm != "" else BGM_MAIN, BGM_DUAL_DB if _dual_active else BGM_MAIN_DB)
	if host != null and host.has_method("_toast"):
		host._toast("音乐 / 音效：" + ("开" if enabled else "关"))


func thrust(level: int) -> void:
	if not enabled or not _dual_active or _sfx == null or level <= 0:
		return
	var hard: bool = level >= 3
	var st: AudioStream = _streams.get(SFX_HARD if hard else SFX_SOFT)
	if st == null:
		return
	_sfx.stream = st
	_sfx.volume_db = (-11.0 if hard else -15.0) + float(level) * 1.2
	_sfx.pitch_scale = randf_range(0.92, 1.06)
	_sfx.play()


func climax() -> void:
	if not enabled or _sfx == null:
		return
	var st: AudioStream = _streams.get(SFX_CLIMAX)
	if st == null:
		return
	_sfx.stream = st
	_sfx.volume_db = -7.0
	_sfx.pitch_scale = 1.0
	_sfx.play()


func _process(delta: float) -> void:
	if _bgm_a == null:
		return
	if _active != null:
		_active_db = move_toward(_active_db, _active_target, delta * 42.0)
		_active.volume_db = _active_db
	if _inactive != null and _inactive.playing:
		_inactive_db = move_toward(_inactive_db, -62.0, delta * 30.0)
		_inactive.volume_db = _inactive_db
		if _inactive_db <= -60.0:
			_inactive.stop()
	# 呼吸底噪：仅在双修舞台且启用音频时出现，音量随快感强度（0..1）上升
	if _amb != null:
		var amb_target := -60.0
		if enabled and _dual_active:
			amb_target = AMB_MIN_DB + (AMB_MAX_DB - AMB_MIN_DB) * _intensity
			if _amb.stream == null:
				_amb.stream = _streams.get(AMB_BREATH)
			if not _amb.playing and _amb.stream != null:
				_amb.volume_db = -60.0
				_amb_db = -60.0
				_amb.play()
		if _amb.playing:
			_amb_db = move_toward(_amb_db, amb_target, delta * 26.0)
			_amb.volume_db = _amb_db
			if _amb_db <= -59.0 and amb_target <= -59.0:
				_amb.stop()
