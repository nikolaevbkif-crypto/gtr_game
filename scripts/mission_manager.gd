extends Node
class_name MissionManager

signal mission_updated(title: String, description: String, progress: int, goal: int, time_left: float)
signal mission_message(text: String, success: bool)
signal reward_awarded(points: int)

const MISSION_NAMES := [
	"ТОЧНАЯ ПАРКОВКА",
	"ГОРОДСКОЙ МАРШРУТ",
	"СЛАЛОМ",
	"СПИД-ТЕСТ",
	"ДРИФТ-ЗАЕЗД",
]
const MISSION_DESCRIPTIONS := [
	"Доедь до места и остановись точно",
	"Пройди все контрольные ворота",
	"Объезжай конусы по очереди",
	"Держи скорость выше 90 км/ч",
	"Набери очки управляемого заноса",
]
const MISSION_LIMITS := [90.0, 100.0, 80.0, 45.0, 60.0]

var mission_index := -1
var progress := 0
var goal := 1
var time_left := 0.0
var active := false
var _targets: Array[Vector3] = []
var _markers: Array[Node3D] = []
var _marker_root: Node3D
var _elapsed := 0.0
var _drift_score := 0.0
var _speed_timer := 0.0
var _car_start := Vector3.ZERO
var _parking_spots: Array[Vector3] = []

func _ready() -> void:
	_marker_root = Node3D.new()
	_marker_root.name = "Mission markers"
	add_child(_marker_root)

func start_next(car: CarController, parking_spots: Array[Vector3]) -> void:
	_clear_markers()
	mission_index = (mission_index + 1) % MISSION_NAMES.size()
	progress = 0
	_elapsed = 0.0
	_drift_score = 0.0
	_speed_timer = 0.0
	time_left = MISSION_LIMITS[mission_index]
	active = true
	_car_start = car.global_position
	_parking_spots = parking_spots

	match mission_index:
		0:
			_targets = parking_spots.duplicate()
			goal = 1
			_make_parking_marker(_targets[0] if not _targets.is_empty() else Vector3(12, 0, 0))
		1, 2:
			_targets = _make_route(car, mission_index == 2)
			goal = _targets.size()
			for target_index in range(_targets.size()):
				_add_gate_marker(_targets[target_index], target_index)
		3:
			_targets = _make_route(car, false)
			goal = 8
			for target_index in range(3):
				_add_gate_marker(_targets[target_index], target_index)
		4:
			_targets = _make_route(car, false)
			goal = 100
			for target_index in range(2):
				_add_gate_marker(_targets[target_index], target_index)

	mission_updated.emit(MISSION_NAMES[mission_index], MISSION_DESCRIPTIONS[mission_index],
		progress, goal, time_left)
	mission_message.emit("ЗАДАНИЕ: " + MISSION_NAMES[mission_index], true)

func update_mission(delta: float, car: CarController) -> void:
	if not active:
		return
	_elapsed += delta
	time_left = maxf(0.0, time_left - delta)
	match mission_index:
		0:
			_update_parking(car)
		1, 2:
			_update_route(car)
		3:
			_update_speed_test(delta, car)
		4:
			_update_drift(delta, car)

	mission_updated.emit(MISSION_NAMES[mission_index], MISSION_DESCRIPTIONS[mission_index],
		progress, goal, time_left)
	if time_left <= 0.0:
		active = false
		mission_message.emit("ВРЕМЯ ВЫШЛО — ПОПРОБУЙ ЕЩЁ", false)

func get_map_targets() -> Array[Vector3]:
	if not active:
		return []
	if mission_index == 0 and not _parking_spots.is_empty():
		return [_parking_spots[progress % _parking_spots.size()]]
	if mission_index == 3 or mission_index == 4:
		return _targets.slice(0, mini(3, _targets.size()))
	return _targets.slice(progress, _targets.size())

func _make_route(car: CarController, slalom: bool) -> Array[Vector3]:
	var points: Array[Vector3] = []
	var forward := -car.global_transform.basis.z
	var right := car.global_transform.basis.x
	var count := 6 if slalom else 5
	for index in range(count):
		var lateral := 0.0
		if slalom:
			lateral = -2.8 if index % 2 == 0 else 2.8
		else:
			lateral = [0.0, 5.0, -5.0, 4.0, -2.0][index]
		points.append(car.global_position + forward * float(42 + index * 36) + right * lateral)
	return points

func _update_parking(car: CarController) -> void:
	if _parking_spots.is_empty():
		return
	var target := _parking_spots[progress % _parking_spots.size()]
	var distance := Vector2(car.global_position.x - target.x, car.global_position.z - target.z).length()
	var heading := absf(wrapf(car.rotation.y, -PI, PI))
	if distance < 1.15 and absf(car.speed_mps) < 0.35 and heading < 0.24:
		progress += 1
		reward_awarded.emit(100)
		mission_message.emit("ИДЕАЛЬНО! ПАРКОВОЧНЫЕ ОЧКИ +100", true)
		goal = 5
		_set_parking_marker(_parking_spots[progress % _parking_spots.size()])
		if progress >= goal:
			_complete()

func _update_route(car: CarController) -> void:
	if progress >= _targets.size():
		return
	var target := _targets[progress]
	if Vector2(car.global_position.x - target.x, car.global_position.z - target.z).length() < 7.0:
		progress += 1
		_show_next_marker()
		if progress >= goal:
			_complete()

func _update_speed_test(delta: float, car: CarController) -> void:
	if absf(car.speed_mps) * 3.6 >= 90.0:
		_speed_timer += delta
		progress = mini(goal, int(_speed_timer))
		if progress >= goal:
			_complete()
	else:
		_speed_timer = 0.0
		progress = 0

func _update_drift(delta: float, car: CarController) -> void:
	if absf(car.speed_mps) * 3.6 >= 32.0 \
	and car.current_handbrake > 0.45 \
	and absf(car.current_steer) > 0.22:
		_drift_score += delta * minf(1.0 + absf(car.current_steer), 1.8)
		progress = mini(goal, int(_drift_score * 10.0))
		if progress >= goal:
			_complete()

func _complete() -> void:
	active = false
	reward_awarded.emit(500)
	mission_message.emit("ЗАДАНИЕ ВЫПОЛНЕНО! +500", true)
	_clear_markers()

func _show_next_marker() -> void:
	for index in range(_markers.size()):
		_markers[index].visible = index == progress

func _make_parking_marker(position: Vector3) -> void:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.outer_radius = 1.4
	torus.inner_radius = 1.18
	ring.mesh = torus
	ring.position = position + Vector3.UP * 0.12
	ring.material_override = _glow_material(Color(0.13, 0.88, 0.65))
	_marker_root.add_child(ring)
	_markers.append(ring)

func _set_parking_marker(position: Vector3) -> void:
	if _markers.is_empty():
		_make_parking_marker(position)
	else:
		_markers[0].position = position + Vector3.UP * 0.12

func _add_gate_marker(position: Vector3, index: int) -> void:
	var gate := Node3D.new()
	gate.position = position + Vector3.UP * 3.0
	var ring_instance := MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.outer_radius = 3.2
	ring_mesh.inner_radius = 0.15
	ring_instance.mesh = ring_mesh
	ring_instance.rotation.x = deg_to_rad(90.0)
	ring_instance.material_override = _glow_material(
		Color(0.16, 0.82, 1.0) if index % 2 == 0 else Color(1.0, 0.64, 0.16)
	)
	gate.add_child(ring_instance)
	var left_post := _marker_box(Vector3(0.12, 5.0, 0.12),
		Vector3(-3.1, -2.5, 0), ring_instance.material_override)
	var right_post := _marker_box(Vector3(0.12, 5.0, 0.12),
		Vector3(3.1, -2.5, 0), ring_instance.material_override)
	gate.add_child(left_post)
	gate.add_child(right_post)
	_marker_root.add_child(gate)
	gate.visible = index == 0
	_markers.append(gate)

func _marker_box(size: Vector3, position: Vector3, material: Material) -> MeshInstance3D:
	var marker := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	marker.mesh = mesh
	marker.position = position
	marker.material_override = material
	return marker

func _clear_markers() -> void:
	for marker in _markers:
		marker.queue_free()
	_markers.clear()
	_targets.clear()

func _glow_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color * 0.65
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material
