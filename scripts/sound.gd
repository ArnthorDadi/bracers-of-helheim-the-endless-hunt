class_name Sound
extends Node
## Plays effects and music. Creates itself on first use and outlives scene changes,
## so music carries on between the title and the game.

const PLAYERS := 24
## Beyond this distance on the ground, nothing is heard.
const HEARING := 1000.0
const CROSSFADE := 1.6
const SILENT := -60.0
## Added to both volumes. Measured, so a normal fight lands near -20 LUFS.
const BOOST := 6.0
## Volume in decibels, random pitch range, and the shortest time between two plays.
## Heavy fights ask for dozens of hits a second. The last number keeps that from turning into noise.
const EFFECTS := {
	&"throw": [-9.0, 0.12, 0.05],
	&"slam": [-6.0, 0.08, 0.08],
	&"frost": [-11.0, 0.06, 0.08],
	&"hit": [-8.0, 0.18, 0.045],
	&"crit": [-6.0, 0.1, 0.07],
	&"thunder": [-7.0, 0.1, 0.1],
	&"draugr_die": [-10.0, 0.18, 0.06],
	&"draugr_wake": [-12.0, 0.2, 0.7],
	&"swipe": [-14.0, 0.15, 0.09],
	&"bow_draw": [-15.0, 0.1, 0.1],
	&"bow_shoot": [-8.0, 0.1, 0.05],
	&"arrow_hit": [-14.0, 0.15, 0.05],
	&"hurt": [-4.0, 0.08, 0.1],
	&"heartbeat": [-7.0, 0.02, 0.3],
	&"death": [-2.0, 0.0, 0.5],
	&"explode": [-8.0, 0.15, 0.07],
	&"step": [-25.0, 0.2, 0.1],
	&"rattle": [-9.0, 0.05, 0.2],
	&"chest": [-6.0, 0.0, 0.1],
	&"drop_rare": [-7.0, 0.03, 0.25],
	&"drop_mythic": [-5.0, 0.0, 0.25],
	&"pickup": [-15.0, 0.01, 0.06],
	&"pickup_rare": [-7.0, 0.0, 0.2],
	&"heal": [-12.0, 0.05, 0.1],
	&"portal": [-5.0, 0.0, 0.5],
	&"portal_enter": [-6.0, 0.0, 0.5],
	&"bloat_swell": [-12.0, 0.1, 0.15],
	&"bloat_burst": [-6.0, 0.1, 0.06],
	&"last_stand": [-4.0, 0.0, 0.5],
	&"axe_spin": [-7.0, 0.08, 0.1],
	&"axe_catch": [-8.0, 0.05, 0.1],
	&"block": [-9.0, 0.12, 0.06],
	&"chant": [-10.0, 0.08, 0.8],
	&"wolf_growl": [-9.0, 0.15, 0.1],
	&"hex": [-9.0, 0.1, 0.1],
	&"blink": [-6.0, 0.06, 0.2],
	&"boss_roar": [-3.0, 0.06, 0.8],
	&"boss_fall": [-3.0, 0.0, 0.5],
	&"boss_slam": [-3.0, 0.06, 0.1],
	&"streak": [-8.0, 0.0, 0.2],
	&"land": [-8.0, 0.06, 0.2],
	&"dodge": [-8.0, 0.08, 0.1],
	&"howl": [-6.0, 0.1, 0.6],
	&"grave": [-10.0, 0.2, 0.09],
	&"ui_move": [-22.0, 0.03, 0.04],
	&"ui_press": [-13.0, 0.0, 0.04],
	&"open": [-12.0, 0.04, 0.05],
	&"socket": [-12.0, 0.06, 0.04],
	&"power_up": [-11.0, 0.0, 0.15],
	&"equip": [-9.0, 0.04, 0.05],
	&"salvage": [-10.0, 0.06, 0.05],
	&"reroll": [-9.0, 0.04, 0.05],
	&"norns": [-7.0, 0.0, 0.5],
	&"rest": [-9.0, 0.0, 0.5],
	&"anvil": [-7.0, 0.03, 0.3],
	&"shrine": [-8.0, 0.0, 0.5],
	&"cairn": [-8.0, 0.0, 0.5],
}
const MUSIC: Array[StringName] = [&"title", &"dungeon", &"boss"]

## Which track is on, and how often each effect has played.
static var music_playing := &""
static var play_counts := {}

static var _node: Sound

var _streams := {}
var _last_played := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _clock := 0.0
var _music: AudioStreamPlayer
## Its own dice, so sound never changes how a fight or a scripted test plays out.
var _rng := RandomNumberGenerator.new()


static func play(id: StringName, quieter: float = 0.0, pitch: float = 1.0) -> void:
	_instance()._play(id, quieter, pitch)


## An effect somewhere in the level. Quieter further from the listener.
static func play_at(id: StringName, at: Vector2, listener: Vector2) -> void:
	var distance := at.distance_to(listener) / HEARING
	if distance < 1.0:
		play(id, distance * 20.0)


## Fades over to a track. Does nothing when it is already on.
static func play_music(id: StringName) -> void:
	if id != music_playing:
		music_playing = id
		_instance()._start_music(id)


static func apply_settings() -> void:
	_instance()
	for bus: Array in [[&"Effects", Settings.sound_volume], [&"Music", Settings.music_volume]]:
		var index := AudioServer.get_bus_index(bus[0])
		AudioServer.set_bus_mute(index, bus[1] <= 0.0)
		# Squared, because ears hear loudness on a curve.
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(0.0001, bus[1] * bus[1])) + BOOST)


static func _instance() -> Sound:
	if _node == null:
		_node = Sound.new()
		_node.process_mode = Node.PROCESS_MODE_ALWAYS
		for bus: StringName in [&"Effects", &"Music"]:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
		# Big fights stack many sounds. This keeps the sum from distorting.
		AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
		for id: StringName in EFFECTS:
			_node._streams[id] = load("res://assets/audio/sfx/%s.ogg" % id)
		for i: int in PLAYERS:
			var player := AudioStreamPlayer.new()
			player.bus = &"Effects"
			_node.add_child(player)
			_node._players.append(player)
		# Deferred, because the tree refuses new nodes while a scene is being set up.
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_node)
	return _node


func _process(delta: float) -> void:
	_clock += delta


## Sounds still playing at quit would be reported as leaks.
func _exit_tree() -> void:
	for player: Node in get_children():
		(player as AudioStreamPlayer).stop()
		(player as AudioStreamPlayer).stream = null
	_streams.clear()


func _play(id: StringName, quieter: float, pitch: float) -> void:
	if not is_inside_tree():
		return
	var effect: Array = EFFECTS[id]
	if _clock - float(_last_played.get(id, -10.0)) < effect[2]:
		return
	_last_played[id] = _clock
	play_counts[id] = int(play_counts.get(id, 0)) + 1
	var player := _players[_next]
	_next = (_next + 1) % PLAYERS
	player.stream = _streams[id]
	player.volume_db = effect[0] - quieter
	player.pitch_scale = pitch * (1.0 + _rng.randf_range(-effect[1], effect[1]))
	player.play()


func _start_music(id: StringName) -> void:
	if not is_inside_tree():
		await tree_entered
		if id != music_playing:
			return
	var old := _music
	var stream: AudioStreamOggVorbis = load("res://assets/audio/music/%s.ogg" % id)
	stream.loop = true
	_music = AudioStreamPlayer.new()
	_music.stream = stream
	_music.bus = &"Music"
	_music.volume_db = SILENT if old != null else -12.0
	add_child(_music)
	_music.play()
	# Music keeps its pace during slow motion.
	create_tween().set_ignore_time_scale().tween_property(_music, "volume_db", 0.0, CROSSFADE).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	if old != null:
		var tween := create_tween().set_ignore_time_scale()
		tween.tween_property(old, "volume_db", SILENT, CROSSFADE).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		tween.tween_callback(old.queue_free)
