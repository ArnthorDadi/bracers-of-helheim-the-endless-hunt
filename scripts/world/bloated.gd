class_name Bloated
extends Draugr
## Slow and full of gas. When he dies he bursts a moment later, and hurts everyone around him,
## his own kind too. Close to the player he bursts by himself. Killed while chilled, he shatters
## and nothing bursts.

const BLAST_RADIUS := 115.0
## From his death to the blast.
const FUSE := 0.75
## From reaching the player to the blast.
const SWELL_TIME := 1.0
const TOUGHER := 2.0
const SLOWER := 0.62
const HARDER := 3.0
const GORE: Array[Color] = [Color(0.75, 1.0, 0.3), Color(0.45, 0.6, 0.2), Color(0.86, 0.84, 0.74)]

var _blast: Blast


func setup(p_level: Level, at: Vector2) -> void:
	super(p_level, at)
	tip_title = "Bloated draugr"
	kind_name = "Bloated %s" % kind_name
	shard_worth = Growth.RARE
	tip = "They burst when they die. Stand back, or kill them chilled."
	max_health *= TOUGHER
	health = max_health
	damage *= HARDER
	_speed *= SLOWER
	radius = 22.0
	bar_height = 100.0
	knockback_taken = 0.35
	shard_count = 14


## Called by his own blast. It is over, so his death must not start another.
func burst() -> void:
	_blast = null
	health = 0.0
	level.on_enemy_died(self)
	queue_free()


func _think(delta: float) -> void:
	match _state:
		State.CHASE:
			if level.player.is_dead():
				return
			if level.player.ground.distance_to(ground) > REACH + radius:
				_walk_to_player(delta)
				return
			_state = State.WINDUP
			_timer = SWELL_TIME
			_blast = Blast.create(self, SWELL_TIME)
			level.add_effect(_blast)
			level.sound(&"bloat_swell", ground)
		State.WINDUP:
			_timer = maxf(0.0, _timer - delta)


## An elite of his kind is bigger and far tougher, but bursts no harder. The burst is his whole threat
## already: with an elite's blow on top, one burst took half a man's health on the third stage.
func make_elite(index: int) -> void:
	var burst := damage
	super(index)
	if not Bare.on:
		damage = burst


func _pose() -> Pose:
	return Pose.LIFT if _state == State.WINDUP else Pose.STAND


func _thrust() -> float:
	return 0.0


func _animate() -> void:
	super()
	if _state == State.WINDUP:
		var swollen := 1.0 - _timer / SWELL_TIME
		_body.scale *= 1.0 + 0.3 * swollen + 0.05 * sin(swollen * swollen * 40.0)
		_body.modulate = _body.modulate.lerp(Color(1.6, 2.0, 0.8), swollen * 0.7)


func _leave_body(fling: Vector2) -> void:
	if ailments.is_chilled():
		super(fling)
		if is_instance_valid(_blast):
			_blast.cancel()
		return
	if not is_instance_valid(_blast):
		_blast = Blast.create(self, FUSE)
		level.add_effect(_blast)
	_body.scale = _full_scale * Vector2(signf(_body.scale.x), 1.0)
	_blast.take_body(_body)
