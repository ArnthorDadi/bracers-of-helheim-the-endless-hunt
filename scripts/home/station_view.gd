class_name StationView
extends Control
## A screen for one station at home. The game is paused while it is open.

signal closed

const PANEL := Color(0.055, 0.075, 0.11)
const BORDER := Color(0.33, 0.42, 0.53)
const QUIET := ItemTile.QUIET
const GOLD := Color(1.0, 0.8, 0.45)

var inventory: Inventory
var _title := ""
var _line := ""
var _footer := "Esc: back"


func _init() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)


func open() -> void:
	visible = true
	_refresh()
	queue_redraw()


func close() -> void:
	visible = false
	closed.emit()


## Shows what the inventory holds now.
func _refresh() -> void:
	pass


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.05, 0.96))
	TitleCard.draw_text(self, _title, Vector2(80, 88), 38, GOLD, 6)
	TitleCard.draw_text(self, _line, Vector2(80, 122), 18, QUIET, 4)
	TitleCard.draw_text(self, _footer, Vector2(80, size.y - 32), 15, Color(QUIET, 0.8), 4)


## A box that lights up under the mouse or the keys.
static func style_card(button: Button, color: Color) -> void:
	color_card(button, color)
	# One highlight for mouse and keys.
	button.mouse_entered.connect(button.grab_focus)
	button.focus_entered.connect(func() -> void: Sound.play(&"ui_move"))


## Only the colors, so it can be called again.
static func color_card(button: Button, color: Color) -> void:
	for state: String in ["normal", "hover", "focus", "pressed", "disabled"]:
		var box := StyleBoxFlat.new()
		var lit := state in ["hover", "focus", "pressed"]
		box.bg_color = PANEL.lerp(color, 0.1) if lit else PANEL
		box.border_color = color if lit else color.darkened(0.5)
		box.set_border_width_all(3)
		button.add_theme_stylebox_override(state, box)
