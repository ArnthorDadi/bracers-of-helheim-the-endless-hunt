class_name Player
extends Node2D

signal died
signal skills_changed

const SPEED := 235.0
const RADIUS := 16.0
const MAX_HEALTH := 100.0
const HIT_GRACE := 0.25
const SKILL_ACTIONS: Array[StringName] = [&"skill_1", &"skill_2", &"skill_3", &"skill_4"]
const RUN_FRAMES := 8
const RUN_FPS := 12.0

@export var arena: Arena

var ground := Vector2.ZERO
var health := MAX_HEALTH
var bracer := Bracer.new()
var skills: Array[SkillSpec] = []
## Seconds left per skill, matching `skills`.
var cooldowns: PackedFloat32Array = []
var aim := Vector2.DOWN * 100.0
## Turned off by scripted playtests, which set `aim` themselves.
var use_mouse := true
## The club from the first version: 50% increased physical damage.
var gear_mods: Array[StatMod] = [StatMod.make(&"damage", StatMod.Kind.INCREASED, 0.5, &"physical")]

var _facing := Vector2.DOWN
var _face_aim_left := 0.0
var _run_time := 0.0
var _grace_left := 0.0

@onready var _idle: Sprite2D = $Idle
@onready var _run: Sprite2D = $Run
@onready var camera: ShakeCamera = $Camera


func _ready() -> void:
	bracer.changed.connect(_refresh_skills)
	bracer.set_socket(0, RuneLibrary.find(&"mjolnir"))
	bracer.set_socket(2, RuneLibrary.find(&"jotunn"))


func _process(delta: float) -> void:
	if is_dead():
		return
	_grace_left -= delta
	_face_aim_left -= delta
	if use_mouse:
		aim = Iso.to_ground(arena.get_local_mouse_position())
	var move := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	ground = arena.constrain(ground + move * SPEED * delta, RADIUS)
	for i: int in skills.size():
		cooldowns[i] = maxf(0.0, cooldowns[i] - delta)
		if Input.is_action_pressed(SKILL_ACTIONS[i]) and cooldowns[i] <= 0.0:
			_cast(i)
	if move != Vector2.ZERO:
		_run_time += delta
		if _face_aim_left <= 0.0:
			_facing = move
	position = Iso.to_screen(ground)
	_update_sprite(move != Vector2.ZERO)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	draw_circle(Vector2.ZERO, 22.0, Color(0, 0, 0, 0.4))


func is_dead() -> bool:
	return health <= 0.0


func take_damage(amount: float) -> void:
	if is_dead() or _grace_left > 0.0:
		return
	_grace_left = HIT_GRACE
	health = maxf(0.0, health - amount)
	camera.shake(5.0)
	modulate = Color(1.0, 0.4, 0.4)
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.2)
	if is_dead():
		rotation = PI / 2.0
		died.emit()


func revive() -> void:
	health = MAX_HEALTH
	ground = Vector2.ZERO
	rotation = 0.0
	cooldowns.fill(0.0)


func _cast(index: int) -> void:
	var spec := skills[index]
	cooldowns[index] = spec.cooldown
	var direction := ground.direction_to(aim) if aim.distance_to(ground) > 1.0 else _facing.normalized()
	_facing = direction
	_face_aim_left = 0.25
	match spec.rune.shape:
		Rune.Shape.PROJECTILE:
			for i: int in spec.projectiles:
				var spread := (i - (spec.projectiles - 1) / 2.0) * 0.22
				arena.add_effect(Hammer.create(arena, spec, ground + direction * 14.0, direction.rotated(spread)))
		Rune.Shape.SLAM:
			var at := ground + direction * minf(75.0, ground.distance_to(aim))
			_hit_area(spec, at, 150.0)
			camera.shake(4.0)
		Rune.Shape.NOVA:
			_hit_area(spec, ground, 60.0)


func _hit_area(spec: SkillSpec, at: Vector2, knockback: float) -> void:
	arena.add_effect(Burst.create(at, spec.radius, spec.rune.color))
	for enemy: Draugr in arena.enemies_within(at, spec.radius):
		enemy.take_hit(spec.parts, ground.direction_to(enemy.ground) * knockback)


func _refresh_skills() -> void:
	# Keep running cooldowns, so reopening the bracer can't reset them.
	var running := {}
	for i: int in skills.size():
		running[skills[i].rune.id] = cooldowns[i]
	skills = bracer.resolve(gear_mods)
	cooldowns.resize(skills.size())
	for i: int in skills.size():
		cooldowns[i] = minf(running.get(skills[i].rune.id, 0.0), skills[i].cooldown)
	skills_changed.emit()


func _update_sprite(moving: bool) -> void:
	# Sheet rows go clockwise from south.
	var row := posmod(roundi((_facing.angle() - PI / 2.0) / (PI / 4.0)), 8)
	_run.visible = moving
	_idle.visible = not moving
	_idle.frame = row
	_run.frame = row * RUN_FRAMES + int(_run_time * RUN_FPS) % RUN_FRAMES
