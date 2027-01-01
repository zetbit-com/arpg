extends Node
## The hero's level, experience. The skill tree gives one point for each level (passives.gd). Saved between games.

signal leveled_up
signal changed
signal star_up

const SAVE_FILE := "progress.cfg"

var level := 1
var xp := 0.0            # counted in kills
var depth := 1           # the deepest endgame map that is open
var tier := 0            # how hard the player wants it, see Tuning.tiers
var stars := 0           # levels after the highest one, without end
var star_points := {}    # what they are used for: name in Tuning.stars -> points
var _dirty := false
var _wait := 0.0
var offers := 0          # counts opened maps, so the map device shows new ones after each


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_character()


func load_character() -> void:
	_dirty = false
	level = 1
	xp = 0.0
	depth = 1
	stars = 0
	star_points = {}
	tier = 0
	offers = randi()
	var file := ConfigFile.new()
	if Save.fetch(file, Save.path(SAVE_FILE)) == OK:
		level = file.get_value("hero", "level", 1)
		xp = file.get_value("hero", "xp", 0.0)
		depth = file.get_value("hero", "depth", 1)
		stars = file.get_value("hero", "stars", 0)
		tier = clampi(file.get_value("hero", "tier", 0), 0, Tuning.tiers.size() - 1)
		star_points = file.get_value("hero", "star_points", {})
		offers = file.get_value("hero", "offers", offers)


func _save() -> void:
	_dirty = false
	_wait = 3.0
	var file := ConfigFile.new()
	file.set_value("hero", "level", level)
	file.set_value("hero", "xp", xp)
	file.set_value("hero", "depth", depth)
	file.set_value("hero", "offers", offers)
	file.set_value("hero", "stars", stars)
	file.set_value("hero", "tier", tier)
	file.set_value("hero", "star_points", star_points)
	Save.store(file, Save.path(SAVE_FILE))
	Save.note_level(level)


## Experience comes many times in a second, so it is written only every few seconds.
func _process(delta: float) -> void:
	_wait -= delta
	if _dirty and _wait <= 0.0:
		save_now()


func save_now() -> void:
	if _dirty and Save.characters.has(Save.current):
		_save()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_EXIT_TREE, NOTIFICATION_CRASH]:
		save_now()


func needed() -> float:
	if level >= Tuning.max_level:
		return Tuning.at_level(Tuning.kills_for_level, level) * Tuning.star_first * (1.0 + Tuning.star_growth * stars)
	return Tuning.at_level(Tuning.kills_for_level, level)


func gain_kill(worth := 1.0) -> void:
	xp += worth
	_dirty = true
	if level >= Tuning.max_level:
		while xp >= needed():
			xp -= needed()
			stars += 1
			_save()
			star_up.emit()
		changed.emit()
		return
	while level < Tuning.max_level and xp >= needed():
		xp -= needed()
		level += 1
		if level >= Tuning.max_level:
			xp = 0.0
		_save()
		leveled_up.emit()
	changed.emit()


## The boss of an endgame map is dead.
func finished_depth(done: int) -> void:
	if level >= Tuning.max_level and done >= depth:
		depth = done + 1
		_save()
		Gems.message.emit("Depth %d is open!" % depth)


func choose_tier(which: int) -> void:
	tier = clampi(which, 0, Tuning.tiers.size() - 1)
	_save()


# --- Star levels ---

func stars_left() -> int:
	var used := 0
	for points: int in star_points.values():
		used += points
	return stars - used


func spend_stars(id: String, count: int) -> void:
	var have: int = star_points.get(id, 0)
	count = mini(count, stars_left())
	if Tuning.stars[id].has("most"):
		count = mini(count, Tuning.stars[id].most - have)
	if count > 0:
		star_points[id] = have + count
		_save()


func take_stars_back() -> void:
	star_points = {}
	_save()


func star_total(stat: String) -> float:
	if level < Tuning.max_level:
		return 0.0
	var sum := 0.0
	for id: String in star_points:
		sum += star_points[id] * Tuning.stars.get(id, {}).get("gives", {}).get(stat, 0.0)
	return sum


func next_offers() -> void:
	offers += 1
	_save()


func start_over() -> void:
	level = 1
	xp = 0.0
	depth = 1
	stars = 0
	star_points = {}
	_save()
	changed.emit()
