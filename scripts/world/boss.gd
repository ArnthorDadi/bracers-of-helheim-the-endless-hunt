class_name Boss
extends Draugr
## What all map bosses share: an entrance, a roar, and calling the dead at 2/3 and 1/3 health.

const ROAR_TIME := 0.8

var title := ""
## As in "Hrodvar has fallen".
var short_name := ""
var subtitle := ""
## Draugr called each time.
var summoned := 8
var _summons_left := 2
## Looks only: the body swells while roaring.
var _roar_left := 0.0
## Height of the feet above the ground.
var _lift := 0.0
## Shown on the ground for an attack that has not landed. They end when the boss dies.
var _warnings: Array[Node2D] = []


func setup(p_level: Level, at: Vector2) -> void:
	super(p_level, at)
	knockback_taken = 0.0
	hit_flash = 0.25
	fling_taken = 0.35
	recoil_taken = 0.25
	shard_count = 45
	loot_source = Loot.Source.BOSS


## Health on the first map. It grows with depth and with the danger of the map.
func _set_strength(first_health: float, first_damage: float) -> void:
	max_health = first_health * pow(1.32, level.depth - 1) * level.offer.times(MapOffer.Danger.WRATH, MapOffer.WRATH)
	health = max_health
	damage = first_damage * pow(1.12, level.depth - 1)


func spoken_name() -> String:
	return title


func wake() -> void:
	super()
	_roar()


func _process(delta: float) -> void:
	_roar_left = maxf(0.0, _roar_left - delta)
	super(delta)


func _animate() -> void:
	super()
	_body.scale *= 1.0 + 0.22 * sin(_roar_left / ROAR_TIME * PI)
	_body.position.y = -_lift
	_bar.position.y = -bar_height - _lift
	_stretch_body(_stretch())


## Bosses do not lunge.
func _thrust() -> float:
	return 0.0


## Taller above 0, lower below.
func _stretch() -> float:
	return 0.0


func _roar() -> void:
	_roar_left = ROAR_TIME
	level.sound(&"boss_roar", ground)
	level.add_effect(Roar.create(ground))


func _warn(warning: Node2D) -> void:
	_warnings = _warnings.filter(func(old: Variant) -> bool: return is_instance_valid(old))
	_warnings.append(warning)
	level.add_effect(warning)


func _call_the_dead() -> void:
	if _summons_left <= 0 or health >= max_health * _summons_left / 3.0:
		return
	_summons_left -= 1
	_roar()
	level.player.camera.shake(5.0)
	level.message.emit("%s calls the dead!" % short_name, Color(1.0, 0.45, 0.35))
	for i: int in summoned:
		var at := ground + Vector2.from_angle(TAU * i / summoned) * 150.0
		if level.map.has_line(ground, at):
			level.add_effect(Burst.create(at, 40.0, Color(0.4, 1.0, 0.6)))
			level.raise_draugr(at)


## Up to the first wall, or as far as `reach`.
func _line_end(way: Vector2, reach: float) -> Vector2:
	var end := ground
	while end.distance_to(ground) < reach and not level.map.is_blocked(end + way * 20.0):
		end += way * 10.0
	return end


func _leave_body(fling: Vector2) -> void:
	for warning: Variant in _warnings:
		if is_instance_valid(warning):
			warning.queue_free()
	super(fling)
