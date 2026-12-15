extends Node
# Autoload "GameState": flags, inventory, abilities, checkpoint, versioned atomic JSON saves.
# Contract: ARCHITECTURE.md "GameState".

signal flag_changed(name: String, value)
signal inventory_changed(id: String, count: int)
signal ability_unlocked(id: String)

const SAVE_VERSION := 1

var flags: Dictionary = {}
var inventory: Dictionary = {}
var abilities: Array[String] = []
var scene_path := ""
var checkpoint_id := ""
var save_dir := "user://saves"

func _init() -> void: # tests launch child processes with `-- --save-dir=user://x` so they never touch the real save
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--save-dir="):
			save_dir = a.substr(11)

func new_game() -> void:
	flags = {}
	inventory = {}
	abilities = []
	scene_path = ""
	checkpoint_id = ""

func get_flag(flag_name: String, default = false):
	return flags.get(flag_name, default)

func set_flag(flag_name: String, value = true) -> void:
	if flags.get(flag_name) == value and flags.has(flag_name):
		return
	flags[flag_name] = value
	flag_changed.emit(flag_name, value)

func add_flag(flag_name: String, delta: int = 1) -> int:
	var v := int(flags.get(flag_name, 0)) + delta
	set_flag(flag_name, v)
	return v

func add_item(id: String, n: int = 1) -> void:
	var c := maxi(int(inventory.get(id, 0)) + n, 0)
	inventory[id] = c
	inventory_changed.emit(id, c)

func item_count(id: String) -> int:
	return int(inventory.get(id, 0))

func has_item(id: String) -> bool:
	return item_count(id) > 0

func unlock_ability(id: String) -> void:
	if id in abilities:
		return
	abilities.append(id)
	ability_unlocked.emit(id)

func has_ability(id: String) -> bool:
	return id in abilities

func checkpoint(id: String, scene: String) -> bool:
	checkpoint_id = id
	scene_path = scene
	return save_game(0)

func _slot_path(slot: int) -> String:
	return "%s/slot_%d.json" % [save_dir, slot]

func save_game(slot: int = 0) -> bool:
	if DirAccess.make_dir_recursive_absolute(save_dir) != OK:
		push_warning("GameState: cannot create " + save_dir)
		return false
	var data := {"version": SAVE_VERSION, "saved_at": int(Time.get_unix_time_from_system()), "scene": scene_path,
		"checkpoint": checkpoint_id, "flags": flags, "inventory": inventory, "abilities": abilities}
	var path := _slot_path(slot)
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		push_warning("GameState: cannot write " + path + ".tmp")
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	if DirAccess.rename_absolute(path + ".tmp", path) != OK:
		DirAccess.remove_absolute(path + ".tmp")
		push_warning("GameState: cannot rename save into place")
		return false
	return true

# Parsed, validated save, or {} if missing/corrupt/newer. Does not touch state.
func read_save(slot: int = 0) -> Dictionary:
	var path := _slot_path(slot)
	if not FileAccess.file_exists(path):
		return {}
	var j := JSON.new() # instance parse: no engine error spam on corrupt files
	if j.parse(FileAccess.get_file_as_string(path)) != OK:
		return {}
	var d = j.data
	if not (d is Dictionary) or not (d.get("version") is float or d.get("version") is int):
		return {}
	var v := int(d["version"])
	if v < 1 or v > SAVE_VERSION:
		return {}
	if not (d.get("flags") is Dictionary and d.get("inventory") is Dictionary and d.get("abilities") is Array
			and d.get("scene") is String and d.get("checkpoint") is String):
		return {}
	var out := {"version": v, "saved_at": int(d.get("saved_at", 0)), "scene": d["scene"], "checkpoint": d["checkpoint"],
		"flags": {}, "inventory": {}, "abilities": [] as Array[String]}
	for k in d["flags"]:
		var x = d["flags"][k]
		if x is float and x == floorf(x):
			x = int(x)
		if not (x is bool or x is int):
			return {}
		out["flags"][k] = x
	for k in d["inventory"]:
		var x = d["inventory"][k]
		if not (x is float or x is int):
			return {}
		out["inventory"][k] = maxi(int(x), 0)
	for a in d["abilities"]:
		if not a is String:
			return {}
		out["abilities"].append(a)
	return out

func has_save(slot: int = 0) -> bool:
	return not read_save(slot).is_empty()

func apply_save(d: Dictionary) -> void:
	flags = d["flags"]
	inventory = d["inventory"]
	abilities = d["abilities"]
	scene_path = d["scene"]
	checkpoint_id = d["checkpoint"]

func load_game(slot: int = 0) -> bool:
	var d := read_save(slot)
	if d.is_empty():
		return false
	apply_save(d)
	if scene_path != "":
		get_tree().change_scene_to_file(scene_path)
	return true
