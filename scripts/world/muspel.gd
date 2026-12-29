class_name Muspel
extends Draugr
## A son of Muspel: no dead man, but one of the fire's own people. They ride behind Surtr when the world ends, fire before
## them and fire after, and under them Bifrost breaks. Here they walk the forges among their thralls.
## He sweeps his burning sword through all that is before him, and what it swept over stays on fire for a while. A
## slice on the ground shows it first: step back out of it, or behind him. He walks in lava as on stone, and fire does
## little to him.

const SWEEP_FROM := 92.0
const SWEEP_REACH := 128.0
## How far the slice opens to each side of the way he faces.
const HALF := deg_to_rad(62.0)
const AIM_TIME := 0.72
## The last part of it, in which the blade comes round.
const SWEEP_TIME := 0.1
const OPEN_TIME := 1.0
const REST := 1.1
## On the whole map, about to sweep at once.
const MOST_SWEEPING := 2
## The share of a blow's fire that he feels.
const FIRE_FELT := 0.5
## Each time the ground he set on fire burns the hunter, it takes this share of what the sword does.
const GROUND_FIRE := 0.2
## Where the fire lies: so far out, and so many flames across.
const FIRE_AT := 84.0
const FLAMES := 5
const FLICKER := 0.11
const SWORD: Texture2D = preload("res://assets/sprites/muspel_sword.png")

## Where he stands as he sweeps: the slice does not move with him.
var _from := Vector2.ZERO
var _way := Vector2.RIGHT
var _rest := 0.0
var _slice: Fan
var _sword := Sprite2D.new()
var _age := 0.0


func setup(p_level: Level, at: Vector2) -> void:
	super(p_level, at)
	kind_name = "Son of Muspel"
	tip_title = "Sons of Muspel"
	tip = "Their swords sweep wide and leave fire. Step back, let it burn out, then strike."
	_rest = randf_range(0.1, 0.8)
	_age = randf()


func _ready() -> void:
	_sword.texture = SWORD
	_sword.hframes = 2
	_sword.scale = _legs.scale
	_sword.material = Draugr.unlit()
	_body.add_child(_sword)
	var halo := Glow.halo(Mire.LAVA_LIGHT, 58.0, 0.28)
	halo.position = Vector2(0, -bar_height * 0.45)
	halo.show_behind_parent = true
	add_child(halo)
	super()


func is_sweeping() -> bool:
	return _state == State.WINDUP


func take_hit(parts: Dictionary, knockback: Vector2, fling := knockback, crit := false) -> void:
	if parts.has(&"fire"):
		parts = parts.duplicate()
		parts[&"fire"] *= FIRE_FELT
	super(parts, knockback, fling, crit)


## Lava is where he comes from.
func _scald() -> void:
	pass


func _footing() -> float:
	var mire := level.mire_at(ground)
	return 1.0 if mire != null and mire.kind == Mire.Kind.LAVA else super()


func _think(delta: float) -> void:
	var target := level.player
	_rest = maxf(0.0, _rest - delta)
	match _state:
		State.CHASE:
			if target.is_dead():
				return
			var gap := target.ground.distance_to(ground)
			var sees := level.map.has_line(ground, target.ground)
			if gap > SWEEP_FROM * 0.75 or not sees:
				_walk_to_player(delta)
			if _rest <= 0.0 and gap <= SWEEP_FROM and sees and level.muspels_sweeping() < MOST_SWEEPING:
				_aim()
		State.WINDUP:
			_timer -= delta
			# A blow can push him while he aims. He still sweeps where the slice lies.
			ground = ground.lerp(_from, 1.0 - exp(-14.0 * delta))
			if _timer <= 0.0:
				_strike()
		State.RECOVER:
			_timer -= delta
			if _timer <= 0.0:
				_state = State.CHASE
				_rest = REST


func _aim() -> void:
	_state = State.WINDUP
	_timer = AIM_TIME
	_from = ground
	_way = ground.direction_to(level.player.ground)
	if _way == Vector2.ZERO:
		_way = Vector2.RIGHT
	_slice = Fan.create(ground, _way, SWEEP_REACH, HALF, AIM_TIME / maxf(0.01, ailments.speed_factor()))
	level.add_effect(_slice)
	level.sound(&"bow_draw", ground)


func _strike() -> void:
	_state = State.RECOVER
	_timer = OPEN_TIME
	if is_instance_valid(_slice):
		_slice.queue_free()
	level.sound(&"swipe", _from)
	level.sound(&"explode", _from, 1.5)
	level.add_effect(FireSweep.create(_from, _way, SWEEP_REACH, HALF))
	_set_fire()
	var target := level.player
	if target.is_dead() or target.is_dodging():
		return
	if sweeps(target.ground) and level.map.has_line(_from, target.ground):
		target.take_damage(damage, elite_name != "", spoken_name(), &"fire")


## Whether the blade comes through there. Right before his feet it does, whichever way that is.
func sweeps(at: Vector2) -> bool:
	var there := at - _from
	return there.length() <= SWEEP_REACH + 6.0 and (there.length() < radius or absf(_way.angle_to(there)) <= HALF + 0.05)


func _set_fire() -> void:
	var fire := FireTrail.create_his(level, damage * GROUND_FIRE, spoken_name())
	# The blade has just been there: the ground does not burn him in the same moment.
	fire.wait(FireTrail.TICK)
	fire.spares = false
	for i: int in FLAMES:
		var at := _from + _way.rotated(lerpf(-HALF, HALF, i / (FLAMES - 1.0)) * 0.82) * FIRE_AT
		if level.map.is_floor(DungeonMap.to_cell(at)) and level.map.has_line(_from, at):
			fire.light(at)
	level.add_effect(fire)


func _process(delta: float) -> void:
	_age += delta
	_sword.frame = int(_age / FLICKER) % 2
	super(delta)


func _pose() -> Pose:
	if _state == State.WINDUP:
		return Pose.COIL if _timer > SWEEP_TIME else Pose.CLAW
	if _state == State.RECOVER and OPEN_TIME - _timer < 0.4:
		return Pose.CLAW
	return Pose.STAND


## He turns away as he winds up, and leans into the sweep.
func _thrust() -> float:
	if _state == State.WINDUP:
		if _timer < SWEEP_TIME:
			return lerpf(0.7, -0.8, _timer / SWEEP_TIME)
		return -0.8 * ease((AIM_TIME - _timer) / (AIM_TIME - SWEEP_TIME), 0.4)
	if _state == State.RECOVER:
		return 0.7 * (1.0 - smoothstep(0.15, 0.6, OPEN_TIME - _timer))
	return 0.0


func _animate() -> void:
	super()
	var facing := 1.0 if _body.scale.x >= 0.0 else -1.0
	if _state != State.CHASE:
		facing = 1.0 if Iso.to_screen(_way).x >= 0.0 else -1.0
		_body.scale.x = absf(_body.scale.x) * facing
	# On his shoulder as he walks. He draws it back to one side of the slice, brings it round, and lets it hang there.
	var held := -PI / 2.0 + 0.45
	var share := 0.0
	var round_by := 0.0
	if _state == State.WINDUP:
		share = clampf((AIM_TIME - _timer) / 0.2, 0.0, 1.0)
		round_by = clampf(1.0 - _timer / SWEEP_TIME, 0.0, 1.0)
	elif _state == State.RECOVER:
		share = 1.0 - smoothstep(0.45, 0.85, OPEN_TIME - _timer)
		round_by = 1.0
	var way := Iso.to_screen(_way.rotated(lerpf(-HALF, HALF, round_by))).normalized()
	# His body leans: the sword does not lean with it.
	var in_hand := way.rotated(-_body.rotation)
	_sword.rotation = lerp_angle(held, Vector2(in_hand.x * facing, in_hand.y).angle(), share)
	_sword.position = Vector2(6.0, -13.0).lerp(Vector2(2.0, -13.0), share) + Vector2.from_angle(_sword.rotation) * lerpf(7.0, 13.0, share)
	# Behind him when he points it up the screen.
	_hold(_sword, share > 0.5 and way.y < -0.3)


func _leave_body(fling: Vector2) -> void:
	if is_instance_valid(_slice):
		_slice.queue_free()
	super(fling)
