class_name Hud
extends Control

const KEYS: Array[String] = ["LMB", "RMB", "Q", "E"]
const ICON := 58.0

@export var player: Player
@export var arena: Arena


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	_text("Wave %d    Draugr left: %d    Kills: %d" % [arena.wave, arena.enemies.size(), arena.kills], Vector2(24, 36), 20)
	_text("WASD move    mouse aim    Tab bracer", Vector2(24, 62), 15, Color(1, 1, 1, 0.55))

	var bar := Rect2(24, size.y - 50, 280, 24)
	draw_rect(bar, Color(0, 0, 0, 0.7))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * player.health / Player.MAX_HEALTH, bar.size.y)), Color(0.72, 0.13, 0.16))
	draw_rect(bar, Color(0.6, 0.65, 0.7), false, 2.0)
	_text("%d / %d" % [ceili(player.health), int(Player.MAX_HEALTH)], bar.position + Vector2(10, 18), 16)

	for i: int in player.skills.size():
		var spec := player.skills[i]
		var rect := Rect2(size.x / 2.0 + (i - player.skills.size() / 2.0) * (ICON + 12), size.y - 92, ICON, ICON)
		RuneTile.draw_rune(self, rect, spec.rune)
		var left := player.cooldowns[i] / spec.cooldown
		draw_rect(Rect2(rect.position, Vector2(ICON, ICON * left)), Color(0, 0, 0, 0.65))
		_text(KEYS[i], rect.position + Vector2(0, ICON + 20), 15)
	if player.skills.is_empty():
		_text("No skill rune! Press Tab.", Vector2(size.x / 2.0 - 110, size.y - 50), 18, Color(1, 0.5, 0.4))

	if player.is_dead():
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0, 0, 0.55))
		_text("You fell on wave %d" % arena.wave, Vector2(size.x / 2.0 - 170, size.y / 2.0 - 10), 36)
		_text("R: fight again    Tab: change your build", Vector2(size.x / 2.0 - 165, size.y / 2.0 + 30), 18)


func _text(text: String, at: Vector2, font_size: int, color: Color = Color.WHITE) -> void:
	var font := ThemeDB.fallback_font
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, Color(0, 0, 0, 0.8 * color.a))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
