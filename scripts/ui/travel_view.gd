class_name TravelView
extends ColorRect
## Closes around the player as a portal takes him, and opens again on the new map.

const OPEN_TIME := 0.6
## Above the feet, on the screen.
const CHEST := Vector2(0, -44)

@export var level: Level

var _age := OPEN_TIME


func _ready() -> void:
	# Also while the game is paused.
	resized.connect(_show_hole)


## The view opens from full darkness.
func open() -> void:
	_age = 0.0
	_show_hole()


func _process(delta: float) -> void:
	_age += delta
	_show_hole()


func _show_hole() -> void:
	var share := _hole()
	visible = share < 1.0
	if visible:
		var shade := material as ShaderMaterial
		shade.set_shader_parameter(&"size", size)
		shade.set_shader_parameter(&"middle", level.player.get_global_transform_with_canvas() * CHEST)
		# Below 0 when closed, so not even a dot is left.
		shade.set_shader_parameter(&"radius", size.length() * share - 4.0)


## From 0 for full darkness to 1 for a clear view.
func _hole() -> float:
	if level.portal != null and level.portal.is_taking():
		# He is seen going in before it gets dark.
		return pow(1.0 - smoothstep(0.3, 1.0, level.portal.taken_share()), 2.0)
	return ease(minf(1.0, _age / OPEN_TIME), 2.2)
