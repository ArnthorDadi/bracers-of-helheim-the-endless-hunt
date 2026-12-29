class_name Ailments
extends RefCounted
## Status effects on one target. Shock only boosts hits that land after it.

const BURN_DURATION := 2.0
const BURN_MAX_STACKS := 3
const BURN_FRACTION := 0.5
const CHILL_DURATION := 2.0
const CHILL_SLOW := 0.3
const SHOCK_DURATION := 2.5
const SHOCK_MAX := 0.5

## Whether hits leave burns, chill and shock behind. Off: a blow is felt when it lands, and not after. The checks turn it on.
static var on := false

var shock: float = 0.0
var _shock_left: float = 0.0
var _chill_left: float = 0.0
## Each entry is Vector2(damage per second, seconds left).
var _burns: Array[Vector2] = []


func apply_hit(parts: Dictionary, max_hp: float) -> void:
	var lightning: float = parts.get(&"lightning", 0.0)
	if lightning > 0.0:
		shock = maxf(shock, clampf(lightning / max_hp, 0.1, SHOCK_MAX))
		_shock_left = SHOCK_DURATION
	if float(parts.get(&"ice", 0.0)) > 0.0:
		_chill_left = CHILL_DURATION
	var fire: float = parts.get(&"fire", 0.0)
	if fire > 0.0:
		_add_burn(fire * BURN_FRACTION)


## Advances time and returns the burn damage dealt.
func tick(delta: float) -> float:
	var damage := 0.0
	for i: int in range(_burns.size() - 1, -1, -1):
		var burn: Vector2 = _burns[i]
		damage += burn.x * minf(delta, burn.y)
		burn.y -= delta
		if burn.y <= 0.0:
			_burns.remove_at(i)
		else:
			_burns[i] = burn
	_chill_left = maxf(0.0, _chill_left - delta)
	_shock_left = maxf(0.0, _shock_left - delta)
	if _shock_left <= 0.0:
		shock = 0.0
	return damage


func damage_taken() -> float:
	return 1.0 + shock


func speed_factor() -> float:
	return 1.0 - CHILL_SLOW if is_chilled() else 1.0


func is_chilled() -> bool:
	return _chill_left > 0.0


func burn_stacks() -> int:
	return _burns.size()


## At the stack limit a stronger burn replaces the weakest one.
func _add_burn(dps: float) -> void:
	if _burns.size() < BURN_MAX_STACKS:
		_burns.append(Vector2(dps, BURN_DURATION))
		return
	var weakest := 0
	for i: int in _burns.size():
		if _burns[i].x < _burns[weakest].x:
			weakest = i
	if dps >= _burns[weakest].x:
		_burns[weakest] = Vector2(dps, BURN_DURATION)
