extends Node
## Playing together. The host is the server: it runs all monsters. Every player moves his own
## hero, hits with his own spells, and rolls his own loot when a monster dies.
## All messages between players go through this file. To use another service later
## (Epic Online Services), only the part "Connecting" has to change.

signal status(text: String)

const Themes := preload("res://scripts/themes.gd")
const PORT := 24555
const FIND_PORT := 24556
const MAX_PLAYERS := 4
const CODE_LETTERS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const Hero := preload("res://scripts/hero.gd")
const DangerCircle := preload("res://scripts/danger_circle.gd")
const Loot := preload("res://scripts/loot.gd")
const Orb := preload("res://scripts/enemy_orb.gd")

var online := false
var hosting := false
var code := ""
var events := {}              # number -> event of this map
var map_seed := 0
var map_level := 1
## Where the group is: place "map" or "hideout", and for endgame maps the depth and the curses.
var trip := {"place": "map", "depth": 0, "mods": []}
var opened := {}               # the map that waits behind the portal of the map device: seed, depth, mods
var left_map := {}             # a map the group left with T: like opened, and what is already gone in it
var left_ground := {}          # what lay on the ground of left_map for me: loot and chests of events
var opened_chests := {}        # numbers of the chests I have opened in this map
var _built := 0                # monsters with a smaller number were there from the start
var challenge := 0             # how many levels the monsters are above the hero, from the red portal
var next_challenge := 1        # the number chosen at the red portal
var world: Node3D
var local_hero: Node3D
var others := {}               # player number -> the copy of his hero
var monsters := {}             # number -> monster, the same numbers for everybody
var menu_open := ""            # "menu", "window" or "" when the player is only playing
var _next_id := 0
var _circles := {}
var _shared := {}              # things players threw on the ground: number -> loot
var _next_shared := 0
var _next_circle := 0
var _ready_players := {}       # who has loaded the current map (only the host uses it)
var _finder: PacketPeerUDP
var _tick := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	randomize()
	map_seed = randi()
	map_level = Progress.level
	trip.tier = Progress.tier
	if Progress.level >= Tuning.max_level:
		trip.place = "hideout"
	multiplayer.peer_connected.connect(_on_joined)
	multiplayer.peer_disconnected.connect(_on_left)
	multiplayer.server_disconnected.connect(func() -> void:
		leave()
		Gems.message.emit("The host has left the game"))


func is_client() -> bool:
	return online and not hosting


func player_count() -> int:
	return 1 + others.size()


# --- Connecting ---

func host() -> bool:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(PORT, MAX_PLAYERS - 1) != OK:
		status.emit("Could not host. Is another copy already hosting on this PC?")
		return false
	multiplayer.multiplayer_peer = peer
	online = true
	hosting = true
	code = ""
	for i in 4:
		code += CODE_LETTERS[randi() % CODE_LETTERS.length()]
	_finder = PacketPeerUDP.new()
	_finder.bind(FIND_PORT)
	return true


## Finds the game with this code in the home network (or on this PC) and joins it.
func join(typed: String) -> bool:
	typed = typed.strip_edges().to_upper()
	if typed == "":
		status.emit("Type the code of the host first")
		return false
	status.emit("Looking for the game ...")
	var address := typed if "." in typed else await _find(typed)
	if address == "":
		status.emit("No game with this code was found in your network")
		return false
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(address, PORT) != OK:
		status.emit("Could not connect")
		return false
	multiplayer.multiplayer_peer = peer
	for i in 50:
		await get_tree().create_timer(0.1).timeout
		if peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			online = true
			hosting = false
			status.emit("Connected, loading the map ...")
			return true
	peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	status.emit("The host does not answer. A firewall may block the game")
	return false


func _find(wanted: String) -> String:
	var socket := PacketPeerUDP.new()
	socket.set_broadcast_enabled(true)
	socket.bind(0)
	var places := ["127.0.0.1", "255.255.255.255"]
	for own: String in IP.get_local_addresses():
		if own.count(".") == 3 and not own.begins_with("127."):
			places.append(own.get_slice(".", 0) + "." + own.get_slice(".", 1) + "." + own.get_slice(".", 2) + ".255")
	for i in 20:
		if i % 4 == 0:
			for place: String in places:
				socket.set_dest_address(place, FIND_PORT)
				socket.put_packet(("INFINITE PATH? " + wanted).to_utf8_buffer())
		await get_tree().create_timer(0.15).timeout
		while socket.get_available_packet_count() > 0:
			if socket.get_packet().get_string_from_utf8() == "INFINITE PATH! " + wanted:
				return socket.get_packet_ip()
	return ""


func leave() -> void:
	if not online:
		return
	multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	online = false
	hosting = false
	code = ""
	_ready_players.clear()
	if _finder:
		_finder.close()
		_finder = null
	next_map()


func _process(_delta: float) -> void:
	while _finder and _finder.get_available_packet_count() > 0:
		if _finder.get_packet().get_string_from_utf8() == "INFINITE PATH? " + code:
			_finder.set_dest_address(_finder.get_packet_ip(), _finder.get_packet_port())
			_finder.put_packet(("INFINITE PATH! " + code).to_utf8_buffer())


func _on_joined(id: int) -> void:
	if hosting:
		_load_map.rpc_id(id, map_seed, map_level, challenge, trip)
		Gems.message.emit("A player is joining")


func _on_left(id: int) -> void:
	_ready_players.erase(id)
	if others.has(id):
		if is_instance_valid(others[id]):
			others[id].queue_free()
		others.erase(id)
		Gems.message.emit("A player has left")


# --- Maps ---

## A new map for everybody. Only the host decides that. Heroes with the highest level come to the hideout instead.
func next_map(extra := 0) -> void:
	if is_client():
		return
	if Progress.level >= Tuning.max_level:
		left_map = {}
		_travel({"place": "hideout", "depth": 0, "mods": []}, randi(), 0)
	else:
		_travel({"place": "map", "depth": 0, "mods": []}, randi(), extra)


## Another character was chosen: he starts at home. A new one goes right into his first map.
func play() -> void:
	left_map = {}
	if Progress.level <= 1:
		next_map()
	else:
		_travel({"place": "hideout", "depth": 0, "mods": []}, randi(), 0)


func at_home() -> bool:
	return trip.place == "hideout"


func _travel(new_trip: Dictionary, new_seed: int, extra: int) -> void:
	if not at_home():
		opened_chests = {}
	_remember_ground(new_trip)
	trip = new_trip
	trip.tier = Progress.tier
	map_seed = new_seed
	challenge = extra
	map_level = Progress.level + challenge
	if online:
		_load_map.rpc(map_seed, map_level, challenge, trip)
	_reload()


## Home with the portal of T or of a boss. The group can always go back into the map, until another one is opened.
func go_home() -> void:
	if is_client():
		return
	left_map = {}
	if not at_home():
		var gone := []
		for id in _built:
			if not monsters.has(id) or not is_instance_valid(monsters[id]) or not monsters[id].is_in_group("enemies"):
				gone.append(id)
		var done := []
		for id: int in events:
			if not is_instance_valid(events[id]) or events[id].state == "done":
				done.append(id)
		left_map = {"seed": map_seed, "depth": trip.depth, "mods": trip.mods, "challenge": challenge, "gone": gone, "done": done, "chests": opened_chests,
				"spot": local_hero.global_position if is_instance_valid(local_hero) else Vector3.ZERO}
	_travel({"place": "hideout", "depth": 0, "mods": []}, randi(), 0)


func enter_left() -> void:
	if is_client() or left_map.is_empty():
		return
	opened_chests = left_map.chests
	_travel({"place": "map", "depth": left_map.depth, "mods": left_map.mods, "again": true, "spot": left_map.spot}, left_map.seed, left_map.challenge)


## One of the three maps the device shows for a depth: seed and curses. They change after a map was opened.
## Depth 0 is for levelling: the first of the three has no curse.
func offer(depth: int, place: int) -> Dictionary:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([Progress.offers, depth, place])
	var count := 1
	for from: int in Tuning.curses_from:
		if depth >= from:
			count = Tuning.curses_from[from]
	if depth == 0 and place == 0:
		count = 0
	var ids: Array = Tuning.map_curses.keys().filter(func(id: String) -> bool: return id != "gauntlet")
	var mods := []
	for i in count:
		# The three maps never have the same first curse.
		var pick: int = (hash([Progress.offers, depth]) + place * 3 + dice.randi() % 3) % ids.size() if i == 0 else dice.randi() % ids.size()
		while mods.has(ids[absi(pick) % ids.size()]):
			pick += 1
		mods.append(ids[absi(pick) % ids.size()])
	# Each of the three looks different.
	var others_look := []
	for before in place:
		others_look.append(Themes.of_seed(offer(depth, before).seed))
	var fresh := dice.randi()
	while others_look.has(Themes.of_seed(fresh)):
		fresh = dice.randi()
	return {"seed": fresh, "mods": mods}


## The host chose a map at the device: a portal opens next to it. extra: levels above the hero, for depth 0.
func open_map(depth: int, chosen: Dictionary, extra := 0) -> void:
	if is_client() or not at_home():
		return
	Progress.next_offers()
	_map_opened(map_seed, {"seed": chosen.seed, "depth": depth, "mods": chosen.mods, "extra": depth if depth > 0 else extra})
	_tell(&"_map_opened", [map_seed, opened])


@rpc("authority", "call_remote", "reliable")
func _map_opened(his_seed: int, what: Dictionary) -> void:
	if his_seed != map_seed or world == null:
		return
	opened = what
	Sound.play("spirit")
	world.open_gate("map", Vector3(4.5, 0, -8.5))


func enter_opened() -> void:
	if not is_client() and not opened.is_empty():
		left_map = {}
		_travel({"place": "map", "depth": opened.depth, "mods": opened.mods}, opened.seed, opened.extra)


## The curses and the difficulty of this map: mod multiplies, more adds up.
func mod(stat: String) -> float:
	var all: float = Tuning.tiers[trip.get("tier", 0)].gives.get(stat, 1.0)
	for id: String in trip.mods:
		all *= Tuning.map_curses[id].gives.get(stat, 1.0)
	return all


func more(stat: String) -> int:
	var sum := 0
	for id: String in trip.mods:
		sum += int(Tuning.map_curses[id].gives.get(stat, 0))
	return sum


## T: a portal home at this spot, at any level.
func call_home(spot: Vector3) -> void:
	if is_client():
		_call_home.rpc_id(1, map_seed, spot)
	elif at_home():
		Gems.message.emit("You are at home")
	else:
		_home_gate(map_seed, spot)
		_tell(&"_home_gate", [map_seed, spot])


@rpc("any_peer", "call_remote", "reliable")
func _call_home(his_seed: int, spot: Vector3) -> void:
	if not hosting or his_seed != map_seed or world == null:
		return
	if at_home():
		_say.rpc_id(multiplayer.get_remote_sender_id(), "You are at home")
		return
	_home_gate(map_seed, spot)
	_tell(&"_home_gate", [map_seed, spot])


@rpc("authority", "call_remote", "reliable")
func _say(text: String) -> void:
	Gems.message.emit(text)


@rpc("authority", "call_remote", "reliable")
func _home_gate(his_seed: int, spot: Vector3) -> void:
	if his_seed == map_seed and world:
		Sound.play("blink")
		world.open_gate("home", spot)


@rpc("authority", "call_remote", "reliable")
func _load_map(new_seed: int, new_level: int, new_challenge: int, new_trip: Dictionary) -> void:
	online = true   # this can arrive before join() has noticed the connection
	hosting = false
	if not new_trip.has("again") and new_trip.place == "map":
		opened_chests = {}
	_remember_ground(new_trip)   # before the seed changes
	map_seed = new_seed
	map_level = new_level
	challenge = new_challenge
	trip = new_trip
	left_map = {}
	_reload()


func _reload() -> void:
	_ready_players.clear()
	world = null
	menu_open = ""
	get_tree().paused = false
	get_tree().reload_current_scene.call_deferred()


## Called first when a map is built. The seed makes the map the same for everybody.
func enter_world(new_world: Node3D) -> void:
	world = new_world
	monsters.clear()
	others.clear()
	_circles.clear()
	_shared.clear()
	events.clear()
	next_challenge = 1
	_next_id = 0
	seed(map_seed)


func finish_world(hero: Node3D) -> void:
	local_hero = hero
	randomize()
	_built = _next_id
	if not at_home():
		opened = {}
	if trip.has("again"):
		_take_away_what_is_gone()
		_put_back_on_ground()
	if is_client():
		_world_loaded.rpc_id(1, map_seed)


## Before the group goes home: loot and event chests stay where they are, for the way back. Every player has his own.
func _remember_ground(new_trip: Dictionary) -> void:
	if at_home():
		return   # from home into a map: it is used in _put_back_on_ground, or it is for another map
	left_ground = {}
	if new_trip.place != "hideout" or world == null:
		return
	var loot := []
	for thing: Node3D in get_tree().get_nodes_in_group("loot"):
		var shared: bool = thing.shared_id >= 0
		if not shared or not is_client():   # what players threw away belongs to all, the host keeps it
			loot.append([thing.item, thing.global_position, shared])
	var chests := []
	for chest: Node3D in get_tree().get_nodes_in_group("chests"):
		if chest.event_name != "":
			chests.append([chest.global_position, chest.event_name])
	left_ground = {"seed": map_seed, "loot": loot, "chests": chests}


func _put_back_on_ground() -> void:
	if left_ground.get("seed", -1) != map_seed:
		return
	for thing: Array in left_ground.loot:
		if thing[2]:
			_share(thing[0], thing[1], 0)
		else:
			var loot := Loot.new()
			loot.item = thing[0]
			loot.position = thing[1]
			world.add_child(loot)
	for one: Array in left_ground.chests:
		var chest: Node3D = load("res://scripts/chest.gd").new()
		chest.hero = local_hero
		chest.golden = true
		chest.event_name = one[1]
		chest.position = one[0]
		world.add_child(chest)
	left_ground = {}


## The group comes back into a map: dead monsters stay dead, finished events and open chests are gone.
func _take_away_what_is_gone() -> void:
	for chest: Node3D in get_tree().get_nodes_in_group("chests"):
		if opened_chests.has(chest.number):
			chest.remove_from_group("chests")
			chest.queue_free()
	if is_client():
		return   # the news of the host tells the rest
	for id: int in left_map.get("gone", []):
		if monsters.has(id):
			monsters[id].remove_from_group("enemies")
			monsters[id].remove_from_group("boss")
			monsters[id].queue_free()
	for id: int in left_map.get("done", []):
		if events.has(id):
			events[id].state = "done"
			events[id].remove_from_group("events")
			events[id].queue_free()
	left_map = {}
	if get_tree().get_nodes_in_group("boss").is_empty():
		world.open_portal()


## A player has built the map and now needs to know what is still alive in it.
@rpc("any_peer", "call_remote", "reliable")
func _world_loaded(his_seed: int) -> void:
	if not hosting or his_seed != map_seed or world == null:
		return
	var alive := []
	for id: int in monsters:
		var monster: Node3D = monsters[id]
		if is_instance_valid(monster) and monster.is_in_group("enemies"):
			alive.append([id, monster.kind, monster.rank, monster.abilities, monster.global_position, monster.size, monster.net_news(), monster.event])
	var id := multiplayer.get_remote_sender_id()
	_ready_players[id] = true
	_snapshot.rpc_id(id, alive, not at_home() and get_tree().get_nodes_in_group("boss").is_empty(), _all_event_news())
	_challenge_news.rpc_id(id, map_seed, next_challenge)
	for portal: Node3D in get_tree().get_nodes_in_group("portal"):
		if portal.kind == "map":
			_map_opened.rpc_id(id, map_seed, opened)
		elif portal.kind == "back":
			_back_gate.rpc_id(id, map_seed, {"depth": left_map.depth})
		elif portal.kind == "home":
			_home_gate.rpc_id(id, map_seed, portal.global_position)
	for number: int in _shared:
		if is_instance_valid(_shared[number]):
			_show_drop.rpc_id(id, map_seed, number, _shared[number].item, _shared[number].global_position, 0)


@rpc("authority", "call_remote", "reliable")
func _back_gate(his_seed: int, what: Dictionary) -> void:
	if his_seed == map_seed and world:
		left_map = what
		world.open_gate("back", Vector3(3.4, 0, -3.0))


@rpc("authority", "call_remote", "reliable")
func _snapshot(alive: Array, portal_open: bool, event_states: Dictionary) -> void:
	for id: int in event_states:
		if events.has(id) and is_instance_valid(events[id]):
			events[id].apply_news(event_states[id], true)
	var known := {}
	for entry: Array in alive:
		known[entry[0]] = true
		if not monsters.has(entry[0]):
			_spawn(entry[0], entry[1], entry[2], entry[3], entry[4], entry[5], entry[7])
		monsters[entry[0]].apply_news(entry[4], entry[6])
	for id: int in monsters.keys():
		if not known.has(id):
			monsters[id].remove_from_group("enemies")
			monsters[id].remove_from_group("boss")
			monsters[id].queue_free()
	if portal_open:
		world.open_portal()


## Somebody clicked a number at the red portal. The host tells everybody.
func choose_challenge(number: int) -> void:
	if is_client():
		_choose_challenge.rpc_id(1, map_seed, number)
	elif not heroes().any(func(one: Node3D) -> bool: return one.wants_to_leave == 2):   # not after someone agreed
		next_challenge = clampi(number, 1, Tuning.challenge_most)
		_tell(&"_challenge_news", [map_seed, next_challenge])


@rpc("any_peer", "call_remote", "reliable")
func _choose_challenge(his_seed: int, number: int) -> void:
	if hosting and his_seed == map_seed:
		choose_challenge(number)


@rpc("authority", "call_remote", "reliable")
func _challenge_news(his_seed: int, number: int) -> void:
	if his_seed == map_seed:
		next_challenge = number


## Sends something to every player who has loaded the map.
func _tell(method: StringName, arguments: Array) -> void:
	if not hosting:
		return
	for id: int in _ready_players:
		callv("rpc_id", [id, method] + arguments)


# --- Heroes ---

## All heroes in the map, the own one first.
func heroes() -> Array[Node3D]:
	var all: Array[Node3D] = []
	if is_instance_valid(local_hero):
		all.append(local_hero)
	for id: int in others:
		if is_instance_valid(others[id]):
			all.append(others[id])
	return all


## What a monster goes for: a hero, or a minion that is clearly closer.
func nearest_target(spot: Vector3, minions := true) -> Node3D:
	var best := nearest_hero(spot)
	if not minions or not is_instance_valid(best):
		return best
	var gap := best.global_position.distance_to(spot) - 1.5
	for minion: Node3D in get_tree().get_nodes_in_group("minions"):
		if minion.kind in ["skull", "swarm"]:    # nobody can hit them
			continue
		var far: float = minion.global_position.distance_to(spot) * (0.35 if minion.stats.get("taunt", false) else 1.0)   # Meat Shield
		if far < gap:
			gap = far
			best = minion
	return best


func nearest_hero(spot: Vector3) -> Node3D:
	var best: Node3D = local_hero
	var best_distance := INF
	for hero in heroes():
		var distance := hero.global_position.distance_to(spot)
		if not hero.is_dead() and distance < best_distance:
			best_distance = distance
			best = hero
	return best


func _physics_process(_delta: float) -> void:
	if not online or world == null or not is_instance_valid(local_hero):
		return
	_tick += 1
	if _tick % 2 == 0:
		_hero_state.rpc(map_seed, local_hero.net_state())
	if hosting and _tick % 3 == 0:
		_send_monsters()


@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _hero_state(his_seed: int, state: Array) -> void:
	if world == null or his_seed != map_seed or not is_instance_valid(local_hero):
		return
	var id := multiplayer.get_remote_sender_id()
	if not others.has(id):
		var copy := Hero.new()
		copy.player = id
		copy.position = state[0]
		others[id] = copy
		world.add_child(copy)
	others[id].apply_state(state)


## Tells the others what the own hero does, so they see it: a spell, a swing or a roll.
func hero_does(action: String, stats: Dictionary, way: Vector3) -> void:
	if online:
		_hero_did.rpc(map_seed, action, stats, way)


@rpc("any_peer", "call_remote", "reliable")
func _hero_did(his_seed: int, action: String, stats: Dictionary, way: Vector3) -> void:
	var id := multiplayer.get_remote_sender_id()
	if his_seed == map_seed and others.has(id):
		others[id].show_action(action, stats, way)


## The host found that a monster hit the hero of another player.
func hurt_player(id: int, damage: float, element := "") -> void:
	if hosting and _ready_players.has(id):
		_hurt.rpc_id(id, damage, element)


@rpc("authority", "call_remote", "reliable")
func _hurt(damage: float, element: String) -> void:
	if is_instance_valid(local_hero):
		local_hero.take_hit(damage, element)


# --- Monsters ---

func register(monster: Node3D) -> void:
	if monster.net_id < 0:
		monster.net_id = _next_id
		_next_id += 1
	monsters[monster.net_id] = monster
	monster.tree_exiting.connect(func() -> void:
		if monsters.has(monster.net_id) and is_same(monsters[monster.net_id], monster):
			monsters.erase(monster.net_id))


## A new monster during the game: helpers of a boss, or the halves of a splitting one.
func spawn_monster(kind: String, spot: Vector3, size := 0.0, rank := "normal", abilities := [], event := -1) -> void:
	if world == null:
		return
	var monster := _make_monster(-1, kind, rank, abilities, spot, size, event)
	_tell(&"_spawn", [monster.net_id, kind, rank, abilities, spot, size, event])
	monster.wake()


@rpc("authority", "call_remote", "reliable")
func _spawn(id: int, kind: String, rank: String, abilities: Array, spot: Vector3, size: float, event: int) -> void:
	if world:
		_make_monster(id, kind, rank, abilities, spot, size, event)


func _make_monster(id: int, kind: String, rank: String, abilities: Array, spot: Vector3, size: float, event := -1) -> Node3D:
	var monster: Node3D = load("res://scripts/monster.gd").new()
	monster.net_id = id
	monster.event = event
	monster.set_kind(kind)
	monster.set_rank(rank, abilities)
	if size > 0.0:
		monster.size = size
	monster.hero = local_hero
	monster.map = world.get_map()
	monster.position = spot
	world.add_child(monster)
	return monster


func _send_monsters() -> void:
	if _ready_players.is_empty():
		return
	var ids := PackedInt32Array()
	var data := PackedFloat32Array()
	for id: int in monsters:
		var monster: Node3D = monsters[id]
		if not is_instance_valid(monster) or not monster.is_chasing():
			continue
		ids.append(id)
		data.append_array(monster.net_numbers())
		if ids.size() >= 40:
			_tell(&"_monster_states", [map_seed, ids, data])
			ids = PackedInt32Array()
			data = PackedFloat32Array()
	if not ids.is_empty():
		_tell(&"_monster_states", [map_seed, ids, data])


@rpc("authority", "call_remote", "unreliable", 2)
func _monster_states(his_seed: int, ids: PackedInt32Array, data: PackedFloat32Array) -> void:
	if his_seed != map_seed or world == null:
		return
	for i in ids.size():
		if monsters.has(ids[i]) and is_instance_valid(monsters[ids[i]]):
			monsters[ids[i]].apply_numbers(data.slice(i * 6, i * 6 + 6))


## Something happened to a monster on the host: "woke", "windup" or "died".
func monster_event(monster: Node3D, event: String, details: Array) -> void:
	_tell(&"_monster_event", [monster.net_id, event, details])


@rpc("authority", "call_remote", "reliable")
func _monster_event(id: int, event: String, details: Array) -> void:
	if monsters.has(id) and is_instance_valid(monsters[id]):
		monsters[id].on_event(event, details)


## A player who is not the host hit a monster.
func send_hit(monster: Node3D, damage: float, push: Vector3, element: String, power: float, boost: float, extra: Dictionary) -> void:
	_hit.rpc_id(1, map_seed, monster.net_id, damage, push, element, power, boost, extra)


@rpc("any_peer", "call_remote", "reliable")
func _hit(his_seed: int, id: int, damage: float, push: Vector3, element: String, power: float, boost: float, extra: Dictionary) -> void:
	if hosting and his_seed == map_seed and monsters.has(id) and is_instance_valid(monsters[id]):
		monsters[id].take_hit(damage, push, true, element, power, boost, extra)


## A player who is not the host does something else than damage to a monster: "thaw", "slow", "stun" or "weaken".
func effect(monster: Node3D, what: String, time := 0.0) -> void:
	if is_client():
		_effect.rpc_id(1, map_seed, monster.net_id, what, time)


@rpc("any_peer", "call_remote", "reliable")
func _effect(his_seed: int, id: int, what: String, time: float) -> void:
	if hosting and his_seed == map_seed and monsters.has(id) and is_instance_valid(monsters[id]):
		match what:
			"thaw": monsters[id].thaw()
			"slow": monsters[id].slow(minf(time, 10.0))
			"stun": monsters[id].stun(minf(time, 4.0))
			"weaken": monsters[id].weaken(minf(time, 10.0))


# --- Things players throw on the ground. The host decides who gets them, so nothing is doubled ---

func drop_item(item: Dictionary, spot: Vector3) -> void:
	if is_client():
		_drop_item.rpc_id(1, map_seed, item, spot)
	else:
		_share(item, spot, 1)


@rpc("any_peer", "call_remote", "reliable")
func _drop_item(his_seed: int, item: Dictionary, spot: Vector3) -> void:
	var id := multiplayer.get_remote_sender_id()
	if hosting and his_seed == map_seed and world:
		_share(item, spot, id)
	else:
		_give_back.rpc_id(id, item)   # the map has just changed


@rpc("authority", "call_remote", "reliable")
func _give_back(item: Dictionary) -> void:
	if not Gems.add_item(item) and is_instance_valid(local_hero):
		local_hero.throw_away(item)


func _share(item: Dictionary, spot: Vector3, from: int) -> void:
	_next_shared += 1
	_show_drop(map_seed, _next_shared, item, spot, from)
	_tell(&"_show_drop", [map_seed, _next_shared, item, spot, from])


## The hero of a player number, the own one too.
func _hero_of(id: int) -> Node3D:
	return local_hero if id == multiplayer.get_unique_id() else others.get(id, null)


@rpc("authority", "call_remote", "reliable")
func _show_drop(his_seed: int, number: int, item: Dictionary, spot: Vector3, from: int) -> void:
	if his_seed != map_seed or world == null:
		return
	var loot := Loot.new()
	loot.item = item
	loot.shared_id = number
	loot.mine = from == multiplayer.get_unique_id()
	loot.position = spot
	_shared[number] = loot
	world.add_child(loot)
	var thrower := _hero_of(from)
	if is_instance_valid(thrower):
		loot.throw_from(thrower.global_position)
		if not loot.mine:
			Gems.message.emit("%s dropped: %s" % [thrower.hero_name(), Gems.stack_name(item)])


func take_shared(number: int) -> void:
	if is_client():
		_take_shared.rpc_id(1, map_seed, number)
	else:
		_give(number, 1)


@rpc("any_peer", "call_remote", "reliable")
func _take_shared(his_seed: int, number: int) -> void:
	if hosting and his_seed == map_seed:
		_give(number, multiplayer.get_remote_sender_id())


## The first one who asks gets it.
func _give(number: int, id: int) -> void:
	if _shared.has(number):
		_gone(map_seed, number, id)
		_tell(&"_gone", [map_seed, number, id])


@rpc("authority", "call_remote", "reliable")
func _gone(his_seed: int, number: int, id: int) -> void:
	if his_seed != map_seed or not _shared.has(number):
		return
	var loot: Node3D = _shared[number]
	_shared.erase(number)
	if is_instance_valid(loot):
		loot.given_to(_hero_of(id), id == multiplayer.get_unique_id())


# --- Events: the Rift, the Blood Circle, the Spectral Cat ---

func event_news(event: Node3D) -> void:
	_tell(&"_event_news", [map_seed, event.id, event.news()])


@rpc("authority", "call_remote", "reliable")
func _event_news(his_seed: int, id: int, news: Array) -> void:
	if his_seed == map_seed and events.has(id) and is_instance_valid(events[id]):
		events[id].apply_news(news)


func _all_event_news() -> Dictionary:
	var all := {}
	for id: int in events:
		all[id] = events[id].news() if is_instance_valid(events[id]) else ["done"]
	return all


## Somebody pressed F at an event. Only the host starts it.
func use_event(id: int) -> void:
	if is_client():
		_use_event.rpc_id(1, map_seed, id)
	elif events.has(id) and is_instance_valid(events[id]):
		events[id].start()


@rpc("any_peer", "call_remote", "reliable")
func _use_event(his_seed: int, id: int) -> void:
	if hosting and his_seed == map_seed:
		use_event(id)


# --- Danger circles and orbs: every player checks only his own hero ---

func add_circle(spot: Vector3, radius: float, time: float, damage: float, element := "fire") -> int:
	_next_circle += 1
	_circle(_next_circle, spot, radius, time, damage, element)
	_tell(&"_circle", [_next_circle, spot, radius, time, damage, element])
	return _next_circle


@rpc("authority", "call_remote", "reliable")
func _circle(id: int, spot: Vector3, radius: float, time: float, damage: float, element: String) -> void:
	if world == null:
		return
	var circle := DangerCircle.new()
	circle.hero = local_hero
	circle.radius = radius
	circle.time = time
	circle.damage = damage
	circle.element = element
	circle.position = spot
	_circles[id] = circle
	world.add_child(circle)


func remove_circle(id: int) -> void:
	_uncircle(id)
	_tell(&"_uncircle", [id])


@rpc("authority", "call_remote", "reliable")
func _uncircle(id: int) -> void:
	if _circles.has(id) and is_instance_valid(_circles[id]):
		_circles[id].queue_free()
	_circles.erase(id)


func add_orb(spot: Vector3, way: Vector3, damage: float, color: Color, element := "") -> void:
	_orb(spot, way, damage, color, element)
	_tell(&"_orb", [spot, way, damage, color, element])


@rpc("authority", "call_remote", "reliable")
func _orb(spot: Vector3, way: Vector3, damage: float, color: Color, element: String) -> void:
	if world == null:
		return
	Sound.play("bolt")
	var orb := Orb.new()
	orb.hero = local_hero
	orb.way = way
	orb.damage = damage
	orb.element = element
	orb.color = color
	orb.position = spot
	world.add_child(orb)
