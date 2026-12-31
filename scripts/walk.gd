extends Node3D
## Swings legs and arms and bounces the body while its owner moves.

var body: Node3D
var limbs: Array = []       # [pivot, phase, how far it swings]
var busy: Node3D            # this limb does something else now, for example it casts
var floats := false         # hovers instead of walking
var _last := Vector3.INF
var _step := randf() * TAU
var _power := 0.0


func _physics_process(delta: float) -> void:
	var moved := 0.0 if _last == Vector3.INF else minf(global_position.distance_to(_last), 0.5)
	_last = global_position
	if floats:
		_step += delta * 3.0
		body.position.y = 0.12 + sin(_step) * 0.07
		return
	if moved < 0.002 and _power <= 0.0:
		return
	_power = clampf(_power + moved * 3.0 - delta * 4.0, 0.0, 1.0)
	_step += moved * 4.0 / global_basis.get_scale().y
	for limb: Array in limbs:
		if limb[0] == busy:
			continue
		limb[0].rotation.x = sin(_step + limb[1]) * 0.75 * limb[2] * _power
	body.position.y = absf(sin(_step)) * 0.09 * _power
	body.rotation.z = sin(_step) * 0.06 * _power
