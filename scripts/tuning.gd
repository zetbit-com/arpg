extends Node
## All numbers of the game. They are NOT here: the values and what they mean are in config/game.cfg,
## and config/changes.cfg has what the owner changed with the settings tool (F2 in the game, or settings.bat). It wins.
## A new number needs a line in config/game.cfg and its variable with the type here.

signal changed

const GAME := "res://config/game.cfg"
const CHANGES := "res://config/changes.cfg"

var sections := {}     # name of the section -> [names of the numbers]
var notes := {}        # number -> what it means
var changes := {}      # "skills/fireball/damage" -> the new value
var _first := {}       # the values of game.cfg
var _seen := ""         # the text of changes.cfg when it was read
var _look_left := 1.0

# Hero
var hero_health: float
var hero_mana: float
var hero_health_per_level: float
var hero_mana_per_level: float
var hero_damage_per_level: float
var classes: Dictionary
var start_weapon_damage: int
var pickup_range: float
var drop_take_back: float
var respawn_back: float
var respawn_safe: float
var portal_range: float
var portal_pause: float
var chest_range: float
var roll_distance: float
var roll_time: float
var roll_pause: float
var hero_speed: float
var hero_acceleration: float
var basic_damage_per_level: float
var attack_move_factor: float
var attack_click_memory: float
var danger_health: float

# Levels
var max_level: int
var kills_for_level: Array
var armour_base: float
var armour_per_level: float
var strength_life: float
var intelligence_mana: float
var dexterity_accuracy: float
var accuracy_crit: float
var most_resistance: float
var most_evade: float
var element_damage: float
var shield_wait: float
var shield_recharge: float
var recoup_time: float
var leech_most: float
var mana_regen_part: float
var mana_regen: float

# Difficulty
var tiers: Array
var easy_health: float
var easy_damage: float

# Loot: how much drops
var weapon_drop_same: float
var gem_level_every: float
var gems_support_per_map: float
var gems_skill_per_map: float
var orb_per_map: float
var map_worth: float
var relic_jewels: float
var relic_chisels: float
var relic_blood: float
var relic_eyes: float
var legendary_from: int
var legendary_per_map: float
var boss_legendary_chance: float
var legendary_own_class: float
var gear_per_map: float
var gain_arrow_from: float
var gain_life_weight: float
var gain_basic_weight: float
var gear_rare_chance: float
var gear_normal_until: int
var gear_normal_chance: float
var shards_per_map: float
var depth_luck: float
var boss_gear: int
var boss_rare_chance: float
var boss_shards: int
var boss_gem_chance: float
var event_luck: float
var chest_golden_chance: float
var chest_gear_chance: float
var chest_gem_chance: float
var chest_extra_shard: float

# Loot: gear and its stats
var worst_tier_below: int
var gear_base: Dictionary
var gear_base_growth: Dictionary
var defence_base: Dictionary
var defence_size: Dictionary
var defence_both: float
var defence_own: float
var tier_from_level: Dictionary
var best_tier_chance: Array
var tier_one_chance: float
var next_tier_share: float
var gear_stats: Dictionary

# Loot: crafting and special things
var start_sockets: int
var most_sockets: int
var orbs: Dictionary
var gem_level_most: int
var blood_part: float
var legend_cost: int
var gamble: Array
var walk_step: float
var break_shards: Array

# Gems and supports
var damage_per_gem_level: float
var mana_per_gem_level: float
var supports: Dictionary
var support_heavy_slower: float
var support_focus_size: float
var support_multi_slower: float
var support_extra_projectiles: int
var support_echo_delay: float
var support_storm_time: float
var snipe_window: float
var combo_time: float
var support_window_longer: float
var snipe_early: float
var snipe_burst: float
var snipe_burst_size: float
var support_supercrit_less: float
var snipe_shatter: float
var snipe_shatter_size: float
var support_chain_less: float
var support_infuse_less: float
var support_deepcuts_less: float
var support_swift_less: float
var support_considered_slower: float
var seals_most: int
var seal_time: float
var support_expose_time: float
var support_corrosion_most: int
var support_corrosion_time: float
var support_plague_size: float
var support_close_range: Array

# Skills
var basics: Dictionary
var skills: Dictionary
var buff_per_gem_level: float
var poison_time: float
var poison_most: int
var stun_time: float
var stun_primed: float
var broken_time: float
var broken_more: float
var blind_less: float
var rage_most: float
var rage_time: float
var charge_kills: int
var charge_most: int
var charge_life: float
var crit_damage: float
var crit_base: float
var minion_health: float
var minion_see: float
var heat_most: int
var infusion_most: int
var infusion_time: float
var mana_remnant: float
var cull_part: float
var low_life: float
var wither_more: float
var wither_most: int
var presence_size: float
var corpse_time: float
var sacrifice_life: float
var construct_life: float
var construct_most: int
var arrow_strike_damage: float
var arrow_strike_range: float
var melee_splash: float
var trigger_most: int
var frost_slow: float
var lightning_range: float
var lightning_jump_range: float
var comet_fall_time: float

# Potions
var potion_uses: float
var potion_health: float
var potion_mana: float
var potion_time: float
var potion_per_kill: float
var potion_per_second: float

# Monsters
var monster_health: Array
var monster_damage: Array
var monster_speed: float
var monster_attack_range: float
var monster_attack_reach: float
var monster_windup: float
var monster_rest: float
var monster_lunge_speed: float
var monster_wake_range: float
var monster_kinds: Dictionary
var magic_groups: Array
var rare_monsters: Array
var monster_ranks: Dictionary
var swift_speed: float
var sturdy_health: float
var savage_damage: float
var regenerating: float
var volatile_size: float
var charge_speed: float
var charge_time: float
var bomb_size: float
var caster_circle_size: float

# Bosses
var boss_health: Array
var boss_speed: float
var boss_strike_range: float
var boss_strike_reach: float
var boss_strike_damage: float
var boss_special_every: float
var boss_special_windup: float
var boss_charge_time: float
var boss_circle_size: float
var boss_circle_damage: float
var boss_orb_speed: float
var boss_orb_damage: float
var boss_worth_kills: float

# Maps and chests
var chests: Array
var map_width: float
var map_rocks: float
var first_pack_distance: float
var pack_spacing: Array
var pack_smallest: Array
var pack_biggest: Array

# Events in the maps
var events: Array
var event_first: float
var event_gap: float
var event_last: float
var event_monsters: Array
var event_elite_level: int
var event_worth: float
var event_range: float
var rift_length: float
var rift_time: float
var rift_wake: float
var circle_radius: float
var circle_wave_time: float
var cat_time: float
var cat_speed: float
var cat_area: float
var cat_levels: int
var cat_size: float
var cat_wave_time: float

# Shrines and kill streaks
var shrines: Array
var shrine_reach: float
var shrine_time: float
var streak_time: float
var streak_steps: Array
var streak_damage: int
var streak_speed: int
var streak_xp: float

# Endgame
var challenge_most: int
var challenge_xp: float
var challenge_tier_one: float
var portal_side: float
var tier_one_most: float
var curses_from: Dictionary
var map_curses: Dictionary

# Star levels
var star_first: float
var star_growth: float
var stars: Dictionary

# Skill tree
var tree_glass_damage: float
var tree_glass_health: float
var tree_skin_part: float
var tree_second_life_wait: float
var tree_potion_damage: float
var tree_potion_time: float
var tree_phantom_damage: float
var tree_phantom_time: float
var tree_dance_damage: float
var tree_twin_every: int
var tree_spark_damage: float
var tree_spark_range: float
var tree_shatter_damage: float
var tree_shatter_range: float
var tree_wildfire_damage: float
var tree_wildfire_range: float

# Ailments
var ailment_threshold: Dictionary
var ailment_fade: float
var ignite_time: float
var ignite_damage: float
var ignite_from_all: float
var chill_time: float
var freeze_time: float
var shock_time: float
var shock_more_damage: float
var boss_tough: float

# Playing together
var health_per_extra_player: float

# Look and feel
var hit_flash_time: float
var knockback_slowdown: float
var shake_strength: float
var shake_time: float
var number_size: float
var number_time: float

# Camera
var camera_height: float
var camera_distance: float
var camera_fov: float
var camera_ahead_up: float
var camera_ahead_down: float
var camera_ahead_side: float
var camera_ahead_speed: float
var camera_fight_range: float
var camera_follow_speed: float

# Sound
var sound_volume: float
var music_volume: float
var music_fade: float


## Like at_level, but it keeps growing the same way above the highest level.
func monster_at_level(table: Array, level: int) -> float:
	var last: float = table[table.size() - 1]
	return at_level(table, level) * pow(last / float(table[table.size() - 2]), maxi(level - max_level, 0) / 10.0)


## Easy to read: 950, 5k, 12.4k, 100k, 1.22M, 3B.
func short(number: float) -> String:
	var names := ["", "k", "M", "B", "T"]
	var step := 0
	while absf(number) >= 999.5 and step < names.size() - 1:
		number /= 1000.0
		step += 1
	if step == 0:
		return str(roundi(number))
	var digits := 2 if absf(number) < 9.995 else (1 if absf(number) < 99.95 else 0)
	return String.num(number, digits).trim_suffix(".0") + names[step]


## About how many normal monsters a map is worth at this level.
func map_kills(level: int) -> float:
	return at_level(kills_for_level, mini(level, max_level)) * map_worth


## Reads a table with values at level 1, 10, 20 ... 60.
func at_level(table: Array, level: int) -> float:
	var spot := level / 10.0 if level >= 10 else (level - 1) / 9.0
	var i := mini(int(spot), table.size() - 2)
	return lerpf(table[i], table[i + 1], clampf(spot - i, 0.0, 1.0))


# --- Reading and changing ---

func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	read_all()


func read_all() -> void:
	var file := ConfigFile.new()
	if file.load(GAME) != OK:
		push_error("config/game.cfg is missing or broken")
		return
	sections = {}
	for section in file.get_sections():
		sections[section] = Array(file.get_section_keys(section))
		for key: String in sections[section]:
			if not key in self:
				push_error("config/game.cfg has %s, but tuning.gd does not" % key)
				continue
			_first[key] = _copy(file.get_value(section, key))
			set(key, file.get_value(section, key))
	# The comments above a number explain it.
	var words := ""
	for line in FileAccess.get_file_as_string(GAME).split("\n"):
		if line.begins_with(";"):
			words += line.trim_prefix(";").strip_edges() + " "
		elif "=" in line and not line.begins_with(" "):
			notes[line.get_slice("=", 0)] = words.strip_edges()
			words = ""
		elif line.strip_edges() == "" or line.begins_with("["):
			words = ""
	changes = {}
	var mine := ConfigFile.new()
	if mine.load(CHANGES) == OK and mine.has_section("changes"):
		for path in mine.get_section_keys("changes"):
			if first(path) != null:
				changes[path] = mine.get_value("changes", path)
				_put(path, changes[path])
	_seen = _changes_text()


func _changes_text() -> String:
	return FileAccess.get_file_as_string(CHANGES) if FileAccess.file_exists(CHANGES) else ""


func _copy(value: Variant) -> Variant:
	return value.duplicate(true) if value is Array or value is Dictionary else value


## With the tool in another window the running game takes the new numbers at once.
func _process(delta: float) -> void:
	_look_left -= delta
	if _look_left > 0.0 or not OS.has_feature("editor"):
		return
	_look_left = 1.0
	if _changes_text() != _seen:
		read_all()
		changed.emit()


## The value from game.cfg, null = there is no such number.
func first(path: String) -> Variant:
	return _walk(_first.get(path.get_slice("/", 0)), path)


func now(path: String) -> Variant:
	return _walk(get(path.get_slice("/", 0)), path)


func _walk(value: Variant, path: String) -> Variant:
	for part in path.split("/").slice(1):
		var key: Variant = _key(value, part)
		if key == null:
			return null
		value = value[key]
	return value


## Keys can be numbers too, in a path everything is text.
func _key(holder: Variant, part: String) -> Variant:
	if holder is Array:
		return int(part) if part.is_valid_int() and int(part) < holder.size() else null
	if holder is Dictionary:
		for key: Variant in holder:
			if str(key) == part:
				return key
	return null


func _put(path: String, value: Variant) -> void:
	value = type_convert(value, typeof(first(path)))
	var cut := path.rfind("/")
	if cut < 0:
		set(path, value)
		return
	var holder: Variant = now(path.left(cut))
	holder[_key(holder, path.substr(cut + 1))] = value


func change(path: String, value: Variant) -> void:
	value = type_convert(value, typeof(first(path)))
	_put(path, value)
	if value == first(path):
		changes.erase(path)
	else:
		changes[path] = value
	_write()


func reset(path: String) -> void:
	change(path, first(path))


func reset_all() -> void:
	for path: String in changes.keys():
		_put(path, first(path))
	changes = {}
	_write()


func _write() -> void:
	var mine := ConfigFile.new()
	for path: String in changes:
		mine.set_value("changes", path, changes[path])
	if changes.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CHANGES))
	else:
		mine.save(CHANGES)
	_seen = _changes_text()
	changed.emit()
