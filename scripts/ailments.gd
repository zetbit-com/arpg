extends Node3D
## What the elements do to a monster, like in Path of Exile 2. Every hit fills a bar, compared to
## the health of the monster. Full bar: fire ignites, cold freezes, lightning shocks.
## The host counts, the other players only see it (flags and top come from him).

const Effects := preload("res://scripts/effects.gd")
const Shapes := preload("res://scripts/shapes.gd")
const DamageNumber := preload("res://scripts/damage_number.gd")
const ELEMENTS := ["fire", "cold", "shock", "stun"]
const COLORS := {"fire": Color(1.0, 0.5, 0.12), "cold": Color(0.45, 0.85, 1.0), "shock": Color(0.75, 0.65, 1.0), "stun": Color(1.0, 0.85, 0.35)}
const BURN_EVERY := 0.5
const FROZEN := 1
const SLOWED := 2
const SHOCKED := 4
const BURNING := 8
const STUNNED := 16
const PRIMED := 32      # almost stunned: Boneshatter waits for this
const WIDE := 1.1

var monster: Node3D
var filled := {"fire": 0.0, "cold": 0.0, "shock": 0.0, "stun": 0.0}   # 1 = full
var shock_left := 0.0
var _shock_power := 1.0     # stronger with the skill tree of the one who shocked it
var _burn_left := 0.0
var _burn_hit := 0.0        # damage of one burn tick
var _burn_wait := 0.0
var _heat_best := 0.0       # the hardest fire hit since the last ignite, and all of them together
var _heat_sum := 0.0
var _stuns := 0
var _dizzy: CPUParticles3D
var _freezes := 0           # every freeze makes the next one harder
var _flags := 0
var _flames: CPUParticles3D
var _sparks: CPUParticles3D
var _ice: Node3D
var _bar: Node3D
var _fill: MeshInstance3D


func _physics_process(delta: float) -> void:
	if Net.is_client():
		return
	for element: String in ELEMENTS:
		filled[element] = maxf(filled[element] - Tuning.ailment_fade * delta, 0.0)
	shock_left -= delta
	if _burn_left <= 0.0:
		return
	_burn_left -= delta
	_burn_wait -= delta
	if _burn_wait <= 0.0:
		_burn_wait += BURN_EVERY
		if _burn_hit * damage_factor() >= 0.5:
			monster.get_parent().add_child(DamageNumber.new().setup(_burn_hit * damage_factor(),
					monster.global_position + Vector3(0.4, 1.6 * monster.size, 0), COLORS.fire))
		monster.take_hit(_burn_hit, Vector3.ZERO, true)


## Shocked monsters take more damage from everything.
func damage_factor() -> float:
	return 1.0 + Tuning.shock_more_damage * _shock_power if is_shocked() else 1.0


func is_shocked() -> bool:
	return _flags & SHOCKED != 0 or shock_left > 0.0


func is_primed() -> bool:
	return _flags & PRIMED != 0 or filled.stun > Tuning.stun_primed


func is_burning() -> bool:
	return _flags & BURNING != 0 or _burn_left > 0.0


## Only on the host. power: how well this spell fills the bar.
func add(element: String, damage: float, most_health: float, tough: float, power: float, boost: float) -> void:
	if element == "cold":
		monster.slow(Tuning.chill_time)
	var need: float = most_health * Tuning.ailment_threshold[element] * tough
	if element == "cold":
		need *= 1.0 + 0.5 * _freezes
	elif element == "stun":
		need *= 1.0 + 0.3 * _stuns
	if element == "fire":
		_heat_best = maxf(_heat_best, damage)
		_heat_sum += damage
	filled[element] += damage * power / maxf(need, 0.01)
	if filled[element] < 1.0:
		return
	match element:
		"fire":
			filled.fire = 0.0
			# Many small hits count together. Else a tiny one that fills the last bit would make a fire of 0 damage.
			var heat := maxf(_heat_best, _heat_sum * Tuning.ignite_from_all)
			_heat_best = 0.0
			_heat_sum = 0.0
			var tick: float = boost * heat * Tuning.ignite_damage * BURN_EVERY / Tuning.ignite_time
			_burn_hit = tick if _burn_left <= 0.0 else maxf(_burn_hit, tick)
			_burn_left = Tuning.ignite_time
			_burn_wait = BURN_EVERY
		"cold":
			filled.cold = 1.0
			if monster.freeze(Tuning.freeze_time * boost):
				filled.cold = 0.0
				_freezes += 1
		"stun":
			filled.stun = 1.0
			if monster.stun(Tuning.stun_time):
				filled.stun = 0.0
				_stuns += 1
		"shock":
			filled.shock = 0.0
			shock_left = Tuning.shock_time
			_shock_power = boost


func flags(frozen: bool, slowed: bool) -> int:
	return (FROZEN if frozen else 0) | (SLOWED if slowed else 0) | (SHOCKED if shock_left > 0.0 else 0) | (BURNING if _burn_left > 0.0 else 0) \
			| (STUNNED if monster.is_stunned() else 0) | (PRIMED if filled.stun > Tuning.stun_primed else 0)


## The fullest bar as one number for the network: 0.7 fire, 1.7 cold, 2.7 lightning.
func top() -> float:
	var best := 0
	for i in ELEMENTS.size():
		if filled[ELEMENTS[i]] > filled[ELEMENTS[best]]:
			best = i
	return best + minf(filled[ELEMENTS[best]], 0.99)


# --- What it looks like, for every player ---

func show_flags(now: int, top_now: float) -> void:
	_show_bar(top_now)
	if now == _flags:
		return
	var fresh := now & ~_flags
	_flags = now
	var world := monster.get_parent()
	var high: float = monster.size
	if fresh & BURNING:
		_flames = Effects.trail(self, Color(1.0, 0.85, 0.3, 0.95), Color(0.9, 0.15, 0.05, 0.0), 18, 0.24 * high, 0.55, 6.0)
		_flames.position.y = 0.8 * high
		_flames.emission_sphere_radius = 0.42 * high
	elif not now & BURNING and _flames:
		Effects.let_go(_flames, world)
		_flames = null
	if fresh & SHOCKED:
		Effects.burst(world, global_position + Vector3.UP * high, Color(1.0, 1.0, 0.85), Color(0.6, 0.5, 1.0, 0.1), 14, 7.0, 0.12, 0.35)
		_sparks = Effects.trail(self, Color(1.0, 1.0, 0.8), Color(0.6, 0.55, 1.0, 0.2), 9, 0.1 * high, 0.22, 0.0)
		_sparks.position.y = 0.85 * high
		_sparks.emission_sphere_radius = 0.55 * high
		_sparks.initial_velocity_max = 5.0
	elif not now & SHOCKED and _sparks:
		Effects.let_go(_sparks, world)
		_sparks = null
	if fresh & STUNNED:
		Effects.burst(world, global_position + Vector3.UP * 1.7 * high, Color(1.0, 0.9, 0.4), Color(1.0, 0.7, 0.1, 0.0), 12, 5.0, 0.14, 0.4)
		_dizzy = Effects.trail(self, Color(1.0, 0.9, 0.35), Color(1.0, 0.7, 0.1, 0.2), 7, 0.12 * high, 0.5, 0.0)
		_dizzy.position.y = 1.9 * high
		_dizzy.emission_sphere_radius = 0.4 * high
	elif not now & STUNNED and _dizzy:
		Effects.let_go(_dizzy, world)
		_dizzy = null
	if fresh & FROZEN:
		_make_ice(high)
	elif not now & FROZEN and _ice:
		_ice.queue_free()
		_ice = null
		Effects.burst(world, global_position + Vector3.UP * 0.7 * high, Color(0.85, 0.97, 1.0), Color(0.5, 0.8, 1.0, 0.3), 14, 5.0, 0.16 * high, 0.5, 12.0, "stone")


## A clear block of ice around the monster, with some spikes at its feet.
func _make_ice(high: float) -> void:
	_ice = Node3D.new()
	add_child(_ice)
	var clear := StandardMaterial3D.new()
	clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	clear.albedo_color = Color(0.62, 0.88, 1.0, 0.42)
	clear.roughness = 0.15
	clear.rim_enabled = true
	clear.rim = 0.8
	var block := Shapes.part(_ice, "stone", Vector3(0, 0.85, 0) * high, Vector3(0.78, 1.08, 0.78) * high, clear)
	block.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 5:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 5.0 + 0.4)
		Shapes.part(_ice, "cone", (way * 0.62 + Vector3.UP * 0.22) * high, Vector3(0.13, 0.32, 0.13) * high,
				Shapes.paint(Color(0.75, 0.93, 1.0)), Vector3(way.z, 0, -way.x) * 25.0)


## A thin line under the health bar that fills in the color of the element.
func _show_bar(top_now: float) -> void:
	var element := int(top_now)
	var full := top_now - element
	if full < 0.02:
		if _bar:
			_bar.visible = false
		return
	if _bar == null:
		_bar = Node3D.new()
		_bar.position.y = 2.1 * monster.size - 0.1
		_bar.position.z = 0.1
		_bar.rotation.x = -atan2(Tuning.camera_height, Tuning.camera_distance)
		add_child(_bar)
		_piece(Color(0.05, 0.05, 0.05), Vector2(WIDE + 0.08, 0.12), 0.0)
		_fill = _piece(Color.WHITE, Vector2(WIDE, 0.07), 0.02)
	_bar.visible = true
	_fill.material_override.albedo_color = COLORS[ELEMENTS[element]]
	_fill.scale.x = maxf(full, 0.01)
	_fill.position.x = -WIDE * (1.0 - full) / 2.0


func _piece(color: Color, big: Vector2, forward: float) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = big
	var flat := StandardMaterial3D.new()
	flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flat.albedo_color = color
	var piece := MeshInstance3D.new()
	piece.mesh = quad
	piece.material_override = flat
	piece.position.z = forward
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bar.add_child(piece)
	return piece
