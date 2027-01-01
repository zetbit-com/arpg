extends Node
## The characters and where they are saved. Every character has its own folder on this PC,
## also when playing together (like Valheim). Must be loaded before the other autoloads.
##
## A second copy of the game on the same PC (play_second_player.bat) has its own characters,
## so two running games never write the same files.

const MAX_CHARACTERS := 8
## The ids of classes in saves from before January 2027. "warrior" was the Duelist then.
const OLD_CLASSES := {"mage": "sorceress", "summoner": "witch", "assassin": "shadow", "warrior": "duelist", "hunter": "mercenary", "smith": "warrior"}

var characters := {}     # id (text) -> {name, class, level}
var current := ""        # id of the character being played, "" = none yet


func _ready() -> void:
	var file := ConfigFile.new()
	if fetch(file, _list_path()) == OK:
		characters = file.get_value("characters", "all", {})
		current = file.get_value("characters", "current", "")
		if file.get_value("characters", "version", 1) < 2:
			for id: String in characters:
				characters[id]["class"] = OLD_CLASSES.get(characters[id]["class"], characters[id]["class"])
			save_list()
	else:
		_adopt_old_save()
	if not characters.has(current):
		current = "" if characters.is_empty() else characters.keys()[0]


func is_second() -> bool:
	return "--second" in OS.get_cmdline_user_args()


func _start() -> String:
	return "user://" + ("second_" if is_second() else "")


func _list_path() -> String:
	return _start() + "characters.cfg"


## Settings and the book of legends belong to the player, everything else to the character.
func path(file: String) -> String:
	if file in ["settings.cfg", "legends.cfg"]:
		return _start() + file
	return "%scharacters/%s/%s" % [_start(), current if current != "" else "none", file]


# --- Files ---
# All saves go through these two, so a crash in the middle of writing never costs more than the last moment.

## Writes a new file next to the old one, and only then lets it take its place. The one before stays as .bak.
func store(file: ConfigFile, where: String) -> Error:
	var error := file.save(where + ".new")
	if error != OK:
		push_warning("Could not save %s" % where)
		return error
	if FileAccess.file_exists(where):
		if FileAccess.file_exists(where + ".bak"):
			DirAccess.remove_absolute(where + ".bak")
		DirAccess.rename_absolute(where, where + ".bak")
	if FileAccess.file_exists(where):   # something holds the old file: write over it
		return file.save(where)
	return DirAccess.rename_absolute(where + ".new", where)


## Reads a file, or the one before it when it is broken or missing.
func fetch(file: ConfigFile, where: String) -> Error:
	if FileAccess.file_exists(where):
		if file.load(where) == OK and not file.get_sections().is_empty():
			return OK
		push_warning("%s is broken, taking the one before" % where)
		DirAccess.copy_absolute(where, where + ".broken")
	file.clear()
	return file.load(where + ".bak") if FileAccess.file_exists(where + ".bak") else ERR_FILE_NOT_FOUND


func save_list() -> void:
	var file := ConfigFile.new()
	file.set_value("characters", "version", 2)
	file.set_value("characters", "all", characters)
	file.set_value("characters", "current", current)
	store(file, _list_path())


## The save from before there were characters becomes the first one. The old files stay.
func _adopt_old_save() -> void:
	var files := ["progress.cfg", "gear.cfg", "gems.cfg", "ability_bar.cfg"].filter(
			func(file: String) -> bool: return FileAccess.file_exists(_start() + file))
	if files.is_empty():
		return
	current = "1"
	DirAccess.make_dir_recursive_absolute(path("").trim_suffix("/"))
	for file: String in files:
		DirAccess.copy_absolute(_start() + file, path(file))
	var level := 1
	var progress := ConfigFile.new()
	if fetch(progress, path("progress.cfg")) == OK:
		level = progress.get_value("hero", "level", 1)
	characters[current] = {"name": "Exile", "class": "sorceress", "level": level}
	save_list()


func info() -> Dictionary:
	return characters.get(current, {"name": "Nobody", "class": "sorceress", "level": 1})


func start_weapon() -> String:
	return Tuning.classes[info()["class"]].weapon


func title_of(id: String) -> String:
	var one: Dictionary = characters[id]
	return "%s   level %d %s" % [one.name, one.level, Tuning.classes[one["class"]].name]


## What a character holds in his hands, also when he is not played right now.
func weapon_of(id: String) -> String:
	var usual: String = Tuning.classes[characters[id]["class"]].weapon
	var file := ConfigFile.new()
	if _peek(file, id, "gear.cfg"):
		var worn: Dictionary = file.get_value("gear", "worn", {})
		return worn.get("weapon", {}).get("type", usual)
	return usual


## The deepest map and the difficulty of a character.
func news_of(id: String) -> Dictionary:
	var file := ConfigFile.new()
	_peek(file, id, "progress.cfg")
	return {"depth": int(file.get_value("hero", "depth", 0)), "tier": int(file.get_value("hero", "tier", 0))}


func _peek(file: ConfigFile, id: String, which: String) -> bool:
	var where := "%scharacters/%s/%s" % [_start(), id, which]
	return FileAccess.file_exists(where) and file.load(where) == OK


func create(hero_name: String, hero_class: String) -> void:
	var id := 1
	while characters.has(str(id)) or DirAccess.dir_exists_absolute("%scharacters/%d" % [_start(), id]):
		id += 1
	characters[str(id)] = {"name": hero_name, "class": hero_class, "level": 1}
	choose(str(id))


## Switches to a character: everything of the old one is left, everything of the new one loaded.
func choose(id: String) -> void:
	Progress.save_now()
	current = id
	DirAccess.make_dir_recursive_absolute(path("").trim_suffix("/"))
	save_list()
	Progress.load_character()
	Gear.load_character()
	Gems.load_character()
	Skills.load_character()
	Passives.load_character()


func delete(id: String) -> void:
	var folder := "%scharacters/%s" % [_start(), id]
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder + "/" + file)
	DirAccess.remove_absolute(folder)
	characters.erase(id)
	if current == id:
		if characters.is_empty():
			current = ""
			save_list()
		else:
			choose(characters.keys()[0])
	else:
		save_list()


func note_level(level: int) -> void:
	if characters.has(current) and characters[current].level != level:
		characters[current].level = level
		save_list()
