class_name StationView
extends Control
## A screen for one station at home. The game is paused while it is open.

signal closed

const PANEL := Palette.PANEL
const BORDER := Palette.BORDER
const QUIET := ItemTile.QUIET
const GOLD := Palette.GOLD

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
	draw_rect(Rect2(Vector2.ZERO, size), Palette.dim())
	# As ScreenFrame draws them: a carved heading, a plain line under it, the keys at the bottom right.
	var height := TypeScale.CARVED_HEADING
	RuneTitle.carve(self, _title.to_upper(), Vector2(80, 62), height, TypeScale.weight_of(height), Palette.ICE)
	TitleCard.draw_text(self, _line, Vector2(80, 124), TypeScale.BODY, Palette.QUIET, TypeScale.outline_of(TypeScale.BODY))
	TitleCard.draw_text(self, _footer, Vector2(size.x - 80.0 - TitleCard.width_of(_footer, TypeScale.SMALL), size.y - 32), TypeScale.SMALL, Palette.QUIET, TypeScale.outline_of(TypeScale.SMALL))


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
