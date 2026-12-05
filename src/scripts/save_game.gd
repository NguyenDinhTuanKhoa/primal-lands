class_name SaveGame
extends RefCounted

## Đọc/ghi file lưu duy nhất. Không chứa logic game, chỉ serialize.

const PATH := "user://primal_save.json"
const FILE_NAME := "primal_save.json"
const VERSION := 1


static func has_save() -> bool:
	if not FileAccess.file_exists(PATH):
		return false
	return not read().is_empty()


static func write(data: Dictionary) -> bool:
	data["version"] = VERSION
	data["saved_at"] = Time.get_datetime_string_from_system()
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Không ghi được file lưu: %s" % FileAccess.get_open_error())
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	return true


static func read() -> Dictionary:
	if not FileAccess.file_exists(PATH):
		return {}
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return {}
	var txt := f.get_as_text()
	f.close()

	var parsed = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var data: Dictionary = parsed
	if int(data.get("version", 0)) != VERSION:
		return {}
	return data


static func erase() -> void:
	if not FileAccess.file_exists(PATH):
		return
	var dir := DirAccess.open("user://")
	if dir:
		dir.remove(FILE_NAME)


## Tiện ích: JSON trả số thực, cần ép lại về int cho túi đồ
static func inventory_from_json(raw: Dictionary) -> Dictionary:
	var out := {}
	for k in raw.keys():
		var n := int(raw[k])
		if n > 0:
			out[String(k)] = n
	return out
