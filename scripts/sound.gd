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
	&"draugr_hurt": [-12.0, 0.1, 0.09],
	&"wolf_hurt": [-13.0, 0.1, 0.09],
	&"brute_hurt": [-9.0, 0.08, 0.3],
	&"draugr_wake": [-12.0, 0.2, 0.7],
	&"swipe": [-14.0, 0.15, 0.09],
	&"bow_draw": [-15.0, 0.1, 0.1],
	&"bow_shoot": [-8.0, 0.1, 0.05],
	&"arrow_hit": [-14.0, 0.15, 0.05],
	&"hurt": [-4.0, 0.08, 0.1],
	&"heartbeat": [-7.0, 0.02, 0.3],
	&"death": [-2.0, 0.0, 0.5],
	&"hel_opens": [-4.0, 0.0, 0.5],
	&"hel_shuts": [-4.0, 0.0, 0.5],
	&"hel_takes": [-3.0, 0.0, 0.5],
	&"valkyrie_comes": [-5.0, 0.0, 0.5],
	&"valkyrie_grips": [-7.0, 0.0, 0.2],
	&"valkyrie_wing": [-4.0, 0.05, 0.1],
	&"valkyrie_takes": [-3.0, 0.0, 0.5],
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
	&"victory": [-5.0, 0.0, 1.0],
	&"card_deal": [-14.0, 0.08, 0.05],
	&"card_slap": [-8.0, 0.03, 0.05],
	&"card_flip": [-9.0, 0.03, 0.05],
	&"card_charge": [-11.0, 0.0, 0.2],
	&"card_rare": [-9.0, 0.0, 0.1],
	&"card_epic": [-7.0, 0.0, 0.1],
	&"card_legendary": [-4.0, 0.0, 0.2],
}
const MUSIC: Array[StringName] = [&"title", &"dungeon", &"boss"]
## A track's fight layer: as long as the track and in its key, started with it and silent until a fight is on.
const LAYERS: Dictionary[StringName, StringName] = {&"dungeon": &"dungeon_fight"}
## At low health the music is heard as through a wall: only what lies under this many hertz, from just low to nearly dead.
const OPEN := 20000.0
const MUFFLED_FROM := 5000.0
const MUFFLED_TO := 900.0
## How fast the muffling follows his health: this share of the way each second.
const MUFFLE_PACE := 3.0
## Seconds for the fight layer to come in, and to leave once the last draugr is down.
const FIGHT_IN := 0.8
const HUSH := 0.35
const FIGHT_OUT := 3.0
## Sounds heard many times a second have more than one take: other takes of the same sound, not the same take at another pitch.
## Take 1 is the sound's own file, then name_2.ogg and so on (tools/make_audio.py makes them). Never a boss's tell nor his own hurt:
## those must be known at once.
const VARIANTS: Dictionary[StringName, int] = {
	&"throw": 3, &"slam": 3, &"hit": 3, &"draugr_die": 3, &"swipe": 3, &"bow_shoot": 3, &"arrow_hit": 3,
	&"draugr_hurt": 3, &"wolf_hurt": 3, &"brute_hurt": 3}
## The sounds he must not miss: his own hurt and death, and a boss's roar, slam and fall. They play on a bus of their own,
## and the music steps back under them for a moment.
const PRIORITY: Array[StringName] = [&"hurt", &"death", &"last_stand", &"boss_roar", &"boss_slam", &"boss_fall", &"victory", &"hel_opens", &"hel_shuts", &"hel_takes", &"valkyrie_comes", &"valkyrie_takes"]
## How the music steps back: above DUCK_FROM decibels of such a sound, every DUCK_RATIO decibels more let one through.
## A hurt at full strength takes the music down by about 5 decibels (measured on a steady tone), and it is back within DUCK_BACK milliseconds.
const DUCK_FROM := -24.0
const DUCK_RATIO := 1.25
const DUCK_BACK := 250.0
## How many of one sound may ring at once. One more takes the place of the oldest: a crowd dying is a few voices, not all of them.
const VOICES := 4
const FEW_VOICES: Dictionary[StringName, int] = {&"pickup": 2, &"step": 2, &"ui_move": 2, &"slam": 3, &"draugr_die": 3, &"explode": 3, &"draugr_hurt": 2, &"wolf_hurt": 2, &"brute_hurt": 1}

## Which track is on, and how often each effect has played.
static var music_playing := &""
## Whether draugr are awake and after him: the fight layer is heard.
static var fight_on := false
static var hushed := false
## How near death he is, 0 while his health is not low and 1 at the brink. The danger view tells it every frame.
static var danger := 0.0
static var play_counts := {}

static var _node: Sound

var _streams := {}
## The other takes of a sound, by id, and which take played last (0 is the sound's own file).
var _takes: Dictionary[StringName, Array] = {}
var _last_take: Dictionary[StringName, int] = {}
## Which sound each voice last played.
var _held: Array[StringName] = []
var _last_played := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _clock := 0.0
var _music: AudioStreamPlayer
var _layer: AudioStreamPlayer
var _layer_fade: Tween
var _muffle: AudioEffectLowPassFilter
## Its own dice, so sound never changes how a fight or a scripted test plays out.
var _rng := RandomNumberGenerator.new()


static func play(id: StringName, quieter: float = 0.0, pitch: float = 1.0) -> void:
	_instance()._play(id, quieter, pitch)


## An effect somewhere in the level. Quieter further from the listener.
static func play_at(id: StringName, at: Vector2, listener: Vector2, pitch: float = 1.0) -> void:
	var distance := at.distance_to(listener) / HEARING
	if distance < 1.0:
		play(id, distance * 20.0, pitch)


## Fades over to a track. Does nothing when it is already on.
static func play_music(id: StringName) -> void:
	if id != music_playing:
		music_playing = id
		# The danger view tells of danger again next frame if it lasts; the title has none.
		danger = 0.0
		if not LAYERS.has(id):
			# No level tells the title of a fight that ended with it.
			fight_on = false
		_instance()._start_music(id)


## The music goes out, and comes back slowly when it is let. A new track starts as loud as ever.
static func hush(on: bool) -> void:
	if on != hushed:
		hushed = on
		_instance()._hush()


## Called every frame by the level: are draugr awake? The fight layer comes in fast and leaves slowly.
static func set_fight(on: bool) -> void:
	if on != fight_on:
		fight_on = on
		if _node != null:
			_node._fade_layer()


static func apply_settings() -> void:
	_instance()
	for bus: Array in [[&"Effects", Settings.sound_volume], [&"Music", Settings.music_volume]]:
		var index := AudioServer.get_bus_index(bus[0])
		AudioServer.set_bus_mute(index, bus[1] <= 0.0)
		# Squared, because ears hear loudness on a curve.
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(0.0001, bus[1] * bus[1])) + BOOST)
	# With the sound off, nothing unheard may push the music down.
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Priority"), Settings.sound_volume <= 0.0)


static func _instance() -> Sound:
	if _node == null:
		_node = Sound.new()
		_node.process_mode = Node.PROCESS_MODE_ALWAYS
		# Priority comes last: a bus sends only to one before it, and the music's compressor reads what it carries.
		for bus: StringName in [&"Effects", &"Music", &"Priority"]:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
		# Through Effects, so the sound slider rules these too.
		AudioServer.set_bus_send(AudioServer.get_bus_index(&"Priority"), &"Effects")
		var duck := AudioEffectCompressor.new()
		duck.sidechain = &"Priority"
		duck.threshold = DUCK_FROM
		duck.ratio = DUCK_RATIO
		duck.attack_us = 20000.0
		duck.release_ms = DUCK_BACK
		AudioServer.add_bus_effect(AudioServer.get_bus_index(&"Music"), duck)
		_node._muffle = AudioEffectLowPassFilter.new()
		_node._muffle.cutoff_hz = OPEN
		AudioServer.add_bus_effect(AudioServer.get_bus_index(&"Music"), _node._muffle)
		# Big fights stack many sounds. This keeps the sum from distorting.
		AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
		for id: StringName in EFFECTS:
			_node._streams[id] = load("res://assets/audio/sfx/%s.ogg" % id)
			var takes: Array = [_node._streams[id]]
			for take: int in range(2, int(VARIANTS.get(id, 1)) + 1):
				takes.append(load("res://assets/audio/sfx/%s_%d.ogg" % [id, take]))
			_node._takes[id] = takes
		for i: int in PLAYERS:
			var player := AudioStreamPlayer.new()
			player.bus = &"Effects"
			_node.add_child(player)
			_node._players.append(player)
			_node._held.append(&"")
		# Deferred, because the tree refuses new nodes while a scene is being set up.
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_node)
	return _node


func _process(delta: float) -> void:
	_clock += delta
	# On a curve of pitch, as ears hear it, so the wall closes evenly.
	var wanted := cutoff_for(danger)
	_muffle.cutoff_hz = wanted if absf(_muffle.cutoff_hz - wanted) < 20.0 \
		else exp(lerpf(log(_muffle.cutoff_hz), log(wanted), minf(1.0, delta * MUFFLE_PACE)))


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
	# The voices this sound already rings on, and how long each has.
	var ringing: Array[int] = []
	var ages: Array[float] = []
	for i: int in PLAYERS:
		if _held[i] == id and _players[i].playing:
			ringing.append(i)
			ages.append(_players[i].get_playback_position())
	var taken := oldest(ages, int(FEW_VOICES.get(id, VOICES)))
	var voice := _next if taken < 0 else ringing[taken]
	if taken < 0:
		_next = (_next + 1) % PLAYERS
	var player := _players[voice]
	_held[voice] = id
	var takes: Array = _takes[id]
	var take := next_take(takes.size(), int(_last_take.get(id, -1)), _rng.randi())
	_last_take[id] = take
	player.stream = takes[take]
	player.bus = bus_of(id)
	player.volume_db = effect[0] - quieter
	player.pitch_scale = pitch * (1.0 + _rng.randf_range(-effect[1], effect[1]))
	player.play()


## What of the music is heard at this much danger, in hertz: all of it at 0.
static func cutoff_for(at_danger: float) -> float:
	if at_danger <= 0.0:
		return OPEN
	return exp(lerpf(log(MUFFLED_FROM), log(MUFFLED_TO), clampf(at_danger, 0.0, 1.0)))


## The bus a sound plays on.
static func bus_of(id: StringName) -> StringName:
	return &"Priority" if id in PRIORITY else &"Effects"


## Which take plays next of `count`: any but the one that played last. `roll` is any dice throw.
static func next_take(count: int, last: int, roll: int) -> int:
	if count <= 1:
		return 0
	if last < 0 or last >= count:
		return absi(roll) % count
	return (last + 1 + absi(roll) % (count - 1)) % count


## Which of a sound's ringing voices a new one takes when `cap` already ring: the one that has rung longest. -1 while there is room.
static func oldest(ages: Array[float], cap: int) -> int:
	if ages.size() < cap:
		return -1
	var most := 0
	for i: int in ages.size():
		if ages[i] > ages[most]:
			most = i
	return most


func _start_music(id: StringName) -> void:
	if not is_inside_tree():
		await tree_entered
		if id != music_playing:
			return
	hushed = false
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
	if _layer != null:
		# The old track's layer leaves with it.
		if _layer_fade != null:
			_layer_fade.kill()
		var leaving := _layer
		_layer = null
		var tween := create_tween().set_ignore_time_scale()
		tween.tween_property(leaving, "volume_db", SILENT, CROSSFADE)
		tween.tween_callback(leaving.queue_free)
	if LAYERS.has(id):
		var layer: AudioStreamOggVorbis = load("res://assets/audio/music/%s.ogg" % LAYERS[id])
		layer.loop = true
		_layer = AudioStreamPlayer.new()
		_layer.stream = layer
		_layer.bus = &"Music"
		_layer.volume_db = SILENT
		add_child(_layer)
		# In the same frame as its track, so beat lies on beat.
		_layer.play()
		_fade_layer()


func _hush() -> void:
	if _music != null:
		create_tween().set_ignore_time_scale().tween_property(_music, "volume_db", SILENT if hushed else 0.0, HUSH if hushed else CROSSFADE).set_trans(Tween.TRANS_SINE)
	_fade_layer()


func _fade_layer() -> void:
	if _layer == null:
		return
	if _layer_fade != null:
		_layer_fade.kill()
	_layer_fade = create_tween().set_ignore_time_scale()
	_layer_fade.tween_property(_layer, "volume_db", 0.0 if fight_on and not hushed else SILENT, HUSH if hushed else FIGHT_IN if fight_on else FIGHT_OUT) \
		.set_trans(Tween.TRANS_EXPO if fight_on else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT if fight_on else Tween.EASE_IN)
