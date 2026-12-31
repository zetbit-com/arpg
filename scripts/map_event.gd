extends Node3D
## Something special in a map: the Rift, the Blood Circle or the Last Journey (see event_*.gd).
## It wakes up, sends many monsters, and leaves a chest. The host runs it, the others follow his news.

const Effects := preload("res://scripts/effects.gd")
const Shapes := preload("res://scripts/shapes.gd")
const Chest := preload("res://scripts/chest.gd")

var id := 0                 # its place in Net.events, the same for all players
var map: Node3D
var index := 0              # where it is on the path of the map
var title := ""
var color := Color.WHITE
var hint := ""              # text for F, "" when it starts by itself
var state := "waiting"      # waiting, running, done
var _label := Label3D.new()


func _ready() -> void:
	add_to_group("events")
	Net.events[id] = self
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.font_size = 48
	_label.outline_size = 14
	_label.pixel_size = 0.007
	_label.modulate = color.lightened(0.45)
	_label.position.y = 2.9
	_label.text = title + ("\n[F]  " + hint if hint != "" else "")
	_label.visible = hint != ""
	add_child(_label)
	_build()


## What it looks like while it waits.
func _build() -> void:
	pass


## The place where F works and where the minimap shows it.
func spot() -> Vector3:
	return global_position


## F next to it. Returns false when there is nothing to do.
func use() -> bool:
	if hint == "" or state != "waiting":
		return false
	Net.use_event(id)
	return true


## Only the host.
func start() -> void:
	if state != "waiting" or Net.is_client():
		return
	state = "running"
	_begin()
	_on_start()
	Net.event_news(self)


func finish() -> void:
	if state != "running" or Net.is_client():
		return
	state = "done"
	Net.event_news(self)
	_end()


## The host prepares what will come.
func _begin() -> void:
	pass


## Every player: the look when it wakes up, and when it is over.
func _on_start() -> void:
	_label.visible = false
	Sound.play("roar")
	Gems.message.emit(title)


func _on_done() -> void:
	pass


func _end() -> void:
	_label.visible = false
	remove_from_group("events")
	Sound.play("level_up")
	Gems.message.emit("%s is over.   A chest appears" % title)
	_on_done()
	var chest := Chest.new()
	chest.hero = Net.local_hero
	chest.golden = true
	chest.event_name = title
	chest.position = _chest_spot()
	get_parent().add_child(chest)
	Effects.wave(get_parent(), chest.position, 3.0, Color(color * 1.5, 0.95), 0.5)
	Effects.burst(get_parent(), chest.position + Vector3.UP * 0.5, color.lightened(0.5), Color(color, 0.0), 30, 6.0, 0.17, 0.9, 3.0)


func _chest_spot() -> Vector3:
	return global_position


# --- News for players who are not the host ---

func news() -> Array:
	return [state] + _more_news()


func _more_news() -> Array:
	return []


func _read_more(_more: Array) -> void:
	pass


## late: for a player who has just joined. He gets no chest for what is already over.
func apply_news(fresh: Array, late := false) -> void:
	_read_more(fresh.slice(1))
	if fresh[0] == state:
		return
	var before := state
	state = fresh[0]
	if state == "running":
		_on_start()
	elif late:
		queue_free()
	else:
		if before == "waiting":
			_on_start()
		_end()


# --- Monsters ---

func monsters_left() -> int:
	return get_tree().get_nodes_in_group("enemies").filter(func(enemy: Node3D) -> bool: return enemy.event == id).size()


func _how_many() -> int:
	return roundi(Tuning.at_level(Tuning.event_monsters, Net.map_level) * Net.mod("event_monsters") * (1.0 + 0.3 * (Net.player_count() - 1)))


func _spawn(at: Vector3, rank := "normal") -> void:
	var abilities := []
	if rank != "normal":
		abilities = [["Swift", "Sturdy", "Savage"].pick_random()]
	var kinds := Tuning.monster_kinds.keys().filter(func(kind: String) -> bool: return Net.map_level >= Tuning.monster_kinds[kind].from_level)
	var kind: String = "brute" if randf() < 0.55 else kinds.pick_random()
	Net.spawn_monster(kind, at, 0.0, rank, abilities, id)


## A free place around a spot, not on top of a hero.
func _free_place(middle: Vector3, near: float, far: float) -> Vector3:
	for i in 40:
		var place := middle + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(near, far)
		if map.is_free(place) and Net.heroes().all(func(one: Node3D) -> bool: return one.global_position.distance_to(place) > 2.0):
			return place
	return middle


func _alive_heroes() -> Array:
	return Net.heroes().filter(func(one: Node3D) -> bool: return not one.is_dead())


## A line for the screen while it runs.
func status() -> String:
	var left := monsters_left()
	return "%s      %d monster%s left" % [title, left, "" if left == 1 else "s"]
