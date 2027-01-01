extends Node
## Calm music: one piece for home and the menu, three for the kinds of maps, one while a boss is awake.
## The files in res://music are made by tools/make_music.py. Another .ogg with the same name works too.

const FOLDER := "res://music/"
const OF_THEME := {"meadow": "meadow", "beach": "meadow", "autumn": "meadow", "snow": "frost", "cave": "frost",
		"desert": "embers", "swamp": "embers", "lava": "embers"}
const Themes := preload("res://scripts/themes.gd")

var playing := ""
var _players := {}      # name of the piece -> AudioStreamPlayer, made when it is needed
var _heard := {}        # how loud each one is now, 0 to 1
var _look_left := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	_look_left -= delta
	if _look_left <= 0.0:
		_look_left = 0.4
		playing = _wanted()
		if playing != "" and not _players.has(playing):
			_load(playing)
	var full := Tuning.music_volume * Settings.music
	for piece: String in _players:
		var player: AudioStreamPlayer = _players[piece]
		var goal := 1.0 if piece == playing and full > 0.0 else 0.0
		_heard[piece] = move_toward(_heard[piece], goal, delta / Tuning.music_fade)
		if _heard[piece] <= 0.0:
			player.stream_paused = true    # goes on from here the next time
			continue
		if not player.playing:
			player.play()
		player.stream_paused = false
		player.volume_db = linear_to_db(maxf(full * sqrt(_heard[piece]), 0.0001))


func _wanted() -> String:
	if not is_instance_valid(Net.world):
		return ""       # the window of the settings tool
	if Net.at_home() or Net.menu_open == "start":
		return "home"
	for boss in get_tree().get_nodes_in_group("boss"):
		if boss.is_awake():
			return "boss"
	return OF_THEME.get(Themes.current(), "meadow")


func _load(piece: String) -> void:
	var stream := AudioStreamOggVorbis.load_from_file(FOLDER + piece + ".ogg")
	if stream == null:
		push_error("The music %s is missing" % piece)
		return
	stream.loop = true
	var player := AudioStreamPlayer.new()
	player.stream = stream
	add_child(player)
	_players[piece] = player
	_heard[piece] = 0.0
