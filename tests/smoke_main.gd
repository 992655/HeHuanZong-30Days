extends SceneTree
## 第二批：新模块无头冒烟（独立脚本，不改变 run_tests.gd 的 104 项计数）
## 运行：Godot_v4.8-stable_win64_console.exe --headless --path <工程目录> --script res://tests/smoke_main.gd
## 覆盖：1 脚本全量解析+shader 文件存在；2 main.tscn 冒烟+v4.5 旧档兼容；
##       3 Live2D 路径（仅凌霜 supports / set_look / 12 层贴图 / 非凌霜回退网格）；4 AudioDirector 6 条音频。

const Data = preload("res://scripts/data.gd")
const Char2D = preload("res://scripts/char2d.gd")
const SaveService = preload("res://scripts/save_service.gd")
const Live2DModel = preload("res://scripts/live2d_model.gd")
const AudioDirector = preload("res://scripts/audio_director.gd")

const SHADER_FILES := [
	"res://scripts/shaders/l2d_common.gdshaderinc",
	"res://scripts/shaders/l2d_base.gdshader",
	"res://scripts/shaders/l2d_fx.gdshader",
	"res://scripts/shaders/post_fx.gdshader",
	"res://scripts/shaders/l2d_grade.gdshader",
	"res://scripts/shaders/stage_heat.gdshader",
]
const AUDIO_PATHS := [
	AudioDirector.BGM_MAIN, AudioDirector.BGM_DUAL, AudioDirector.AMB_BREATH,
	AudioDirector.SFX_SOFT, AudioDirector.SFX_HARD, AudioDirector.SFX_CLIMAX,
]

const AUTO_SUFFIXES := ["", ".bak", ".tmp"]
var passed := 0
var failed := 0
var fails: Array = []
var _auto_backup: Dictionary = {}
var _auto_backed_up := false


func ok(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passed += 1
		print("  PASS  ", name)
	else:
		failed += 1
		fails.append(name + (" :: " + detail if detail != "" else ""))
		print("  FAIL  ", name, ((" :: " + detail) if detail != "" else ""))


func _initialize() -> void:
	print("=== 合欢宗新模块冒烟 ===")
	_backup_auto_save()
	_test_parse_all()
	_clean_auto_save()
	await _test_main_scene()
	_test_live2d()
	_test_audio_director()
	await _test_gallery_mode()
	_restore_auto_save()
	_test_auto_save_restored()
	print("=== 结果：PASS %d / FAIL %d ===" % [passed, failed])
	for f in fails:
		print("  - ", f)
	quit(1 if failed > 0 else 0)


func _finalize() -> void:
	# 兜底：即使中途异常退出，也把本机真实自动存档还原（幂等）
	_restore_auto_save()


# ------------------------------------------------------------ 1. 脚本全量解析
func _collect_gd(dir_path: String, out: Array) -> void:
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	d.list_dir_begin()
	var n := d.get_next()
	while n != "":
		if not n.begins_with("."):
			var p := dir_path + "/" + n
			if d.current_is_dir():
				_collect_gd(p, out)
			elif n.ends_with(".gd"):
				out.append(p)
		n = d.get_next()
	d.list_dir_end()


func _test_parse_all() -> void:
	print("[1] 脚本全量解析 + shader 文件存在")
	var gds: Array = []
	_collect_gd("res://scripts", gds)
	ok(gds.size() >= 18, "scripts/ 下 .gd 数量 >= 18", str(gds.size()))
	var bad: Array = []
	for p in gds:
		if load(p) == null:
			bad.append(p)
	ok(bad.is_empty(), "scripts/ 全部 .gd 可 load()（%d 个）" % gds.size(), str(bad))
	for f in ["res://l2d_preview.gd", "res://tests/run_tests.gd"]:
		ok(load(f) != null, "load() " + f)
	for sf in SHADER_FILES:
		ok(FileAccess.file_exists(sf), "shader 文件存在 " + sf)
	for sf in SHADER_FILES:
		if sf.ends_with(".gdshader"):
			ok(load(sf) is Shader, "load() shader " + sf)


# ------------------------------------------------------------ 2. 主场景冒烟 + 旧档兼容
func _auto_path(suffix) -> String:
	return "user://save_auto.json" + str(suffix)


## 跑测试前把本机真实自动存档（含 .bak/.tmp）整份读进内存，结束时逐字节还原。
## 原本不存在的后缀记为 null，还原时删除测试残留。
func _backup_auto_save() -> void:
	if _auto_backed_up:
		return
	_auto_backed_up = true
	_auto_backup.clear()
	for suffix in AUTO_SUFFIXES:
		var p: String = _auto_path(suffix)
		if FileAccess.file_exists(p):
			_auto_backup[suffix] = FileAccess.get_file_as_bytes(p)
		else:
			_auto_backup[suffix] = null


## 幂等：可被 _initialize 结尾和 _finalize 多次调用。
func _restore_auto_save() -> void:
	if not _auto_backed_up:
		return
	for suffix in AUTO_SUFFIXES:
		var p: String = _auto_path(suffix)
		var orig = _auto_backup.get(suffix, null)
		if orig == null:
			if FileAccess.file_exists(p):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
		else:
			var f := FileAccess.open(p, FileAccess.WRITE)
			if f != null:
				f.store_buffer(orig)
				f.close()


func _test_auto_save_restored() -> void:
	print("[0] 自动存档跑后还原（逐字节对照跑前快照）")
	for suffix in AUTO_SUFFIXES:
		var p: String = _auto_path(suffix)
		var orig = _auto_backup.get(suffix, null)
		if orig == null:
			ok(not FileAccess.file_exists(p), "save_auto.json%s 原本不存在且跑后无残留" % str(suffix))
		else:
			var now: PackedByteArray = FileAccess.get_file_as_bytes(p) if FileAccess.file_exists(p) else PackedByteArray()
			ok(now == orig, "save_auto.json%s 与跑前逐字节一致（%d 字节）" % [str(suffix), (orig as PackedByteArray).size()],
				"now=%d/%d" % [now.size(), (orig as PackedByteArray).size()])


func _clean_auto_save() -> void:
	for suffix in AUTO_SUFFIXES:
		var p: String = _auto_path(suffix)
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _old_v45_save() -> Dictionary:
	# 按 HEAD 04d9df4（v4.5）的 to_dict 键写一份旧档：缺属性键/越界值/未登记角色 id 混入
	return {
		"style": "v4.5",
		"state": {
			"v": 1,
			"day": 5,
			"ap": 2,
			"stats": {"gen": 40, "wu": 35, "unknown_stat": 77},
			"aff": {"linshuang": 55, "baizhi": 130, "ghost": 77},
			"mystery": 99,
			"visited_today": {"linshuang": true, "ghost": true},
			"visit_count": {"linshuang": 2, "ghost": 5},
			"dual_done": {"linshuang": true, "ghost": true},
			"undress": {"linshuang": 99, "xiaoman": -3, "ghost": 2},
			"seen_explore": {"3": true},
			"seen_nights": {"7": true},
			"pet_pat_day": 2,
			"pet_pat_today": 1,
			"ending": "",
			"finished": false,
			"log_lines": ["旧档日志"],
		},
		"host.focus": "ghost",
		"saved_at": "2026-01-01 00:00:00",
		"summary": "旧档 v4.5",
	}


func _test_main_scene() -> void:
	print("[2] main.tscn 冒烟 + v4.5 旧档兼容")
	# 旧档先走一遍真实 JSON 文本（与磁盘存档一致）
	var payload: Dictionary = _old_v45_save()
	var txt: String = JSON.stringify(payload)
	var j := JSON.new()
	ok(j.parse(txt) == OK and j.data is Dictionary, "旧档 JSON 构造可解析")
	ok(SaveService.write_json("user://save_auto.json", j.data), "旧档写入 user://save_auto.json")
	var scene_res: PackedScene = load("res://main.tscn") as PackedScene
	ok(scene_res != null, "main.tscn 可加载")
	if scene_res == null:
		return
	var m: Node = scene_res.instantiate()
	root.add_child(m)
	for i in range(8):
		await process_frame
	ok(m.st.day == 5 and m.st.ap == 2, "旧档 day/ap 读入", "%s/%s" % [m.st.day, m.st.ap])
	ok(m.focus == "linshuang", "未登记 focus=ghost 回退 linshuang", str(m.focus))
	ok(m.st.mystery == 6, "mystery 99 被夹到 6", str(m.st.mystery))
	ok(int(m.st.aff.get("baizhi", -1)) == 100, "aff 130 夹到 100", str(m.st.aff.get("baizhi")))
	ok(not m.st.aff.has("ghost") and not m.st.undress.has("ghost"), "未登记角色 id 不进 aff/undress")
	ok(int(m.st.undress.get("linshuang", -1)) == 3 and int(m.st.undress.get("xiaoman", -1)) == 0,
		"undress 99→3、-3→0", "%s/%s" % [m.st.undress.get("linshuang"), m.st.undress.get("xiaoman")])
	ok(int(m.st.stats.get("gen", -1)) == 40 and int(m.st.stats.get("wu", -1)) == 35
		and m.st.stats.size() == Data.STATS.size(), "stats 旧键保留且补齐 5 项", str(m.st.stats))
	ok(int(m.st.stats.get("shen", -1)) == 30, "缺失属性补默认 START_STAT=30", str(m.st.stats.get("shen")))
	ok(m.st.seen_nights.has("7") and m.st.seen_explore.has("3"), "seen_* 字符串键保持")
	ok(m.st.log_lines.size() >= 1 and str(m.st.log_lines[0]) == "旧档日志", "旧档日志读入")
	# 主界面关键节点
	ok(m.ui != null and m.portrait_2d != null and m.portrait_bg != null, "ui / 角色卡 / 角色背景层已建")
	ok(m.lbl_day != null and m.lbl_day.text.find("5") >= 0, "顶栏日期显示第 5 天", str(m.lbl_day.text if m.lbl_day != null else ""))
	ok(m.lbl_ap != null and m.lbl_ap.text != "" and m.lbl_mystery != null and m.lbl_mystery.text != "", "行动点/线索标签非空")
	var need_btns := ["dodge", "alchemy", "memory", "visit", "explore", "night"]
	var miss_btns: Array = []
	for k in need_btns:
		if not (m.btn_actions.has(k) and m.btn_actions[k] is Button and (m.btn_actions[k] as Button).text != ""):
			miss_btns.append(k)
	ok(miss_btns.is_empty(), "6 个行动/系统按钮齐全且文案非空", str(m.btn_actions.keys()))
	ok(m.stat_bars.size() == Data.STATS.size() and m.stat_bars.has("wu"), "属性条节点齐全")
	ok(m.portrait_2d._tex != null and m.portrait_2d.char_id == "linshuang", "角色卡纹理已载入且为凌霜",
		"%s / %s" % [str(m.portrait_2d._tex), str(m.portrait_2d.char_id)])
	ok(m.audio != null and m.audio._streams.size() == 6, "主场景音频已装配")
	ok(m.flow != null and m.screens != null and m.char_view != null and m.pet != null, "flow/screens/char_view/pet 子模块已装配")
	# 旧档含未登记角色 id（aff/undress/dual_done 里的 ghost）：打开角色卡（正常 id 与非法 id）都不崩
	m._open_char_view_for("ghost")
	await process_frame
	ok(m.char_view != null and m.char_view.visible and str(m.char_view.id) == "linshuang",
		"角色卡以未登记 id 打开回退凌霜", str(m.char_view.id if m.char_view != null else "null"))
	m._open_char_view_for("baizhi")
	await process_frame
	ok(m.char_view.visible and str(m.char_view.id) == "baizhi" and m.char_view.title_lbl.text == "白芷"
		and m.char_view.sub_lbl.text.find("药铺老板娘") >= 0,
		"角色卡打开白芷并刷新（title/sub 已填）", "%s / %s / %s" % [str(m.char_view.id), m.char_view.title_lbl.text, m.char_view.sub_lbl.text])
	m._close_char_view()
	await process_frame
	m.queue_free()
	await process_frame
	await process_frame


# ------------------------------------------------------------ 3. Live2D 路径
func _test_live2d() -> void:
	print("[3] Live2D 路径（凌霜 12 层 + 白芷 13 层 / 其余角色回退）")
	ok(Live2DModel.supports("linshuang") == true, "supports(linshuang) == true")
	ok(Live2DModel.supports("baizhi") == true, "supports(baizhi) == true")
	for cid in ["xiaoman", "canglan", "youji", "ghost"]:
		ok(Live2DModel.supports(cid) == false, "supports(%s) == false" % cid)
	var host := Control.new()
	root.add_child(host)
	var m = Live2DModel.new()
	host.add_child(m)
	m.setup(host)
	for cid in ["linshuang", "baizhi"]:
		var ok_look: bool = m.set_look(cid, "idle", 0)
		ok(ok_look == true and m.active == true, "set_look(%s, idle, 0) == true" % cid)
		var names: Array = Live2DModel.layer_names(cid)
		var want: int = 12 if cid == "linshuang" else 13
		ok(names.size() == want, "%s 层数 == %d" % [cid, want], str(names.size()))
		var missing_layers: Array = []
		for ln in names:
			if not (m.rects.has(ln) and m.rects[ln] != null and (m.rects[ln] as TextureRect).texture != null
					and (m.rects[ln] as TextureRect).texture != m._dummy_tex):
				missing_layers.append(ln)
		ok(missing_layers.is_empty(), "%s %d 层部件贴图全部载入" % [cid, want], str(missing_layers))
		ok(m.under_rect != null and m.under_rect.texture != null and m.under_rect.texture != m._dummy_tex,
			"%s 垫底整图已载入" % cid)
		for u in range(4):
			ok(m.set_look(cid, "idle", u) == true, "%s 换装 und=%d 返回 true" % [cid, u])
	# 白芷专属：有狐耳层、无剑层；凌霜反之
	m.set_look("baizhi", "idle", 0)
	ok(m.rects.has("09_ear_L") and m.rects.has("10_ear_R") and not m.rects.has("02_sword") and not m.rects.has("04_face"),
		"白芷层表：有 09_ear_L/10_ear_R、无 02_sword（编号后移一位）")
	ok(m._r.has("ear") and m._r.has("hair_front") and m._r.has("handR"), "白芷部件种类映射 ear/hair_front/handR 已建")
	m.set_look("linshuang", "idle", 0)
	ok(m.rects.has("02_sword") and not m.rects.has("09_ear_L"), "切回凌霜：重建为 12 层（02_sword 在、09_ear_L 不在）")
	ok(m.set_look("xiaoman", "idle", 0) == false and m.active == false, "set_look(xiaoman) 返回 false 且停用")
	host.queue_free()

	# 非接入角色：Char2D 走网格 shader 路径，不进 Live2D
	var host2 := Control.new()
	root.add_child(host2)
	var cards: Array = []
	for cid in ["xiaoman", "canglan", "youji"]:
		var card = Char2D.new()
		card.size = Vector2(360, 440)
		host2.add_child(card)
		card.set_look(cid, "idle", 0)
		cards.append([cid, card])
	ok(not cards.is_empty(), "Char2D 网格路径创建")
	for it in cards:
		var cid: String = str(it[0])
		var card = it[1]
		ok(card._tex != null and card._mat != null and card._live_active == false,
			"%s 立绘纹理载入且未启用 Live2D" % cid, str(card._tex))
		ok(ResourceLoader.exists("res://art/char/%s_0.png" % cid), "%s 立绘文件存在" % cid)
		ok(ResourceLoader.exists(Char2D.cut_bg_path(cid, 0)), "%s 分层背景存在" % cid)
		ok(ResourceLoader.exists("res://art/cut/char/%s_0_fg.png" % cid), "%s 分层人物存在" % cid)
	# 凌霜 / 白芷 通过 Char2D 进入 Live2D
	for cid in ["linshuang", "baizhi"]:
		var lcard = Char2D.new()
		lcard.size = Vector2(360, 440)
		host2.add_child(lcard)
		lcard.set_look(cid, "happy", 0)
		ok(lcard._live_active == true and lcard._live != null, "Char2D(%s) 走 Live2D 且启用" % cid)
	host2.queue_free()


# ------------------------------------------------------------ 4. AudioDirector
func _test_audio_director() -> void:
	print("[4] AudioDirector 6 条音频")
	ok(AUDIO_PATHS.size() == 6, "常量路径数 == 6")
	var miss: Array = []
	for p in AUDIO_PATHS:
		if not ResourceLoader.exists(p):
			miss.append(p)
	ok(miss.is_empty(), "6 个音频路径 ResourceLoader.exists 全真", str(miss))
	var a = AudioDirector.new()
	root.add_child(a)
	a.setup(null)
	var loaded := 0
	var empty: Array = []
	for p in AUDIO_PATHS:
		if a._streams.get(p) != null:
			loaded += 1
		else:
			empty.append(p)
	ok(loaded == 6 and a._streams.size() == 6, "setup 后 6 条流已载入", str(empty))
	a.queue_free()
# ------------------------------------------------------------ 5. 鉴赏模式（角色页）
func _test_gallery_mode() -> void:
	print("[5] 鉴赏模式（角色页：只读 / 5 角色 / 衣装上限 / 7 表情 / 幽姬禁用双修）")
	var scn: PackedScene = load("res://main.tscn") as PackedScene
	ok(scn != null, "main.tscn 可加载（鉴赏段）")
	if scn == null:
		return
	var m: Node = scn.instantiate()
	root.add_child(m)
	for i in range(8):
		await process_frame
	ok(m.gallery_mode != null, "main 装配 gallery_mode")
	var gm = m.gallery_mode
	if gm == null:
		m.queue_free()
		return
	ok(gm.CHAR_IDS.size() == 5 and gm.EXPR_IDS.size() == 7, "5 角色 × 7 表情 配置")
	var st_ref = m.st
	var before_und: Dictionary = (st_ref.undress as Dictionary).duplicate(true)
	m._open_gallery_mode("baizhi")
	await process_frame
	ok(gm.visible and gm.cid == "baizhi", "open_for(baizhi) 打开并选中", str(gm.cid))
	ok(int(gm.und) == 0 and str(gm.expr) == "idle", "初始 正装 / 平静", "%s/%s" % [str(gm.und), str(gm.expr)])
	gm._set_und(3)
	gm._set_expr("moan")
	await process_frame
	ok(int(gm.und) == 3 and str(gm.expr) == "moan", "切到 3 档 + 喘息", "%s/%s" % [str(gm.und), str(gm.expr)])
	ok(gm.art != null and int(gm.art.undress) == 3 and str(gm.art.expr) == "moan", "预览 Char2D 同步", "%s/%s" % [str(gm.art.undress), str(gm.art.expr)])
	ok((st_ref.undress as Dictionary) == before_und, "鉴赏不改存档 undress")
	gm._set_char("xiaoman")
	await process_frame
	ok(int(gm.und) <= 1 and Char2D.max_und("xiaoman") == 1, "小满衣装夹到上限 1", str(gm.und))
	gm._set_und(3)
	ok(int(gm.und) == 1, "小满 set_und(3) 仍夹到 1", str(gm.und))
	ok(gm.und_btns.size() == 4 and gm.und_btns[2].disabled and gm.und_btns[3].disabled, "小满第 2/3 档按钮禁用")
	for id in gm.CHAR_IDS:
		gm._set_char(id)
		await process_frame
		ok(gm.art != null and str(gm.art.char_id) == id, "角色切换 " + str(id), str(gm.art.char_id if gm.art != null else "null"))
	gm._set_char("youji")
	await process_frame
	ok(gm.btn_dual.disabled == true, "幽姬 双修互动禁用")
	gm._set_char("linshuang")
	await process_frame
	ok(gm.btn_dual.disabled == false and gm.btn_dual.text.find("双修") >= 0, "凌霜 双修互动可用（无需 dual_done）")
	gm.close_mode()
	await process_frame
	ok(not gm.visible, "close_mode 隐藏")
	m.queue_free()
	await process_frame
	await process_frame
