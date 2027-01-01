class_name Player
extends Node2D

signal died
## Share of full health lost in one hit.
signal hurt(share: float)
## His second chance has just kept him alive.
signal spared

## A run without attacking builds up to a sprint.
const SPRINT := 0.38
const SPRINT_AFTER := 0.45
const SPRINT_BUILD := 0.35
## How fast he slides to a stop. Higher is shorter.
const GRIP := 15.0
const DODGE_SPEED := 1250.0
## Seconds between two splashes while he wades through mud or water.
const SPLASH_EACH := 0.16
var _splash_left := 0.0
## Seconds the mud still holds on to his boots. More than 0 while he stands in it.
var _mud_left := 0.0
## Seconds until he is dry again.
var soaked_left := 0.0
## Seconds until lava burns him again.
var _lava_left := 0.0
var _drip_age := 0.0
## The way he slides over ice, on the ground a second. Zero when he does not.
var _slide := Vector2.ZERO
const DODGE_TIME := 0.17
const DODGE_WIDTH := 46.0
const DODGE_SHOVE := 520.0
## Screen-wide ground between two images of him.
const GHOST_GAP := 44.0
## How much of a dodge's way is behind him at once: he bursts off and slides out of it. It is as long and as far as ever.
const DODGE_BURST := 0.75
## Longest step at once. Must be less than RADIUS, or he could land inside a wall and be thrown out anywhere.
const LONGEST_STEP := 12.0
## How far the camera looks ahead, in seconds of running.
const LOOK_AHEAD := 0.2
const RADIUS := 16.0
const PICKUP_RANGE := 120.0
## Share of a hit that always gets through, whatever shields him.
const LEAST_DAMAGE := 0.4
## No single blow takes more of his health than this share. Deep down, numbers outgrow him, and one hit from full
## to dead teaches nothing.
const HARDEST_BLOW := 0.5
## Seconds after a blow in which no other lands: what a swarm can do to him at its worst. A quarter second let
## a pack on the second map land four blows a second, full to dead in about four seconds; lone enemies strike slower than this.
const HIT_GRACE := 0.4
## Nothing hurts him for this long after his second chance has saved him.
const SPARED_GRACE := 1.5
## How large he is drawn, against the size his pieces were cut for (VikingBody.FULL): a little lower than a draugr. Only looks:
## what hits him goes by his radius.
const TALL := 0.65
## Over his hood.
const BAR_HEIGHT := 94.0
## With this many draugr standing over him a mark is drawn above them all, at his feet and over his head:
## thin bodies still add up, and a hunter who cannot be found cannot be played.
const BEACON_FROM := 4
const BEACON_COLOR := Color(0.75, 0.95, 1.0)
const HURT_COLOR := Color(1.0, 0.3, 0.25)
const STEP_TIME := 0.29
## The fall onto a new map.
const ARRIVE_TIME := 0.32
const ARRIVE_HEIGHT := 330.0

@export var level: Fight

var ground := Vector2.ZERO
var health := 1.0
var inventory := Inventory.new()
var aim := Vector2.DOWN * 100.0
## Turned off by scripted playtests, which set `aim` themselves.
var use_mouse := true
## Dodges ready, where the fraction is how far the next one has recharged.
var dodges := 1.0
var pickup_range := PICKUP_RANGE
## Who landed the last hit, as in "slain by". Empty when unknown.
var last_hit_by := ""
## What the whole run comes to, for its last page. A new one with each run.
var tally := RunTally.new()
## The weapon whose blow is landing right now, for the tally. Empty for what no weapon does.
var hand := &""
## How the run ended him, or how he left it, while that is on the screen.
var last_scene: LastScene
## The last of the run lies dead: nothing hurts him any more.
var won := false
## A stand-in on a stage that shows an enemy off (ShowStage): no key moves him, he throws nothing, and a blow only
## reddens him.
var puppet := false

var _facing := Vector2.RIGHT
var _face_aim_left := 0.0
## On the ground, a second.
var _velocity := Vector2.ZERO
var _run_time := 0.0
var _dodge_left := 0.0
var _dodge_way := Vector2.RIGHT
var _dodge_speed := DODGE_SPEED
var _ghost_left := 0.0
## The whole time of this dodge, and what it leaves in the air.
var _dodge_time := DODGE_TIME
var _dash: DashTrail
## Each enemy is pushed aside once per dodge.
var _shoved: Array[Draugr] = []
var _unpaused_at := -1
## Only when something he holds leaves one.
var _trail: FireTrail
var _grace_left := 0.0
var _step_left := 0.0
var _last_move := Vector2.ZERO
var _hurt_tint: Tween
## A portal has him. He can neither act nor be hurt.
var _taken := false
var _arrive_left := 0.0
var _bar := HealthBar.new()
var _beacon := Node2D.new()
## His skills and side weapons, and all that comes of using them.
var casting := Casting.new(self)
## Hrimnir's Spear, which he wields by hand.
var spear := Spear.new()

@onready var _body: VikingBody = $Body
@onready var camera: ShakeCamera = $Camera


func _ready() -> void:
	Paper.wrap($Body)
	Paper.grain(self)
	var mark := LockMark.new()
	mark.name = "LockMark"
	mark.player = self
	add_child(mark)
	var ring := RangeRing.new()
	ring.name = "RangeRing"
	ring.player = self
	add_child(ring)
	spear.player = self
	add_child(spear)
	_bar.position.y = -BAR_HEIGHT
	_bar.width = 58.0
	_bar.is_player = true
	_bar.unhurt_alpha = 0.8
	# Over the bars of the enemies around him.
	_bar.z_index += 1
	add_child(_bar)
	_beacon.z_index = 8
	_beacon.modulate.a = 0.0
	_beacon.draw.connect(_draw_beacon)
	add_child(_beacon)
	inventory.changed.connect(_refresh)
	_refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED:
		_unpaused_at = Engine.get_process_frames()


func _process(delta: float) -> void:
	if is_dead() or _taken or level.map == null:
		return
	_grace_left -= delta
	_feel_floor(delta)
	_face_aim_left -= delta
	_beacon.modulate.a = move_toward(_beacon.modulate.a, 1.0 if beacon_shows(Draugr.covering()) else 0.0, delta * 5.0)
	_beacon.visible = _beacon.modulate.a > 0.0
	if use_mouse:
		aim = Iso.to_ground(level.get_local_mouse_position())
	var move := Vector2.ZERO if puppet else Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	dodges = minf(max_dodges(), dodges + delta / dodge_refill())
	heal(inventory.stat(&"regen", 0.0) * delta)
	if not puppet and Input.is_action_just_pressed(&"dodge") and not is_back_from_pause():
		_start_dodge(move)
	if is_dodging():
		_dodge(delta)
	else:
		_run(move, delta)
		if is_instance_valid(_dash):
			_dash.hold_to(ground)
	if not puppet:
		casting.tick(delta)
	if is_sliding():
		# He stands and glides: his feet do nothing.
		move = Vector2.ZERO
	elif move != Vector2.ZERO and _face_aim_left <= 0.0:
		_facing = move
	_step_left -= delta
	var on_feet := _arrive_left <= 0.0 and not is_dodging()
	if on_feet and move != Vector2.ZERO and _step_left <= 0.0:
		_step_left = STEP_TIME / (1.0 + sprint() * SPRINT)
		Sound.play(&"step", -4.0 * sprint())
		level.add_effect(Dust.create(ground, 2 + roundi(3.0 * sprint()), move * -60.0 * (1.0 + sprint())))
	if on_feet:
		_kick_up_dust(move)
	position = Iso.to_screen(ground)
	camera.look_ahead(Iso.to_screen(_velocity.limit_length(HunterNumbers.run_speed * 2.0)) * LOOK_AHEAD, sprint())
	_body.animate(delta, _dodge_way * 2.5 if is_dodging() else move * (1.0 + sprint()), _facing)
	_body.dash(Iso.to_screen(_dodge_way).normalized(), _dodge_left / _dodge_time)
	spear.pose(delta)
	_bar.visible = _arrive_left <= 0.0 and not puppet
	_bar.update(health, max_health(), delta)
	queue_redraw()
	if _arrive_left > 0.0:
		_fall_in(delta)


static func beacon_shows(covering: int) -> bool:
	return covering >= BEACON_FROM


func _draw_beacon() -> void:
	_beacon.draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	_beacon.draw_arc(Vector2.ZERO, 27.0, 0.0, TAU, 32, Color(0, 0, 0, 0.6), 5.0)
	_beacon.draw_arc(Vector2.ZERO, 27.0, 0.0, TAU, 32, BEACON_COLOR, 2.5)
	_beacon.draw_set_transform(Vector2.ZERO)
	var tip := Vector2(0.0, -BAR_HEIGHT - 8.0)
	var arrow := PackedVector2Array([tip, tip + Vector2(-9.0, -13.0), tip + Vector2(9.0, -13.0)])
	_beacon.draw_colored_polygon(arrow, BEACON_COLOR)
	_beacon.draw_polyline(PackedVector2Array([arrow[0], arrow[1], arrow[2], arrow[0]]), Color(0, 0, 0, 0.7), 2.0)


func _draw() -> void:
	_draw_wind()
	draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	draw_circle(Vector2.ZERO, 22.0, Color(0, 0, 0, 0.35))
	draw_arc(Vector2.ZERO, 24.0, 0.0, TAU, 32, Color(0.5, 0.85, 1.0, 0.65), 3.0)
	draw_set_transform(Vector2.ZERO)
	if soaked_left > 0.0:
		Mire.drip(self, 86.0, 24.0, _drip_age)


func is_dead() -> bool:
	return health <= 0.0


func is_dodging() -> bool:
	return _dodge_left > 0.0


## From 0 when walking to 1 at a full sprint.
func sprint() -> float:
	return clampf((_run_time - SPRINT_AFTER) / SPRINT_BUILD, 0.0, 1.0)


## The way he looks, on the ground.
func facing() -> Vector2:
	return _facing.normalized()


## From him to where he aims, or the way he looks when he aims at his own feet.
func way_to_aim() -> Vector2:
	return ground.direction_to(aim) if aim.distance_to(ground) > 1.0 else facing()


## He looks this way for so many seconds, wherever he walks, and is no longer sprinting.
func turn(way: Vector2, seconds: float) -> void:
	_run_time = 0.0
	_facing = way
	_face_aim_left = seconds


## His body goes along with a blow of this shape. `toward` is on the screen.
func swing(shape: Rune.Shape, toward: Vector2) -> void:
	_body.swing(shape, toward)


## A blow carries him along, by this much speed. Not on ice, where nothing he does turns him.
func carry(by: Vector2) -> void:
	if not is_sliding():
		_velocity += by


## Whether the game stood still until this frame: the key press that closed a menu is no blow and no dodge.
func is_back_from_pause() -> bool:
	return Engine.get_process_frames() == _unpaused_at


## Draws what he holds in front of his body, or behind it.
func hold(thing: Node2D, behind: bool) -> void:
	var at := _body.get_index()
	if (thing.get_index() < at) != behind:
		move_child(thing, at if behind or thing.get_index() < at else at + 1)


func crit_chance() -> float:
	return inventory.crit_chance()


func max_health() -> float:
	return inventory.max_health()


func max_dodges() -> int:
	return inventory.max_dodges()


## Share of a hit that gets through what shields him.
func damage_taken() -> float:
	return maxf(LEAST_DAMAGE, inventory.stat(&"damage_taken", 1.0))


## On the ground, a second, before any sprint.
func run_speed() -> float:
	return inventory.run_speed()


## Seconds until a used dodge is back.
func dodge_refill() -> float:
	return HunterNumbers.dodge_wait / inventory.stat(&"dodge_recharge", 1.0)


func dodge_time() -> float:
	return inventory.stat(&"dodge_length", DODGE_TIME)


## What the fire behind a dodge does to an enemy that stays in it. 0 when nothing he holds leaves one.
func fire_damage() -> float:
	return inventory.stat(&"fire_trail", 0.0) * casting.hardest_hit()


## Moves to the start of a map with full health.
func place(at: Vector2) -> void:
	_bar.hide()
	ground = at
	position = Iso.to_screen(at)
	health = max_health()
	won = false
	_taken = false
	_arrive_left = 0.0
	self_modulate.a = 1.0
	z_index = 0
	if _hurt_tint != null:
		_hurt_tint.kill()
	_body.reset()
	spear.reset()
	_last_move = Vector2.ZERO
	_velocity = Vector2.ZERO
	_slide = Vector2.ZERO
	_mud_left = 0.0
	soaked_left = 0.0
	_lava_left = 0.0
	_body.muddy(0.0)
	_run_time = 0.0
	_dodge_left = 0.0
	dodges = max_dodges()
	casting.reset()
	camera.reset_smoothing()


## Drops in from above, for a new map. Looks only: he can move and fight at once.
func arrive() -> void:
	_arrive_left = ARRIVE_TIME
	_body.position.y -= ARRIVE_HEIGHT


## Called every frame while a portal takes him, with `share` going from 0 to 1. Its middle is
## `height` above the floor.
func pull_in(at: Vector2, share: float, height: float) -> void:
	_taken = true
	_bar.hide()
	_dodge_left = 0.0
	camera.look_ahead(Vector2.ZERO, 0.0)
	if _hurt_tint != null:
		_hurt_tint.kill()
	ground = at
	position = Iso.to_screen(at)
	self_modulate.a = 1.0 - share
	# In front of the portal, from whichever side he came.
	z_index = 1
	_body.vanish(share, Vector2(0, -height))


func heal(amount: float) -> void:
	if not is_dead():
		health = minf(max_health(), health + amount)


## Where he is going, in ground units a second. A dodge does not count.
func heading() -> Vector2:
	return Vector2.ZERO if is_dodging() else _velocity


## `element` counts when he is soaked. `heavy` hits freeze time for a moment. Only elites and the boss land them.
func take_damage(amount: float, heavy := false, attacker := "", element := &"") -> void:
	if is_dead() or _taken or won or _grace_left > 0.0 or is_dodging() or Build.deathless:
		return
	if puppet:
		_grace_left = HIT_GRACE
		_body.modulate = Color(3.0, 0.6, 0.6)
		_hurt_tint = create_tween()
		_hurt_tint.tween_property(_body, "modulate", Color.WHITE, 0.2)
		return
	_grace_left = HIT_GRACE
	_lose(amount, heavy, attacker, element)


## Fire under him. It burns whether or not something has just hit him, and it spares him nothing that comes after:
## else he would be safe from the dead in it. Returns whether it did.
func burn(amount: float, whose: String) -> bool:
	if amount <= 0.0 or is_dead() or _taken or won or is_dodging() or _arrive_left > 0.0 or Build.deathless or puppet:
		return false
	var sparks := Dust.create(ground, 6, Vector2.ZERO)
	sparks.color = Mire.LAVA_HOT
	level.add_effect(sparks)
	_lose(amount, false, whose, &"fire")
	return true


func _lose(amount: float, heavy: bool, attacker: String, element: StringName) -> void:
	last_hit_by = attacker
	if is_soaked():
		amount *= GroundNumbers.soaked(element)
	amount = minf(amount * damage_taken(), max_health() * HARDEST_BLOW)
	tally.suffer(attacker, minf(amount, health))
	health = maxf(0.0, health - amount)
	# His second chance: once a hunt the blow that kills him leaves him standing, and nothing hits him for a moment.
	if health <= 0.0 and inventory.spare():
		health = minf(Boons.worth(Boons.SECOND_CHANCE), max_health())
		_grace_left = SPARED_GRACE
		Sound.play(&"power_up")
		spared.emit()
	var share := amount / max_health()
	hurt.emit(share)
	# With a minus, so it is not mistaken for damage he deals.
	level.add_effect(DamageNumber.create(position + Vector2(0, -BAR_HEIGHT), -amount, HURT_COLOR, lerpf(1.1, 1.6, minf(1.0, share * 3.0))))
	camera.shake(5.0)
	_body.modulate = Color(3.0, 0.6, 0.6)
	_hurt_tint = create_tween()
	_hurt_tint.tween_property(_body, "modulate", Color.WHITE, 0.2)
	if not is_dead():
		Sound.play(&"hurt")
		if heavy:
			level.hit_stop.strike(0.06)
	else:
		_die()


func _die() -> void:
	spear.hide()
	_bar.hide()
	camera.look_ahead(Vector2.ZERO, 0.0)
	# Everything stops for as long as he still stands.
	level.hit_stop.strike(HelsHands.KNEEL, HelsHands.DONE)
	_play_last(HelsHands.take(self, _body), 0.55, 20.0)
	died.emit()


## The run is won, and a valkyrie comes for him. He can do nothing more.
func ascend() -> void:
	won = true
	_taken = true
	_dodge_left = 0.0
	spear.hide()
	_bar.hide()
	camera.look_ahead(Vector2.ZERO, 0.0)
	_play_last(Valkyrie.take(self, _body), 0.3, 105.0)


## The world all but stops, the view closes in on him, and what was only for the fight is gone.
func _play_last(scene: LastScene, closer: float, above: float) -> void:
	if _hurt_tint != null:
		_hurt_tint.kill()
	_beacon.modulate.a = 0.0
	for mark: NodePath in [^"RangeRing", ^"LockMark"]:
		(get_node(mark) as Node2D).modulate.a = 0.0
	level.hit_stop.hold(scene.lasts())
	camera.taken = true
	# The scene is as small as he is, so the view comes nearer by as much.
	camera.look(position + Vector2(0, -above) * TALL, LastScene.near(closer), 60.0)
	last_scene = scene
	level.add_effect(scene)


## The enemy whose blow it was stands out like he does, over the grey world, at this depth. The nearest of that name.
func last_killer_shown(depth: int) -> void:
	var killer: Draugr = null
	for enemy: Draugr in level.awake:
		if enemy.spoken_name() == last_hit_by and (killer == null or enemy.ground.distance_to(ground) < killer.ground.distance_to(ground)):
			killer = enemy
	if killer != null:
		killer.z_index = depth


## Nothing saves him from this: no grace and no dodge.
func fall_now(cause: String) -> void:
	if is_dead() or won or Build.deathless:
		return
	last_hit_by = cause
	health = 0.0
	hurt.emit(1.0)
	camera.shake(8.0)
	_die()


## What he stands on. Mud sticks to his boots and is off them a while after he has left it. On ice he
## goes on the way he came, and nothing he does turns him until he is off it or a wall stops him.
func _feel_floor(delta: float) -> void:
	var mire := level.mire_at(ground)
	if mire != null and mire.kind == Mire.Kind.MUD:
		_mud_left = maxf(GroundNumbers.mud_time, 0.001)
	else:
		_mud_left = maxf(0.0, _mud_left - delta)
	_body.muddy(minf(1.0, 0.35 + 0.65 * _mud_left / maxf(GroundNumbers.mud_time, 0.001)) if is_muddy() else 0.0)
	soaked_left = GroundNumbers.soak_time if level.soaks_at(ground) else maxf(0.0, soaked_left - delta)
	_drip_age += delta
	_lava_left -= delta
	if mire != null and mire.kind == Mire.Kind.LAVA and _lava_left <= 0.0 and burn(GroundNumbers.lava_damage, "Lava"):
		_lava_left = GroundNumbers.lava_wait
	if mire == null or mire.kind != Mire.Kind.ICE:
		_slide = Vector2.ZERO
	elif not is_sliding() and _velocity != Vector2.ZERO:
		# Never so slow that he would be stuck on it.
		_slide = _velocity.normalized() * maxf(_velocity.length(), run_speed())


## He stands in water, or has not dried since.
func is_soaked() -> bool:
	return soaked_left > 0.0 or level.soaks_at(ground)


func is_muddy() -> bool:
	return _mud_left > 0.0


func is_sliding() -> bool:
	return _slide != Vector2.ZERO


## Over the ice, in a straight line. A wall ends it, and then he may push off another way.
func _glide(delta: float) -> void:
	_velocity = _slide
	_splash_left -= delta
	if _splash_left <= 0.0:
		_splash_left = SPLASH_EACH
		var spray := Dust.create(ground, 3, _slide * -0.25)
		spray.color = Mire.ICE_LIGHT
		level.add_effect(spray)
	var from := ground
	_step(_slide * delta)
	if ground.distance_to(from) < _slide.length() * delta * 0.5:
		_slide = Vector2.ZERO
		_velocity = Vector2.ZERO
		_run_time = 0.0


## At full speed at once, but he slides a little before he stands still.
func _run(move: Vector2, delta: float) -> void:
	if is_sliding():
		_glide(delta)
		return
	if move != Vector2.ZERO:
		var mire := level.mire_at(ground)
		_velocity = move * run_speed() * (1.0 + SPRINT * sprint()) * spear.drag() * minf(GroundNumbers.mud_speed / 100.0 if is_muddy() else 1.0, mire.slow() if mire != null else 1.0)
		# What holds him shows at his feet: he kicks it up as he wades.
		_splash_left -= delta
		if (mire != null or is_muddy()) and _splash_left <= 0.0:
			_splash_left = SPLASH_EACH
			var splash := Dust.create(ground, 4, move * -40.0)
			splash.color = mire.splash() if mire != null else Color(Mire.WET, 0.9)
			level.add_effect(splash)
	else:
		if sprint() > 0.5:
			# Skids out of a sprint.
			level.add_effect(Dust.create(ground, 8, _velocity * 0.6))
		_run_time = 0.0
		_velocity *= exp(-GRIP * delta)
		if _velocity.length() < 8.0:
			_velocity = Vector2.ZERO
	var from := ground
	_step(_velocity * delta)
	if move == Vector2.ZERO:
		return
	# Nobody sprints against a wall.
	if ground.distance_to(from) > _velocity.length() * delta * 0.5:
		_run_time += delta
	else:
		_run_time = 0.0


func _step(way: Vector2) -> void:
	var steps := ceili(way.length() / LONGEST_STEP)
	for i: int in steps:
		ground = level.held(ground, level.map.constrain(ground + way / steps, RADIUS))


## Towards where he walks, or where he looks when he stands still.
func _start_dodge(move: Vector2) -> void:
	if dodges < 1.0 or is_dodging() or _arrive_left > 0.0:
		return
	dodges -= 1.0
	_dodge_left = dodge_time()
	_dodge_time = _dodge_left
	_dodge_way = (move if move != Vector2.ZERO else ground.direction_to(aim)).normalized()
	if _dodge_way == Vector2.ZERO:
		_dodge_way = Vector2.RIGHT
	# On ice he can only go faster the way he already goes.
	if is_sliding():
		_dodge_way = _slide.normalized()
	# As long as ever, so that nothing hurts him for as long: in mud he only gets less far.
	_dodge_speed = DODGE_SPEED * (GroundNumbers.mud_dodge / 100.0 if is_muddy() else 1.0)
	_facing = _dodge_way
	_face_aim_left = 0.0
	_ghost_left = 0.0
	_shoved.clear()
	_trail = null
	var fire := fire_damage()
	if fire > 0.0:
		_trail = FireTrail.create(level, fire)
		level.add_effect(_trail)
		_trail.light(ground)
	Sound.play(&"dodge")
	level.add_effect(Dust.create(ground, 7, _dodge_way * -190.0))
	_dash = DashTrail.create(ground, _dodge_way)
	level.add_effect(_dash)


## Nothing hurts him, and enemies in the way are thrown aside. He comes out of it sprinting.
func _dodge(delta: float) -> void:
	var time := minf(delta, _dodge_left)
	var gone := _dodged(1.0 - _dodge_left / _dodge_time)
	_dodge_left -= time
	var far := _dodge_speed * _dodge_time * (_dodged(1.0 - _dodge_left / _dodge_time) - gone)
	_step(_dodge_way * far)
	camera.fall_behind(Iso.to_screen(_dodge_way * far))
	if is_instance_valid(_dash):
		_dash.follow(ground)
	_velocity = _dodge_way * HunterNumbers.run_speed
	_run_time = SPRINT_AFTER + SPRINT_BUILD
	_ghost_left -= far
	if _ghost_left <= 0.0:
		_ghost_left = GHOST_GAP
		level.add_effect(Ghost.create(Iso.to_screen(ground), _body))
		if _trail != null:
			_trail.light(ground)
	for enemy: Draugr in level.enemies_within(ground, DODGE_WIDTH):
		if not _shoved.has(enemy):
			_shoved.append(enemy)
			var side := _dodge_way.orthogonal() * (1.0 if _dodge_way.orthogonal().dot(enemy.ground - ground) >= 0.0 else -1.0)
			enemy.shove((side + _dodge_way * 0.6).normalized() * DODGE_SHOVE)
	if not is_dodging():
		_body.land()
		level.add_effect(Dust.create(ground, 6, _dodge_way * 150.0))
		if is_instance_valid(_dash):
			_dash.land()


## The share of a dodge's way that is behind him after a share of its time.
static func _dodged(share: float) -> float:
	return share * (1.0 + DODGE_BURST - DODGE_BURST * share)


## Streaks of air behind a sprint.
func _draw_wind() -> void:
	var strength := sprint() if _velocity.length() > HunterNumbers.run_speed else 0.0
	if strength <= 0.0:
		return
	var back := -Iso.to_screen(_velocity).normalized()
	for i: int in 5:
		# Each streak runs backwards at its own pace.
		var share := fmod(_run_time * 2.6 + i * 0.37, 1.0)
		var from := Vector2(0, -12.0 - 15.0 * i) + back * (18.0 + 60.0 * share)
		draw_line(from, from + back * 34.0 * (1.0 - share * 0.5), Color(0.75, 0.9, 1.0, 0.4 * strength * sin(share * PI)), 2.0)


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


func _refresh() -> void:
	casting.refresh()
	var main := inventory.bracer.main_rune()
	_body.light_bracer(main.color if main != null else VikingBody.GLOW_COLOR)
	if not is_dead():
		health = minf(health, max_health())
	dodges = minf(dodges, max_dodges())
	pickup_range = inventory.stat(&"pickup", PICKUP_RANGE)
