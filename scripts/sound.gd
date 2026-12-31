extends Node
## Plays the sounds in res://sounds. Use: Sound.play("hit")
## To replace a sound, put another .wav file with the same name there.

const FOLDER := "res://sounds/"
const NAMES := ["swing", "hit", "kill", "hurt", "hero_death", "warning", "roll", "fire_cast", "explosion",
		"frost", "lightning", "potion", "pickup", "socket", "cut", "no_mana", "level_up", "bolt", "roar", "chest", "comet",
		"arrow", "slam", "poison", "spirit",
		"heavy", "stab", "knife", "crossbow", "siege", "snipe", "lance", "bone", "bones", "wisp", "blink", "leap", "dash", "rocket", "throw", "glass",
		"build", "buff", "shade", "wind", "pact", "crit", "legendary", "boss_down"]

const GAPS := {"crit": 150, "hit": 60, "kill": 60, "bones": 120}   # shortest time in ms between two of the same

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _last_time := {}
var _next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for sound: String in NAMES:
		_streams[sound] = AudioStreamWAV.load_from_file(FOLDER + sound + ".wav")
	for i in 28:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)


func play(sound: String) -> void:
	# The same sound many times at once would only be loud and ugly.
	var now := Time.get_ticks_msec()
	if now - int(_last_time.get(sound, -1000)) < int(GAPS.get(sound, 45)) or Tuning.sound_volume * Settings.volume <= 0.0:
		return
	_last_time[sound] = now
	var player := _players[_next]
	_next = (_next + 1) % _players.size()
	player.stream = _streams[sound]
	player.volume_db = linear_to_db(Tuning.sound_volume * Settings.volume)
	player.pitch_scale = randf_range(0.93, 1.07)
	player.play()
