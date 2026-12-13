extends Node3D
class_name TrafficCar

@export var lane_x := 0.0
@export var lane_z := 0.0
@export var direction := Vector3.FORWARD
@export var speed := 8.0
@export var route_limit := 205.0
@export var paint_color := Color(0.12, 0.32, 0.82)

func _ready() -> void:
	var body_material := StandardMaterial3D.new()
	body_material.albedo_color = paint_color
	body_material.metallic = 0.35
	body_material.roughness = 0.28
	var glass_material := StandardMaterial3D.new()
	glass_material.albedo_color = Color(0.045, 0.10, 0.16)
	glass_material.metallic = 0.18
	_add_box(Vector3(1.8, 0.7, 3.7), Vector3(0, 0.40, 0), body_material)
	_add_box(Vector3(1.35, 0.54, 1.65), Vector3(0, 0.91, 0.08), glass_material)
	var light_material := StandardMaterial3D.new()
	light_material.albedo_color = Color(0.92, 0.03, 0.02)
	for side in [-1.0, 1.0]:
		_add_box(Vector3(0.38, 0.13, 0.06),
			Vector3(side * 0.52, 0.57, 1.88), light_material)

func _process(delta: float) -> void:
	global_position += direction * speed * delta
	if direction.z != 0.0 and absf(global_position.z) > route_limit:
		global_position.z = -signf(direction.z) * route_limit
	elif direction.x != 0.0 and absf(global_position.x) > route_limit:
		global_position.x = -signf(direction.x) * route_limit

func _add_box(size: Vector3, offset: Vector3, material: Material) -> void:
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.position = offset
	mesh_instance.material_override = material
	add_child(mesh_instance)
