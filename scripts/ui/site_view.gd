class_name SiteView
extends Control
## A rest site on the hunt's map: no fight. He chooses one of two things by the fire and goes on:
## to rest, which closes wounds, or to work, which cuts a socket in his bracer. Cards as at a level reached.

signal chosen(choice: int)

const REST := 0
const WORK := 1
const CARD := Vector2(600, 88)
const GAP := 12.0
## No key or click chooses sooner than this, in real seconds.
const DEAF := 0.4

var _player: Player
var _cursor := 0
var _opened_at := 0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	hide()


func open(player: Player) -> void:
	_player = player
	# The cursor starts on what he needs more: rest when he is hurt.
	_cursor = REST if player.health < player.max_health() * 0.7 else WORK
	_opened_at = Time.get_ticks_msec()
	show()
	queue_redraw()


func is_listening() -> bool:
	return visible and Time.get_ticks_msec() - _opened_at >= DEAF * 1000.0


func handle(event: InputEvent) -> void:
	if not is_listening():
		return
	if event is InputEventMouse:
		for card: int in 2:
			if card_rect(card).has_point((event as InputEventMouse).position):
				if _cursor != card:
					_cursor = card
					Sound.play(&"ui_move")
				if event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
					take(card)
		return
	for way: int in [-1, 1]:
		if event.is_action_pressed(&"ui_up" if way < 0 else &"ui_down") or event.is_action_pressed(&"move_up" if way < 0 else &"move_down"):
			var next := clampi(_cursor + way, 0, 1)
			if next != _cursor:
				_cursor = next
				Sound.play(&"ui_move")
			return
	if event.is_action_pressed(&"ui_accept"):
		take(_cursor)


func take(card: int) -> void:
	if not visible or card < 0 or card > 1:
		return
	hide()
	chosen.emit(card)


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func card_rect(card: int) -> Rect2:
	return Rect2((size.x - CARD.x) / 2.0, size.y * 0.4 + card * (CARD.y + GAP), CARD.x, CARD.y)


## What each card is called and says, for him as he stands there.
static func words(card: int, player: Player) -> Array[String]:
	if card == REST:
		var gain := minf(player.max_health() - player.health, player.max_health() * MapOffer.SITE_HEAL)
		return ["Rest", "Sleep by the fire: %d%% of your health back (+%d now)." % [roundi(MapOffer.SITE_HEAL * 100.0), roundi(gain)]]
	if Loot.sockets_full:
		return ["Work", "Every socket is cut: smelt %d Dwarven Embers instead." % MapOffer.REWARD_ORBS]
	return ["Work", "Cut a new socket in your bracer, for one more support rune."]


func _draw() -> void:
	var age := (Time.get_ticks_msec() - _opened_at) / 1000.0
	var fade := minf(1.0, age / 0.15)
	draw_rect(Rect2(Vector2.ZERO, size), Color(Palette.DARK, Palette.DIM_ALPHA * fade))
	var font := get_theme_default_font()
	var title := "Rest site"
	var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x
	draw_string(font, Vector2((size.x - width) / 2.0, size.y * 0.24), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 48, Color(MapOffer.SITE_COLOR, fade))
	var line := "No one hunts you here. Choose one, then the way goes on."
	var line_width := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	draw_string(font, Vector2((size.x - line_width) / 2.0, size.y * 0.24 + 42.0), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(LevelView.QUIET, fade))
	for card: int in 2:
		var rect := card_rect(card)
		var color := MapOffer.SITE_COLOR if card == REST else MapOffer.REWARD_COLORS[MapOffer.Reward.FORGE]
		var marked := card == _cursor and is_listening()
		Paper.sheet(self, rect, fade)
		draw_rect(rect, Color(LevelView.PANEL, fade))
		draw_rect(rect, Color(color, fade * (1.0 if marked else 0.55)), false, 4.0 if marked else 2.0)
		if marked:
			draw_rect(rect.grow(7.0), Color(1, 1, 1, 0.8), false, 2.0)
		var mark := Rect2(rect.position, Vector2(CARD.y, CARD.y))
		draw_rect(mark, Color(color, fade * 0.16))
		draw_texture_rect(RuneArt.picture(&"rest" if card == REST else &"awl", color), Rect2(mark.get_center() - Vector2(24, 24), Vector2(48, 48)), false, Color(1, 1, 1, fade))
		var said := words(card, _player)
		draw_string(font, Vector2(mark.end.x + 20.0, rect.position.y + 33.0), said[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(color, fade))
		draw_string(font, Vector2(mark.end.x + 20.0, rect.position.y + 62.0), said[1], HORIZONTAL_ALIGNMENT_LEFT, rect.end.x - mark.end.x - 36.0, 16, Color(1, 1, 1, fade))
