class_name MendChain
extends Node2D
## Green lines from a warlock to those she mends, and on from each of them to those beside it.

const TIME := 0.55
const COLOR := Color(0.35, 1.0, 0.5)

## Pairs of points on the screen: from, to.
var _links: Array[Vector2] = []
var _age := 0.0


## `links` holds pairs of enemies: who the mending comes from, who it goes to.
static func create(links: Array) -> MendChain:
	var chain := MendChain.new()
	for link: Array in links:
		for enemy: Draugr in link:
			chain._links.append(enemy.position + Vector2(0, -enemy.bar_height * 0.45))
	chain.material = Iso.glow()
	chain.z_index = 1
	return chain


func _process(delta: float) -> void:
	_age += delta
	if _age >= TIME:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var fade := 1.0 - clampf(_age / TIME, 0.0, 1.0)
	for i: int in range(0, _links.size(), 2):
		var from := _links[i]
		var to := _links[i + 1]
		# It runs out along the line, then fades.
		var reach := clampf(_age / (TIME * 0.3), 0.0, 1.0)
		draw_line(from, from.lerp(to, reach), Color(COLOR, 0.35 * fade), 9.0)
		draw_line(from, from.lerp(to, reach), Color(COLOR, fade), 3.0)
		draw_circle(to, 7.0 * fade * reach, Color(COLOR, fade))
