class_name ExpBar
extends Control
## The experience bar, the whole width of the screen along its top. Blue as shards fill it. While he chooses what a
## level gives him it is taller and a rainbow turns in it: it stands over that screen, when the rest of the HUD is away.

const PAINT: Shader = preload("res://shaders/exp_bar.gdshader")
const TALL := 18.0
## While he chooses: up to the heading of that screen and no further.
const TALL_WILD := 36.0
## Seconds for the rainbow to come, and to go.
const TURN_TIME := 0.35

var hud: Hud
var choice: LevelView

## From 0 to 1 as the rainbow comes.
var _wild := 0.0
var _sheet := ColorRect.new()
var _words := Label.new()
var _look := ShaderMaterial.new()


static func create(p_hud: Hud, p_choice: LevelView) -> ExpBar:
	var bar := ExpBar.new()
	bar.hud = p_hud
	bar.choice = p_choice
	return bar


func _init() -> void:
	name = "ExpBar"
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_TOP_WIDE)
	_look.shader = PAINT
	_sheet.material = _look
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_sheet)
	_words.set_anchors_preset(Control.PRESET_FULL_RECT)
	_words.offset_right = -12.0
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_words.add_theme_color_override("font_color", Palette.TEXT)
	_words.add_theme_color_override("font_outline_color", Palette.DARK)
	_words.add_theme_constant_override("outline_size", 5)
	_words.add_theme_font_size_override("font_size", TypeScale.SMALL)
	add_child(_words)


func is_wild() -> bool:
	return visible and _wild > 0.0


## In a hunt or a run while he lives, and over no screen but the one where he chooses.
func _has_place() -> bool:
	if hud.level.is_home or hud.player.is_dead() or (Bare.on and not Bare.level_ups):
		return false
	if DevMenu.shown:
		return false
	return ScreenFrame.top() == choice if ScreenFrame.any_open() else hud.visible and hud.modulate.a > 0.0


func _process(delta: float) -> void:
	visible = _has_place()
	if not visible:
		_wild = 0.0
		return
	_wild = move_toward(_wild, 1.0 if choice.visible else 0.0, delta / TURN_TIME)
	size.y = lerpf(TALL, TALL_WILD, ease(_wild, 0.4))
	var growth := hud.player.inventory.growth
	_words.text = "Level %d" % growth.level()
	# The heading of the screen says it then, and nothing can be read on a rainbow.
	_words.modulate.a = 1.0 - _wild
	_look.set_shader_parameter(&"size", size)
	_look.set_shader_parameter(&"full", growth.share())
	_look.set_shader_parameter(&"caught", minf(hud.level_shown(), growth.share()))
	_look.set_shader_parameter(&"wild", _wild)
	_look.set_shader_parameter(&"flash", hud.level_flash())
