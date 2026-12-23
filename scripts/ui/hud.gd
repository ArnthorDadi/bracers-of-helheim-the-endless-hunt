class_name Hud
extends Control

const MESSAGE_TIME := 3.5
const MAX_MESSAGES := 6
const BOSS_BAR_TIME := 0.9
const DODGE_READY := Color(0.32, 0.81, 1.0)
const DODGE_FILLING := Color(0.09, 0.25, 0.31)

@export var player: Player
@export var level: Level

## Each is [text, color, seconds left].
var _messages: Array[Array] = []
var _health := TrailBar.new()
var _boss_health := TrailBar.new()
## From 0 to 1 while the boss bar appears.
var _boss_filled := 0.0
var _card := TitleCard.new()
var _streak := StreakView.new()
var _fall := FallView.new()
var _skills := SkillBar.new()
## Share of the screen height.
var _card_height := 0.0


func _ready() -> void:
	player.died.connect(func() -> void: _fall.show(level, player.last_hit_by))


func show_message(text: String, color: Color) -> void:
	_messages.append([text, color, MESSAGE_TIME])
	if _messages.size() > MAX_MESSAGES:
		_messages.pop_front()


## The words stay off whatever they are about: low when it is above the player, else high.
func announce(title: String, line: String, color: Color, at: Vector2) -> void:
	_card_height = 0.72 if at.y <= player.position.y else 0.2
	_card.show(title, line, color)


func clear_for_new_map() -> void:
	_card.clear()
	_streak.clear()
	_skills.clear()


func _process(delta: float) -> void:
	for message: Array in _messages:
		message[2] -= delta
	_messages = _messages.filter(func(message: Array) -> bool: return message[2] > 0.0)
	if not get_tree().paused:
		# Real seconds, so the words land hard even in slow motion.
		_card.update(level.hit_stop.real_delta)
		_boss_filled = minf(1.0, _boss_filled + delta / BOSS_BAR_TIME) if _boss_awake() else 0.0
		_streak.update(level.streak, delta)
		_skills.update(player.skills, player.cooldowns, delta)
		if player.is_dead():
			_fall.update(level.hit_stop.real_delta)
		_health.update(player.health, player.max_health(), delta)
		if level.boss != null:
			_boss_health.update(level.boss.health, level.boss.max_health, delta)
	queue_redraw()


func _draw() -> void:
	# The summary after a fall has its own count, which no longer changes.
	if not player.is_dead():
		_text("Home" if level.is_home else "Depth %d    Kills %d" % [level.depth, level.kills], Vector2(24, 36), 20)
		_text("%d gold" % player.inventory.gold, Vector2(24, 88), 17, Loot.GOLD_COLOR)
	var use := "F use    " if level.is_home else ""
	var map := "" if level.is_home else "Tab map    "
	_text("WASD move    Space dodge    mouse aim    %sI gear    C stats    %sEsc menu" % [use, map], Vector2(24, 62), 15, Color(1, 1, 1, 0.55))
	_draw_health()
	_draw_dodges()
	_draw_skills()
	if _boss_awake():
		_draw_boss_bar()
	if level.is_home:
		_centered("Choose your next map at the map table" if level.portal == null else "Walk into the portal", size.y - 116, 20, Color(1.0, 0.85, 0.55))
	for i: int in _messages.size():
		var message := _messages[_messages.size() - 1 - i]
		_text(message[0], Vector2(24, size.y - 72 - i * 24), 17, Color(message[1], minf(1.0, message[2])))
	if not player.is_dead():
		# Under the minimap.
		_streak.draw(self, Vector2(size.x - 24, 250))
		_card.draw(self, Vector2(size.x / 2.0, size.y * _card_height))
	else:
		_fall.draw(self, size)


func _boss_awake() -> bool:
	return level.boss != null and level.awake.has(level.boss)


func _draw_health() -> void:
	var bar := _health.draw(self, Rect2(24, size.y - 50, 280, 24), Color(0.72, 0.13, 0.16), Color(0.6, 0.65, 0.7))
	_text("%d / %d" % [ceili(player.health), int(player.max_health())], bar.position + Vector2(10, 18), 16)


## Slanted bars beside the health that fill as dodges come back.
func _draw_dodges() -> void:
	for i: int in player.max_dodges():
		var filled := clampf(player.dodges - i, 0.0, 1.0)
		var at := Vector2(318 + i * 34, size.y - 50)
		for one: Array in [[1.0, Color(0, 0, 0, 0.7)], [filled, DODGE_READY if filled >= 1.0 else DODGE_FILLING]]:
			var width: float = 26.0 * one[0]
			if width > 0.1:
				draw_colored_polygon([at + Vector2(8, 0), at + Vector2(8 + width, 0), at + Vector2(width, 24), at + Vector2(0, 24)], one[1])


func _draw_skills() -> void:
	_skills.draw(self, size, player.skills, player.cooldowns)
	if player.skills.is_empty():
		_centered("No skill rune! Press I.", size.y - 50, 18, Color(1, 0.5, 0.4))


func _draw_boss_bar() -> void:
	if not _card.is_shown():
		_centered(Jarl.TITLE, 42, 20, Color(1.0, 0.75, 0.6))
	_boss_health.draw(self, Rect2(size.x / 2.0 - 240, 52, 480, 16), Color(0.8, 0.18, 0.14), Color(0.75, 0.6, 0.45), _boss_filled)


func _centered(text: String, y: float, font_size: int, color: Color = Color.WHITE) -> void:
	var width := ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_text(text, Vector2((size.x - width) / 2.0, y), font_size, color)


func _text(text: String, at: Vector2, font_size: int, color: Color = Color.WHITE) -> void:
	var font := ThemeDB.fallback_font
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, Color(0, 0, 0, 0.8 * color.a))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
