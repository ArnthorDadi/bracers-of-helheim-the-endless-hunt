class_name SkillBar
extends RefCounted
## The skill runes at the bottom of the screen. A rune kicks when it is used, and flashes when a slow one is ready again.

const ICON := 58.0
const GAP := 12.0
const KICK_TIME := 0.16
const READY_TIME := 0.35
## Quicker skills are ready all the time, so a flash would only flicker.
const SLOW := 1.0

## By rune id, because opening the bracer can move the skills around.
var _cooldowns: Dictionary[StringName, float] = {}
var _kicks: Dictionary[StringName, float] = {}
var _flashes: Dictionary[StringName, float] = {}


## On a new map everything is ready, which is no news.
func clear() -> void:
	_cooldowns.clear()
	_kicks.clear()
	_flashes.clear()


func update(skills: Array[SkillSpec], cooldowns: PackedFloat32Array, delta: float) -> void:
	for i: int in skills.size():
		var id := skills[i].rune.id
		var before: float = _cooldowns.get(id, 0.0)
		_kicks[id] = maxf(0.0, _kicks.get(id, 0.0) - delta / KICK_TIME)
		_flashes[id] = maxf(0.0, _flashes.get(id, 0.0) - delta / READY_TIME)
		if cooldowns[i] > before:
			_kicks[id] = 1.0
			_flashes[id] = 0.0
		elif before > 0.0 and cooldowns[i] <= 0.0 and skills[i].cooldown >= SLOW:
			_flashes[id] = 1.0
		_cooldowns[id] = cooldowns[i]
	# Forgets runes taken out of the bracer, or they would flash when they come back.
	for id: StringName in _cooldowns.keys():
		if not skills.any(func(spec: SkillSpec) -> bool: return spec.rune.id == id):
			_cooldowns.erase(id)
			_kicks.erase(id)
			_flashes.erase(id)


func draw(canvas: CanvasItem, size: Vector2, skills: Array[SkillSpec], cooldowns: PackedFloat32Array) -> void:
	for i: int in skills.size():
		var id := skills[i].rune.id
		var place := Rect2(size.x / 2.0 + (i - skills.size() / 2.0) * (ICON + GAP), size.y - 92, ICON, ICON)
		var kick: float = _kicks.get(id, 0.0)
		var flash: float = _flashes.get(id, 0.0)
		var rect := place.grow(-6.0 * kick + 5.0 * flash * flash)
		ItemArt.draw_rune(canvas, rect, skills[i].rune)
		canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x, rect.size.y * cooldowns[i] / skills[i].cooldown)), Color(0, 0, 0, 0.65))
		if kick > 0.0:
			canvas.draw_rect(rect, Color(skills[i].rune.color, 0.6 * kick))
		if flash > 0.0:
			canvas.draw_rect(rect, Color(1, 1, 1, 0.45 * flash))
			canvas.draw_rect(place.grow(3.0 + 14.0 * (1.0 - flash)), Color(skills[i].rune.color, flash), false, 3.0)
		TitleCard.draw_text(canvas, Keys.name_of(Player.SKILL_ACTIONS[i], true) if i < Player.SKILL_ACTIONS.size() else "", place.position + Vector2(0, ICON + 20), 15, Color.WHITE, 5)
