class_name SkillUse
extends RefCounted
## One use of a skill. Everything that hits because of it shares this, however late it lands.

## Most health that the hits of one use can give back.
const MAX_HEALING := 5.0

var spec: SkillSpec
var _healing_left := most_healing()


static func most_healing() -> float:
	return Bare.heal_most if Bare.on else MAX_HEALING


static func of(p_spec: SkillSpec) -> SkillUse:
	var use := SkillUse.new()
	use.spec = p_spec
	return use


## Call for each enemy hit, after the hit: slays one the hit left weak enough, if the skill does that.
func finish(target: Draugr, fling: Vector2) -> bool:
	return spec.cull > 0.0 and target.cull(spec.cull, fling)


## Call for each enemy hit. Returns the health it gives the player.
func healing() -> float:
	var amount := minf(spec.life_on_hit, _healing_left)
	_healing_left -= amount
	return amount
