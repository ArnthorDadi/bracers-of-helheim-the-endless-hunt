class_name ThrownSpear
extends Node2D
## His spear on its way out, through everyone in the way. It stays in the ground where it ends, and when it is called it
## comes back to his hand through everyone in the way there.

enum Way { OUT, STUCK, BACK }

const SPEED := 1050.0
const BACK_SPEED := 1250.0
const CATCH := 26.0
## It comes by itself after this long, so that he is never without it.
const STAYS := 4.0
const LIFT := Vector2(0, -26)
const TRAIL := 7
const TRAIL_STEP := 14.0

var _spear: Spear
var _use: SkillUse
var _ground: Vector2
var _direction: Vector2
var _left: float
var _state := Way.OUT
var _age := 0.0
var _hit: Array[Draugr] = []
## The enemy it was thrown at. It bends after it until it has struck it.
var _target: Variant = null
var _trail: PackedVector2Array = []


static func create(spear: Spear, use: SkillUse, at: Vector2, direction: Vector2, target: Draugr = null) -> ThrownSpear:
	var made := ThrownSpear.new()
	made._spear = spear
	made._use = use
	made._ground = at
	made._direction = direction
	made._target = target
	made._left = HunterNumbers.spear_throw_reach
	made.material = Iso.glow()
	made.position = Iso.to_screen(at)
	made._trail.append(made.position)
	return made


func is_stuck() -> bool:
	return _state == Way.STUCK


## False when it was on its way already.
func come_back() -> bool:
	if _state == Way.BACK:
		return false
	_state = Way.BACK
	# Each way is a blow of its own.
	_use = SkillUse.of(_use.spec)
	_hit.clear()
	return true


func _process(delta: float) -> void:
	_age += delta
	match _state:
		Way.OUT:
			_fly(delta)
		Way.STUCK:
			if _age >= STAYS:
				come_back()
		Way.BACK:
			_come(delta)
	position = Iso.to_screen(_ground)
	while position.distance_to(_trail[-1]) >= TRAIL_STEP:
		_trail.append(_trail[-1].move_toward(position, TRAIL_STEP))
	while _trail.size() > (1 if is_stuck() else TRAIL):
		_trail.remove_at(0)
	queue_redraw()


func _fly(delta: float) -> void:
	if is_instance_valid(_target) and (_target as Draugr).health > 0.0 and not _hit.has(_target):
		_direction = _ground.direction_to((_target as Draugr).ground)
	var step := minf(SPEED * delta, _left)
	var next := _ground + _direction * step
	var walled := _spear.player.level.map.is_blocked(next)
	if not walled:
		_sweep(_ground, next)
		_ground = next
		_left -= step
	if walled or _left <= 0.0:
		_state = Way.STUCK
		_age = 0.0
		Sound.play_at(&"arrow_hit", _ground, _spear.player.ground, 0.8)
		_spear.player.level.add_effect(Dust.create(_ground, 6, _direction * -60.0))


func _come(delta: float) -> void:
	var home := _spear.player.ground
	var step := BACK_SPEED * delta
	if _ground.distance_to(home) <= step + CATCH:
		_sweep(_ground, home)
		_spear.caught(self)
		queue_free()
		return
	_direction = _ground.direction_to(home)
	var next := _ground + _direction * step
	_sweep(_ground, next)
	_ground = next


## Hits whoever it has not hit on this way yet.
func _sweep(from: Vector2, to: Vector2) -> void:
	var wide := _use.spec.radius
	for enemy: Draugr in _spear.player.level.enemies.duplicate():
		var near := Geometry2D.get_closest_point_to_segment(enemy.ground, from, to)
		if not _hit.has(enemy) and not _spear.player.level.is_out_of_reach(enemy) and near.distance_to(enemy.ground) <= wide + enemy.radius:
			_hit.append(enemy)
			_spear.strike(_use, enemy, _direction, HunterNumbers.spear_throw / 100.0, Spear.PUSH)


func _draw() -> void:
	for i: int in range(1, _trail.size()):
		var share := float(i) / _trail.size()
		draw_line(_trail[i - 1] - position + LIFT, _trail[i] - position + LIFT, Color(_use.spec.rune.color.lightened(0.3), 0.55 * share), 8.0 * share)
	if is_stuck():
		# Slanting in the ground, with a shiver as it lands and a ring to find it by.
		draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
		draw_circle(Vector2.ZERO, 13.0, Color(0, 0, 0, 0.35))
		draw_arc(Vector2.ZERO, 22.0 + 3.0 * sin(_age * 5.0), 0.0, TAU, 28, Color(_use.spec.rune.color, 0.7), 3.0)
		var lean := (0.45 if _direction.x >= 0.0 else -0.45) + sin(_age * 45.0) * 0.12 * maxf(0.0, 1.0 - _age * 3.0)
		Spear.paint(self, Vector2(0, 4), PI / 2.0 + lean * -1.0, _use.spec.parts)
		return
	Spear.paint(self, LIFT + Iso.to_screen(_direction) * 40.0, Iso.to_screen(_direction).angle(), _use.spec.parts)
