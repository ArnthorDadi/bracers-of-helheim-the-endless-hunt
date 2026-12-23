class_name Arena
extends Node2D
## Floor, obstacles, enemy waves and the queries that skills need.

signal wave_started(number: int)
signal enemy_killed

const RADIUS := 680.0
const WAVE_PAUSE := 2.0
const ENEMY_SCENE: PackedScene = preload("res://scenes/draugr.tscn")
const TILE := 64.0
## x, y is the ground position, z the radius.
const PILLARS: Array[Vector3] = [
	Vector3(-300, -260, 30), Vector3(320, -220, 30), Vector3(-340, 280, 30),
	Vector3(280, 320, 30), Vector3(0, -470, 30)]

@export var player: Player

var enemies: Array[Draugr] = []
var wave := 0
var kills := 0
var _wave_timer := 1.0
var _tiles: Array[PackedVector2Array] = []
var _tile_colors: PackedColorArray = []

@onready var actors: Node2D = $Actors


func _ready() -> void:
	_build_floor()
	for pillar: Vector3 in PILLARS:
		var stone := Runestone.new()
		stone.position = Iso.to_screen(Vector2(pillar.x, pillar.y))
		actors.add_child(stone)


func _process(delta: float) -> void:
	if not enemies.is_empty() or player.is_dead():
		return
	_wave_timer -= delta
	if _wave_timer <= 0.0:
		_wave_timer = WAVE_PAUSE
		start_wave(wave + 1)


func _draw() -> void:
	for i: int in _tiles.size():
		draw_colored_polygon(_tiles[i], _tile_colors[i])
	draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	draw_arc(Vector2.ZERO, RADIUS + 20.0, 0.0, TAU, 96, Color(0.3, 0.45, 0.6, 0.5), 5.0)


func start_wave(number: int) -> void:
	wave = number
	var angle := randf() * TAU
	for i: int in 5 + number * 3:
		var at := Vector2.from_angle(angle + randf_range(-0.7, 0.7)) * randf_range(520.0, RADIUS - 30.0)
		spawn_enemy(at, 45.0 * pow(1.13, number - 1))
	wave_started.emit(number)


func reset() -> void:
	for enemy: Draugr in enemies:
		enemy.queue_free()
	enemies.clear()
	wave = 0
	kills = 0
	_wave_timer = 1.0


func spawn_enemy(at: Vector2, health: float) -> Draugr:
	var enemy: Draugr = ENEMY_SCENE.instantiate()
	enemy.setup(self, at, health)
	enemy.died.connect(_on_enemy_died)
	enemies.append(enemy)
	actors.add_child(enemy)
	return enemy


func enemies_within(at: Vector2, radius: float) -> Array[Draugr]:
	var found: Array[Draugr] = []
	for enemy: Draugr in enemies:
		if enemy.ground.distance_to(at) <= radius + Draugr.RADIUS:
			found.append(enemy)
	return found


func nearest_enemy(at: Vector2, radius: float, skip: Array[Draugr] = []) -> Draugr:
	var best: Draugr = null
	var best_distance := radius
	for enemy: Draugr in enemies:
		var distance := enemy.ground.distance_to(at)
		if distance <= best_distance and not skip.has(enemy):
			best = enemy
			best_distance = distance
	return best


## Keeps a circle inside the arena and outside the pillars.
func constrain(at: Vector2, radius: float) -> Vector2:
	for pillar: Vector3 in PILLARS:
		var center := Vector2(pillar.x, pillar.y)
		var gap := at - center
		var reach := pillar.z + radius
		if gap.length() < reach:
			var out := gap.normalized() if gap != Vector2.ZERO else Vector2.RIGHT
			# The small sideways push stops enemies getting stuck dead centre.
			at = center + (out + out.orthogonal() * 0.03).normalized() * reach
	return at.limit_length(RADIUS - radius)


func is_blocked(at: Vector2) -> bool:
	if at.length() > RADIUS:
		return true
	for pillar: Vector3 in PILLARS:
		if at.distance_to(Vector2(pillar.x, pillar.y)) < pillar.z:
			return true
	return false


func add_effect(effect: Node2D) -> void:
	actors.add_child(effect)


func _on_enemy_died(enemy: Draugr) -> void:
	enemies.erase(enemy)
	kills += 1
	enemy_killed.emit()


func _build_floor() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.12
	var half := TILE / 2.0
	for column: int in range(-24, 25):
		for row: int in range(-24, 25):
			var center := Vector2((column - row) * half, (column + row) * half)
			if center.length() > RADIUS + 10.0:
				continue
			_tiles.append(PackedVector2Array([
				Iso.to_screen(center + Vector2(0, -half + 1)), Iso.to_screen(center + Vector2(half - 1, 0)),
				Iso.to_screen(center + Vector2(0, half - 1)), Iso.to_screen(center + Vector2(-half + 1, 0))]))
			var shade := 0.5 + noise.get_noise_2d(column, row) * 0.9
			_tile_colors.append(Color(0.1, 0.125, 0.165).lerp(Color(0.2, 0.235, 0.28), clampf(shade, 0.0, 1.0)))
