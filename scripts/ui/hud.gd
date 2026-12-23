class_name Hud
extends Control

const KEYS: Array[String] = ["LMB", "RMB", "Q", "E"]
const ICON := 58.0
const MESSAGE_TIME := 3.5
const MAX_MESSAGES := 6

@export var player: Player
@export var level: Level

## Each is [text, color, seconds left].
var _messages: Array[Array] = []


func show_message(text: String, color: Color) -> void:
	_messages.append([text, color, MESSAGE_TIME])
	if _messages.size() > MAX_MESSAGES:
		_messages.pop_front()


func _process(delta: float) -> void:
	for message: Array in _messages:
		message[2] -= delta
	_messages = _messages.filter(func(message: Array) -> bool: return message[2] > 0.0)
	queue_redraw()


func _draw() -> void:
	_text("Depth %d    Kills %d" % [level.depth, level.kills], Vector2(24, 36), 20)
	_text("WASD move    mouse aim    Tab bracer and loot    Esc menu", Vector2(24, 62), 15, Color(1, 1, 1, 0.55))
	_draw_health()
	_draw_skills()
	if level.boss != null and level.awake.has(level.boss):
		_draw_boss_bar(level.boss)
	for i: int in _messages.size():
		var message := _messages[_messages.size() - 1 - i]
		_text(message[0], Vector2(24, size.y - 72 - i * 24), 17, Color(message[1], minf(1.0, message[2])))
	if player.is_dead():
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0, 0, 0.55))
		_centered("You fell at depth %d" % level.depth, size.y / 2.0 - 10, 36)
		_centered("R: try a new map, loot kept    Tab: change your build", size.y / 2.0 + 30, 18)


func _draw_health() -> void:
	var bar := Rect2(24, size.y - 50, 280, 24)
	draw_rect(bar, Color(0, 0, 0, 0.7))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * player.health / player.max_health(), bar.size.y)), Color(0.72, 0.13, 0.16))
	draw_rect(bar, Color(0.6, 0.65, 0.7), false, 2.0)
	_text("%d / %d" % [ceili(player.health), int(player.max_health())], bar.position + Vector2(10, 18), 16)


func _draw_skills() -> void:
	for i: int in player.skills.size():
		var spec := player.skills[i]
		var rect := Rect2(size.x / 2.0 + (i - player.skills.size() / 2.0) * (ICON + 12), size.y - 92, ICON, ICON)
		RuneTile.draw_rune(self, rect, spec.rune)
		draw_rect(Rect2(rect.position, Vector2(ICON, ICON * player.cooldowns[i] / spec.cooldown)), Color(0, 0, 0, 0.65))
		_text(KEYS[i], rect.position + Vector2(0, ICON + 20), 15)
	if player.skills.is_empty():
		_centered("No skill rune! Press Tab.", size.y - 50, 18, Color(1, 0.5, 0.4))


func _draw_boss_bar(boss: Jarl) -> void:
	var bar := Rect2(size.x / 2.0 - 240, 52, 480, 16)
	_centered(Jarl.TITLE, 42, 20, Color(1.0, 0.75, 0.6))
	draw_rect(bar, Color(0, 0, 0, 0.75))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * maxf(0.0, boss.health) / boss.max_health, bar.size.y)), Color(0.8, 0.18, 0.14))
	draw_rect(bar, Color(0.75, 0.6, 0.45), false, 2.0)


func _centered(text: String, y: float, font_size: int, color: Color = Color.WHITE) -> void:
	var width := ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_text(text, Vector2((size.x - width) / 2.0, y), font_size, color)


func _text(text: String, at: Vector2, font_size: int, color: Color = Color.WHITE) -> void:
	var font := ThemeDB.fallback_font
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, Color(0, 0, 0, 0.8 * color.a))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
