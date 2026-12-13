extends Control
class_name CityMiniMap

const CITY_LIMIT := 270.0
const ROAD_SPACING := 72.0
const ROAD_WIDTH := 15.0

var _car_position := Vector3.ZERO
var _car_heading := 0.0
var _targets: Array[Vector3] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(220, 176)

func update_map(car_position: Vector3, car_heading: float, targets: Array[Vector3]) -> void:
	_car_position = car_position
	_car_heading = car_heading
	_targets = targets
	queue_redraw()

func _draw() -> void:
	var panel := Rect2(Vector2.ZERO, size)
	draw_style_box(_map_style(), panel)
	var map_rect := Rect2(Vector2(12, 12), size - Vector2(24, 24))
	var map_side := minf(map_rect.size.x, map_rect.size.y)
	map_rect.position.x += (map_rect.size.x - map_side) * 0.5
	map_rect.size = Vector2(map_side, map_side)
	var map_scale := minf(map_rect.size.x, map_rect.size.y) / (CITY_LIMIT * 2.0)
	draw_rect(map_rect, Color(0.10, 0.19, 0.15, 0.95))

	for road_index in range(-3, 4):
		var coordinate := float(road_index) * ROAD_SPACING
		var x := map_rect.position.x + (coordinate + CITY_LIMIT) * map_scale
		var y := map_rect.position.y + (coordinate + CITY_LIMIT) * map_scale
		var road_width := ROAD_WIDTH + float(posmod(road_index, 3) - 1) * 2.0
		var thickness := road_width * map_scale
		draw_rect(Rect2(Vector2(x - thickness * 0.5, map_rect.position.y),
			Vector2(thickness, map_rect.size.y)), Color(0.28, 0.31, 0.34))
		draw_rect(Rect2(Vector2(map_rect.position.x, y - thickness * 0.5),
			Vector2(map_rect.size.x, thickness)), Color(0.28, 0.31, 0.34))
		draw_line(Vector2(x, map_rect.position.y), Vector2(x, map_rect.end.y),
			Color(0.79, 0.74, 0.52, 0.58), 1.0)
		draw_line(Vector2(map_rect.position.x, y), Vector2(map_rect.end.x, y),
			Color(0.79, 0.74, 0.52, 0.58), 1.0)

	for index in range(_targets.size()):
		var target := _world_to_map(_targets[index], map_rect)
		draw_circle(target, 5.0 if index == 0 else 3.0,
			Color(0.12, 1.0, 0.68) if index == 0 else Color(1.0, 0.72, 0.16, 0.85))

	var car_point := _world_to_map(_car_position, map_rect)
	var forward := Vector2(-sin(_car_heading), -cos(_car_heading))
	var side := Vector2(-forward.y, forward.x)
	var arrow := PackedVector2Array([
		car_point + forward * 9.0,
		car_point - forward * 6.0 + side * 5.5,
		car_point - forward * 6.0 - side * 5.5,
	])
	draw_colored_polygon(arrow, Color(0.30, 0.88, 1.0))

func _world_to_map(position: Vector3, map_rect: Rect2) -> Vector2:
	var usable := map_rect.size
	return Vector2(
		map_rect.position.x + clampf((position.x + CITY_LIMIT) / (CITY_LIMIT * 2.0), 0.0, 1.0) * usable.x,
		map_rect.position.y + clampf((position.z + CITY_LIMIT) / (CITY_LIMIT * 2.0), 0.0, 1.0) * usable.y
	)

func _map_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.045, 0.075, 0.90)
	style.corner_radius_top_left = 14
	style.corner_radius_top_right = 14
	style.corner_radius_bottom_left = 14
	style.corner_radius_bottom_right = 14
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.45, 0.70, 0.90, 0.70)
	return style
