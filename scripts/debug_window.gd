extends Control
## The test page (F1): make strong characters, change the level, drop loot, jump around the map.
## Only when the game runs from its source files (play.bat), never in a release. See allowed().

const Hero := preload("res://scripts/hero.gd")
const Loot := preload("res://scripts/loot.gd")
const SkillList := preload("res://scripts/skill_list.gd")
const GOLD := Color(1.0, 0.80, 0.36)
const GREY := Color(0.65, 0.64, 0.70)
const LEVELS := [1, 10, 20, 30, 40, 50, 60]
const ORB_NAMES := {"minor": "Minor", "major": "Major", "perfect": "Perfect"}

var close: Callable
static var _new_level := 60     # of new test characters
static var _loot_level := 0     # 0 = the level of the hero
static var _news := ""


static func allowed() -> bool:
	return OS.has_feature("editor")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()


func _build() -> void:
	for old in get_children():
		remove_child(old)
		old.queue_free()
	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.07, 0.08, 0.10, 0.95)
	box.border_color = Color(0.35, 0.65, 0.55)
	box.set_border_width_all(2)
	box.set_corner_radius_all(9)
	box.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", box)
	panel.position = Vector2(40, 40)
	add_child(panel)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	panel.add_child(list)
	_text(list, "Test page", 28, Color(0.65, 1.0, 0.85))
	_text(list, _news if _news != "" else "Only for testing. It is not in the released game.", 17, GOLD if _news != "" else GREY)

	_text(list, "New test character      (replaces the last test character of that class)", 18, GOLD)
	var row := _row(list)
	for level: int in LEVELS:
		_button(row, "Level %d" % level, func() -> void: _new_level = level, _new_level == level)
	row = _row(list)
	for id: String in Tuning.classes:
		_button(row, Tuning.classes[id].name, _make_character.bind(id)).disabled = Net.online
	_button(row, "Delete all test characters", _delete_tests).disabled = Net.online

	_text(list, "This character      level %d,  %d skill points left" % [Progress.level, Passives.points_left()], 18, GOLD)
	row = _row(list)
	for step: int in [-10, -1, 1, 10]:
		_button(row, "%+d level" % step if absi(step) == 1 else "%+d levels" % step, _set_level.bind(Progress.level + step))
	_button(row, "Level %d" % Tuning.max_level, _set_level.bind(Tuning.max_level))
	_button(row, "+10 star levels", func() -> void:
		Progress.stars += 10
		Progress._save())
	_button(row, "Shrine gift", func() -> void: Triggers.give_gift(randi() % 6, Tuning.shrine_time))
	row = _row(list)
	_button(row, "Good gear", _good_gear)
	_button(row, "All skills ready, full health", _refill)
	_button(row, "Spend points at random", _spend_points)
	_button(row, "Reset skill tree", Passives.start_over)
	_button(row, "Cannot die: " + ("ON" if Hero.cannot_die else "off"), func() -> void: Hero.cannot_die = not Hero.cannot_die, Hero.cannot_die)

	var level := _level_of_loot()
	_text(list, "Drop loot      item level %d, best tier T%d" % [level, Gear.best_tier(level)], 18, GOLD)
	row = _row(list)
	_button(row, "My level", func() -> void: _loot_level = 0, _loot_level == 0)
	for other: int in [10, 20, 30, 40, 50, 60, 70, 80]:
		_button(row, str(other), func() -> void: _loot_level = other, _loot_level == other)
	row = _row(list)
	_button(row, "Random item", func() -> void: _drop([Gear.make(Gear.SLOTS.pick_random(), randi_range(0, 2), level)]))
	_button(row, "Rare for every slot", func() -> void: _drop(Gear.SLOTS.map(func(slot: String) -> Dictionary: return _rare(slot, level))))
	_button(row, "Rare weapon", func() -> void: _drop([_rare("weapon", level)]))
	_button(row, "Boss loot", func() -> void: _drop(Gems.boss_drops(level)))
	_button(row, "10 shards", func() -> void: _drop([_thing("shards", "", 1, 10)]))
	_button(row, "100 shards", func() -> void: _drop([_thing("shards", "", 1, 100)]))
	row = _row(list)
	_button(row, "Raw skill gem", func() -> void: _drop([Gems._raw_skill(level)]))
	_button(row, "Raw support gem", func() -> void: _drop([Gems._raw_support(level)]))
	_button(row, "Raw support gem T%d" % Gear.best_tier(level), func() -> void: _drop([_thing("raw_support", "", Gear.best_tier(level))]))
	for id: String in Tuning.orbs:
		_button(row, ORB_NAMES[id] + " orb", func() -> void: _drop([_thing("orb", id, 1)]))

	row = _row(list)
	var own: String = Save.info()["class"]
	_button(row, "Random legendary", func() -> void: _drop([Gear.any_legendary(level)]))
	_button(row, "All legendaries of the %s" % Tuning.classes[own].name, func() -> void: _drop(_legendaries(own, level)))
	_button(row, "All legendaries for everybody", func() -> void: _drop(_legendaries("", level)))

	row = _row(list)
	for id: String in Gems.Relics.TOOLS:
		_button(row, "5 " + Gems.Relics.TOOLS[id].name + "s", func() -> void: _drop([Gems.Relics.tool(id, 5)]))
	_button(row, "Jewel", func() -> void: _drop([Gems.Relics.make_jewel(level)]))
	_button(row, "5 jewels T%d" % Gear.best_tier(level), func() -> void: _drop(range(5).map(func(_i: int) -> Dictionary: return Gems.Relics.make_jewel(level, Gear.best_tier(level)))))

	_text(list, "Map" + ("      only the host can do this" if Net.is_client() else ""), 18, GOLD)
	row = _row(list)
	_button(row, "New map", _new_map)
	_button(row, "Hideout", _hideout)
	_button(row, "Go to the boss", _go_to_boss)
	_button(row, "Go to the next event", _go_to_event)
	_button(row, "Kill all but the boss", _kill_monsters)
	_button(row, "Kill the boss", _kill_boss)
	for button: Button in row.get_children():
		if Net.is_client() and not button.text.begins_with("Go"):
			button.disabled = true
	row = _row(list)
	_text(row, "Deepest endgame map: %d" % Progress.depth, 17, GREY)
	for step: int in [-1, 1, 10]:
		_button(row, "%+d" % step, func() -> void:
			Progress.depth = maxi(Progress.depth + step, 1)
			Progress._save())
	_button(row, "Close  (F1)", func() -> void: close.call())


# --- Characters ---

func _make_character(id: String) -> void:
	for old: String in Save.characters.keys():
		if Save.characters[old].get("test", false) and Save.characters[old]["class"] == id:
			Save.delete(old)
	Save.create("Test " + Tuning.classes[id].name, id)
	Save.characters[Save.current].test = true
	Save.choose(Save.current)   # once more: now with its own book of legends
	Progress.level = _new_level
	Progress._save()
	_good_gear()
	_give_skills()
	_news = "You play a new level %d %s. The skill tree is empty, press P." % [_new_level, Tuning.classes[id].name]
	Net.next_map()


func _delete_tests() -> void:
	var gone := 0
	var left: Array = Save.characters.keys().filter(func(id: String) -> bool: return not Save.characters[id].get("test", false))
	if left.is_empty():
		_news = "There is no other character to play. Nothing deleted."
		return
	var was_test: bool = Save.info().get("test", false)
	if was_test:
		Save.choose(left[0])
	for id: String in Save.characters.keys():
		if Save.characters[id].get("test", false):
			Save.delete(id)
			gone += 1
	_news = "Deleted %d test characters" % gone
	if was_test:
		Net.next_map()


func _set_level(level: int) -> void:
	Progress.level = clampi(level, 1, Tuning.max_level)
	Progress.xp = 0.0
	Progress._save()
	Progress.changed.emit()
	_news = "You are level %d. Monsters follow in the next map." % Progress.level
	if Passives.points_left() < 0:
		Passives.start_over()
		_news += " The skill tree was reset."
	_refill()


## The best of a few rare items for every slot. What was worn is replaced.
func _good_gear() -> void:
	var item_level := maxi(Progress.level, 1)
	for slot: String in Gear.SLOTS:
		var best := {}
		var most := -1.0
		for i in 8:
			var item := _rare(slot, item_level)
			var worth := 0.0
			for roll: Dictionary in item.stats:
				worth += {"spell": 2.0, "health": 1.5, "health_percent": 1.5, "weapon_percent": 2.0, "phys": 1.2}.get(roll.id, 0.4) * (8 - roll.tier)
			if worth > most:
				most = worth
				best = item
		Gear.worn[slot] = best
	Gear._save()
	Gems.changed.emit()
	_refill()
	_news = "You wear new gear"


## Up to five skills of the class, with three supports each.
func _give_skills() -> void:
	var tier := Gear.best_tier(Progress.level)
	var picked: Array[String] = []
	for role: String in ["area", "single", "move", "buff", "area", "single"]:
		for id: String in SkillList.SKILLS:
			var skill: Dictionary = SkillList.SKILLS[id]
			if picked.size() < Gems.SKILL_SLOTS and Skills.made_for(id, Save.start_weapon()) and skill.role == role and not picked.has(id):
				picked.append(id)
				break
	for i in picked.size():
		var fits: Array = SkillList.SKILLS[picked[i]].supports.filter(func(id: String) -> bool: return tier <= Tuning.supports[id].from)
		var supports := ["", "", ""]
		var tiers := [0, 0, 0]
		for k in mini(fits.size(), 3):
			supports[k] = fits[k]
			tiers[k] = tier
		Gems.skill_slots[i] = {"id": picked[i], "level": clampi(Gems._raw_skill(Progress.level).level, 1, Gems.MAX_LEVEL), "supports": supports, "tiers": tiers}
	Gems._choose_any()
	Gems.save_bag()


func _spend_points() -> void:
	var ids: Array = Passives.nodes.keys()
	ids.shuffle()
	for id: String in ids:
		if Passives.points_left() <= 0:
			break
		Passives.take(id)
	_news = "Skill points spent at random"


func _refill() -> void:
	Skills.waits = {}
	var hero: Node3D = Net.local_hero
	if hero.is_dead():
		return
	hero.health = hero.max_health()
	hero.mana = hero.max_mana()


# --- Loot ---

func _level_of_loot() -> int:
	return _loot_level if _loot_level > 0 else Progress.level


func _legendaries(id: String, level: int) -> Array:
	return Gear.Legendaries.of_class(id).map(func(one: String) -> Dictionary: return Gear.make_legendary(one, level))


func _rare(slot: String, level: int) -> Dictionary:
	return Gear.make(slot, 2, level, Save.start_weapon() if slot == "weapon" else "")


func _thing(kind: String, id: String, level: int, count := 1) -> Dictionary:
	return {"kind": kind, "id": id, "level": level, "count": count}


## Around the hero, never behind a wall.
func _drop(items: Array) -> void:
	var hero: Node3D = Net.local_hero
	var turn := randf() * TAU
	for i in items.size():
		var loot := Loot.new()
		loot.item = items[i]
		var way := Vector3.FORWARD.rotated(Vector3.UP, turn + TAU * i / items.size())
		var from := hero.global_position + Vector3.UP * 0.6
		var far := 2.6
		var hit := hero.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way * 3.2, 1))
		if not hit.is_empty():
			far = maxf(from.distance_to(hit.position) - 0.6, 0.0)
		loot.position = hero.global_position + way * far
		hero.get_parent().add_child(loot)
	_news = "Dropped: " + (Gems.item_name(items[0]) if items.size() == 1 else "%d things" % items.size())


# --- Map ---

func _new_map() -> void:
	_news = ""
	if Progress.level < Tuning.max_level:
		Net.next_map()
	else:
		var offer: Dictionary = Net.offer(Progress.depth, randi() % 3)
		Net._travel({"place": "map", "depth": Progress.depth, "mods": offer.mods}, randi(), Progress.depth)


func _hideout() -> void:
	Net.go_home()


func _go_to_boss() -> void:
	var bosses := get_tree().get_nodes_in_group("boss")
	if bosses.is_empty():
		_news = "There is no boss here"
	else:
		_jump(bosses[0].global_position, 9.0)


func _go_to_event() -> void:
	for event: Node3D in Net.events.values():
		if is_instance_valid(event) and event.state == "waiting":
			_jump(event.spot(), 4.0)
			return
	_news = "No event is left in this map"


## Next to a place, on the side where the way comes from.
func _jump(goal: Vector3, gap: float) -> void:
	var map: Node3D = Net.world.get_map()
	var hero: Node3D = Net.local_hero
	var way: Vector3 = map.next_step(goal, map.path[0]) - goal
	way.y = 0.0
	hero.global_position = goal + way.normalized() * gap
	hero.velocity = Vector3.ZERO
	hero.reset_physics_interpolation()
	close.call_deferred()


func _kill_monsters() -> void:
	var count := 0
	for monster: Node3D in get_tree().get_nodes_in_group("enemies"):
		if not monster.is_in_group("boss") and not Net.at_home():
			monster._die(Vector3.ZERO)
			count += 1
	_news = "%d monsters killed" % count


func _kill_boss() -> void:
	for boss: Node3D in get_tree().get_nodes_in_group("boss"):
		boss.wake()
		boss.take_hit(1e12, Vector3.ZERO)
	close.call_deferred()


# --- Parts ---

func _row(list: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	list.add_child(row)
	return row


## Every button shows the page again afterwards, with the new numbers.
func _button(row: Control, text: String, action: Callable, lit := false) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = 36
	button.add_theme_font_size_override("font_size", 17)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var box := StyleBoxFlat.new()
		var color := Color(0.16, 0.42, 0.34) if lit else Color(0.15, 0.18, 0.23)
		box.bg_color = color.lightened(0.14) if state == "hover" else (color.darkened(0.5) if state == "disabled" else color)
		box.set_corner_radius_all(5)
		box.content_margin_left = 12
		box.content_margin_right = 12
		button.add_theme_stylebox_override(state, box)
	button.pressed.connect(func() -> void:
		_news = ""
		action.call()
		_build.call_deferred())
	row.add_child(button)
	return button


func _text(list: Control, text: String, font_size: int, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	list.add_child(label)
