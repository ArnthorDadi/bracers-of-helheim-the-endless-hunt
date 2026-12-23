class_name Player
extends Node2D

signal died
signal skills_changed
## Share of full health lost in one hit.
signal hurt(share: float)

const SPEED := 235.0
const RADIUS := 16.0
const BASE_HEALTH := 100.0
const HIT_GRACE := 0.25
const STEP_TIME := 0.29
## The fall onto a new map.
const ARRIVE_TIME := 0.32
const ARRIVE_HEIGHT := 330.0
const AFTERSHOCK_DELAY := 0.4
## Most health that hits can give back for each use of a skill.
const HIT_HEALING := 5.0
const CAST_SOUNDS := {Rune.Shape.PROJECTILE: &"throw", Rune.Shape.SLAM: &"slam", Rune.Shape.NOVA: &"frost"}
const SKILL_ACTIONS: Array[StringName] = [&"skill_1", &"skill_2", &"skill_3", &"skill_4"]

@export var level: Level

var ground := Vector2.ZERO
var health := BASE_HEALTH
var inventory := Inventory.new()
var skills: Array[SkillSpec] = []
## Seconds left per skill, matching `skills`.
var cooldowns: PackedFloat32Array = []
var aim := Vector2.DOWN * 100.0
## Turned off by scripted playtests, which set `aim` themselves.
var use_mouse := true
## Who landed the last hit, as in "slain by". Empty when unknown.
var last_hit_by := ""

var _facing := Vector2.RIGHT
var _face_aim_left := 0.0
var _grace_left := 0.0
var _step_left := 0.0
var _last_move := Vector2.ZERO
var _hurt_tint: Tween
## A portal has him. He can neither act nor be hurt.
var _taken := false
var _hit_healing_left := 0.0
var _arrive_left := 0.0

@onready var _body: VikingBody = $Body
@onready var camera: ShakeCamera = $Camera


func _ready() -> void:
	inventory.changed.connect(_refresh)
	_refresh()


func _process(delta: float) -> void:
	if is_dead() or _taken or level.map == null:
		return
	_grace_left -= delta
	_face_aim_left -= delta
	if use_mouse:
		aim = Iso.to_ground(level.get_local_mouse_position())
	var move := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	# Small steps, so a slow frame can't carry the player through a wall.
	ground = level.map.constrain(ground + (move * inventory.stat(&"move_speed", SPEED) * delta).limit_length(30.0), RADIUS)
	for i: int in skills.size():
		cooldowns[i] = maxf(0.0, cooldowns[i] - delta)
		if Input.is_action_pressed(SKILL_ACTIONS[i]) and cooldowns[i] <= 0.0:
			_cast(i)
	if move != Vector2.ZERO and _face_aim_left <= 0.0:
		_facing = move
	_step_left -= delta
	var on_feet := _arrive_left <= 0.0
	if on_feet and move != Vector2.ZERO and _step_left <= 0.0:
		_step_left = STEP_TIME
		Sound.play(&"step")
		level.add_effect(Dust.create(ground, 2, move * -60.0))
	if on_feet:
		_kick_up_dust(move)
	position = Iso.to_screen(ground)
	_body.animate(delta, move, _facing)
	if _arrive_left > 0.0:
		_fall_in(delta)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	draw_circle(Vector2.ZERO, 22.0, Color(0, 0, 0, 0.35))
	# Burns in the color of a kill streak.
	var tier := KillStreak.tier_of(level.streak.count)
	draw_arc(Vector2.ZERO, 24.0, 0.0, TAU, 32, Color(KillStreak.color_of(level.streak.count, Color(0.5, 0.85, 1.0)), 0.65 + 0.1 * tier), 3.0 + tier)
	# A pale glow, so the black figure stands out from dark walls.
	for i: int in 6:
		draw_set_transform(Vector2(0, -44), 0.0, Vector2(0.62, 1.0))
		draw_circle(Vector2.ZERO, 62.0 - i * 8.0, Color(0.6, 0.8, 1.0, 0.07))


func is_dead() -> bool:
	return health <= 0.0


func max_health() -> float:
	return maxf(1.0, inventory.stat(&"max_health", BASE_HEALTH))


## Moves to the start of a map with full health.
func place(at: Vector2) -> void:
	ground = at
	position = Iso.to_screen(at)
	health = max_health()
	_taken = false
	_arrive_left = 0.0
	self_modulate.a = 1.0
	z_index = 0
	if _hurt_tint != null:
		_hurt_tint.kill()
	_body.reset()
	_last_move = Vector2.ZERO
	cooldowns.fill(0.0)
	camera.reset_smoothing()


## Drops in from above, for a new map. Looks only: he can move and fight at once.
func arrive() -> void:
	_arrive_left = ARRIVE_TIME
	_body.position.y -= ARRIVE_HEIGHT


## Called every frame while a portal takes him, with `share` going from 0 to 1.
func pull_in(at: Vector2, share: float) -> void:
	_taken = true
	if _hurt_tint != null:
		_hurt_tint.kill()
	ground = at
	position = Iso.to_screen(at)
	self_modulate.a = 1.0 - share
	# In front of the portal, from whichever side he came.
	z_index = 1
	_body.vanish(share, Vector2(0, -Portal.HEIGHT))


## A small swell when something is picked up.
func bump() -> void:
	_body.bump()


func heal(amount: float) -> void:
	if not is_dead():
		health = minf(max_health(), health + amount)


func heal_from_hit(spec: SkillSpec) -> void:
	var amount := minf(spec.life_on_hit, _hit_healing_left)
	_hit_healing_left -= amount
	heal(amount)


## `heavy` hits freeze time for a moment. Only elites and the boss land them.
func take_damage(amount: float, heavy := false, attacker := "") -> void:
	if is_dead() or _taken or _grace_left > 0.0:
		return
	_grace_left = HIT_GRACE
	last_hit_by = attacker
	health = maxf(0.0, health - amount)
	hurt.emit(amount / max_health())
	camera.shake(5.0)
	_body.modulate = Color(3.0, 0.6, 0.6)
	_hurt_tint = create_tween()
	_hurt_tint.tween_property(_body, "modulate", Color.WHITE, 0.2)
	if not is_dead():
		Sound.play(&"hurt")
		if heavy:
			level.hit_stop.strike(0.06)
	else:
		_body.fall()
		level.hit_stop.strike(0.12, 0.9)
		died.emit()


func _cast(index: int) -> void:
	var spec := skills[index]
	cooldowns[index] = spec.cooldown
	_hit_healing_left = HIT_HEALING
	var direction := ground.direction_to(aim) if aim.distance_to(ground) > 1.0 else _facing.normalized()
	_facing = direction
	_face_aim_left = 0.25
	var toward := Iso.to_screen(direction).normalized()
	_body.swing(spec.rune.shape, toward)
	Sound.play(CAST_SOUNDS[spec.rune.shape])
	level.add_effect(RuneMark.create(ground, spec.rune))
	match spec.rune.shape:
		Rune.Shape.PROJECTILE:
			# Sorted behind him when he throws away from the viewer.
			var behind := Vector2(0, 36) if toward.y < 0.0 else Vector2.ZERO
			level.add_effect(Sparks.create(Iso.to_screen(ground) - behind, Vector2(0, -40) + toward * 20.0 + behind, toward, spec.rune.color, 0.6))
			for i: int in spec.projectiles:
				var spread := (i - (spec.projectiles - 1) / 2.0) * 0.22
				level.add_effect(Hammer.create(level, spec, ground, direction.rotated(spread)))
		Rune.Shape.SLAM:
			var at := ground + direction * minf(75.0, ground.distance_to(aim))
			if not level.map.has_line(ground, at):
				at = ground
			GroundCrack.smash(level, at, spec.radius, spec.rune.color)
			_hit_area(spec, at, 150.0)
			_aftershock(spec, at)
			camera.shake(4.0)
		Rune.Shape.NOVA:
			IceSpike.burst(level, ground, spec.radius)
			_hit_area(spec, ground, 60.0)
			_aftershock(spec, ground)


func _fall_in(delta: float) -> void:
	_arrive_left -= delta
	if _arrive_left > 0.0:
		# Speeds up like a fall.
		var fallen := 1.0 - _arrive_left / ARRIVE_TIME
		_body.position.y -= ARRIVE_HEIGHT * (1.0 - fallen * fallen)
		return
	_body.land()
	camera.shake(5.0)
	Sound.play(&"land")
	level.add_effect(Dust.create(ground, 12, Vector2.ZERO))


## A bigger puff when setting off or turning sharply.
func _kick_up_dust(move: Vector2) -> void:
	if move != Vector2.ZERO and (_last_move == Vector2.ZERO or move.dot(_last_move) < 0.0):
		level.add_effect(Dust.create(ground, 5, move * -130.0))
	_last_move = move


## Hits the same ground again a moment later.
func _aftershock(spec: SkillSpec, at: Vector2) -> void:
	if spec.aftershock <= 0.0:
		return
	var hit_on := level.map
	await get_tree().create_timer(AFTERSHOCK_DELAY, false).timeout
	if level.map != hit_on:
		return
	Sound.play(CAST_SOUNDS[spec.rune.shape])
	_hit_area(spec, at, 0.0, spec.aftershock)


## `share` is how much of the skill's damage lands.
func _hit_area(spec: SkillSpec, at: Vector2, knockback: float, share := 1.0) -> void:
	var parts := {}
	for element: StringName in spec.parts:
		parts[element] = spec.parts[element] * share
	level.add_effect(Burst.create(at, spec.radius, spec.rune.color))
	for enemy: Draugr in level.enemies_within(at, spec.radius):
		enemy.take_hit(parts, ground.direction_to(enemy.ground) * knockback)
		heal_from_hit(spec)


func _refresh() -> void:
	# Keep running cooldowns, so reopening the bracer can't reset them.
	var running := {}
	for i: int in skills.size():
		running[skills[i].rune.id] = cooldowns[i]
	skills = inventory.bracer.resolve()
	cooldowns.resize(skills.size())
	for i: int in skills.size():
		cooldowns[i] = minf(running.get(skills[i].rune.id, 0.0), skills[i].cooldown)
	if not is_dead():
		health = minf(health, max_health())
	skills_changed.emit()
