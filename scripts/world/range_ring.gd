class_name RangeRing
extends Node2D
## A soft ring on the ground as far out as his own hand strikes, while auto attack is on. Whoever touches it is in reach.

const STEPS := 72
## How far the light fades inward and outward from the edge, on the ground.
const INWARD := 46.0
const OUTWARD := 9.0
const SHINE := 0.2
const FADE := 5.0

var player: Player
## Where it is drawn now. It glides there when his reach changes.
var reach := 0.0
var _color := Color.WHITE


func _init() -> void:
	# On the floor, under all who stand on it.
	z_index = -1
	material = Iso.glow()
	modulate.a = 0.0


## How far his own hand strikes with his main skill. 0 while it does not.
static func reach_of(player: Player) -> float:
	if not Settings.auto_fire or player.casting.skills.is_empty() or player.is_dead() or player.won:
		return 0.0
	var spec := player.casting.skills[0]
	if SpearRune.wields(spec.rune):
		return 0.0 if player.spear.is_out() else Spear.auto_reach(spec)
	return Casting.auto_reach(spec)


func _process(delta: float) -> void:
	var to := reach_of(player)
	if to > 0.0:
		_color = player.casting.skills[0].rune.color.lightened(0.3)
		reach = to if modulate.a <= 0.0 else lerpf(reach, to, 1.0 - exp(-12.0 * delta))
	modulate.a = move_toward(modulate.a, 1.0 if to > 0.0 else 0.0, delta * FADE)
	visible = modulate.a > 0.0
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	_band(maxf(0.0, reach - INWARD), reach, 0.0, SHINE)
	_band(reach, reach + OUTWARD, SHINE, 0.0)


## A ring that goes from one strength at its inner edge to another at its outer.
func _band(inner: float, outer: float, from: float, to: float) -> void:
	for i: int in STEPS:
		var a := Vector2.from_angle(TAU * i / STEPS)
		var b := Vector2.from_angle(TAU * (i + 1) / STEPS)
		draw_primitive(PackedVector2Array([a * inner, a * outer, b * outer, b * inner]),
			PackedColorArray([Color(_color, from), Color(_color, to), Color(_color, to), Color(_color, from)]), PackedVector2Array())
