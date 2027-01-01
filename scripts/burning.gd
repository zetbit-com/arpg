extends Node
## Hurts one monster for a few seconds, a little at a time: fire, poison, bleeding, Essence Drain or Contagion. Sits on the monster.

const Effects := preload("res://scripts/effects.gd")
const EVERY := 0.5
const COLORS := {"fire": Color(1.0, 0.65, 0.2), "poison": Color(0.6, 1.0, 0.35), "bleed": Color(1.0, 0.25, 0.25), "drain": Color(0.75, 0.45, 1.0), "contagion": Color(0.55, 0.9, 0.6)}

var enemy: Node3D
var kind := "fire"
var damage := 0.0      # all of it together
var life := 3.0
var heal := 0.0        # this part of it heals the hero
var shown := true      # only the first one of a kind on a monster has a look
var stats := {}        # of the skill, for Contagion when it jumps on
var _done := 0
var _ticks := 6
var _left := EVERY
var _look: CPUParticles3D
var _was := Vector3.INF


func _ready() -> void:
	_ticks = maxi(roundi(life / EVERY), 1)
	_was = enemy.global_position
	if not shown:
		return
	var color: Color = COLORS[kind]
	match kind:
		"fire": _look = Effects.trail(enemy, Color(1.0, 0.8, 0.25, 0.9), Color(0.9, 0.2, 0.05, 0.0), 10, 0.22, 0.5, 5.0)
		"bleed": _look = Effects.trail(enemy, Color(0.9, 0.08, 0.08, 0.95), Color(0.5, 0.0, 0.0, 0.2), 8, 0.11, 0.5, -5.0)
		_: _look = Effects.trail(enemy, Color(color, 0.85), Color(color.darkened(0.6), 0.0), 8, 0.15, 0.7, 2.0)
	_look.position.y = 0.9
	_look.emission_sphere_radius = enemy.body_radius()


func _exit_tree() -> void:
	if is_instance_valid(_look):
		_look.queue_free()


## What has not hurt yet.
func rest() -> float:
	return damage * (1.0 - float(_done) / _ticks)


func renew(new_damage: float) -> void:
	damage = maxf(damage, new_damage)
	_done = 0


func _physics_process(delta: float) -> void:
	if not enemy.is_in_group("enemies"):
		queue_free()
		return
	_left -= delta
	if _left > 0.0:
		return
	_left = EVERY
	_done += 1
	var hit := damage / _ticks
	if kind == "bleed":   # moving makes it worse
		if enemy.global_position.distance_to(_was) > 0.35:
			hit *= 2.0
		_was = enemy.global_position
	if kind in ["drain", "contagion", "poison"]:    # Despair and Withered count for what already eats the monster
		hit *= Triggers.weakness(enemy, "chaos")
	Triggers.number_color = COLORS[kind] if kind != "fire" else Triggers.PLAIN
	if stats.get("slows", 0.0) > 0.0:
		enemy.slow(1.0)
		Net.effect(enemy, "slow", 1.0)
	if stats.get("chaos_cold", 0.0) > 0.0:
		enemy.take_hit(hit, Vector3.ZERO, false, "cold", stats.chaos_cold * 2.0)
	else:
		enemy.take_hit(hit, Vector3.ZERO)
	Triggers.number_color = Triggers.PLAIN
	if heal > 0.0 and is_instance_valid(Net.local_hero):
		Net.local_hero.heal(hit * heal)
	if _done >= _ticks:
		queue_free()
