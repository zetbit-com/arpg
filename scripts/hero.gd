extends CharacterBody3D
## The player: WASD to move, mouse to aim, space to roll,
## 1 and 2 to drink potions. Skills come from the ability bar (see skills.gd).

const CHEST_HEIGHT := 0.9
const Fireball := preload("res://scripts/fireball.gd")
const LightningRod := preload("res://scripts/lightning_rod.gd")
const Crystal := preload("res://scripts/crystal.gd")
const Zone := preload("res://scripts/zone.gd")
const FrostRing := preload("res://scripts/frost_ring.gd")
const Comet := preload("res://scripts/comet.gd")
const Lightning := preload("res://scripts/leaping_lightning.gd")
const AreaHit := preload("res://scripts/area_hit.gd")
const Minion := preload("res://scripts/minion.gd")
const Occult := preload("res://scripts/occult.gd")
const Gunner := preload("res://scripts/gunner.gd")
const Wild := preload("res://scripts/wild.gd")
const Sorcery := preload("res://scripts/sorcery.gd")
const Warrior := preload("res://scripts/warrior.gd")
const Duel := preload("res://scripts/duel.gd")
const Monk := preload("res://scripts/monk.gd")
const Druid := preload("res://scripts/druid.gd")
const Mine := preload("res://scripts/mine.gd")
const Banner := preload("res://scripts/banner.gd")
const SkillList := preload("res://scripts/skill_list.gd")
const Shapes := preload("res://scripts/shapes.gd")
const Effects := preload("res://scripts/effects.gd")
const HeroLooks := preload("res://scripts/hero_looks.gd")
const DamageNumber := preload("res://scripts/damage_number.gd")

var player := 0               # 0 = the own hero, otherwise the copy of another player
var _net := []                # the last news about a copy, see net_state
var health: float = max_health()
var shield: float = max_shield()    # energy shield: is hit before the life
var _shield_wait := 0.0
var _recoup := [0.0, 0.0]            # life and mana that still come back
var mana: float = max_mana()
var health_potions: float = Tuning.potion_uses   # 1.5 = one ready, the next half full
var mana_potions: float = Tuning.potion_uses
var no_mana_left := 0.0       # above 0 while the mana bar should flash
var _healing := 0.0           # health still to come from a potion
var _mana_coming := 0.0

var _aim := Vector3.FORWARD
var _aim_spot := Vector3.ZERO  # the place on the ground under the mouse
var _model: Node3D
var _looks: Node3D            # the body, see hero_looks.gd
var _arms: Array[Node3D] = []   # they hold the sword and the staff
var _staff_rig: Node3D
var _hand_tween: Tween
var _hand_glow: MeshInstance3D
var _class := ""
var _sword_pivot: Node3D
var _sword_look: Node3D
var _staff_look: Node3D
var _swing := {}               # the melee attack that is landing
var _dash := {}               # the movement skill in the air: stats, from, to, left
var _hop_left := 0.0           # how long the body still flies, and how high
var _hop_time := 1.0
var _hop_high := 0.0
var _buff_ring: MeshInstance3D
var _slash: MeshInstance3D
var _slash_material: StandardMaterial3D
var _attack_left := 0.0       # time until the next swing is allowed
var _windup_left := -1.0      # time until the current swing lands, -1 = none
var _step := 0                # three hits in a row
var _step_skill := ""
var _step_at := -10000
var _shots := 0
var _walk_free := 0.0         # how fast he walks during a skill that lets him
var _way_walked := 0.0
var _spin_left := 0.0
var _flick := {}
var gunner: Node
var wild: Node
var magic: Node
var warrior: Node
var druid: Node
var monk: Node
var duel: Node
var moved_at := 0            # the last roll or jump
var occult: Node             # only the own hero has it
var _all_walked := 0.0
var _volt_at := 0.0
var _shape_kind := ""
var _shape_left := 0.0
var _shape_look: Node3D
var _weapon_shown := "staff"
var _draw := {}               # Snipe: the bow is being drawn
var _draw_ring: MeshInstance3D
# One entry per ability bar slot:
var _click_left: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]   # remembers a press made slightly too early
var _held: Array[bool] = [false, false, false, false, false]
var _press_order: Array[int] = [0, 1, 2, 3, 4]              # newest press has the highest number
var _presses := 5
var _swing_side := 1.0
var _swing_tween: Tween
var _roll_left := 0.0         # time left in the current roll
var _roll_pause_left := 0.0
var _roll_press_left := 0.0   # remembers space pressed slightly too early
var _roll_way := Vector3.FORWARD
var _body_material: StandardMaterial3D
var _hurt_tween: Tween
var _last_print := Vector3.INF
var _left_foot := false
var _second_life_at := 0      # when Second Life works again
var _safe_left := 0.0         # no damage for a moment after coming back to life
var wants_to_leave := 0      # pressed F at a portal: 1 = the normal one, 2 = the red one
var streak := 0               # kills in a row
var best_streak := 0       # in this map, shown when it is complete
var map_kills := 0
var streak_left := 0.0
var _beat := 0.0
var _walked := 0.0
static var cannot_die := false   # from the test page (F1)
var _took_at := -10000        # when F last picked something up


func _ready() -> void:
	if player == 0:
		occult = Occult.new()
		occult.hero = self
		add_child(occult)
		gunner = Gunner.new()
		gunner.hero = self
		add_child(gunner)
		wild = Wild.new()
		wild.hero = self
		add_child(wild)
		magic = Sorcery.new()
		magic.hero = self
		add_child(magic)
		warrior = Warrior.new()
		warrior.hero = self
		add_child(warrior)
		druid = Druid.new()
		druid.hero = self
		add_child(druid)
		monk = Monk.new()
		monk.hero = self
		add_child(monk)
		duel = Duel.new()
		duel.hero = self
		add_child(duel)
	collision_layer = 2
	collision_mask = 1 | 4
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	_build_body()
	if player != 0:
		_become_copy()
		return
	Progress.leveled_up.connect(_on_level_up)
	Progress.star_up.connect(_on_star)


func _unhandled_input(event: InputEvent) -> void:
	if Net.menu_open in ["menu", "start"]:
		return
	var slot: int = Skills.slot_of(event)
	if slot >= 0 and event.is_pressed() and not event.is_echo():
		_click_left[slot] = Tuning.attack_click_memory
		_held[slot] = true
		_press_order[slot] = _presses
		_presses += 1
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_SPACE: _roll_press_left = 0.2
			KEY_1: _drink_health()
			KEY_2: _drink_mana()
			KEY_F: _pick_up()
			KEY_T:
				if not is_dead():
					Net.call_home(_before_wall(global_position, _aim * 2.4))


func _physics_process(delta: float) -> void:
	_leave_prints()
	if _shape_kind != "":
		_shape_left -= delta
		if _shape_left <= 0.0 or is_dead():
			_take_shape("", 0.0)
	if player != 0:
		_follow_news(delta)
		return
	if is_dead():
		return
	_safe_left -= delta
	_model.visible = _safe_left <= 0.0 or fmod(_safe_left, 0.24) < 0.17   # blinks while safe
	_recover(delta)
	_show_buffs(delta)
	_all_walked += get_real_velocity().length() * delta
	if not _flick.is_empty():
		_flicker(delta)
	if _spin_left > 0.0:
		_spin_left -= delta
		_model.rotation.y += delta * 26.0
	_attack_left -= delta
	for slot in _held.size():
		_click_left[slot] -= delta
		_held[slot] = _held[slot] and Skills.is_down(slot)
	_roll_press_left -= delta
	_roll_pause_left -= delta
	if not _dash.is_empty():
		_fly(delta)
		return
	if _roll_left <= 0.0 and _roll_press_left > 0.0 and _roll_pause_left <= 0.0:
		_start_roll()
	if _roll_left > 0.0:
		_roll(delta)
		return
	_move(delta)

	if not _draw.is_empty():
		if Net.menu_open != "":
			_stop_drawing()
		else:
			_keep_drawing(delta)
		return
	if _attack_left <= 0.0:
		_update_aim()
		if Net.menu_open == "":
			_use_skills()

	if _windup_left >= 0.0:
		_windup_left -= delta
		if _windup_left < 0.0:
			_land_attack()


# --- Stats, with gear counted in ---

func max_health() -> float:
	if player != 0:
		return _net[3] if not _net.is_empty() else 1.0
	var base: float = Tuning.hero_health + Tuning.hero_health_per_level * (Progress.level - 1)
	var most: float = (base + Gear.total("health") + Gear.total("strength") * Tuning.strength_life) * (1.0 + Gear.total("health_percent") / 100.0)
	return roundf(most * (1.0 - Tuning.tree_glass_health if Passives.has("sorceress_glass") else 1.0) * (1.0 - Gear.total("frail") / 100.0))


func max_mana() -> float:
	return roundf((Tuning.hero_mana + Tuning.hero_mana_per_level * (Progress.level - 1) + Gear.total("mana") + Gear.total("intelligence") * Tuning.intelligence_mana) * (1.0 + Gear.total("mana_percent") / 100.0))


func max_shield() -> float:
	return roundf(Gear.total("shield")) if player == 0 else 0.0


## The chance in percent that a hit misses the hero.
func evades() -> float:
	var evasion := Gear.total("evasion")
	return clampf(100.0 * evasion / (evasion + Tuning.armour_base + Tuning.armour_per_level * Progress.level) + Gear.total("dodge"), 0.0, Tuning.most_evade)


## The part of the damage that armour blocks, 0.25 = 25%.
func blocked() -> float:
	var armour := Gear.total("armour")
	return armour / (armour + Tuning.armour_base + Tuning.armour_per_level * Progress.level)


## Damage of the free basic attack.
func basic_damage() -> float:
	var percent: float = Tuning.basics[Gear.weapon_type()].damage
	percent *= 1.0 + Tuning.basic_damage_per_level * (Progress.level - 1)
	return Gear.weapon_damage() * percent * Gems.increases(Skills.TAGS[Skills.basic()], "") * Passives.damage_factor(false)


func basic_time() -> float:
	return Tuning.basics[Gear.weapon_type()].time / (1.0 + Gear.total("cast_speed" if Gear.weapon_type() in Gear.CASTER else "attack_speed") / 100.0)


func aim() -> Vector3:
	return _aim


func heal(amount: float) -> void:
	if not is_dead():
		health = minf(health + amount, max_health())


func walk_speed() -> float:
	return Tuning.hero_speed * (1.0 + Gear.total("move_speed") / 100.0)


# --- Playing together ---

## What the others need to know about the own hero, many times a second.
func net_state() -> Array:
	return [global_position, _model.rotation.y, health, max_health(), Gear.weapon_type(), Progress.level, Save.info().name, Save.info()["class"], wants_to_leave]


func hero_name() -> String:
	return _net[6] if not _net.is_empty() else str(Save.info().name)


func apply_state(state: Array) -> void:
	var was_dead := is_dead()
	var old_level: int = _net[5] if not _net.is_empty() else -1
	_net = state
	wants_to_leave = state[8]
	health = state[2]
	_wear_class(state[7])
	_hold(state[4])
	if old_level != state[5]:
		$Name.text = "%s, level %d" % [state[6], state[5]]
	if was_dead != is_dead():
		_model.rotation.x = PI / 2.0 if is_dead() else 0.0
		collision_layer = 0 if is_dead() else 2


func _become_copy() -> void:
	set_process_unhandled_input(false)
	collision_mask = 0
	var label := Label3D.new()
	label.name = "Name"
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = 44
	label.outline_size = 14
	label.pixel_size = 0.007
	label.modulate = Color(0.6, 1.0, 0.65)
	label.position.y = 2.7
	add_child(label)


func _follow_news(delta: float) -> void:
	if _net.is_empty():
		return
	var spot: Vector3 = _net[0]
	if global_position.distance_to(spot) > 6.0:
		global_position = spot
		reset_physics_interpolation()
	velocity = (spot - global_position) * 10.0
	_hop(delta)
	global_position = global_position.lerp(spot, 1.0 - exp(-18.0 * delta))
	if _windup_left >= 0.0:
		_windup_left -= delta
		if _windup_left < 0.0:
			_show_slash()
	if _roll_left > 0.0:
		_roll_left -= delta
		_tumble(clampf(1.0 - _roll_left / Tuning.roll_time, 0.0, 1.0))
		if _roll_left <= 0.0:
			_model.transform = Transform3D.IDENTITY
	elif not is_dead():
		_model.rotation.y = lerp_angle(_model.rotation.y, _net[1], 1.0 - exp(-20.0 * delta))


## Another player did something: show it. The damage is counted on his side.
func show_action(action: String, stats: Dictionary, way: Vector3) -> void:
	_aim = way
	match action:
		"roll":
			_roll_way = way
			_roll_left = Tuning.roll_time
			Sound.play("roll")
			Effects.dust(get_parent(), global_position, 10)
		"spawn": _make(stats, stats.at, way)
		"hop": _start_hop(stats.time, stats.high)
		"burned":
			for cloud: Node3D in get_tree().get_nodes_in_group("gas"):
				if not cloud.mine and cloud.global_position.distance_to(stats.at) < 0.5:
					cloud._left = 0
		_: _release(action, stats)


## Back to life in the same map, close to where he died.
func revive() -> void:
	health = max_health()
	shield = max_shield()
	mana = max_mana()
	_healing = 0.0
	_model.transform = Transform3D.IDENTITY
	_dash = {}
	_hop_left = 0.0
	if _hurt_tween:
		_hurt_tween.kill()
	_body_material.emission_energy_multiplier = 0.0
	global_position = get_parent().get_map().respawn_point(global_position)
	velocity = Vector3.ZERO
	_safe_left = Tuning.respawn_safe
	reset_physics_interpolation()
	Sound.play("level_up")
	Effects.wave(get_parent(), global_position, 3.0, Color(0.6, 1.2, 1.6, 0.95), 0.5)
	Effects.burst(get_parent(), global_position + Vector3.UP * 0.4, Color(0.8, 0.95, 1.0), Color(0.4, 0.7, 1.0, 0.0), 24, 5.0, 0.15, 0.9, 2.0)


func is_rolling() -> bool:
	return _roll_left > 0.0


func is_dead() -> bool:
	return health <= 0.0


## Uses the skill pressed last. Without enough mana, tries the next held one.
func _use_skills() -> void:
	var order := range(_held.size())
	order.sort_custom(func(a: int, b: int) -> bool: return _press_order[a] > _press_order[b])
	for slot: int in order:
		var skill: String = Skills.slots[slot]
		if skill == "" or not (_held[slot] or _click_left[slot] > 0.0):
			continue
		_click_left[slot] = 0.0
		if not Skills.fits_weapon(skill):
			if no_mana_left <= 0.0:
				Gems.message.emit("%s needs a %s" % [Skills.NAMES[skill], Skills.WEAPONS[skill]])
				Sound.play("no_mana")
			no_mana_left = 0.4
			continue
		if Skills.wait_left(skill) > 0.0:
			continue
		var combo: int = Skills.buffs["combo"].count if Skills.buffs.has("combo") else 0
		if Tuning.skills.has(skill) and Tuning.skills[skill].get("combo_need", 0) > combo:
			if no_mana_left <= 0.0:
				Gems.message.emit("%s needs %d melee hits first" % [Skills.NAMES[skill], Tuning.skills[skill].combo_need])
				Sound.play("no_mana")
			no_mana_left = 0.4
			continue
		if not can_pay(skill):
			if no_mana_left <= 0.0:
				Sound.play("no_mana")
			no_mana_left = 0.25
			continue
		_pay(skill)
		if Skills.is_basic(skill):
			_attack()
		elif Tuning.skills[skill].get("charge", false):
			_start_draw(skill, slot)
		else:
			_cast(skill)
		return


## What charges, waiting, walking and some supports add to this one use.
func _prepare(spell: String, stats: Dictionary) -> void:
	if stats.combo_need > 0:
		Skills.buffs.erase("combo")
	if stats.uses_charges != "":
		var used := Skills.take_charges(stats.keep_charges)
		stats[stats.uses_charges] += used * (2 if stats.uses_charges == "count" else 1)
	if stats.ruthless > 0.0 and stats.form != "rod":
		_shots += 1
		if _shots % 3 == 0:
			stats.damage *= 1.0 + stats.ruthless
			stats.stun = maxf(stats.stun, 0.8) * 2.0
	if stats.form == "shot":    # Surplus: 130% = one more, and a second one with 30%
		var chance := Gear.total("shot_chance") / 100.0
		stats.projectiles += int(chance) + (1 if randf() < chance - int(chance) else 0)
	if stats.fist > 0.0 and Skills.since_used("fist") > 5.0:    # Fist of War
		Skills.note_use("fist")
		stats.damage *= 1.0 + stats.fist
		stats.blast *= 1.4
		Effects.wave(get_parent(), global_position, 2.2, Color(1.8, 0.9, 0.3, 0.95), 0.3)
	if stats.volt > 0.0:
		var full := clampf((_all_walked - _volt_at) / 10.0, 0.0, 1.0)
		_volt_at = _all_walked
		stats.damage *= 1.0 + stats.volt * full
		stats.strikes += roundi(2.0 * full)
	if stats.salvo > 0:
		stats.projectiles += mini(int(Skills.since_used(spell)), stats.salvo)
	if stats.step_in > 0.0:
		_step_in(stats.step_in)
	if occult:
		stats.waited = Skills.since_used(spell)
		occult.prepare(spell, stats)
		gunner.prepare(spell, stats)
		wild.prepare(spell, stats)
		magic.prepare(spell, stats)
		warrior.prepare(spell, stats)
		druid.prepare(spell, stats)
		monk.prepare(spell, stats)
		duel.prepare(spell, stats)
	if spell == "twister":    # takes the power of the whirlwind it is thrown in
		for whirl: Node3D in get_tree().get_nodes_in_group("whirls"):
			if whirl.mine and whirl.touches(global_position, 0.5):
				stats.damage *= 1.0 + 0.7 * whirl.stage
				stats.projectiles += 1
				stats.big = 1.35
				whirl.remove_from_group("whirls")
				whirl._left = 0.0
				break


## A quick dash to the next monster in front.
func _step_in(far: float) -> void:
	var best: Node3D = null
	var score := INF
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		var gap := enemy.global_position - global_position
		gap.y = 0.0
		var angle := _aim.angle_to(gap)
		if gap.length() > far or angle > 0.9 or _wall_between(enemy):
			continue
		if gap.length() + angle * 3.0 < score:
			score = gap.length() + angle * 3.0
			best = enemy
	if best == null:
		return
	var way := best.global_position - global_position
	way.y = 0.0
	_aim = way.normalized()
	_model.rotation.y = atan2(-_aim.x, -_aim.z)
	var step: float = way.length() - 1.2 - best.body_radius()
	if step > 0.3:
		Effects.dust(get_parent(), global_position, 4, 2.5)
		var goal := _before_wall(global_position, _aim * step)
		create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).tween_property(self, "global_position", Vector3(goal.x, 0, goal.z), 0.05)


## Flicker Strike: from monster to monster.
func _flicker(delta: float) -> void:
	_flick.wait -= delta
	if _flick.wait > 0.0:
		return
	_flick.wait = 0.09
	var stats: Dictionary = _flick.stats
	var best: Node3D = null
	var score := INF
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		var gap := enemy.global_position.distance_to(global_position) + (30.0 if enemy == _flick.last else 0.0)
		if gap < score and enemy.global_position.distance_to(global_position) < stats.range and not _wall_between(enemy):
			score = gap
			best = enemy
	if best == null or _flick.left <= 0:
		_flick = {}
		return
	_flick.left -= 1
	_flick.last = best
	_safe_left = maxf(_safe_left, 0.14)
	Effects.burst(get_parent(), global_position + Vector3.UP, Color(0.9, 0.8, 1.0, 0.9), Color(0.5, 0.3, 0.9, 0.0), 6, 2.5, 0.22, 0.3, -1.0)
	var side := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	var spot := _before_wall(best.global_position, side * (1.1 + best.body_radius()))
	Effects.spark(get_parent(), global_position + Vector3.UP, Vector3(spot.x, 1.0, spot.z))
	global_position = Vector3(spot.x, 0, spot.z)
	reset_physics_interpolation()
	_aim = (best.global_position - global_position).normalized()
	_model.rotation.y = atan2(-_aim.x, -_aim.z)
	_swing_weapon(false)
	Sound.play("stab")
	Triggers.strike(best, stats, _aim * stats.knockback)
	Skills.add_combo()


## A slam or a cry close to the pillars of Earthshatter.
func _wake_pillars(spot: Vector3, far: float) -> void:
	var near := get_tree().get_nodes_in_group("rods").filter(func(one: Node3D) -> bool:
		return one.owner_hero == self and one.stats.wakes == "slam" and minf(one.global_position.distance_to(spot), one.global_position.distance_to(global_position)) < far + 1.0)
	get_tree().create_timer(0.2, false).timeout.connect(func() -> void:
		for one: Variant in near:
			if is_instance_valid(one):
				one.pulse())


# --- Tame Beast ---

func _tame(stats: Dictionary) -> void:
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		if enemy.rank == "rare" and not enemy.is_in_group("boss") and enemy.global_position.distance_to(stats.spot) < stats.blast + enemy.body_radius():
			enemy.set_meta("tame", Time.get_ticks_msec() + 12000)
			Effects.trail(enemy, Color(0.5, 1.0, 0.55, 0.9), Color(0.2, 0.7, 0.4, 0.0), 14, 0.18, 0.8, 2.0).position.y = 1.0
			Effects.wave(get_parent(), enemy.global_position, 2.0, Color(0.6, 1.5, 0.7, 0.95), 0.4)
			Gems.message.emit("Kill it in the next 12 seconds to tame it")
			return
	if Skills.beast.is_empty():
		Gems.message.emit("Point at a rare monster (yellow ring) to tame it")
		return
	call_beast()


func tamed(enemy: Node3D) -> void:
	Skills.beast = {"look": enemy.look, "size": enemy.size, "color": enemy.body_color, "abilities": enemy.abilities.duplicate(), "kind": enemy.kind}
	Skills.assign(0, Skills.slots[0])   # saves it
	Gems.message.emit("You tamed a %s %s!" % [" ".join(enemy.abilities), enemy.kind.capitalize()])
	Sound.play("level_up")
	call_beast.call_deferred()


func call_beast() -> void:
	var stats := Gems.spell_stats("tamebeast")
	stats.form = "minion"
	stats.beast = Skills.beast
	stats.health *= 3.0 * (1.5 if Skills.beast.abilities.has("Sturdy") else 1.0)
	stats.damage *= Tuning.savage_damage if Skills.beast.abilities.has("Savage") else 1.0
	stats.pace *= Tuning.swift_speed if Skills.beast.abilities.has("Swift") else 1.0
	spawn(stats, global_position + _aim * 1.5, _aim)


# --- Puddles and whirlwinds that a skill leaves ---

func make_pool(stats: Dictionary, spot: Vector3) -> void:
	if not is_inside_tree():   # the map just ended
		return
	for whirl: Node3D in get_tree().get_nodes_in_group("whirls"):
		if stats.pool.look == "whirl" and whirl.owner_hero == self and whirl.touches(spot, 0.3):
			whirl.grow()
			return
	var made := stats.duplicate()
	made.merge(stats.pool, true)
	made.base = maxf(stats.pool.damage, 0.02)
	made.merge({"form": "zone", "pool": {}, "damage": stats.damage * made.base, "depth": 1, "along": 0.0, "here": false, "blast": stats.blast * (1.25 if stats.pool.look == "oil" else 1.0)}, true)
	spawn(made, spot, _aim)


# --- Other shapes of the Druid ---

func _take_shape(kind: String, time: float) -> void:
	_shape_left = time
	if _shape_kind == kind:
		return
	_shape_kind = kind
	if _shape_look:
		_shape_look.queue_free()
		_shape_look = null
	_looks.visible = kind == ""
	_show_weapon_again()
	if kind == "":
		return
	_sword_pivot.visible = false
	_staff_rig.visible = false
	_shape_look = HeroLooks.beast(kind)
	_model.add_child(_shape_look)
	Effects.burst(get_parent(), global_position + Vector3.UP, Color(0.7, 1.0, 0.5), Color(0.3, 0.6, 0.2, 0.0), 14, 4.5, 0.22, 0.5)


func _show_weapon_again() -> void:
	var weapon: String = _weapon_shown
	_staff_rig.visible = weapon == "staff"
	_sword_pivot.visible = weapon != "staff"


## Every third use in a row of some skills is stronger.
func _count_steps(spell: String, stats: Dictionary) -> void:
	if stats.third.is_empty():
		return
	_step = 1 if _step_skill != spell or Time.get_ticks_msec() - _step_at > Tuning.combo_time * 1000 else _step + 1
	_step_skill = spell
	_step_at = Time.get_ticks_msec()
	if _step < 3:
		return
	_step = 0
	_change(stats, stats.third)


## "more" multiplies the damage, everything else is set.
func _change(stats: Dictionary, changes: Dictionary) -> void:
	for key: String in changes:
		if key == "more":
			stats.damage *= changes.more
		elif key in ["reach", "blast"]:
			stats[key] = maxf(stats[key], changes[key])
		else:
			stats[key] = changes[key]


## Metres walked in the last second and a half, for Momentum.
func just_walked() -> float:
	return _way_walked


# --- Snipe and others: hold, and let go at the right moment ---

func _start_draw(skill: String, slot: int) -> void:
	var stats := Gems.spell_stats(skill)
	_draw = {"skill": skill, "slot": slot, "time": 0.0, "need": stats.time, "window": stats.window, "stats": stats, "told": false}
	if Gear.weapon_type() in ["bow", "crossbow"]:
		_point_weapon(stats.time + 3.0)
	Sound.play("shade")
	if _draw_ring == null:
		var torus := TorusMesh.new()
		torus.inner_radius = 0.9
		torus.outer_radius = 1.0
		_draw_ring = MeshInstance3D.new()
		_draw_ring.mesh = torus
		_draw_ring.position.y = 0.1
		_draw_ring.material_override = Effects._see_through(Color.WHITE)
		_draw_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_draw_ring)


func _keep_drawing(delta: float) -> void:
	_draw.time += delta
	_update_aim()
	var done: float = minf(_draw.time / _draw.need, 1.0)
	var golden: bool = _draw.time >= _draw.need and _draw.time < _draw.need + _draw.window
	_draw_ring.visible = true
	_draw_ring.scale = Vector3.ONE * lerpf(2.6, 0.95, done)
	_draw_ring.material_override.albedo_color = Color(2.4, 1.7, 0.4, 1.0) if golden else (Color(0.95, 1.0, 0.7, 0.25 + 0.5 * done) if done < 1.0 else Color(0.8, 0.85, 0.7, 0.6))
	if _draw.stats.stack > 0:
		golden = false
		var have: int = clampi(int(_draw.time / _draw.stats.stack_every), 1, _draw.stats.stack)
		if have != _draw.get("have", 0):
			_draw.have = have
			Effects.burst(get_parent(), global_position + Vector3.FORWARD.rotated(Vector3.UP, have * 2.4) * 0.9 + Vector3.UP * 1.1, Color(0.97, 0.94, 0.84), Color(0.7, 0.6, 0.5, 0.2), 4, 1.5, 0.15, 0.5, 0.0, "cone")
			if have == _draw.stats.stack:
				Sound.play("socket")
		_draw_ring.scale = Vector3.ONE * lerpf(0.8, 1.8, float(have) / _draw.stats.stack)
		_draw_ring.material_override.albedo_color = Color(0.95, 0.9, 0.75, 0.4 + 0.5 * have / _draw.stats.stack)
		if _held[_draw.slot]:
			return
		var bones: String = _draw.skill
		var many: int = have + (_draw.stats.projectiles - 1) * 2
		_stop_drawing()
		_cast(bones, {"projectiles": many})
		return
	if golden and not _draw.told:
		_draw.told = true
		Sound.play("socket")
		Effects.wave(get_parent(), global_position, 1.8, Color(2.2, 1.6, 0.4, 0.95), 0.2)
	if _held[_draw.slot]:
		return
	var changes := {"damage": _draw.stats.damage * lerpf(Tuning.snipe_early, 1.0, done)}
	if golden:
		changes = {"damage": _draw.stats.damage * (1.0 + _draw.stats.in_time), "sure": true, "shatter": Tuning.snipe_shatter, "burst": Tuning.snipe_burst}
		Effects.burst(get_parent(), _hand_spot(), Color(1.0, 0.9, 0.4), Color(1.0, 0.7, 0.1, 0.0), 14, 6.0, 0.14, 0.35)
	if _draw.skill != "snipe":
		changes.erase("shatter")
		changes.erase("burst")
		changes.erase("sure")
	if done >= 1.0:
		_change(changes, _draw.stats.full)
	if golden:
		_change(changes, _draw.stats.golden)
	var skill: String = _draw.skill
	_stop_drawing()
	_cast(skill, changes)
	_attack_left = 0.18


func _stop_drawing() -> void:
	_draw = {}
	_draw_ring.visible = false


## A gas cloud of the own hero burned: the copies on the other computers go too.
func end_cloud(cloud: Node3D) -> void:
	Net.hero_does("burned", {"at": cloud.global_position}, _aim)


## With the legendary Blood Oath skills cost health.
func can_pay(skill: String) -> bool:
	var cost: float = Skills.mana_cost(skill)
	if cost > 0.0 and Gear.power_total("blood") > 0.0:
		return health > _in_blood(cost) + 1.0
	return mana >= cost


func _pay(skill: String) -> void:
	var cost: float = Skills.mana_cost(skill)
	if Gear.power_total("blood") > 0.0:
		health -= _in_blood(cost)
	else:
		mana -= cost


func _in_blood(cost: float) -> float:
	return cost / max_mana() * max_health() * Tuning.blood_part


## Where the mouse points, as far as a skill can reach.
func aim_spot(far: float) -> Vector3:
	return _reachable(_aim_spot, far)


func on_kill(worth := 1.0) -> void:
	_fill_potions(Tuning.potion_per_kill * worth)
	if not is_dead():
		health = minf(health + Gear.total("health_kill"), max_health())
		mana = minf(mana + Gear.total("mana_kill"), max_mana())
	Progress.gain_kill(worth)
	_count_streak()


## Many kills in a row, like in Diablo 3: stronger while it goes on, and extra experience at the end.
func _count_streak() -> void:
	streak += 1
	map_kills += 1
	best_streak = maxi(best_streak, streak)
	streak_left = Tuning.streak_time
	var step := 0
	for one: Array in Tuning.streak_steps:
		if streak >= one[0]:
			step += 1
		if streak == one[0]:
			Gems.message.emit("%s!   %d kills in a row" % [one[1], streak])
			Sound.play("pact")
			Effects.wave(get_parent(), global_position, 2.0 + step * 0.6, Color(1.7, 0.6, 0.25, 0.95), 0.4)
	if step > 0:
		Skills.gain("streak", {"all_damage": step * Tuning.streak_damage, "move_speed": step * Tuning.streak_speed}, Tuning.streak_time)


func _end_streak() -> void:
	if streak >= Tuning.streak_steps[0][0] and not is_dead():
		var extra: float = streak * Tuning.streak_xp
		Gems.message.emit("%d kills in a row:   +%d%% experience of a level" % [streak, maxi(roundi(extra / Progress.needed() * 100.0), 1)])
		Progress.gain_kill(extra)
	streak = 0


func _on_star() -> void:
	Sound.play("level_up")
	Gems.message.emit("Star level %d!   +1 star point   [K]" % Progress.stars)
	Effects.wave(get_parent(), global_position, 3.4, Color(0.7, 1.0, 1.8, 0.95), 0.5)
	Effects.burst(get_parent(), global_position + Vector3.UP * 0.4, Color(0.8, 0.9, 1.0), Color(0.4, 0.6, 1.0, 0.0), 26, 5.5, 0.15, 0.9, 2.0)


func _on_level_up() -> void:
	if is_dead():
		return
	health = max_health()
	shield = max_shield()
	mana = max_mana()
	Sound.play("level_up")
	Gems.message.emit("Level %d!   +%d life   +%d%% damage   +1 skill point" % [Progress.level,
			Tuning.hero_health_per_level, roundi(Tuning.hero_damage_per_level * 100)])
	if Progress.level == Tuning.max_level:
		Gems.message.emit("Level %d!   The endless maps are open. Press T and use the map device" % Progress.level)
	var world := get_parent()
	Effects.wave(world, global_position, 4.0, Color(1.6, 1.2, 0.45, 0.95), 0.5)
	Effects.wave(world, global_position, 2.4, Color(1.6, 1.4, 0.7, 0.95), 0.7)
	Effects.burst(world, global_position + Vector3.UP * 0.3, Color(1.0, 0.9, 0.45), Color(1.0, 0.7, 0.2, 0.0), 40, 6.5, 0.17, 1.1, 3.0)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.8, 0.35)
	light.light_energy = 12.0
	light.omni_range = 9.0
	light.position.y = 2.0
	add_child(light)
	var tween := light.create_tween()
	tween.tween_property(light, "light_energy", 0.0, 0.9)
	tween.tween_callback(light.queue_free)


func _fill_potions(amount: float) -> void:
	amount *= 1.0 + Gear.total("potion_charges") / 100.0
	health_potions = minf(health_potions + amount, Tuning.potion_uses)
	mana_potions = minf(mana_potions + amount, Tuning.potion_uses)


## Pulls in everything close enough.
## F takes loot first, then opens chests. Only when there is nothing to take it uses the portal,
## so nobody leaves by accident.
func _pick_up() -> void:
	if is_dead():
		return
	var took := false
	var left_behind := false
	for loot: Node3D in get_tree().get_nodes_in_group("loot"):
		if loot.global_position.distance_to(global_position) <= loot.reach():
			if loot.fly_to(self):
				took = true
			else:
				left_behind = true
	for chest: Node3D in get_tree().get_nodes_in_group("chests"):
		if chest.global_position.distance_to(global_position) <= Tuning.chest_range:
			chest.open()
			took = true
	for event: Node3D in get_tree().get_nodes_in_group("events"):
		if event.spot().distance_to(global_position) <= Tuning.event_range and event.use():
			took = true
	for device: Node3D in get_tree().get_nodes_in_group("devices"):
		if not took and device.global_position.distance_to(global_position) <= Tuning.event_range and device.use():
			took = true
	if took:
		_took_at = Time.get_ticks_msec()
	elif Time.get_ticks_msec() - _took_at > Tuning.portal_pause * 1000:
		for portal: Node3D in get_tree().get_nodes_in_group("portal"):
			portal.use(left_behind)


## Throws an item in front of him. Everybody in the group can take it.
func throw_away(item: Dictionary) -> void:
	var way := -_model.global_basis.z
	way.y = 0.0
	way = way.normalized().rotated(Vector3.UP, randf_range(-0.5, 0.5)) * randf_range(2.9, 3.7)
	var spot := _before_wall(global_position, way)
	Net.drop_item(item, Vector3(spot.x, 0, spot.z))


## A potion is never wasted when the bar is already full.
func _drink_health() -> void:
	if is_dead() or health_potions < 1.0 or health + _healing >= max_health():
		return
	Sound.play("potion")
	Passives.drank_at = Time.get_ticks_msec()
	health_potions -= 1.0
	_healing += _potion_size(Tuning.potion_health * max_health())


func _drink_mana() -> void:
	if is_dead() or mana_potions < 1.0 or mana + _mana_coming >= max_mana():
		return
	Sound.play("potion")
	Passives.drank_at = Time.get_ticks_msec()
	mana_potions -= 1.0
	_mana_coming += _potion_size(Tuning.potion_mana * max_mana())


func _potion_size(amount: float) -> float:
	return amount * (1.0 + Gear.total("potion") / 100.0)


func _recover(delta: float) -> void:
	no_mana_left -= delta
	_beat += delta
	if streak > 0:
		streak_left -= delta
		if streak_left <= 0.0:
			_end_streak()
	if _beat >= 1.0:
		_beat = 0.0
		Triggers.fire("time", global_position, null, {})
	_fill_potions(Tuning.potion_per_second * delta)
	var heal := minf(_healing, _potion_size(Tuning.potion_health * max_health()) / Tuning.potion_time * delta)
	_healing -= heal
	health = minf(health + heal + Gear.total("health_regen") * delta, max_health())
	_shield_wait -= delta
	if _shield_wait <= 0.0 and not is_dead():
		shield += max_shield() * Tuning.shield_recharge * (1.0 + Gear.total("shield_rate") / 100.0) * delta
	shield = clampf(shield, 0.0, max_shield())
	for i in 2:
		if _recoup[i] > 0.0:
			var back := minf(_recoup[i], maxf(_recoup[i], [max_health(), max_mana()][i] * 0.1) / Tuning.recoup_time * delta)
			_recoup[i] -= back
			if i == 0:
				health = minf(health + back, max_health())
			else:
				mana = minf(mana + back, max_mana())
	var drink := minf(_mana_coming, _potion_size(Tuning.potion_mana * max_mana()) / Tuning.potion_time * delta)
	_mana_coming -= drink
	mana = minf(mana + drink + _mana_back() * delta, max_mana())


func _mana_back() -> float:
	return (Tuning.mana_regen + max_mana() * Tuning.mana_regen_part + Gear.total("mana_regen")) * (1.0 + Gear.total("mana_rate") / 100.0)


## The free attack of the weapon.
func _attack() -> void:
	var stats := Gems.basic_stats(basic_damage(), basic_time())
	_attack_left = stats.time
	_release(stats.id, stats)
	Triggers.fire("basic", global_position, null, stats)
	if stats.form == "shot":   # a melee attack uses up the bonus after a roll when it lands
		Passives.attacked()


func _cast(spell: String, changes := {}) -> void:
	Gems.note_element(spell)
	var stats := Gems.spell_stats(spell)
	stats.merge(changes, true)
	_count_steps(spell, stats)
	_prepare(spell, stats)
	if stats.life_cost > 0.0:
		health = maxf(health - max_health() * stats.life_cost, 1.0)
	_walk_free = stats.walk
	stats.spot = _reachable(_aim_spot, stats.range)
	_attack_left = stats.time
	Skills.start_wait(spell, 0.3 if stats.second and stats.wait > 0.3 and Skills.since_used(spell) > stats.wait * 1.5 else stats.wait)    # Second Wind: twice in a row
	_release(spell, stats)
	if stats.form == "buff":
		Skills.start_buff(spell, stats)
	elif stats.form == "move":
		_start_dash(stats)
	elif stats.form == "flicker":
		_flick = {"left": int(stats.count), "wait": 0.0, "stats": stats, "last": null}
	elif stats.form == "tame":
		_tame(stats)
	if occult:
		occult.cast(spell, stats)
		gunner.cast(spell, stats)
		wild.cast(spell, stats)
		magic.cast(spell, stats)
		warrior.cast(spell, stats)
		druid.cast(spell, stats)
		monk.cast(spell, stats)
		duel.cast(spell, stats)
	if stats.wave > 0.0:    # Perfect Strike: a wave of fire behind the blow
		var fire := stats.duplicate()
		fire.merge({"form": "line", "look": "fissure", "damage": stats.damage * stats.wave, "steps": 6, "blast": 1.6, "depth": 1, "wave": 0.0}, true)
		fire.chased = []
		get_tree().create_timer(0.16, false).timeout.connect(Triggers._cast_now.bind(fire, global_position, _aim, 0, Net.map_seed))
	if stats.slam:
		_wake_pillars(stats.spot if stats.form != "buff" else global_position, 3.0 if stats.form != "buff" else 7.0)
	Triggers.fire("cast", stats.spot, null, stats)
	if stats.form != "strike":
		Passives.attacked()
	var seals := 0
	if stats.seals > 0.0:    # Unleash
		seals = mini(int(Skills.since_used(spell) / Tuning.seal_time), Tuning.seals_most)
	Skills.note_use(spell)
	if stats.role in ["move", "buff"] or stats.form == "minion":
		return
	for i in seals:
		var saved := stats.duplicate(true)
		saved.damage *= stats.seals
		create_tween().tween_callback(func() -> void:
			if not is_dead():
				_release(spell, saved)).set_delay(0.14 * (i + 1))
	if stats.double > 0:    # Double Barrel
		_shots += 1
		if _shots % int(stats.double) == 0:
			var second := stats.duplicate(true)
			create_tween().tween_callback(func() -> void:
				if not is_dead():
					_release(spell, second)).set_delay(0.13)
	if Passives.casts_twice():
		var twin := stats.duplicate(true)
		create_tween().tween_callback(func() -> void:
			if not is_dead():
				_release(spell, twin)).set_delay(0.16)
	if stats.echo > 0.0:
		var repeat := stats.duplicate(true)
		repeat.damage *= stats.echo
		var tween := create_tween()
		tween.tween_interval(Tuning.support_echo_delay)
		tween.tween_callback(func() -> void:
			if not is_dead():
				_release(spell, repeat))


## The movement of the body, and then the skill itself. Also for the copies of other players.
func _release(skill: String, stats: Dictionary) -> void:
	if player == 0:
		Net.hero_does(skill, stats, _aim)
	if SkillList.SOUNDS.has(skill):
		Sound.play(SkillList.SOUNDS[skill])
	var weapon: String = SkillList.SKILLS[skill].weapon if SkillList.SKILLS.has(skill) else SkillList.BASICS.find_key(skill)
	var chest := global_position + Vector3.UP * CHEST_HEIGHT
	if stats.shape != "":
		_take_shape(stats.shape, stats.life if stats.form == "buff" else maxf(stats.time + 0.45, 0.7))
	if stats.form == "strike":
		_start_attack(stats)
		return
	if weapon in ["bow", "crossbow"] and stats.form != "buff":
		_point_weapon(stats.time)
	elif weapon in Gems.MELEE and stats.form != "buff":
		_swing_weapon(skill == "charged")
	else:
		_raise_hand(skill, stats.color, stats.time)
	match stats.form:
		"buff": _show_shout(skill, stats)
		"move", "flicker", "tame", "corpse", "spectre": pass
		"ring", "comet", "area", "rod", "crystals", "wall", "zone":
			var middle: Vector3 = chest if stats.form == "ring" and not stats.remote else (global_position if stats.here else stats.spot)
			if stats.look == "spin":
				_spin_left = 0.26
			if stats.here and not stats.pool.is_empty() and player == 0:
				make_pool.call_deferred(stats, global_position)
			if stats.ahead > 0.0:
				middle = _before_wall(global_position, _aim * stats.ahead)
			for place in _blast_places(stats, middle):
				_make(stats, place, _aim)
		"line": _make(stats, global_position, _aim)
		"minion", "banner": _make(stats, stats.spot if stats.form == "minion" else _before_wall(global_position, _aim * 1.2), _aim)
		_: _make(stats, _hand_spot(), _aim)


## A skill that starts somewhere else than in the hand: the landing of a jump, or a rule of the skill tree.
func spawn(stats: Dictionary, spot: Vector3, way: Vector3, ignore: Node3D = null) -> void:
	stats.at = spot
	Net.hero_does("spawn", stats, way)
	_make(stats, spot, way, ignore)


## The same with the support Spell Cascade.
func spawn_all(stats: Dictionary, spot: Vector3, way: Vector3, ignore: Node3D = null) -> void:
	if stats.cascade and stats.ring_of == 0:
		for place in _blast_places(stats, spot):
			spawn(stats.duplicate(), place, way, ignore)
	else:
		spawn(stats, spot, way, ignore)


func _make(stats: Dictionary, spot: Vector3, way: Vector3, ignore: Node3D = null) -> void:
	match stats.form:
		"shot": _throw(stats, Vector3(spot.x, maxf(spot.y, CHEST_HEIGHT), spot.z), way, ignore, player == 0)
		"ring": _add(FrostRing.new(), stats, Vector3(spot.x, CHEST_HEIGHT, spot.z))
		"comet": _add(Comet.new(), stats, Vector3(spot.x, 0, spot.z))
		"chain":
			var bolt := Lightning.new()
			bolt.way = way
			if stats.depth > 0:
				bolt.ignore = ignore
			_add(bolt, stats, Vector3(spot.x, maxf(spot.y, CHEST_HEIGHT), spot.z))
		"area":
			var places: Array[Vector3] = [spot]
			if stats.ring_of > 0:
				places.clear()
				for i: int in stats.ring_of:
					places.append(_before_wall(spot, way.rotated(Vector3.UP, TAU * i / stats.ring_of) * stats.blast * 1.3))
			for place in places:
				var area := AreaHit.new()
				if stats.has("thrown_from"):
					area.from = stats.thrown_from
				elif stats.depth == 0 and stats.look in AreaHit.THROWN:
					area.from = _hand_spot()
				area.ignore = ignore if not stats.look in ["cloud", "gas", "burning"] else null
				_add(area, stats, place)
		"line":
			var last := spot
			for k: int in stats.steps:
				var step: Vector3 = way * (1.7 + k * stats.blast * 1.05)
				var place := _before_wall(spot, step)
				if place.distance_to(spot) < step.length() - 0.1:
					break
				var part := stats.duplicate()
				part.delay = 0.08 + k * 0.05
				_add(AreaHit.new(), part, place)
				last = place
			if stats.wakes == "slam" and stats.most > 1 and stats.depth == 0:    # Earthshatter: a pillar at the end
				var pillar := stats.duplicate()
				pillar.form = "rod"
				_make(pillar, Vector3(last.x, 0, last.z), way)
			if stats.jagged > 0.0:
				var rocks := Zone.new()
				var sharp := stats.duplicate()
				sharp.merge({"look": "jagged", "damage": stats.damage * stats.jagged, "life": 4.0, "every": 0.5, "depth": 1}, true)
				rocks.thick = stats.blast * 0.8
				rocks.points.clear()
				for k: int in stats.steps:
					rocks.points.append(way * (1.7 + k * stats.blast * 1.05))
				_add(rocks, sharp, Vector3(spot.x, 0, spot.z))
		"rod":
			var rods := get_tree().get_nodes_in_group("rods").filter(func(one: Node3D) -> bool: return one.owner_hero == self and one.stats.id == stats.id)
			if rods.size() >= stats.most:
				rods[0].go()
			var rod := LightningRod.new()
			rod.owner_hero = self
			_add(rod, stats, spot)
		"wall", "zone":
			var zone := Zone.new()
			zone.owner_hero = self
			zone.thick = stats.blast
			if stats.form == "wall":
				zone.points.clear()
				var side := way.cross(Vector3.UP)
				if stats.circle:
					for i in 11:
						zone.points.append(Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 11.0) * 2.7)
				else:
					for i in 5:
						zone.points.append(side * (i - 2) * 1.35)
			elif stats.along > 0.0:    # Entangle: from the hero on
				zone.points.clear()
				var start := global_position - spot
				start.y = 0.0
				for i in int(stats.along / 1.4):
					var step := way * (1.6 + i * 1.4)
					if _before_wall(global_position, step).distance_to(global_position) < step.length() - 0.2:
						break
					zone.points.append(start + step)
				if zone.points.is_empty():
					zone.points.append(start)
			_add(zone, stats, Vector3(spot.x, 0, spot.z))
		"crystals":   # a curved wall across the way
			for i: int in stats.count:
				var turn: float = (i - (stats.count - 1) / 2.0) * 0.32
				var place := _before_wall(spot - way * 2.6, way.rotated(Vector3.UP, turn) * 2.9)
				var crystal := Crystal.new()
				crystal.owner_hero = self
				_add(crystal, stats, Vector3(place.x, 0, place.z))
		"minion": _call_minions(stats, spot)
		"mine":
			var mine := Mine.new()
			mine.owner_hero = self
			_add(mine, stats, spot)
		"banner":
			for old: Node3D in get_tree().get_nodes_in_group("banners"):
				if old.stats.id == stats.id and old.owner_hero == self:
					old.queue_free()
			var banner := Banner.new()
			banner.owner_hero = self
			_add(banner, stats, spot)
		"none": pass


func _add(thing: Node3D, stats: Dictionary, spot: Vector3) -> void:
	thing.stats = stats
	thing.mine = player == 0
	thing.position = spot
	get_parent().add_child(thing)


# --- Minions ---

func my_minions(look := "") -> Array:
	return get_tree().get_nodes_in_group("minions").filter(func(one: Node3D) -> bool:
		return one.owner_hero == self and (look == "" or one.kind == look))


## The oldest ones make room.
func _call_minions(stats: Dictionary, spot: Vector3) -> void:
	Sound.play("bones")
	var have := my_minions(stats.look)
	while have.size() > maxi(stats.most - stats.count, 0):
		have.pop_front().go()
	for i: int in stats.count:
		var minion := Minion.new()
		minion.owner_hero = self
		var place := spot
		if stats.look != "ballista" and stats.count > 1:
			place = _before_wall(spot, Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * 1.2)
		_add(minion, stats, Vector3(place.x, 0, place.z))


# --- Movement skills ---

func _start_dash(stats: Dictionary) -> void:
	var goal: Vector3 = stats.spot
	if stats.style == "vault":
		goal = _before_wall(global_position, -_aim * stats.range)
		_release_part(stats, "shot", _hand_spot())
	elif stats.style == "hopback":
		goal = _before_wall(global_position, -_aim * stats.range)
	elif stats.style in ["blink", "rocket"]:
		_release_part(stats, "area", global_position)
	elif stats.style == "twoslams":
		goal = _before_wall(global_position, _aim * stats.range)
		_release_part(stats, "area", _before_wall(global_position, _aim * 1.3))
	elif stats.style == "spinmove":
		goal = _before_wall(global_position, _aim * stats.range)
	moved_at = Time.get_ticks_msec()
	Passives.rolled_at = Time.get_ticks_msec()
	_dash = {"stats": stats, "from": global_position, "to": Vector3(goal.x, 0, goal.z), "left": maxf(stats.fly, 0.01), "time": maxf(stats.fly, 0.01)}
	collision_layer = 0
	if stats.fly > 0.0:
		Effects.dust(get_parent(), global_position, 12, 3.5)
		_start_hop(stats.fly, stats.high)
		Net.hero_does("hop", {"time": stats.fly, "high": stats.high}, _aim)


## A part of a movement skill as a skill of its own.
func _release_part(stats: Dictionary, form: String, spot: Vector3) -> void:
	var part := stats.duplicate()
	part.form = form
	if form == "area":
		part.delay = 0.0
	spawn(part, spot, _aim)


func _fly(delta: float) -> void:
	_dash.left -= delta
	var done := clampf(1.0 - _dash.left / _dash.time, 0.0, 1.0)
	global_position = _dash.from.lerp(_dash.to, done)
	_hop(delta)
	if _dash.stats.style == "stampede":
		_dash.next = _dash.get("next", 0.0) - delta
		if _dash.next <= 0.0:
			_dash.next = 0.11
			var step: Dictionary = _dash.stats.duplicate()
			step.merge({"damage": step.damage * 0.35, "blast": step.blast * 0.6, "look": "fissure", "depth": 1}, true)
			_release_part(step, "area", global_position)
	if _dash.stats.style == "spinmove":
		_model.rotation.y += delta * 28.0
		_dash.next = _dash.get("next", 0.0) - delta
		if _dash.next <= 0.0:
			_dash.next = 0.12 * clampf(_dash.stats.time / 0.25, 0.5, 1.5)
			_release_part(_dash.stats, "area", global_position)
	if done < 1.0:
		return
	var stats: Dictionary = _dash.stats
	var from: Vector3 = _dash.from
	_dash = {}
	collision_layer = 2
	velocity = Vector3.ZERO
	_attack_left = 0.06
	_model.position = Vector3.ZERO
	if stats.style == "blink":
		reset_physics_interpolation()
	if stats.style in ["blink", "leap", "rocket", "stampede"]:
		_release_part(stats, "area", global_position)
		if stats.slam:
			_wake_pillars(global_position, 3.0)
			warrior.slammed(global_position, 5.0)
	elif stats.style == "twoslams":
		var hard := stats.duplicate()
		hard.damage *= 2.0
		hard.blast *= 1.25
		_release_part(hard, "area", global_position)
		_wake_pillars(global_position, 3.0)
	elif stats.style == "spinmove":
		Skills.add_combo()
		if stats.end_wave > 0.0:    # Wind Wave
			Triggers._later(stats, "wave", "", stats.damage * stats.end_wave, stats.blast * 1.4, global_position)
	elif stats.style == "dash":
		_cut_through(from, stats)
	if stats.bring:
		for minion: Node3D in my_minions():
			minion.global_position = _before_wall(global_position, Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * 1.6)
	Triggers.fire("move", global_position, null, stats)


## Shadow Step: everything between the start and the end is hit.
func _cut_through(from: Vector3, stats: Dictionary) -> void:
	var way := global_position - from
	for i in 6:
		var place := from + way * i / 5.0
		Effects.burst(get_parent(), place + Vector3.UP * 0.8, Color(0.55, 0.4, 0.85, 0.8), Color(0.15, 0.08, 0.25, 0.0), 6, 2.0, 0.35, 0.5, -1.0)
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		var near := Geometry3D.get_closest_point_to_segment(enemy.global_position, from, global_position)
		if near.distance_to(enemy.global_position) < 1.5 + enemy.body_radius():
			Triggers.strike(enemy, stats, Vector3.ZERO)


func _start_hop(time: float, high: float) -> void:
	_hop_left = time
	_hop_time = time
	_hop_high = high


func _hop(delta: float) -> void:
	if _hop_left <= 0.0:
		return
	_hop_left -= delta
	_model.position.y = sin(clampf(_hop_left / _hop_time, 0.0, 1.0) * PI) * _hop_high


# --- Buffs ---

func _is_cry(skill: String) -> bool:
	return skill == "cry" or (Gems.SKILLS.has(skill) and "Cry" in Gems.SKILLS[skill].tags)


func _show_shout(skill: String, stats: Dictionary) -> void:
	var world := get_parent()
	Effects.wave(world, global_position, 5.0 if _is_cry(skill) else 3.0, Color(stats.color * 1.5, 0.95), 0.45)
	Effects.burst(world, global_position + Vector3.UP * 0.4, stats.color.lightened(0.5), Color(stats.color, 0.0), 26, 5.0, 0.16, 0.8, -1.0)
	Effects.flash(world, global_position + Vector3.UP, stats.color, 8.0)
	if skill.ends_with("offer"):
		Sound.play("bones")
		Effects.spikes(world, global_position + _aim * 1.3, 0.35, 5, 1.7, Color(0.95, 0.92, 0.80))
	if _is_cry(skill) and player == 0:
		for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
			var gap := enemy.global_position - global_position
			if gap.length() < 5.0:
				enemy.take_hit(basic_damage() * 0.3, gap.normalized() * 13.0)
				if stats.cry_rage > 0.0:
					Skills.add_rage(stats.cry_rage)
				if stats.cry_bleed > 0.0:
					Triggers.add_dot(enemy, "bleed", Gear.weapon_damage() * stats.cry_bleed, 4.0)


## A ring at the feet as long as a buff is active.
func _show_buffs(delta: float) -> void:
	var best := ""
	for id: String in Skills.buffs:
		if Gems.SKILLS.has(id):
			best = id
	if best == "":
		if _buff_ring:
			_buff_ring.visible = false
		return
	if _buff_ring == null:
		var torus := TorusMesh.new()
		torus.inner_radius = 0.72
		torus.outer_radius = 0.82
		torus.rings = 6    # corners, so it can be seen turning
		_buff_ring = MeshInstance3D.new()
		_buff_ring.mesh = torus
		_buff_ring.position.y = 0.08
		_buff_ring.material_override = Effects._see_through(Color.WHITE)
		_buff_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_buff_ring)
	_buff_ring.visible = Skills.buffs[best].left > 1.5 or fmod(Skills.buffs[best].left, 0.3) > 0.12
	_buff_ring.material_override.albedo_color = Color(Gems.SKILLS[best].color * 1.5, 0.85)
	_buff_ring.rotation.y += delta * 2.0


## Stretches the free hand out, or up to the sky for a comet, with magic glowing in it.
func _raise_hand(spell: String, color: Color, time: float) -> void:
	var arm: Node3D = _looks.get_meta("hand_arm")
	var walk: Node = _looks.get_meta("walk")
	walk.busy = arm
	var goal := Vector3(1.4, -0.45, 0)
	if spell == "comet":
		goal = Vector3(2.5, -0.2, 0)
	elif spell == "nova":
		goal = Vector3(1.75, 0.35, 0)
	_hand_glow.material_override = Shapes.paint(Color(color.lightened(0.35) * 1.5, 1.0), true)
	_hand_glow.visible = true
	_hand_glow.scale = Vector3.ONE * 0.15
	if _hand_tween:
		_hand_tween.kill()
	_hand_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_hand_tween.tween_property(arm, "rotation", goal, 0.05)
	_hand_tween.parallel().tween_property(_hand_glow, "scale", Vector3.ONE * 0.06, maxf(time, 0.3))
	_hand_tween.tween_callback(_hand_glow.hide)
	_hand_tween.tween_property(arm, "rotation", Vector3.ZERO, 0.18)
	_hand_tween.tween_callback(func() -> void: walk.busy = null)
	if _sword_pivot.visible:
		_lift_weapon()
	Effects.burst(get_parent(), _hand_spot(), color.lightened(0.5), Color(color, 0.0), 8, 2.6, 0.12, 0.35, 0.0)
	Effects.flash(get_parent(), _hand_spot(), color, 4.0, 2.5)


## Where the stretched hand is. Close to a wall spells start from the body, so they do not start behind it.
func _hand_spot() -> Vector3:
	var chest := global_position + Vector3.UP * CHEST_HEIGHT
	var hand := global_position + _aim * 0.6 + _aim.cross(Vector3.UP) * -0.08 + Vector3.UP * 1.05
	var query := PhysicsRayQueryParameters3D.create(chest, hand + _aim * 0.15, 1)
	return hand if get_world_3d().direct_space_state.intersect_ray(query).is_empty() else chest


## Footprints in snow and sand.
func _leave_prints() -> void:
	if _last_print == Vector3.INF or global_position.distance_to(_last_print) > 5.0:
		_last_print = global_position
	var gap := global_position - _last_print
	if gap.length() > 0.8 and _roll_left <= 0.0:
		_left_foot = not _left_foot
		Effects.step(get_parent(), global_position, _left_foot, gap.normalized())
		_last_print = global_position


## Where the blasts of one cast go: one, or more with Spell Cascade and Scattershot.
func _blast_places(stats: Dictionary, middle: Vector3) -> Array[Vector3]:
	var places: Array[Vector3] = [middle]
	if stats.cascade:
		var side: Vector3 = _aim.cross(Vector3.UP) * stats.blast * 1.4 if stats.form != "wall" else _aim * 2.2
		for way: Vector3 in [side, -side]:
			places.append(_before_wall(middle, way))
	elif stats.projectiles > 1 and stats.form in ["area", "rod"]:   # Scattershot: close together around the spot
		places.clear()
		for i: int in stats.projectiles:
			places.append(_before_wall(middle, _aim.rotated(Vector3.UP, TAU * i / stats.projectiles) * stats.blast * (0.45 if stats.form == "rod" else 0.75)))
	return places


## The spot itself, or the last place before a wall or the end of the range.
func _reachable(spot: Vector3, far: float) -> Vector3:
	var step := (spot - global_position)
	step.y = 0.0
	step = step.limit_length(far)
	var end := _before_wall(global_position, step)
	return Vector3(end.x, 0.0, end.z)


## The place a step away, or just in front of the wall that is in between.
func _before_wall(from: Vector3, step: Vector3) -> Vector3:
	var chest := Vector3(from.x, CHEST_HEIGHT, from.z)
	var wall := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(chest, chest + step, 1))
	if wall.is_empty():
		return from + step
	var there: Vector3 = wall.position - step.normalized() * 0.5
	return Vector3(there.x, from.y, there.z)


func _throw(stats: Dictionary, spot: Vector3, way: Vector3, ignore: Node3D, mine: bool) -> void:
	if stats.look != "ballista":
		if not SkillList.SOUNDS.has(stats.id) or stats.form != "shot":
			Sound.play({"ball": "fire_cast" if stats.blast > 1.0 else "bolt", "wisp": "wisp", "lance": "lance", "bone": "bone", "rock": "fire_cast",
					"quarrel": "crossbow", "knife": "knife"}.get(stats.look, "arrow"))
	for i: int in stats.projectiles:
		var turn: float = (i - (stats.projectiles - 1) / 2.0) * stats.fan
		if stats.around:
			turn = 360.0 * i / stats.projectiles
		elif stats.jitter > 0.0:
			turn += randf_range(-stats.jitter, stats.jitter)
		var ball := Fireball.new()
		ball.stats = stats
		if stats.look == "ballista":
			ball.stats = stats.duplicate()
			ball.stats.look = "quarrel"
		ball.mine = mine
		ball.owner_hero = self
		ball.ignore = ignore
		ball.way = way.rotated(Vector3.UP, deg_to_rad(turn))
		ball.position = spot
		get_parent().add_child(ball)


## element: "" = physical.
func take_hit(damage: float, element := "") -> void:
	if player != 0:
		Net.hurt_player(player, damage, element)
		return
	if is_dead() or _roll_left > 0.0 or _safe_left > 0.0 or not _dash.is_empty():
		return
	if randf() * 100.0 < evades():
		Effects.burst(get_parent(), global_position + Vector3.UP, Color(0.7, 0.6, 0.95, 0.8), Color(0.3, 0.2, 0.5, 0.0), 8, 3.0, 0.25, 0.4, -1.0)
		return
	if duel.blocks() or warrior.blocks():
		return
	damage *= Gear.reaches(element, self)
	var loyal := my_minions().filter(func(one: Node3D) -> bool: return one.stats.loyal > 0.0)
	if not loyal.is_empty():
		var away := minf(loyal.reduce(func(sum: float, one: Node3D) -> float: return sum + one.stats.loyal, 0.0), 0.5)
		for one: Node3D in loyal:
			one.take_hit(damage * away / loyal.size())
		damage *= 1.0 - away
	if Passives.has("witch_living"):
		damage *= 1.0 - minf(4.0 * my_minions().size(), 50.0) / 100.0
	if element == "":
		_thorns()
	_recoup[0] += damage * Gear.total("recoup_life") / 100.0
	_recoup[1] += damage * Gear.total("recoup_mana") / 100.0
	_shield_wait = Tuning.shield_wait
	Triggers.fire("hurt", global_position, null, {})
	wild.hurt()
	magic.hurt()
	warrior.hurt(damage)
	monk.hurt(damage)
	druid.hurt(damage)
	var from_mana := minf(damage * Tuning.tree_skin_part, mana) if Passives.has("sorceress_skin") else 0.0
	mana -= from_mana
	var costs := 2.0 if element == "chaos" else 1.0    # chaos eats twice as much energy shield
	var on_shield := minf(damage - from_mana, shield / costs)
	shield -= on_shield * costs
	health = maxf(health - (damage - from_mana - on_shield), 1.0 if cannot_die else 0.0)
	if is_dead() and Passives.has("second") and Time.get_ticks_msec() > _second_life_at:
		_second_life()
	get_parent().add_child(DamageNumber.new().setup(
			damage, global_position + Vector3.UP * 2.0, Color(1.0, 0.35, 0.3)))
	Sound.play("hero_death" if is_dead() else "hurt")
	get_viewport().get_camera_3d().shake()
	if _hurt_tween:
		_hurt_tween.kill()
	_body_material.emission_energy_multiplier = 1.5
	_hurt_tween = create_tween()
	_hurt_tween.tween_property(_body_material, "emission_energy_multiplier", 0.0, 0.2)
	if is_dead():
		create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS) \
				.tween_property(_model, "rotation:x", PI / 2.0, 0.3)


## Hurts the monster that hit from close by.
func _thorns() -> void:
	var sharp := Gear.total("thorns")
	if sharp <= 0.0:
		return
	var best: Node3D = null
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		var gap := enemy.global_position.distance_to(global_position)
		if gap < 3.5 + enemy.body_radius() and (best == null or gap < best.global_position.distance_to(global_position)):
			best = enemy
	if best:
		best.take_hit.call_deferred(sharp * (1.0 + Tuning.hero_damage_per_level * (Progress.level - 1)) * Passives.damage_factor(false), Vector3.ZERO)


## A node of the skill tree: a deadly hit leaves half of the health.
func _second_life() -> void:
	_second_life_at = Time.get_ticks_msec() + int(Tuning.tree_second_life_wait * 1000)
	health = roundf(max_health() * 0.5)
	_safe_left = 1.2
	Gems.message.emit("Second Life!")
	Sound.play("level_up")
	Effects.wave(get_parent(), global_position, 3.5, Color(1.6, 0.6, 0.6, 0.95), 0.5)
	Effects.burst(get_parent(), global_position + Vector3.UP * 0.5, Color(1.0, 0.7, 0.7), Color(1.0, 0.3, 0.3, 0.0), 30, 6.0, 0.17, 0.9, 2.0)


## Rolls where you walk, or where you aim when standing still.
## It cancels a swing, and passes through monsters so you never get trapped.
func _start_roll() -> void:
	if not _draw.is_empty():
		_stop_drawing()
	moved_at = Time.get_ticks_msec()
	Passives.rolled_at = Time.get_ticks_msec()
	Sound.play("roll")
	Effects.dust(get_parent(), global_position, 10)
	_roll_press_left = 0.0
	_roll_left = Tuning.roll_time
	_attack_left = 0.0
	_windup_left = -1.0
	if _swing_tween:
		_swing_tween.kill()
	_rest_weapon()
	_update_aim()
	_roll_way = _walk_wish()
	if _roll_way == Vector3.ZERO:
		_roll_way = _aim
	collision_mask = 1
	collision_layer = 0
	Net.hero_does("roll", {}, _roll_way)
	if wild:
		wild.rolled()


func _roll(delta: float) -> void:
	_roll_left -= delta
	# Fast at the start, slower at the end.
	var done := clampf(1.0 - _roll_left / Tuning.roll_time, 0.0, 1.0)
	var pace := lerpf(1.35, 0.65, done)
	velocity = _roll_way * pace * Tuning.roll_distance * (1.0 + Gear.total("roll") / 100.0) / Tuning.roll_time
	move_and_slide()
	global_position.y = 0.0

	_tumble(done)
	if _roll_left <= 0.0:
		_model.transform = Transform3D.IDENTITY
		_model.rotation.y = atan2(-_roll_way.x, -_roll_way.z)
		collision_mask = 1 | 4
		collision_layer = 2
		velocity = _walk_wish() * walk_speed()
		_roll_pause_left = Tuning.roll_pause
		Triggers.fire("roll", global_position, null, {})


func _tumble(done: float) -> void:
	var turn := Basis(Vector3.UP, atan2(-_roll_way.x, -_roll_way.z)) * Basis(Vector3.RIGHT, -TAU * done)
	var middle := Vector3.UP * CHEST_HEIGHT
	_model.transform = Transform3D(turn, middle - turn * middle)


func _walk_wish() -> Vector3:
	var wish := Vector3.ZERO
	if Net.menu_open in ["menu", "start"] or get_viewport().gui_get_focus_owner() is LineEdit:   # typing
		return wish
	if Input.is_physical_key_pressed(KEY_W): wish.z -= 1.0
	if Input.is_physical_key_pressed(KEY_S): wish.z += 1.0
	if Input.is_physical_key_pressed(KEY_A): wish.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D): wish.x += 1.0
	return wish.normalized()


func _move(delta: float) -> void:
	var speed: float = walk_speed()
	if _attack_left > 0.0 or not _draw.is_empty():
		speed *= Tuning.attack_move_factor if _walk_free <= 0.0 or not _draw.is_empty() else _walk_free
	velocity = velocity.move_toward(_walk_wish() * speed, Tuning.hero_acceleration * delta)
	move_and_slide()
	global_position.y = 0.0
	_walked += get_real_velocity().length() * delta
	_way_walked = move_toward(_way_walked, get_real_velocity().length() * 1.5, delta * 12.0)
	if _walked > Tuning.walk_step:
		_walked = 0.0
		Triggers.fire("walk", global_position, null, {})


func _update_aim() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var mouse := get_viewport().get_mouse_position()
	var spot: Variant = Plane(Vector3.UP, CHEST_HEIGHT).intersects_ray(
			camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))
	if spot == null:
		return
	var ground: Variant = Plane(Vector3.UP, 0.0).intersects_ray(
			camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))
	if ground != null:
		_aim_spot = ground
	var direction: Vector3 = spot - global_position
	direction.y = 0.0
	if direction.length() > 0.2:
		_aim = direction.normalized()
		_model.rotation.y = atan2(-_aim.x, -_aim.z)


func _start_attack(stats: Dictionary) -> void:
	_windup_left = stats.windup
	_swing = stats
	_swing_side = -_swing_side
	_swing_weapon(stats.role != "basic", deg_to_rad(stats.angle) / 2.0)


## heavy: from high above, otherwise from one side to the other.
func _swing_weapon(heavy: bool, half := 1.1) -> void:
	_rest_weapon()
	_swing_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	if heavy:
		_sword_pivot.rotation = Vector3(0.6, -0.1, 0)
		_swing_tween.tween_property(_sword_pivot, "rotation:x", 1.5, 0.07)
		_swing_tween.tween_property(_sword_pivot, "rotation:x", -0.45, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_swing_tween.tween_interval(0.12)
	else:
		_sword_pivot.rotation.y = -half * _swing_side
		_swing_tween.tween_property(_sword_pivot, "rotation:y", half * _swing_side, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_swing_tween.tween_property(_sword_pivot, "rotation", Vector3(0, -0.7, 0), 0.18)


func _rest_weapon() -> void:
	if _swing_tween:
		_swing_tween.kill()
	_sword_pivot.rotation = Vector3(0, -0.7, 0)


## Bow and crossbow: at the target, a small kick, and back to the side.
func _point_weapon(time: float) -> void:
	_rest_weapon()
	_sword_pivot.rotation = Vector3.ZERO
	_swing_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_swing_tween.tween_property(_sword_pivot, "position:z", 0.16, 0.05)
	_swing_tween.tween_property(_sword_pivot, "position:z", 0.0, 0.12)
	_swing_tween.tween_interval(time)
	_swing_tween.tween_property(_sword_pivot, "rotation", Vector3(0, -0.7, 0), 0.2)


## Sceptre: held up while casting.
func _lift_weapon() -> void:
	_rest_weapon()
	_swing_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_swing_tween.tween_property(_sword_pivot, "rotation", Vector3(0.8, -0.35, 0), 0.07)
	_swing_tween.tween_interval(0.16)
	_swing_tween.tween_property(_sword_pivot, "rotation", Vector3(0, -0.7, 0), 0.2)


func _land_attack() -> void:
	var stats := _swing
	_show_slash()
	if stats.look == "spikes":
		_show_spikes(stats)
	var half := deg_to_rad(stats.angle) / 2.0
	var found: Array[Node3D] = []
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		var to_enemy := enemy.global_position - global_position
		to_enemy.y = 0.0
		var distance := to_enemy.length()
		if distance > stats.reach + enemy.body_radius():
			continue
		# Something touching the hero is hit even at the edge of the swing.
		if distance > 1.1 and _aim.angle_to(to_enemy) > half:
			continue
		if not _wall_between(enemy):
			found.append(enemy)
	found.sort_custom(func(a: Node3D, b: Node3D) -> bool: return _strike_score(a) < _strike_score(b))
	for enemy in found.slice(0, stats.targets):
		var push: Vector3 = enemy.global_position - global_position
		push.y = 0.0
		if stats.splash > 0.0:
			_splash(enemy, stats)
		Triggers.strike(enemy, stats, push.normalized() * stats.knockback)
	for bell: Node3D in get_tree().get_nodes_in_group("rods"):
		if bell.stats.wakes == "strike" and bell.mine and bell.global_position.distance_to(global_position) < stats.reach + 1.0:
			bell.pulse()
	Passives.attacked()
	if not found.is_empty():
		Skills.add_combo()
		get_viewport().get_camera_3d().shake()


## Perforate: spikes out of the ground in front.
func _show_spikes(stats: Dictionary) -> void:
	for i in 3:
		for side: int in range(-i, i + 1):
			var spot := _before_wall(global_position, _aim.rotated(Vector3.UP, side * deg_to_rad(stats.angle) / 7.0) * stats.reach * (0.35 + i * 0.28))
			Effects.spikes(get_parent(), Vector3(spot.x, 0, spot.z), 0.4, 2, 0.55 + i * 0.1, Color(0.72, 0.66, 0.62))
	Effects.dust(get_parent(), global_position + _aim * 1.5, 5, 3.0)


func _strike_score(enemy: Node3D) -> float:
	var gap := enemy.global_position - global_position
	return gap.length() + _aim.angle_to(gap) * 1.5


func _splash(enemy: Node3D, stats: Dictionary) -> void:
	var world := get_parent()
	Sound.play("slam")
	Effects.wave(world, enemy.global_position, stats.splash, Color(1.5, 1.3, 0.9, 0.9), 0.25)
	Effects.burst(world, enemy.global_position + Vector3.UP * 0.3, Color(0.95, 0.9, 0.75), Color(0.6, 0.5, 0.4, 0.2), 12, 6.0, 0.18, 0.5, 14.0, "stone")
	var small := stats.duplicate()
	small.depth = 1
	for other: Node3D in get_tree().get_nodes_in_group("enemies"):
		if other != enemy and other.global_position.distance_to(enemy.global_position) < stats.splash + other.body_radius():
			Triggers.strike(other, small, (other.global_position - enemy.global_position).normalized() * 5.0, Tuning.melee_splash)


func _wall_between(enemy: Node3D) -> bool:
	var up := Vector3.UP * CHEST_HEIGHT
	var query := PhysicsRayQueryParameters3D.create(
			global_position + up, enemy.global_position + up, 1)
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _show_slash() -> void:
	if not SkillList.SOUNDS.has(_swing.id):
		Sound.play("swing")
	var wide: float = _swing.angle / 130.0
	_slash.scale = Vector3(_swing.reach / 2.8 * wide, 1.0, _swing.reach / 2.8)
	_slash_material.albedo_color = Color(_swing.color.lightened(0.35), 0.75)
	_slash.visible = true
	var tween := create_tween()
	tween.tween_property(_slash_material, "albedo_color:a", 0.0, 0.16)
	tween.tween_callback(_slash.hide)


func _build_body() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.45
	capsule.height = 1.8
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.position.y = 0.9
	add_child(shape)

	_model = Node3D.new()
	add_child(_model)

	_body_material = Shapes.new_paint(Color(0.22, 0.42, 0.85))
	_body_material.emission_enabled = true
	_body_material.emission = Color(1.0, 0.1, 0.05)
	_body_material.emission_energy_multiplier = 0.0

	_sword_pivot = Node3D.new()
	_sword_pivot.position.y = 0.95
	_sword_pivot.rotation.y = -0.7
	_model.add_child(_sword_pivot)
	_sword_look = Node3D.new()
	_sword_pivot.add_child(_sword_look)
	# The staff stands upright next to him, spells come from the other hand.
	_staff_rig = Node3D.new()
	_model.add_child(_staff_rig)
	_staff_look = Node3D.new()
	_staff_look.position = Vector3(0.52, 0.02, -0.32)
	_staff_look.rotation = Vector3(PI / 2.0 - 0.05, 0, -0.05)
	_staff_rig.add_child(_staff_look)
	HeroLooks.staff(_staff_look)
	_wear_class(Save.info()["class"])
	_show_weapon()
	if player == 0:
		Gems.changed.connect(_show_weapon)

	_slash_material = StandardMaterial3D.new()
	_slash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_slash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_slash_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_slash_material.albedo_color = Color(0.85, 0.95, 1.0, 0.0)
	_slash = MeshInstance3D.new()
	_slash.mesh = _make_slash_mesh()
	_slash.material_override = _slash_material
	_slash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_slash.position.y = 0.95
	_slash.visible = false
	_model.add_child(_slash)


func _show_weapon() -> void:
	_hold(Gear.weapon_type())


func _hold(weapon: String) -> void:
	_weapon_shown = weapon
	_staff_rig.visible = weapon == "staff" and _shape_kind == ""
	_sword_pivot.visible = weapon != "staff" and _shape_kind == ""
	if weapon != "staff" and _sword_look.name != weapon:
		for old in _sword_look.get_children():
			old.queue_free()
		_sword_look.name = weapon
		HeroLooks.new().call(weapon, _sword_look)


## The body of a class. A copy of another player learns his class from the news.
func _wear_class(hero_class: String) -> void:
	if hero_class == _class:
		return
	_class = hero_class
	var color: Color = Tuning.classes[hero_class].color
	_body_material.albedo_color = color if player == 0 else color.lerp(Color(0.25, 0.62, 0.35), 0.35)
	if _hand_tween:
		_hand_tween.kill()
	if _looks:
		_looks.queue_free()
	for old in _arms:
		old.queue_free()
	_looks = HeroLooks.build(hero_class, _body_material)
	_model.add_child(_looks)
	_arms = [HeroLooks.weapon_arm(_sword_pivot, hero_class, _body_material), HeroLooks.staff_arm(_staff_rig, hero_class, _body_material)]
	_hand_glow = Shapes.part(_looks.get_meta("hand_arm"), "ball", Vector3(0, -0.6, 0), Vector3.ONE * 0.13, null)
	_hand_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hand_glow.visible = false


## A flat crescent that matches the real reach and width of the swing.
func _make_slash_mesh() -> ArrayMesh:
	var steps := 24
	var outer := 2.8
	var points := PackedVector3Array()
	for i in steps + 1:
		var t := float(i) / steps
		var angle := deg_to_rad(130.0) * (t - 0.5)
		var direction := Vector3(sin(angle), 0, -cos(angle))
		var thickness := sin(t * PI) * outer * 0.4
		points.append(direction * (outer - thickness))
		points.append(direction * outer)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arrays)
	return mesh
