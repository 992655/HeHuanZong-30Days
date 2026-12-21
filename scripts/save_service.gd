extends RefCounted
## 存档 IO 服务：原子写（临时文件 + 备份 + 重命名）与容错读。
## 从 main.gd 拆出，专管 user:// 下的 JSON 存档，不碰游戏状态本身。

static func slot_path(slot: String) -> String:
	if slot == "auto":
		return "user://save_auto.json"
	return "user://save_%s.json" % slot


static func write_json(path: String, data: Dictionary) -> bool:
	var tmp_path := path + ".tmp"
	var bak_path := path + ".bak"
	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	var abs_path := ProjectSettings.globalize_path(path)
	var abs_tmp := ProjectSettings.globalize_path(tmp_path)
	var abs_bak := ProjectSettings.globalize_path(bak_path)
	# 先把上一份好存档留一份 .bak，再替换正式文件；替换失败时可回滚。
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(bak_path):
			DirAccess.remove_absolute(abs_bak)
		DirAccess.copy_absolute(abs_path, abs_bak)
		DirAccess.remove_absolute(abs_path)
	var err := DirAccess.rename_absolute(abs_tmp, abs_path)
	if err != OK:
		if FileAccess.file_exists(bak_path) and not FileAccess.file_exists(path):
			DirAccess.rename_absolute(abs_bak, abs_path)
		return false
	return true


static func read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var txt := f.get_as_text()
	f.close()
	# 用 JSON 实例解析：坏档只返回错误码，不会像 JSON.parse_string 那样在控制台喷 ERROR 红字
	var j := JSON.new()
	if j.parse(txt) != OK:
		return null
	return j.data
