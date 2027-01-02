class_name Draugr
extends Node2D
## Sleeps until the player is seen or something hits it.

enum State { CHASE, WINDUP, RECOVER }
## Columns of the head and chest in the sprite sheet, from the front and then from behind. Made by
## tools/make_dead.gd. The Jarl lifts his axe and smashes, the others claw.
enum Pose { STAND, COIL, CLAW, LIFT, SMASH }

const RADIUS := 16.0
const REACH := 44.0
const BOSS_RIM := Color(1.0, 0.78, 0.36)
## How near in front of the hunter (lower on the screen) an enemy hides him, and how thin it goes then.
## Names nearer than this, across and up, lie on each other; a name steps up this far, this many times at most.
const NAME_WIDE := 130.0
const NAME_STEP := 15.0
const NAME_STEPS := 4
const COVER_WIDE := 44.0
const COVER_DEEP := 84.0
const COVER_ALPHA := 0.4
## A pile over him is thinned together, so this much of the hunter still shows through all of it,
## and no one of them goes thinner than the floor.
const COVER_SHOWS := 0.45
const COVER_FLOOR := 0.18
const WINDUP := 0.35
## A Volatile elite's blast: how far it reaches and how long after his death it comes.
const VOLATILE_RADIUS := 125.0
const VOLATILE_FUSE := 0.9
const VOLATILE_COLOR := Color(1.0, 0.55, 0.15)
## How many rise from a Twin-souled elite.
const TWINS := 2
const RECOVER := 0.7
## Seconds to climb out of a grave.
const RISE_TIME := 0.35
## How fast a call reaches the others, in ground units a second.
const CALL_SPEED := 650.0
## They spread out from this far away, so they come from all sides.
const FAN_RANGE := 380.0
## Seconds between looks for a clear way to the player. Looking is slow, and a swarm looks a lot.
const LOOK_TIME := 0.15
## Looks only: the lunge ends as the strike lands, so a hit-stop freezes it at its longest.
const LUNGE_TIME := 0.07
const LUNGE_BACK := 0.35
## How long the arms stay out after a strike.
const REACH_TIME := 0.22
## The steps of a walk in the row of legs, after the one that stands.
const STEPS := 4
## Walked in one round of steps, in pixels of the sprite. Bigger bodies take longer steps.
const STRIDE := 40.0
## The same for elites, who would hide the player if they went further.
const LUNGE := 14.0
## Less up and down, where the attacker would cover the player.
const LUNGE_SHAPE := Vector2(1.0, 0.5)
const ANGER := Color(2.0, 0.75, 0.55)
const BONE: Array[Color] = [Color(0.86, 0.84, 0.74), Color(0.62, 0.62, 0.56), Color(0.35, 0.7, 0.45)]
const ICE: Array[Color] = [Color(0.75, 0.95, 1.0), Color(0.45, 0.75, 1.0), Color(0.9, 1.0, 1.0)]

## Real seconds that a critical hit stops time, and how hard it shakes the screen.
const CRIT_STOP := 0.05
const CRIT_SHAKE := 2.5
## A Chanter's ward: the share of a blow that still comes through, and its light.
const WARD := 0.4
const WARD_COLOR := Color(0.35, 0.95, 0.85)

var level: Fight
var ground := Vector2.ZERO
## The colour of the number that ends one a skill slays outright.
const CULL_COLOR := Color("c8f0a0")
var health := 1.0
var max_health := 1.0
## The name of its scene, set as it comes: what the dev menu knows it by.
var kind: StringName = &"draugr"
var damage := 8.0
## Touching him hurts (touch_damage), and not again for so many seconds. The wound-up blow stays the hard one.
const TOUCH_WAIT := 1.0
var _touch_wait := 0.0
var radius := RADIUS
var knockback_taken := 1.0
var bar_height := 98.0
## How white a hit turns the body.
var hit_flash := 1.0
## What he cries when a blow hurts him and he still stands. The larger he is, the deeper.
var cry: StringName = &"draugr_hurt"
## Seconds before he cries again, so that quick blows do not make him stutter.
var cry_rest := 0.35
var _cry_left := 0.0
## How much a hit rocks the body.
var recoil_taken := 1.0
## How far a killing blow throws the body, and how many bits fly off.
var fling_taken := 1.0
var shard_count := 9
## Looks of its corpse: the middle of the sprite above its feet, and how far it turns as it falls.
var body_middle := 16.0
var lies_at := PI / 2.0
var kind_name := "Draugr"
## Shown the first time the player meets this kind (Foe.title). A lord has none here: his card says his own way.
var tip_title := ""
## How he rose (Keeping): `rolled` is the die, `kept` what his kind can be on this hunt. Worn is the kind as it was.
var rolled := Keeping.WORN
## How rare he rose (Keeping): the die, and what he is. Common is the kind as it was.
var rolled_rare := 0
var rare := 0
var kept := Keeping.WORN
## For each name an enemy was spoken of by: what to do about its kind, so a fall can say it again.
static var tips_heard: Dictionary[String, String] = {}
var tip := ""
var elite_name := ""
## What the shard he may leave is worth.
var shard_worth := Growth.KILL
## How far his name stands above its own place, clear of another elite's name.
var _name_lift := 0.0
var _name_tag: Node2D
var elite_color := Color.WHITE
## &"bursts", &"splits" or nothing.
## Which of Foes.elites he is, or -1.
var elite_at := -1
var elite_trait := &""
var ailments := Ailments.new()
## How long he is beside the width of a man, for what he covers.
var _long := 1.0
## Seconds a Chanter's ward still holds. While it does, blows do less.
var ward_left := 0.0
## Everyone who comes when one of them is woken, including itself. Shared by them all, and
## empty once the call has gone out.
var pack: Array[Draugr] = []

## Waits in a room that has not shut behind the hunter: out of his sight and reach (Level.is_out_of_reach).
var unseen := false
var _asleep := true
## Seconds until a call reaches it. Below 0 nobody called.
var _called := -1.0
var _rising := 0.0
## Which side it comes from, from -1 to 1.
var _fan := 0.0
var _sees_player := false
var _look_left := 0.0
## Half of a swarm makes room in one frame, the other half in the next.
var _odd := false
var _state := State.CHASE
var _timer := 0.0
var _speed := 0.0
## How fast he is among his kind: a little slower or faster than the most of them.
## One of those who hold the arena where no boss is (Bare.has_champions).
var is_champion := false
var _own_pace := 1.0
var _knockback := Vector2.ZERO
var _walk := 0.0
var _flash := 0.0
## From 1 down to 0 after a hit, and which side the blow pushes the body.
var _recoil := 0.0
var _recoil_side := 1.0
var _full_scale := Vector2.ONE
## Toward the player on screen. Kept from the strike until the next attack.
var _attack_way := Vector2.RIGHT
var _from_behind := false
## The column of the sprite sheet on show.
var _column := 0
var _leg_column := 0
var _walk_shown := 0.0
var _burn_shown := 0.0
var _burn_timer := 0.0
var _bar := HealthBar.new()
## What _draw last showed that can change: the ring of an attack, burns and shock.
var _marks := Vector4i.ZERO
## Seconds until he is dry.
var _soaked_left := 0.0
## Seconds until lava burns him again.
var _lava_left := 0.0

@onready var _body: Node2D = $Body
@onready var _legs: Sprite2D = $Body/Legs
@onready var _torso: Sprite2D = $Body/Torso
@onready var _head: Sprite2D = $Body/Head


func setup(p_level: Fight, at: Vector2) -> void:
	level = p_level
	ground = at
	position = Iso.to_screen(at)
	kind = StringName(scene_file_path.get_file().get_basename())
	kind_name = Lore.folk(level.biome.kind)
	var foe := Foes.of(kind)
	if foe != null and foe.rank == Foe.Rank.PLAIN:
		kind_name = foe.spoken.replace("%s", kind_name)
		tip_title = foe.title
		tip = foe.advice
	_own_pace = randf_range(150.0, 205.0) / 177.5
	_fan = randf_range(-1.0, 1.0)
	_walk = randf() * TAU


## What one who stands here has: health, damage and speed. An elite has its name's numbers whatever it is an elite of.
func strength() -> Vector3:
	var own := FoeNumbers.numbers_of(Foes.elites()[elite_at].id if elite_at >= 0 else kind)
	if is_champion:
		own.x = DeadNumbers.champion_health
	return Bare.in_round(own, stage_from())


## The stage whose round gives him his strength: where he stands.
func stage_from() -> int:
	return level.depth


## What his touch takes from the hunter.
func touch_damage() -> float:
	return damage * DeadNumbers.touch_share / 100.0


## He has the plain numbers of his kind (Foe). As hurt as he was before: the dev menu turns them while he stands
## there. Not all of a kind are as fast as each other, but bosses are.
func take_numbers() -> void:
	var has := strength()
	grade()
	has.x *= Keeping.DEAD_HEALTH[kept] * Keeping.DEAD_RARE_HEALTH[rare]
	has.y *= Keeping.DEAD_DAMAGE[kept] * Keeping.DEAD_RARE_DAMAGE[rare]
	health = has.x * (health / max_health)
	max_health = has.x
	damage = has.y
	_speed = has.z * (1.0 if self is Boss else _own_pace)


## The name on his card in the collection. Empty for one who has none.
func card_title() -> String:
	return tip_title


## Settles how he is kept from his roll: no better than one step above the best of his kind ever slain.
func grade() -> void:
	kept = Keeping.within(Saga.BEST_ENEMY + card_title(), rolled) if card_title() != "" and Keeping.is_limited() else Keeping.WORN
	rare = Keeping.within_rare(Saga.BEST_ENEMY + card_title(), rolled_rare) if card_title() != "" and Keeping.is_limited() else 0
	_light_rim()


## A named one is printed on foil (foil.gdshader), one material for them all. An elite's lit edge is its own colour, a boss's is gold: they are told from the crowd at a glance.
func _light_rim() -> void:
	var drawn := (_body.get_node_or_null(^"Edge") as PaperEdge) if is_node_ready() else null
	if drawn == null:
		return
	if self is Boss:
		drawn.light(BOSS_RIM)
	elif elite_name != "" or kept == Keeping.MINT or rare > 0:
		# A mint one of the crowd is on foil too, lit white, and a rare one in the colour of how rare he is.
		drawn.light(elite_color.lightened(0.25) if elite_name != "" else (Growth.TIERS[rare][2] as Color) if rare > 0 else Color.WHITE)
		if _foil == null:
			_foil = ShaderMaterial.new()
			_foil.shader = FOIL
		for part: Node in _body.get_children():
			if part is Sprite2D:
				(part as Sprite2D).material = _foil


func make_elite(index: int) -> void:
	var elite := Foes.elites()[index]
	elite_at = index
	elite_name = elite.spoken % kind_name
	shard_worth = Growth.ELITE
	elite_color = elite.color
	_light_rim()
	elite_trait = elite.trait_name
	if elite.title != "":
		tip_title = elite.title
		tip = elite.advice
	_full_scale *= elite.size
	_body.scale = _full_scale
	take_numbers()
	radius *= elite.size
	bar_height *= elite.size
	_place_bar()
	knockback_taken = 0.3
	fling_taken = 0.6
	recoil_taken = 0.75
	shard_count = 18
	queue_redraw()


const FOIL: Shader = preload("res://shaders/foil.gdshader")
static var _foil: ShaderMaterial


func _ready() -> void:
	for part: Node in _body.get_children():
		if part is Sprite2D:
			(part as Sprite2D).material = CutOut.unlit()
	Paper.edge(_body)
	_light_rim()
	_full_scale = _body.scale
	_odd = get_index() % 2 == 1
	add_child(_bar)
	_place_bar()
	# Sleepers cost nothing until they are called.
	set_process(not _asleep)


## As in "slain by".
func spoken_name() -> String:
	var spoken := Lore.a(kind_name if elite_name == "" else elite_name)
	if tip != "":
		tips_heard[spoken] = "%s: %s" % [tip_title, tip]
	return spoken


## Whether he is about to strike in the way of his kind, so that the others of it wait.
func is_striking() -> bool:
	return false


## Whether few enough of his kind are about to strike that he may too.
func may_strike() -> bool:
	return level.striking(kind) < Foes.of(kind).most_at_once


func wake() -> void:
	_asleep = false
	set_process(true)


## Heard a howl, and will be up in a moment.
func is_called() -> bool:
	return _called >= 0.0


## Another draugr howled, `distance` away.
func call_over(distance: float) -> void:
	heed(distance / CALL_SPEED + randf() * 0.2)


## Wakes by itself after this long.
func heed(after: float) -> void:
	_called = after
	set_process(true)


## Climbs out of the ground first.
func rise() -> void:
	_rising = RISE_TIME
	_body.scale.y = 0.0


## Pushed by the player. It does no damage.
func shove(push: Vector2) -> void:
	level.wake(self)
	_knockback += push * knockback_taken
	_recoil = maxf(_recoil, 0.8 * recoil_taken)
	if push.x != 0.0:
		_recoil_side = signf(push.x)


func _process(delta: float) -> void:
	_tick_burn(delta)
	if health <= 0.0:
		return
	var from := ground
	if _asleep:
		if _called >= 0.0:
			_called -= delta
			if _called < 0.0:
				level.wake(self)
		return
	if _rising > 0.0:
		_rising -= delta
	else:
		_think(delta * ailments.speed_factor())
	ground += _knockback * delta
	_knockback *= exp(-9.0 * delta)
	_separate()
	ground = level.kept_in(from, level.map.constrain(ground, radius))
	position = Iso.to_screen(ground)
	_touch(delta)
	_flash = maxf(0.0, _flash - delta * 7.0)
	_cry_left = maxf(0.0, _cry_left - delta)
	_recoil = maxf(0.0, _recoil - delta * 5.0)
	_animate()
	# Only the hurt, the elites and the bosses carry a bar: in a swarm the bars of the unhurt buried him.
	# On a card nobody strikes him, and a bar that sank by itself would say otherwise.
	_bar.visible = _rising <= 0.0 and (health < max_health or elite_name != "" or self is Boss) and not level.is_show
	_bar.update(health, max_health, delta)
	_lava_left -= delta
	if _lava_left <= 0.0 and _rising <= 0.0 and not _in_air():
		_scald()
		if health <= 0.0:
			return
	# Drawing again every frame would be over a quarter of the work in a swarm.
	ward_left = maxf(0.0, ward_left - delta)
	_soaked_left = GroundNumbers.soak_time if level.soaks_at(ground) else maxf(0.0, _soaked_left - delta)
	var marks := Vector4i(int(_state == State.WINDUP) + 2 * int(is_soaked()), ailments.burn_stacks(), int(ailments.shock > 0.0), int(ward_left > 0.0))
	if marks != _marks:
		_marks = marks
		queue_redraw()


## Lava under him burns him too, once he is awake: a pack that sleeps in it is still there when the hunter comes.
func _scald() -> void:
	var mire := level.mire_at(ground)
	if mire == null or mire.kind != Mire.Kind.LAVA or GroundNumbers.lava_foes <= 0.0:
		return
	_lava_left = GroundNumbers.lava_wait
	var burn := GroundNumbers.lava_foes * (GroundNumbers.soaked(&"fire") if is_soaked() else 1.0)
	_flash = maxf(_flash, hit_flash * 0.6)
	level.add_effect(DamageNumber.create(position + Vector2(0, 10.0 - bar_height), burn, Mire.LAVA_LIGHT, 0.8))
	_lose_health(burn)


## Off the ground, where the floor does nothing to him.
func _in_air() -> bool:
	return false


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	draw_circle(Vector2.ZERO, radius * 1.25, Color(0, 0, 0, 0.4))
	if _state == State.WINDUP:
		draw_arc(Vector2.ZERO, radius * 1.6, 0.0, TAU, 24, Color(1.0, 0.25, 0.2, 0.9), 3.0)
	if ward_left > 0.0:
		draw_arc(Vector2.ZERO, radius * 1.45, 0.0, TAU, 24, Color(WARD_COLOR, 0.9), 2.5)
	draw_set_transform(Vector2.ZERO)
	if ward_left > 0.0:
		# A shield in front of the chest.
		draw_arc(Vector2(0, -bar_height * 0.45), radius * 1.3, -PI * 0.75, -PI * 0.25, 10, Color(WARD_COLOR, 0.8), 3.0)
	for i: int in ailments.burn_stacks():
		Element.draw_mark(self, &"fire", Vector2(-14 + i * 8, -bar_height - 8.0), 5.0)
	if ailments.shock > 0.0:
		Element.draw_mark(self, &"lightning", Vector2(12, -bar_height - 9.0), 6.0)
	if _marks.x >= 2:
		Mire.drip(self, bar_height, radius)


## His name, on a leaf of its own above every body: in a pack the one behind would else be written under the one in front.
func _draw_name() -> void:
	# Over the hunter his name goes with him: names piled on the hunter's head tell nothing.
	_name_tag.draw_string_outline(ThemeDB.fallback_font, Vector2(-80, -bar_height - 12.0 - _name_lift), elite_name, HORIZONTAL_ALIGNMENT_CENTER, 160, 14, 4, Color(0, 0, 0, 0.7 * (1.0 - _cover)))
	_name_tag.draw_string(ThemeDB.fallback_font, Vector2(-80, -bar_height - 12.0 - _name_lift), elite_name, HORIZONTAL_ALIGNMENT_CENTER, 160, 14, Color(elite_color, 1.0 - _cover))


func _place_bar() -> void:
	_bar.position.y = -bar_height
	_bar.width = 40.0 * radius / RADIUS


## `fling` throws the body if this hit kills. It defaults to the knockback.
func take_hit(parts: Dictionary, knockback: Vector2, fling := knockback, crit := false) -> void:
	if health <= 0.0 or level.is_out_of_reach(self):
		return
	level.wake(self)
	var dealt := 0.0
	var wet := is_soaked()
	for element: StringName in parts:
		dealt += parts[element] * (GroundNumbers.soaked(element) if wet else 1.0)
	dealt *= ailments.damage_taken()
	if ward_left > 0.0:
		dealt *= WARD
	if Ailments.on:
		ailments.apply_hit(parts, max_health)
	_knockback += knockback * knockback_taken
	_flash = hit_flash
	level.sound(&"hit", ground)
	var element := Element.strongest(parts)
	_show_hit(dealt, fling, WARD_COLOR if ward_left > 0.0 else Element.COLORS[element], crit, element)
	_lose_health(dealt, fling)
	# One who falls has his death cry instead.
	if health > 0.0 and dealt > 0.0 and _cry_left <= 0.0:
		_cry_left = cry_rest
		level.sound(cry, ground, cry_pitch())
	# Lightning that finds him in water runs on through the pool.
	if parts.get(&"lightning", 0.0) > 0.0:
		level.arc(self, parts[&"lightning"])


## A large one has a deeper voice.
func cry_pitch() -> float:
	return clampf(pow(RADIUS / radius, 0.6), 0.7, 1.15)


## He stands in water, or has not dried since.
func is_soaked() -> bool:
	return _soaked_left > 0.0 or level.soaks_at(ground)


## Slain outright when he has this share of his health or less. Returns whether he was.
func cull(share: float, fling: Vector2) -> bool:
	if health <= 0.0 or not can_be_culled() or health > max_health * share:
		return false
	_show_hit(health, fling, CULL_COLOR)
	_lose_health(health, fling)
	return true


## A boss is never slain outright.
func can_be_culled() -> bool:
	return true


## Harder hits, measured against full health, look bigger.
func _show_hit(dealt: float, push: Vector2, color: Color, crit := false, element: StringName = &"physical") -> void:
	var weight := clampf(dealt / max_health, 0.0, 1.0)
	var direction := Iso.to_screen(push).normalized()
	_recoil = maxf(_recoil, lerpf(0.5, 1.0, weight) * recoil_taken)
	if direction.x != 0.0:
		_recoil_side = signf(direction.x)
	level.add_effect(Sparks.create(position, _body.position + Vector2(0, -bar_height * 0.45) - direction * radius * 0.6, direction, color, lerpf(0.7, 1.3, weight), element))
	level.add_effect(DamageNumber.create(position + Vector2(0, 10.0 - bar_height), dealt, color, lerpf(0.8, 1.25, weight), crit))
	if crit:
		# Heard and felt apart from a plain hit. The stop is a plain one, so a volley of them cannot stutter.
		level.sound(&"crit", ground)
		level.hit_stop.strike(CRIT_STOP)
		level.player.camera.shake(CRIT_SHAKE)
		_flash = hit_flash * 1.8
		level.add_effect(Sparks.create(position, _body.position + Vector2(0, -bar_height * 0.45), -direction, DamageNumber.CRIT_COLOR, 1.5))


## Whether he is between two attacks.
func is_idle() -> bool:
	return _state == State.CHASE


func _think(delta: float) -> void:
	var target := level.player
	var gap := target.ground - ground
	match _state:
		State.CHASE:
			if target.is_dead():
				return
			if gap.length() <= REACH + radius - RADIUS:
				_state = State.WINDUP
				_timer = WINDUP
			else:
				_walk_to_player(delta)
		State.WINDUP:
			_timer -= delta
			if _timer <= 0.0:
				level.sound(&"swipe", ground)
				# A little extra reach, but stepping back in time still dodges it.
				var health_before := target.health
				if gap.length() <= REACH + radius - RADIUS + 14.0:
					target.take_damage(damage, elite_name != "", spoken_name())
				_show_swipe(Claw.BLOOD if target.health < health_before else Claw.MISS)
				_state = State.RECOVER
				_timer = RECOVER
		State.RECOVER:
			_timer -= delta
			if _timer <= 0.0:
				_state = State.CHASE


## His body on the player's: it hurts, whoever walked into whom. Not while he rises from the ground or stands
## frozen, and never through a dodge (the player's own grace and dodge decide that).
func _touch(delta: float) -> void:
	_touch_wait = maxf(0.0, _touch_wait - delta)
	var prey := level.player
	if _touch_wait > 0.0 or _rising > 0.0 or prey.is_dead() or ailments.speed_factor() <= 0.0:
		return
	# While he winds up it is the blow that counts: a touch first would keep the blow from hurting.
	if _state == State.WINDUP:
		return
	if ground.distance_to(prey.ground) > touch_range() or not level.map.has_line(ground, prey.ground):
		return
	var before := prey.health
	prey.take_damage(touch_damage(), false, spoken_name())
	if prey.health < before:
		_touch_wait = TOUCH_WAIT


## How near he must be, middle to middle, to be hurt by its touch.
func touch_range() -> float:
	return radius + Player.RADIUS + DeadNumbers.touch_reach


func _show_swipe(color: Color) -> void:
	var middle := Vector2(0, -bar_height * 0.4)
	level.add_effect(Claw.create(position, middle + _attack_way * LUNGE_SHAPE * radius * 1.9, _attack_way, radius / RADIUS, color))


## Straight there when nothing is in the way, else around the walls.
func _walk_to_player(delta: float) -> void:
	var target := level.player.ground
	var direction := ground.direction_to(target)
	_look(delta)
	if not _sees_player:
		direction = level.map.follow(level.player_field, ground)
	else:
		direction = direction.rotated(_fan * smoothstep(REACH * 2.0, FAN_RANGE, ground.distance_to(target)))
	_walk_along(direction, delta)


## Up to the first wall or the first thing that stands in its way in a lord's arena, or as far as `reach`.
func _line_end(way: Vector2, reach: float) -> Vector2:
	var end := ground
	# From the very spot he stands on there is no way to him, and the line would never end.
	if way == Vector2.ZERO:
		way = Vector2.RIGHT
	while end.distance_to(ground) < reach and not level.map.is_blocked(end + way * 20.0):
		end += way * 10.0
	return level.line_to(ground, end)


func _look(delta: float) -> void:
	_look_left -= delta
	if _look_left <= 0.0:
		_look_left = LOOK_TIME * randf_range(0.8, 1.2)
		_sees_player = level.map.has_line(ground, level.player.ground)


func _walk_along(way: Vector2, delta: float) -> void:
	# Mud holds the dead as it holds him.
	delta *= _footing()
	ground += way * _speed * delta
	_walk += TAU * _speed * delta / (STRIDE * _full_scale.x)


## What he holds, before him or behind his back: over the paper edges either way, or they would hide it.
func _hold(thing: Node2D, behind: bool) -> void:
	var edge := _body.get_node_or_null(^"Edge")
	var place := (edge.get_index() + 1 if edge != null else 0) if behind else _body.get_child_count() - 1
	if thing.get_index() != place:
		_body.move_child(thing, place)


## The share of his speed the floor under him leaves him.
func _footing() -> float:
	return level.slow_at(ground)


func _separate() -> void:
	if (Engine.get_process_frames() % 2 == 1) != _odd:
		return
	for other: Draugr in level.awake:
		if other == self:
			continue
		var gap := ground - other.ground
		var distance := gap.length()
		if distance > 0.0 and distance < radius + other.radius:
			ground += gap / distance * (radius + other.radius - distance) * 0.5


func _tick_burn(delta: float) -> void:
	var burn := ailments.tick(delta)
	if health <= 0.0:
		return
	_burn_shown += burn
	_burn_timer += delta
	# Show burn as one number twice a second, not one per frame.
	if _burn_timer >= 0.5:
		_burn_timer = 0.0
		if _burn_shown >= 1.0:
			level.add_effect(DamageNumber.create(position + Vector2(18, -55), _burn_shown, Color(1.0, 0.55, 0.2), 0.8))
			_burn_shown = 0.0
	if burn > 0.0:
		_lose_health(burn)


func _lose_health(amount: float, fling := Vector2.ZERO) -> void:
	level.player.tally.deal(level.player.hand, minf(amount, health))
	health -= amount
	if health > 0.0:
		return
	level.on_enemy_died(self)
	_die_as_elite()
	level.add_effect(HealthBar.last_of(_bar, position))
	_leave_body(fling.normalized() * fling_taken * clampf(180.0 + 260.0 * amount / max_health, 180.0, 440.0))
	queue_free()


func _die_as_elite() -> void:
	# Frozen through, a Volatile elite shatters like a bloated draugr and nothing bursts.
	if elite_trait == &"bursts" and not ailments.is_chilled():
		var blast := Blast.create_at(level, ground, VOLATILE_RADIUS, damage, spoken_name(), VOLATILE_FUSE, VOLATILE_COLOR, BONE)
		blast.element = &"fire"
		level.add_effect(blast)
		level.sound(&"bloat_swell", ground)
	elif elite_trait == &"splits":
		for i: int in TWINS:
			var at := ground + Vector2.from_angle(TAU * i / TWINS + 0.6) * 34.0
			var twin := level.spawn(load(scene_file_path) as PackedScene, at if level.map.has_line(ground, at) else ground)
			twin.rise()
			level.wake(twin)


## Chilled enemies shatter. The rest leave a corpse, thrown by the killing blow.
func _leave_body(fling: Vector2) -> void:
	var middle := bar_height * 0.45
	_body.scale = _full_scale * Vector2(signf(_body.scale.x), 1.0)
	if ailments.is_chilled():
		level.add_effect(Burst.create(ground, radius * 2.6, ICE[0]))
		level.add_effect(Shards.create(ground, shard_count * 2, ICE, fling * 0.5, middle))
		return
	level.add_effect(Burst.create(ground, radius * 2.1, BONE[2]))
	level.add_effect(Shards.create(ground, shard_count, BONE, fling * 0.7, middle))
	level.add_effect(Corpse.create(level.map, ground, _body, fling, elite_color, body_middle, lies_at))


var _cover := 0.0
## How many stood over the hunter last frame, counted by all of them together.
static var _cover_frame := -1
## Where the names of elites stand this frame, so that a later one steps clear of them.
static var _names_frame := -1
static var _names: Array[Vector2] = []
static var _cover_count := 0
static var _cover_seen := 0


## How solid each of `count` enemies over the hunter is drawn.
## How far an elite's name steps up from `at` to stand clear of the names at `taken`: two elites side by side
## would write their names over each other, and then neither can be read.
static func name_lift(at: Vector2, taken: Array[Vector2]) -> float:
	var lift := 0.0
	for step: int in NAME_STEPS:
		if not taken.any(func(other: Vector2) -> bool: return absf(other.x - at.x) < NAME_WIDE and absf(other.y - (at.y - lift)) < NAME_STEP):
			break
		lift += NAME_STEP
	return lift


## How many stand over the hunter now: none, once no draugr has looked for a frame or two.
static func covering() -> int:
	return _cover_seen if Engine.get_process_frames() - _cover_frame <= 2 else 0


static func cover_alpha(count: int) -> float:
	if count <= 1:
		return COVER_ALPHA
	return clampf(1.0 - pow(COVER_SHOWS, 1.0 / count), COVER_FLOOR, COVER_ALPHA)


## Whether one standing `at` on the screen is drawn over a hunter standing at `hunter`.
## A bigger one (`size` times a plain draugr) hides him from further off.
static func covers(at: Vector2, hunter: Vector2, size := 1.0) -> bool:
	return at.y > hunter.y and at.y - hunter.y < COVER_DEEP * size and absf(at.x - hunter.x) < COVER_WIDE * size


func _animate() -> void:
	_show_pose()
	if _state == State.WINDUP:
		_attack_way = position.direction_to(level.player.position)
	var thrust := _thrust()
	# Coils away from the player, then lunges.
	_body.position = _attack_way * LUNGE_SHAPE * thrust * (LUNGE if thrust > 0.0 else radius * 0.6)
	var lean := sin(_walk) * 0.12 * (1.0 - absf(thrust)) + _attack_way.x * thrust * (0.25 if thrust > 0.0 else 0.45)
	# Rocks away from the blow and is squashed by it, then springs back.
	_body.rotation = lean + _recoil_side * _recoil * 0.4
	var facing := 1.0 if level.player.ground.x >= ground.x else -1.0
	_body.scale = _full_scale * Vector2(facing * (1.0 + 0.22 * _recoil), 1.0 - 0.2 * _recoil)
	_stretch_body(0.14 * thrust)
	if _rising > 0.0:
		_body.scale.y *= 1.0 - _rising / RISE_TIME
	var tint := Color(0.55, 0.85, 1.25) if ailments.is_chilled() else elite_color.lerp(Color.WHITE, 0.0 if self is Boss else 0.6)
	tint = tint.lerp(tint * ANGER, maxf(0.0, -thrust))
	_body.modulate = tint.lerp(Color(4, 4, 4), _flash)
	# Standing in front of the hunter and over him, he goes thin as tracing paper: a man under a pile
	# of draugr cannot be seen, and what cannot be seen cannot be played.
	var size := maxf(1.0, radius / RADIUS) * _long
	var over := not self is Boss and covers(position, level.player.position, size)
	var frame := Engine.get_process_frames()
	if frame != _cover_frame:
		_cover_frame = frame
		_cover_seen = _cover_count
		_cover_count = 0
	if over:
		_cover_count += 1
	# Nothing need be seen through him once the hunter is taken: what takes him lies over all.
	if level.player.is_dead() or level.player.won:
		over = false
	var before := _cover
	_cover = move_toward(_cover, 1.0 if over else 0.0, 0.12)
	# On a stage that shows him off there is no hunter to see behind him.
	_body.modulate.a = 1.0 if level.is_show else lerpf(1.0, cover_alpha(_cover_seen), _cover)
	# His name is drawn with the marks, which are not drawn again every frame.
	if elite_name != "":
		if _name_tag == null:
			_name_tag = Node2D.new()
			_name_tag.z_index = 9
			_name_tag.draw.connect(_draw_name)
			add_child(_name_tag)
		if frame != _names_frame:
			_names_frame = frame
			_names.clear()
		var lift_before := _name_lift
		var name_at := position + Vector2(0.0, -bar_height - 12.0)
		_name_lift = name_lift(name_at, _names)
		_names.append(name_at - Vector2(0.0, _name_lift))
		_name_tag.visible = _bar.visible
		if _cover != before or _name_lift != lift_before:
			_name_tag.queue_redraw()


## Turns his back when the player is further up the screen, by the same rule as the hero.
func _show_pose() -> void:
	var up := -ground.direction_to(level.player.ground).y
	_from_behind = up > (VikingBody.BACK_UNTIL if _from_behind else VikingBody.BACK_AT)
	var side: int = Pose.size() if _from_behind else 0
	var pose := _pose()
	if pose + side != _column:
		_column = pose + side
		_head.frame_coords = Vector2i(_column, 0)
		_torso.frame_coords = Vector2i(_column, 1)
	# One foot goes forward with the claws.
	var legs := 1 if pose == Pose.CLAW else 0
	if _walk != _walk_shown:
		_walk_shown = _walk
		legs = _step()
	if legs + side != _leg_column:
		_leg_column = legs + side
		_legs.frame_coords = Vector2i(_leg_column, 2)


## From 1 to STEPS. The feet pass each other as the body leans furthest.
func _step() -> int:
	return 1 + int(fposmod(_walk / TAU + 0.5 / STEPS, 1.0) * STEPS) % STEPS


func _pose() -> Pose:
	if _state == State.WINDUP:
		return Pose.COIL if _timer > LUNGE_TIME else Pose.CLAW
	if _state == State.RECOVER and RECOVER - _timer < REACH_TIME:
		return Pose.CLAW
	return Pose.STAND


## The attack as a movement: down to -1 while coiling, up to 1 in the lunge, 0 at rest.
func _thrust() -> float:
	if _state == State.WINDUP:
		if _timer < LUNGE_TIME:
			return lerpf(1.0, -1.0, _timer / LUNGE_TIME)
		return -ease((WINDUP - _timer) / (WINDUP - LUNGE_TIME), 0.4)
	if _state == State.RECOVER:
		return 1.0 - smoothstep(0.0, LUNGE_BACK, RECOVER - _timer)
	return 0.0


## Taller and thinner above 0, lower and wider below.
func _stretch_body(amount: float) -> void:
	_body.scale *= Vector2(1.0 - amount, 1.0 + amount)
