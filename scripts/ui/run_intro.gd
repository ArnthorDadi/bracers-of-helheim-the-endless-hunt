class_name RunIntro
extends Control
## Before each stage of a bare run. He kneels in a pool of light with nothing around him, and over him hangs what he
## dreams of: the place he goes to, and its dead getting up. Above, his head moves on along the stages of the run. Then
## a strip of card with the phase and the stage slams across it all, and the dark closes. The game stands still behind it.
## Any key or click skips to the closing.

signal finished

const VIKING := preload("res://scenes/viking_body.tscn")
const IRIS := preload("res://shaders/iris.gdshader")
const HEAD := preload("res://assets/sprites/hunter/head.png")
## The hood and the face within the picture of his head.
const HEAD_CUT := Rect2(42, 2, 60, 90)
## The card his head is cut from, in shares of that: without it the dark hood is lost in the dark.
const HEAD_CARD: PackedVector2Array = [Vector2(0.45, -0.08), Vector2(0.62, -0.06), Vector2(1.0, 0.4), Vector2(1.08, 1.06), Vector2(0.0, 1.06), Vector2(-0.06, 0.4)]
const HEAD_TALL := 60.0
## The dead of the first rooms, drawn from their own pictures: one frame is cut in head, body and legs.
const DEAD: Array[Texture2D] = [preload("res://assets/sprites/draugr_frames.png"), preload("res://assets/sprites/shield_bearer_frames.png"), preload("res://assets/sprites/spearman_frames.png")]
const FRAME := 200.0

## In seconds from the start.
const LIT := 0.4
const MOVE_AT := 0.45
const MOVE := 0.45
const DREAM_AT := 0.3
const DREAM := 0.35
const RISE_AT := 0.6
const RISE := 0.4
const RISE_OVER := 0.9
const BAND_AT := 1.45
const BAND := 0.16
const CLOSE_AT := 2.75
const CLOSE := 0.45
## A key held from the menu or the last stage does not skip it before it is seen.
const LEAST := 0.25
const LONGEST := 0.05

const VIKING_SIZE := 3.1
## Shares of the screen.
const FEET := Vector2(0.5, 0.92)
const DREAM_MIDDLE := Vector2(0.5, 0.46)
const TRAIL_TOP := 0.1
## In pixels.
const DREAM_REACH := Vector2(330.0, 168.0)
const LUMPS := 11
const TRAIL_STEP := 58.0
const TRAIL_GAP := 30.0
const HOP := 34.0
const BAND_TALL := 148.0
const BAND_SLANT := 26.0
## Over the middle of the dream, so the dead are seen under it.
const BAND_UP := 62.0
## The place in the dream is drawn small and shown this much larger, so its cut edges are thick as card.
const NEAR := 2.0
const DEAD_COUNT := 16

## Whether he skipped the last one: what it had to say is then said on the stage.
var skipped := false
var _place := 0
var _phase := ""
var _stage := ""
var _line := ""
var _number := 1
var _stages := 1
var _age := 0.0
var _heard := 0
var _light := Control.new()
var _cloud := Control.new()
var _dream := Control.new()
var _holder := Node2D.new()
var _viking: VikingBody = VIKING.instantiate()
var _words := Control.new()
var _dark := ColorRect.new()


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


func _ready() -> void:
	# Not sooner: a node is set running as it enters the game, and would end a scene that never began.
	set_process(false)
	var shade := ShaderMaterial.new()
	shade.shader = IRIS
	_dark.material = shade
	_viking.scale = Vector2.ONE * VIKING_SIZE
	_holder.add_child(_viking)
	_cloud.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	_cloud.add_child(_dream)
	for layer: Node in [_light, _cloud, _holder, _words, _dark]:
		add_child(layer)
	for layer: Control in [_light, _cloud, _dream, _words, _dark]:
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_light.draw.connect(_draw_light)
	_cloud.draw.connect(_draw_cloud)
	_dream.draw.connect(_draw_dream)
	_words.draw.connect(_draw_words)


## `stage` counts from the first of the run.
func open(stage: int, stages: int) -> void:
	_number = stage
	_stages = stages
	_place = _place_of(stage)
	_phase = "PHASE %d" % Bare.round_of(stage)
	_stage = "STAGE %d" % ((stage - 1) % Bare.ROUND + 1)
	# The phase stands over it already.
	var omen := Bare.omen(stage).trim_prefix("Phase %d: " % Bare.round_of(stage))
	_line = omen.left(1).to_upper() + omen.substr(1) if omen != "" else Realm.title(_place)
	_age = 0.0
	_heard = 0
	skipped = false
	_viking.reset()
	visible = true
	set_process(true)
	_update(0.0)


func handle(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and _age >= LEAST and _age < CLOSE_AT:
		skipped = _age < BAND_AT + 0.6
		_age = CLOSE_AT


func _process(delta: float) -> void:
	# The stage is built in the frame before: that wait is not a part of it.
	_age += minf(delta, LONGEST)
	if _heard == 0 and _age >= MOVE_AT + MOVE:
		_heard = 1
		Sound.play(&"land")
	if _heard == 1 and _age >= BAND_AT + BAND and not skipped:
		_heard = 2
		Sound.play(&"slam")
	if _age >= CLOSE_AT + CLOSE:
		visible = false
		set_process(false)
		finished.emit()
		return
	_update(delta)


func _update(delta: float) -> void:
	_holder.position = size * FEET
	_viking.animate(delta, Vector2.ZERO, Vector2.RIGHT)
	# On his knees until it closes: then he gets up and goes.
	_viking.taken_down(1.0 - smoothstep(CLOSE_AT - 0.15, CLOSE_AT + 0.15, _age), 0.0, 0.0, false, Vector4.ZERO)
	var closed := smoothstep(CLOSE_AT, CLOSE_AT + CLOSE, _age)
	_dark.visible = closed > 0.0
	var shade := _dark.material as ShaderMaterial
	shade.set_shader_parameter(&"size", size)
	shade.set_shader_parameter(&"middle", _holder.position + VikingBody.MIDDLE * VIKING_SIZE)
	shade.set_shader_parameter(&"radius", size.length() * pow(1.0 - closed, 2.0) - 4.0)
	modulate = Palette.DARK.lerp(Color.WHITE, smoothstep(0.0, LIT, _age))
	for layer: Control in [_light, _cloud, _dream, _words]:
		layer.queue_redraw()


## Nothing but dark, and one light on him from above.
func _draw_light() -> void:
	_light.draw_rect(Rect2(Vector2.ZERO, size), Palette.DARK)
	var at := size * FEET
	var glow := Palette.ICE.lerp(Realm.COLORS[_place], 0.5)
	for ring: int in 7:
		var reach := 230.0 - ring * 26.0
		_light.draw_set_transform(at, 0.0, Vector2(1.0, 0.24))
		_light.draw_circle(Vector2.ZERO, reach, _faded(glow, 0.035 + 0.008 * ring))
	_light.draw_set_transform(Vector2.ZERO)
	# What he dreams comes from his head: three small clouds on the way up.
	for i: int in 3:
		var shown := ease(clampf((_age - DREAM_AT + 0.24 - i * 0.08) / 0.15, 0.0, 1.0), 0.4)
		if shown > 0.0:
			var puff := at + Vector2(36.0 + i * 20.0, -112.0 - i * 24.0 + sin(_age * 2.4 + i) * 2.0)
			_light.draw_circle(puff, (6.0 + i * 4.0) * shown + 3.0, _edge())
			_light.draw_circle(puff, (6.0 + i * 4.0) * shown, Realm.COLORS[_place].darkened(0.7))
	var open := _opened()
	if open > 0.0:
		_light.draw_colored_polygon(_outline(open, 7.0), _edge())


func _edge() -> Color:
	return Realm.COLORS[_place].lightened(0.45)


## How far the dream has opened, from 0. A little too far before it settles.
func _opened() -> float:
	var share := clampf((_age - DREAM_AT) / DREAM, 0.0, 1.0)
	return share + sin(share * PI) * 0.12


## The dream's lumpy edge, `wider` pixels out from where it is.
func _outline(open: float, wider := 0.0) -> PackedVector2Array:
	var points: PackedVector2Array = []
	var middle := (size * FEET + Vector2(60, -150)).lerp(size * DREAM_MIDDLE, minf(open, 1.0))
	for i: int in 132:
		var way := TAU * i / 132.0
		var lump := 0.9 + 0.12 * absf(sin(way * LUMPS / 2.0 + 0.4)) + 0.008 * sin(_age * 3.0 + way * 3.0)
		points.append(middle + Vector2.from_angle(way) * (DREAM_REACH * lump * open + Vector2.ONE * wider))
	return points


func _draw_cloud() -> void:
	var open := _opened()
	if open > 0.0:
		_cloud.draw_colored_polygon(_outline(open), Palette.DARK)


## Cut off by the cloud it is in.
func _draw_dream() -> void:
	if _opened() <= 0.0:
		return
	var reach := DREAM_REACH * 1.1
	var box := Rect2(size * DREAM_MIDDLE - reach, reach * 2.0)
	var tint := Realm.COLORS[_place]
	_dream.draw_set_transform(box.position, 0.0, Vector2.ONE * NEAR)
	RealmPicture.draw_on(_dream, _place, Rect2(Vector2.ZERO, box.size / NEAR), 0.7)
	_dream.draw_set_transform(Vector2.ZERO)
	var ground := box.end.y - 52.0
	var dice := RandomNumberGenerator.new()
	dice.seed = _number * 13 + 4
	for i: int in DEAD_COUNT:
		var near := i / float(DEAD_COUNT - 1)
		var x := box.position.x + box.size.x * (0.08 + 0.84 * (i * 7 % DEAD_COUNT + dice.randf()) / DEAD_COUNT)
		var picture := DEAD[dice.randi() % DEAD.size()]
		var age := _age - RISE_AT - dice.randf() * RISE_OVER
		var sway := sin(_age * 5.0 + i * 1.7)
		if age <= 0.0:
			continue
		# Up out of the ground, and then on towards him who looks at them.
		var tall := FRAME * (lerpf(0.55, 0.8, near) + 0.05 * age)
		var top := ground + 20.0 * near - tall * ease(minf(age / RISE, 1.0), 0.35)
		var facing := 1.0 if x < box.get_center().x else -1.0
		for part: int in 3:
			_dream.draw_texture_rect_region(picture, Rect2(x - tall / 2.0 + sway * (2 - part), top, tall * facing, tall), Rect2(0, FRAME * part, FRAME, FRAME), Color.WHITE.lerp(tint, 0.35).darkened(lerpf(0.6, 0.1, near)))
	_dream.draw_rect(Rect2(box.position.x, ground + 16.0, box.size.x, 80.0), tint.darkened(0.88))
	_dream.draw_line(Vector2(box.position.x, ground + 16.0), Vector2(box.end.x, ground + 16.0), tint.darkened(0.2), 3.0)


func _draw_words() -> void:
	_draw_trail()
	_draw_band()


## All stages of the run in a row, a gap between the phases, each in the colour of its place. His head goes from the one
## he cleared to the next. Where bosses wait together there is a skull.
func _draw_trail() -> void:
	for stage: int in range(1, _stages + 1):
		var at := _stop(stage)
		var tint := Realm.COLORS[_place_of(stage)]
		if stage < _stages:
			_words.draw_line(at + Vector2(15, 0), _stop(stage + 1) - Vector2(15, 0), tint.darkened(0.3) if stage < _number else Palette.DIMMED.darkened(0.5), 3.0)
		var color := tint if stage <= _number else tint.darkened(0.6)
		if Bare.is_finale(stage):
			Doorlight.draw_sign(_words, &"boss", at, 13.0, color)
			continue
		var card: PackedVector2Array = [at + Vector2(0, -10), at + Vector2(10, 0), at + Vector2(0, 10), at + Vector2(-10, 0)]
		_words.draw_colored_polygon(card, color if stage < _number else color.darkened(0.4))
		card.append(card[0])
		_words.draw_polyline(card, color, 2.0, true)
	var moved := smoothstep(MOVE_AT, MOVE_AT + MOVE, _age)
	var to := _stop(_number)
	var from := _stop(_number - 1) if _number > 1 else to - Vector2(TRAIL_STEP * 1.5, 0)
	var tall := HEAD_TALL
	var landing := 1.0 - 0.25 * sin(PI * clampf((_age - MOVE_AT - MOVE) / 0.18, 0.0, 1.0))
	var cut := Vector2(tall * HEAD_CUT.size.x / HEAD_CUT.size.y / landing, tall * landing)
	var foot := from.lerp(to, moved) + Vector2(0, -15.0 - HOP * sin(PI * moved))
	var corner := foot - Vector2(cut.x / 2.0, cut.y)
	var card: PackedVector2Array = []
	for point: Vector2 in HEAD_CARD:
		card.append(corner + point * cut)
	_words.draw_colored_polygon(card, _edge())
	_words.draw_texture_rect_region(HEAD, Rect2(corner, cut), HEAD_CUT)


func _stop(stage: int) -> Vector2:
	var wide := TRAIL_STEP * (_stages - 1) + TRAIL_GAP * (Bare.round_of(_stages) - 1)
	return Vector2((size.x - wide) / 2.0 + TRAIL_STEP * (stage - 1) + TRAIL_GAP * (Bare.round_of(stage) - 1), size.y * TRAIL_TOP + 22.0)


## The strip comes in from the left at full speed, and the words are on it.
func _draw_band() -> void:
	var come := clampf((_age - BAND_AT) / BAND, 0.0, 1.0)
	if come <= 0.0:
		return
	var middle := size * DREAM_MIDDLE + Vector2(-size.x * 1.2 * (1.0 - come), -BAND_UP)
	# It shakes once as it stops.
	middle.y += sin(_age * 90.0) * 6.0 * Settings.screen_effects * clampf(1.0 - (_age - BAND_AT - BAND) / 0.15, 0.0, 1.0) * float(come >= 1.0)
	var tint := Realm.COLORS[_place]
	var half := Vector2(size.x * 0.56, BAND_TALL / 2.0)
	var strip: PackedVector2Array = [middle + Vector2(-half.x, -half.y + BAND_SLANT), middle + Vector2(half.x, -half.y - BAND_SLANT * 0.3), middle + Vector2(half.x, half.y - BAND_SLANT), middle + Vector2(-half.x, half.y + BAND_SLANT * 0.3)]
	_words.draw_colored_polygon(strip, tint.darkened(0.87))
	_words.draw_line(strip[0], strip[1], _edge(), 5.0, true)
	_words.draw_line(strip[3], strip[2], _edge(), 5.0, true)
	var tall := TypeScale.CARVED_DISPLAY * 1.3
	var small := TypeScale.CARVED_BANNER
	var phase_wide := RuneTitle.width_of(_phase, small)
	var x := middle.x - (phase_wide + 44.0 + RuneTitle.width_of(_stage, tall)) / 2.0
	var top := middle.y - 58.0
	RuneTitle.carve(_words, _phase, Vector2(x, top + tall - small), small, small * 0.15, tint)
	RuneTitle.carve(_words, _stage, Vector2(x + phase_wide + 44.0, top), tall, tall * 0.15, Palette.TEXT)
	TitleCard.draw_text(_words, _line, Vector2(middle.x - TitleCard.width_of(_line, TypeScale.LEAD) / 2.0, middle.y + 42.0), TypeScale.LEAD, tint.lightened(0.3), TypeScale.OUTLINE)


static func _place_of(stage: int) -> int:
	return Realm.BIOMES.find(Bare.offer(stage).biome)


static func _faded(color: Color, shown: float) -> Color:
	color.a = shown
	return color
