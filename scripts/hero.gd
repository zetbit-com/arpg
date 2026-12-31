extends CharacterBody3D
## The player: WASD to move, mouse to aim, space to roll,
## 1 and 2 to drink potions. Skills come from the ability bar (see skills.gd).

const CHEST_HEIGHT := 0.9
const Fireball := preload("res://scripts/fireball.gd")
const FrostRing := preload("res://scripts/frost_ring.gd")
const Comet := preload("res://scripts/comet.gd")
const Lightning := preload("res://scripts/leaping_lightning.gd")
const Shapes := preload("res://scripts/shapes.gd")
const Effects := preload("res://scripts/effects.gd")
const HeroLooks := preload("res://scripts/hero_looks.gd")
const DamageNumber := preload("res://scripts/damage_number.gd")

var player := 0               # 0 = the own hero, otherwise the copy of another player
var _net := []                # the last news about a copy, see net_state
var health: float = max_health()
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
var _slash: MeshInstance3D
var _slash_material: StandardMaterial3D
var _attack_left := 0.0       # time until the next swing is allowed
var _windup_left := -1.0      # time until the current swing lands, -1 = none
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
var _took_at := -10000        # when F last picked something up


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	_build_body()
	if player != 0:
		_become_copy()
		return
	Progress.leveled_up.connect(_on_level_up)


func _unhandled_input(event: InputEvent) -> void:
	if Net.menu_open == "menu":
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


func _physics_process(delta: float) -> void:
	_leave_prints()
	if player != 0:
		_follow_news(delta)
		return
	if is_dead():
		return
	_safe_left -= delta
	_model.visible = _safe_left <= 0.0 or fmod(_safe_left, 0.24) < 0.17   # blinks while safe
	_recover(delta)
	Gems.mind_full = mana >= max_mana() * Tuning.support_zenith_mana
	_attack_left -= delta
	for slot in _held.size():
		_click_left[slot] -= delta
		_held[slot] = _held[slot] and Skills.is_down(slot)
	_roll_press_left -= delta
	_roll_pause_left -= delta
	if _roll_left <= 0.0 and _roll_press_left > 0.0 and _roll_pause_left <= 0.0:
		_start_roll()
	if _roll_left > 0.0:
		_roll(delta)
		return
	_move(delta)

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
	var most: float = (base + Gear.total("health")) * (1.0 + Gear.total("health_percent") / 100.0)
	return roundf(most * (1.0 - Tuning.tree_glass_health if Passives.has("glass") else 1.0))


func max_mana() -> float:
	return roundf((Tuning.hero_mana + Tuning.hero_mana_per_level * (Progress.level - 1) + Gear.total("mana")) * (1.0 + Gear.total("mana_percent") / 100.0))


## The part of the damage that armour blocks, 0.25 = 25%.
func blocked() -> float:
	var armour := Gear.total("armour")
	return armour / (armour + Tuning.armour_base + Tuning.armour_per_level * Progress.level)


## Damage of the free basic attack: a sword swing or a magic bolt.
func basic_damage() -> float:
	var percent: float = Tuning.bolt_damage if Gear.weapon_type() == "staff" else Tuning.attack_damage
	percent *= 1.0 + Tuning.basic_damage_per_level * (Progress.level - 1)
	return Gear.weapon_damage() * percent * (1.0 + Gear.total("sword") / 100.0) * Passives.damage_factor(false)


func basic_time() -> float:
	var time: float = Tuning.bolt_time if Gear.weapon_type() == "staff" else Tuning.attack_time
	return time / (1.0 + Gear.total("attack_speed") / 100.0)


func walk_speed() -> float:
	return Tuning.hero_speed * (1.0 + Gear.total("move_speed") / 100.0)


# --- Playing together ---

## What the others need to know about the own hero, many times a second.
func net_state() -> Array:
	return [global_position, _model.rotation.y, health, max_health(), Gear.weapon_type(), Progress.level, Save.info().name, Save.info()["class"], wants_to_leave]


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
	_body_material.albedo_color = Color(0.25, 0.62, 0.35)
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
	global_position = global_position.lerp(spot, 1.0 - exp(-18.0 * delta))
	if _windup_left >= 0.0:
		_windup_left -= delta
		if _windup_left < 0.0:
			Sound.play("swing")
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
		"sword": _start_attack()
		"bolt":
			Sound.play("bolt")
			_raise_hand("bolt", stats.color, stats.time)
			_throw_fireballs(stats)
		_:
			_release(action, stats)


## Back to life in the same map, close to where he died.
func revive() -> void:
	health = max_health()
	mana = max_mana()
	_healing = 0.0
	_model.transform = Transform3D.IDENTITY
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
		if mana < Skills.mana_cost(skill):
			if no_mana_left <= 0.0:
				Sound.play("no_mana")
			no_mana_left = 0.25
			continue
		mana -= Skills.mana_cost(skill)
		match skill:
			"sword": _start_attack()
			"bolt": _shoot_bolt()
			_: _cast(skill)
		return


func on_kill(worth := 1.0) -> void:
	_fill_potions(Tuning.potion_per_kill * worth)
	if not is_dead():
		health = minf(health + Gear.total("health_kill"), max_health())
		mana = minf(mana + Gear.total("mana_kill"), max_mana())
	Progress.gain_kill(worth)


func _on_level_up() -> void:
	if is_dead():
		return
	health = max_health()
	mana = max_mana()
	Sound.play("level_up")
	Gems.message.emit("Level %d!   +%d health   +%d%% damage   +1 skill point" % [Progress.level,
			Tuning.hero_health_per_level, roundi(Tuning.hero_damage_per_level * 100)])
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
		if loot.global_position.distance_to(global_position) <= Tuning.pickup_range:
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
	if took:
		_took_at = Time.get_ticks_msec()
	elif Time.get_ticks_msec() - _took_at > Tuning.portal_pause * 1000:
		for portal: Node3D in get_tree().get_nodes_in_group("portal"):
			portal.use(left_behind)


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
	_fill_potions(Tuning.potion_per_second * delta)
	var heal := minf(_healing, _potion_size(Tuning.potion_health * max_health()) / Tuning.potion_time * delta)
	_healing -= heal
	health = minf(health + heal + Gear.total("health_regen") * delta, max_health())
	var drink := minf(_mana_coming, _potion_size(Tuning.potion_mana * max_mana()) / Tuning.potion_time * delta)
	_mana_coming -= drink
	mana = minf(mana + drink + (Tuning.mana_regen + Gear.total("mana_regen")) * delta, max_mana())


func _cast(spell: String) -> void:
	Gems.note_element(spell)
	var stats := Gems.spell_stats(spell)
	stats.spot = _reachable(_aim_spot)
	_attack_left = stats.time
	_release(spell, stats)
	Passives.attacked()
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


func _release(spell: String, stats: Dictionary) -> void:
	if player == 0:
		Net.hero_does(spell, stats, _aim)
	_raise_hand(spell, Gems.SKILLS[spell].color, stats.time)
	var chest := global_position + Vector3.UP * CHEST_HEIGHT
	match spell:
		"fireball":
			Sound.play("fire_cast")
			_throw_fireballs(stats)
		"frost":
			for place in _blast_places(stats, chest):
				var ring := FrostRing.new()
				ring.stats = stats
				ring.mine = player == 0
				ring.position = place
				get_parent().add_child(ring)
		"comet":
			for place in _blast_places(stats, stats.spot):
				var comet := Comet.new()
				comet.stats = stats
				comet.mine = player == 0
				comet.position = place
				get_parent().add_child(comet)
		"lightning":
			var bolt := Lightning.new()
			bolt.stats = stats
			bolt.mine = player == 0
			bolt.way = _aim
			bolt.position = _hand_spot()
			get_parent().add_child(bolt)


## Stretches the free hand out, or up to the sky for a comet, with magic glowing in it.
func _raise_hand(spell: String, color: Color, time: float) -> void:
	var arm: Node3D = _looks.get_meta("hand_arm")
	var walk: Node = _looks.get_meta("walk")
	walk.busy = arm
	var goal := Vector3(1.4, -0.45, 0)
	if spell == "comet":
		goal = Vector3(2.5, -0.2, 0)
	elif spell == "frost":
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


## Where the blasts of one cast go: one, or three with Side Blasts.
func _blast_places(stats: Dictionary, middle: Vector3) -> Array[Vector3]:
	var places: Array[Vector3] = [middle]
	if stats.cascade:
		var side: Vector3 = _aim.cross(Vector3.UP) * stats.blast * 1.4
		for way: Vector3 in [side, -side]:
			places.append(_before_wall(middle, way))
	return places


## The spot itself, or the last place before a wall or the end of the range.
func _reachable(spot: Vector3) -> Vector3:
	var step := (spot - global_position)
	step.y = 0.0
	step = step.limit_length(Tuning.comet_range)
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


func _shoot_bolt() -> void:
	_attack_left = basic_time()
	Sound.play("bolt")
	var stats := Gems.bolt_stats(basic_damage(), basic_time())
	Net.hero_does("bolt", stats, _aim)
	_raise_hand("bolt", stats.color, stats.time)
	_throw_fireballs(stats)
	Passives.attacked()


func _throw_fireballs(stats: Dictionary) -> void:
	for i: int in stats.projectiles:
		var turn: float = (i - (stats.projectiles - 1) / 2.0) * Tuning.support_projectile_spread
		var ball := Fireball.new()
		ball.stats = stats
		ball.mine = player == 0
		ball.way = _aim.rotated(Vector3.UP, deg_to_rad(turn))
		ball.position = _hand_spot()
		get_parent().add_child(ball)


func take_hit(damage: float) -> void:
	if player != 0:
		Net.hurt_player(player, damage)
		return
	if is_dead() or _roll_left > 0.0 or _safe_left > 0.0:
		return
	damage *= 1.0 - blocked()
	var from_mana := minf(damage * Tuning.tree_skin_part, mana) if Passives.has("skin") else 0.0
	mana -= from_mana
	health = maxf(health - (damage - from_mana), 0.0)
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
	Passives.rolled_at = Time.get_ticks_msec()
	Sound.play("roll")
	Effects.dust(get_parent(), global_position, 10)
	_roll_press_left = 0.0
	_roll_left = Tuning.roll_time
	_attack_left = 0.0
	_windup_left = -1.0
	if _swing_tween:
		_swing_tween.kill()
	_sword_pivot.rotation.y = -0.7
	_update_aim()
	_roll_way = _walk_wish()
	if _roll_way == Vector3.ZERO:
		_roll_way = _aim
	collision_mask = 1
	collision_layer = 0
	Net.hero_does("roll", {}, _roll_way)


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


func _tumble(done: float) -> void:
	var turn := Basis(Vector3.UP, atan2(-_roll_way.x, -_roll_way.z)) * Basis(Vector3.RIGHT, -TAU * done)
	var middle := Vector3.UP * CHEST_HEIGHT
	_model.transform = Transform3D(turn, middle - turn * middle)


func _walk_wish() -> Vector3:
	var wish := Vector3.ZERO
	if Net.menu_open == "menu":
		return wish
	if Input.is_physical_key_pressed(KEY_W): wish.z -= 1.0
	if Input.is_physical_key_pressed(KEY_S): wish.z += 1.0
	if Input.is_physical_key_pressed(KEY_A): wish.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D): wish.x += 1.0
	return wish.normalized()


func _move(delta: float) -> void:
	var speed: float = walk_speed()
	if _attack_left > 0.0:
		speed *= Tuning.attack_move_factor
	velocity = velocity.move_toward(_walk_wish() * speed, Tuning.hero_acceleration * delta)
	move_and_slide()
	global_position.y = 0.0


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


func _start_attack() -> void:
	_attack_left = basic_time()
	_windup_left = Tuning.attack_windup
	_swing_side = -_swing_side
	if player == 0:
		Net.hero_does("sword", {}, _aim)

	var half := deg_to_rad(Tuning.attack_angle) / 2.0
	if _swing_tween:
		_swing_tween.kill()
	_sword_pivot.rotation.y = -half * _swing_side
	_swing_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_swing_tween.tween_property(_sword_pivot, "rotation:y", half * _swing_side, 0.15) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_swing_tween.tween_property(_sword_pivot, "rotation:y", -0.7, 0.18)


func _land_attack() -> void:
	Sound.play("swing")
	_show_slash()
	var half := deg_to_rad(Tuning.attack_angle) / 2.0
	var hit_something := false
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		var to_enemy := enemy.global_position - global_position
		to_enemy.y = 0.0
		var distance := to_enemy.length()
		if distance > Tuning.attack_range + enemy.body_radius():
			continue
		# Something touching the hero is hit even at the edge of the swing.
		if distance > 1.1 and _aim.angle_to(to_enemy) > half:
			continue
		if _wall_between(enemy):
			continue
		var push := to_enemy.normalized() if distance > 0.01 else _aim
		enemy.take_hit(basic_damage(), push * Tuning.attack_knockback)
		hit_something = true
	Passives.attacked()
	if hit_something:
		get_viewport().get_camera_3d().shake()


func _wall_between(enemy: Node3D) -> bool:
	var up := Vector3.UP * CHEST_HEIGHT
	var query := PhysicsRayQueryParameters3D.create(
			global_position + up, enemy.global_position + up, 1)
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _show_slash() -> void:
	_slash.visible = true
	_slash_material.albedo_color.a = 0.75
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
	HeroLooks.sword(_sword_look)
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
	_staff_rig.visible = weapon == "staff"
	_sword_pivot.visible = weapon != "staff"


## The body of a class. A copy of another player learns his class from the news.
func _wear_class(hero_class: String) -> void:
	if hero_class == _class:
		return
	_class = hero_class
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
	var outer: float = Tuning.attack_range
	var points := PackedVector3Array()
	for i in steps + 1:
		var t := float(i) / steps
		var angle := deg_to_rad(Tuning.attack_angle) * (t - 0.5)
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
