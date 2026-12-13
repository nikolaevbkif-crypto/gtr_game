extends AnimatableBody3D
class_name TrafficCar

@export var lane_x := 0.0
@export var lane_z := 0.0
@export var direction := Vector3.FORWARD
@export var speed := 8.0
@export var route_limit := 205.0
@export var paint_color := Color(0.12, 0.32, 0.82)
@export var vehicle_style := 0

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = true
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.86, 1.35, 4.1)
	collision.shape = shape
	collision.position.y = 0.67
	add_child(collision)

	var body_material := StandardMaterial3D.new()
	body_material.albedo_color = paint_color
	body_material.metallic = 0.35
	body_material.roughness = 0.28
	var glass_material := StandardMaterial3D.new()
	glass_material.albedo_color = Color(0.045, 0.10, 0.16)
	glass_material.metallic = 0.18
	var trim_material := StandardMaterial3D.new()
	trim_material.albedo_color = Color(0.035, 0.04, 0.045)
	trim_material.roughness = 0.76
	var length := 3.55 if vehicle_style == 0 else 4.1
	var width := 1.78 if vehicle_style == 0 else 1.9
	_add_sphere(Vector3(width * 0.53, 0.34, length * 0.52),
		Vector3(0, 0.48, 0), body_material)
	_add_sphere(Vector3(width * 0.42, 0.31, length * 0.24),
		Vector3(0, 0.83, 0.08), glass_material)
	var light_material := StandardMaterial3D.new()
	light_material.albedo_color = Color(0.92, 0.03, 0.02)
	light_material.emission_enabled = true
	light_material.emission = Color(0.24, 0.01, 0.01)
	var headlight_material := StandardMaterial3D.new()
	headlight_material.albedo_color = Color(0.95, 0.84, 0.58)
	headlight_material.emission_enabled = true
	headlight_material.emission = Color(0.18, 0.12, 0.045)
	_add_box(Vector3(width * 0.82, 0.12, 0.12), Vector3(0, 0.30, -length * 0.48),
		trim_material)
	for side in [-1.0, 1.0]:
		_add_box(Vector3(0.35, 0.10, 0.06),
			Vector3(side * 0.52, 0.55, -length * 0.5), headlight_material)
	for side in [-1.0, 1.0]:
		_add_box(Vector3(0.38, 0.13, 0.06),
			Vector3(side * 0.52, 0.55, length * 0.5), light_material)
		for axle_z in [-length * 0.29, length * 0.29]:
			_add_cylinder(Vector3(side * width * 0.50, 0.25, axle_z))
			_add_wheel_hub(Vector3(side * width * 0.56, 0.25, axle_z))
	if vehicle_style == 1:
		_add_box(Vector3(0.10, 0.46, 1.6), Vector3(-width * 0.50, 0.76, 0.10), glass_material)
		_add_box(Vector3(0.10, 0.46, 1.6), Vector3(width * 0.50, 0.76, 0.10), glass_material)

func _physics_process(delta: float) -> void:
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

func _add_cylinder(offset: Vector3) -> void:
	var tire_material := StandardMaterial3D.new()
	tire_material.albedo_color = Color(0.025, 0.027, 0.03)
	var wheel := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.28
	cylinder.bottom_radius = 0.28
	cylinder.height = 0.18
	cylinder.radial_segments = 16
	wheel.mesh = cylinder
	wheel.position = offset
	wheel.rotation.z = deg_to_rad(90.0)
	wheel.material_override = tire_material
	add_child(wheel)

func _add_wheel_hub(offset: Vector3) -> void:
	var hub := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.14
	cylinder.bottom_radius = 0.14
	cylinder.height = 0.04
	cylinder.radial_segments = 20
	hub.mesh = cylinder
	hub.position = offset
	hub.rotation.z = deg_to_rad(90.0)
	var alloy := StandardMaterial3D.new()
	alloy.albedo_color = Color(0.52, 0.57, 0.62)
	alloy.metallic = 0.72
	alloy.roughness = 0.26
	hub.material_override = alloy
	add_child(hub)

func _add_sphere(scale: Vector3, offset: Vector3, material: Material) -> void:
	var mesh_instance := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	mesh_instance.mesh = sphere
	mesh_instance.position = offset
	mesh_instance.scale = scale
	mesh_instance.material_override = material
	add_child(mesh_instance)
