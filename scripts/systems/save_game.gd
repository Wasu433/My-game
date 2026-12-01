class_name SaveGame
extends RefCounted
## Save files. There are MAX_SLOTS slots, each one a JSON file in user://saves/
## (slot 0 = slot_01.json). On Windows that folder is
## %APPDATA%/Godot/app_userdata/Last CANVAS/saves/.
##
## A save remembers which scene to start when it is loaded, a place name to show in
## the slot list, the time it was saved and Game.flags.

const MAX_SLOTS := 20
const DIR := "user://saves"
const VERSION := 1
## The character picture shown on a used file in the save / load list.
const PLAYER_SPRITE := "res://assets/characters/heroine/heroine_down.png"


static func path(slot: int) -> String:
	return DIR.path_join("slot_%02d.json" % (slot + 1))


static func exists(slot: int) -> bool:
	return FileAccess.file_exists(path(slot))


static func has_any() -> bool:
	for slot in MAX_SLOTS:
		if exists(slot):
			return true
	return false


## Returns the save in `slot`, or {} if the slot is empty or the file is broken.
## "flags" comes back as a Dictionary with its original types.
static func read(slot: int) -> Dictionary:
	if not exists(slot):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path(slot)))
	if not data is Dictionary or not data.has("scene"):
		push_warning("Save file is broken: " + path(slot))
		return {}
	var flags: Variant = JSON.to_native(data.get("flags", {}))
	data["flags"] = flags if flags is Dictionary else {}
	return data


## Saves Game.flags. Loading this slot starts `scene`. `place` is the name shown in the slot list.
static func write(slot: int, scene: String, place: String) -> bool:
	DirAccess.make_dir_recursive_absolute(DIR)
	var data := {
		"version": VERSION,
		"scene": scene,
		"place": place,
		"saved_at": Time.get_datetime_string_from_system(false, true),
		"play_time": Game.play_time,
		# Shown in the file list. Change this when she can play as someone else.
		"sprite": PLAYER_SPRITE,
		# from_native keeps types (ints stay ints) when the file is read back.
		"flags": JSON.from_native(Game.flags),
	}
	var file := FileAccess.open(path(slot), FileAccess.WRITE)
	if file == null:
		push_error("Can't write save file %s: %s" % [path(slot), error_string(FileAccess.get_open_error())])
		return false
	file.store_string(JSON.stringify(data, "\t"))
	return true


## The slot saved most recently, or -1 if there are no saves.
static func newest_slot() -> int:
	var best := -1
	var best_time := ""
	for slot in MAX_SLOTS:
		var data := read(slot)
		if data.is_empty():
			continue
		var t := str(data.get("saved_at", ""))
		if best < 0 or t > best_time:
			best = slot
			best_time = t
	return best
