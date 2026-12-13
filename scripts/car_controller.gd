extends CharacterBody3D
class_name CarController

signal speed_changed(speed_kmh: float)

const MAX_FORWARD_SPEED := 40.0
const REVERSE_SPEED := 9.0
const ACCELERATION := 17.0
const BRAKE_FORCE := 32.0
const ROLLING_DRAG := 4.5
const STEER_RATE := 1.55

var throttle_input := 0.0
var brake_input := 0.0
var steer_input := 0.0
var handbrake_input := 0.0
var nitro_input := 0.0
var current_steer := 0.0
var current_handbrake := 0.0
var speed_mps := 0.0
var nitro_amount := 100.0
var _wheel_meshes: Array[MeshInstance3D] = []
var _front_wheels: Array[MeshInstance3D] = []
var _paint_parts: Array[MeshInstance3D] = []
var _paint_index := 0
var _body_mesh: MeshInstance3D
const PAINT_COLORS := [
	Color(0.72, 0.035, 0.055),
	Color(0.035, 0.20, 0.72),
	Color(0.78, 0.78, 0.76),
	Color(0.035, 0.045, 0.055),
	Color(0.70, 0.39, 0.055),
]

func _ready() -> void:
	name = "GT-R"
	scale = Vector3(1.10, 1.0, 1.08)
	collision_layer = 1
	collision_mask = 1
	floor_snap_length = 0.25

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.95, 1.15, 4.5)
	collision.shape = shape
	collision.position.y = 0.73
	add_child(collision)
	_build_car_mesh()

func _physics_process(delta: float) -> void:
	var gas := maxf(throttle_input, Input.get_action_strength("accelerate"))
	var brake := maxf(brake_input, Input.get_action_strength("brake"))
	var steer := steer_input
	if absf(steer) < 0.01:
		steer = Input.get_axis("steer_left", "steer_right")
	var handbrake := maxf(handbrake_input, Input.get_action_strength("handbrake"))
	var nitro := maxf(nitro_input, Input.get_action_strength("nitro"))
	current_steer = steer
	current_handbrake = handbrake

	var max_speed := MAX_FORWARD_SPEED
	if nitro > 0.1 and nitro_amount > 0.0 and gas > 0.0:
		max_speed *= 1.45
		nitro_amount = maxf(0.0, nitro_amount - delta * 20.0)
	else:
		nitro_amount = minf(100.0, nitro_amount + delta * 4.0)

	if gas > 0.0:
		speed_mps = move_toward(speed_mps, max_speed * gas, ACCELERATION * delta)
	elif brake > 0.0:
		if speed_mps > 0.5:
			speed_mps = move_toward(speed_mps, 0.0, BRAKE_FORCE * brake * delta)
		else:
			speed_mps = move_toward(speed_mps, -REVERSE_SPEED * brake, ACCELERATION * 0.55 * delta)
	else:
		speed_mps = move_toward(speed_mps, 0.0, ROLLING_DRAG * delta)

	var speed_ratio := clampf(absf(speed_mps) / MAX_FORWARD_SPEED, 0.0, 1.0)
	var steer_strength := STEER_RATE * (0.25 + speed_ratio * 0.75)
	if handbrake > 0.1:
		steer_strength *= 1.45
	if absf(speed_mps) > 0.15:
		var direction := 1.0 if speed_mps >= 0.0 else -1.0
		rotation.y -= steer * steer_strength * direction * delta

	var forward := -global_transform.basis.z
	var right := global_transform.basis.x
	var slide_factor := handbrake * speed_ratio * 0.42
	var lateral_speed := steer * absf(speed_mps) * slide_factor
	velocity.x = forward.x * speed_mps + right.x * lateral_speed
	velocity.z = forward.z * speed_mps + right.z * lateral_speed
	if not is_on_floor():
		velocity.y -= 9.8 * delta
	else:
		velocity.y = -0.5
	move_and_slide()

	for wheel in _wheel_meshes:
		wheel.rotate_x(speed_mps * delta / 0.34)
	for wheel in _front_wheels:
		wheel.rotation.y = -steer * 0.32
	if _body_mesh:
		_body_mesh.rotation.z = lerpf(_body_mesh.rotation.z, -steer * 0.035 * speed_ratio, delta * 5.0)

	speed_changed.emit(speed_mps * 3.6)

func reset_to(spawn: Transform3D) -> void:
	global_transform = spawn
	velocity = Vector3.ZERO
	speed_mps = 0.0
	current_steer = 0.0
	current_handbrake = 0.0

func cycle_paint() -> void:
	_paint_index = (_paint_index + 1) % PAINT_COLORS.size()
	var paint := _material(PAINT_COLORS[_paint_index], 0.22, 0.46)
	for part in _paint_parts:
		part.material_override = paint

func _build_car_mesh() -> void:
	var red := _material(PAINT_COLORS[0], 0.22, 0.46)
	var red_highlight := _material(Color(0.88, 0.065, 0.08), 0.23, 0.25)
	var glass := _material(Color(0.055, 0.105, 0.15), 0.16, 0.12)
	var rubber := _material(Color(0.025, 0.028, 0.033), 0.85, 0.0)
	var alloy := _material(Color(0.48, 0.53, 0.58), 0.3, 0.6)
	var lamp := _material(Color(0.92, 0.88, 0.69), 0.25, 0.0)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color.a = 0.32
	lamp.emission_enabled = true
	lamp.emission = Color(0.75, 0.65, 0.38)
	var tail := _material(Color(0.9, 0.018, 0.025), 0.3, 0.0)
	tail.emission_enabled = true
	tail.emission = Color(0.7, 0.01, 0.015)

	_body_mesh = _hull_part("GT-R sculpted body", red)
	_paint_parts.append(_body_mesh)
	_box_part("Lower sill", Vector3(1.98, 0.2, 3.55), Vector3(0, 0.53, 0.05), rubber)
	_paint_parts.append(_box_part("Hood", Vector3(1.72, 0.18, 1.25), Vector3(0, 1.04, -1.40), red))
	_paint_parts.append(_sphere_part("Rounded GT-R roof", Vector3(0, 1.28, 0.10),
		Vector3(0.78, 0.33, 0.91), red))
	_box_part("Front grille", Vector3(0.76, 0.20, 0.08), Vector3(0, 0.66, -2.20), rubber)
	for grille_index in range(5):
		_box_part("Front grille slat", Vector3(0.68, 0.018, 0.035),
			Vector3(0, 0.60 + grille_index * 0.032, -2.255), alloy)
	_box_part("Side window left", Vector3(0.06, 0.32, 0.82), Vector3(-0.76, 1.36, -0.38), glass)
	_box_part("Side window right", Vector3(0.06, 0.32, 0.82), Vector3(0.76, 1.36, -0.38), glass)
	_box_part("Side window rear left", Vector3(0.06, 0.28, 0.48), Vector3(-0.76, 1.35, 0.65), glass)
	_box_part("Side window rear right", Vector3(0.06, 0.28, 0.48), Vector3(0.76, 1.35, 0.65), glass)
	_box_part("Left side mirror", Vector3(0.22, 0.14, 0.26), Vector3(-1.0, 1.17, -0.70), red)
	_box_part("Right side mirror", Vector3(0.22, 0.14, 0.26), Vector3(1.0, 1.17, -0.70), red)
	_box_part("Left door handle", Vector3(0.04, 0.055, 0.22), Vector3(-0.95, 0.91, 0.28), alloy)
	_box_part("Right door handle", Vector3(0.04, 0.055, 0.22), Vector3(0.95, 0.91, 0.28), alloy)
	_box_part("Front splitter", Vector3(2.08, 0.08, 0.32), Vector3(0, 0.43, -2.20), rubber)
	_box_part("Front glass", Vector3(1.43, 0.035, 0.88), Vector3(0, 1.50, -0.78), glass, Vector3(deg_to_rad(-24), 0, 0))
	_box_part("Rear glass", Vector3(1.40, 0.035, 0.78), Vector3(0, 1.48, 0.91), glass, Vector3(deg_to_rad(20), 0, 0))
	_box_part("Dashboard", Vector3(1.48, 0.18, 0.38), Vector3(0, 1.08, -0.42), rubber)
	_box_part("Driver seat", Vector3(0.54, 0.62, 0.55), Vector3(-0.43, 0.82, 0.42), rubber)
	_box_part("Passenger seat", Vector3(0.54, 0.62, 0.55), Vector3(0.43, 0.82, 0.42), rubber)
	_torus_part("Steering wheel", 0.24, 0.035, Vector3(0, 1.31, -0.20), rubber)
	_cylinder_part("Steering wheel hub", 0.075, 0.07, Vector3(0, 1.31, -0.20),
		Vector3(deg_to_rad(90.0), 0, 0), alloy)
	_box_part("Rear wing", Vector3(2.00, 0.09, 0.24), Vector3(0, 1.24, 1.90), rubber)
	_box_part("Rear wing support left", Vector3(0.07, 0.35, 0.07), Vector3(-0.56, 1.04, 1.80), alloy)
	_box_part("Rear wing support right", Vector3(0.07, 0.35, 0.07), Vector3(0.56, 1.04, 1.80), alloy)
	_box_part("Front bumper", Vector3(1.83, 0.26, 0.18), Vector3(0, 0.58, -2.12), rubber)
	_box_part("Front light left", Vector3(0.40, 0.10, 0.08), Vector3(-0.57, 0.92, -2.18), lamp)
	_box_part("Front light right", Vector3(0.40, 0.10, 0.08), Vector3(0.57, 0.92, -2.18), lamp)
	_box_part("Tail light left", Vector3(0.48, 0.12, 0.08), Vector3(-0.57, 0.94, 2.22), tail)
	_box_part("Tail light right", Vector3(0.48, 0.12, 0.08), Vector3(0.57, 0.94, 2.22), tail)
	_box_part("Rear diffuser", Vector3(1.65, 0.20, 0.34), Vector3(0, 0.47, 2.12), rubber)
	for exhaust_x in [-0.66, 0.66]:
		_cylinder_part("Polished exhaust tip", 0.11, 0.12,
			Vector3(exhaust_x, 0.48, 2.30),
			Vector3(deg_to_rad(90.0), 0, 0), alloy)
	_torus_part("Round rear light left outer", 0.22, 0.055,
		Vector3(-0.48, 0.97, 2.25), tail)
	_torus_part("Round rear light left inner", 0.13, 0.045,
		Vector3(-0.48, 0.97, 2.26), tail)
	_torus_part("Round rear light right outer", 0.22, 0.055,
		Vector3(0.48, 0.97, 2.25), tail)
	_torus_part("Round rear light right inner", 0.13, 0.045,
		Vector3(0.48, 0.97, 2.26), tail)

	for side in [-1.0, 1.0]:
		for axle_z in [-1.35, 1.45]:
			var wheel := _cylinder_part(
				"Wheel", 0.35, 0.25,
				Vector3(side * 0.96, 0.42, axle_z),
				Vector3(0, 0, deg_to_rad(90)), rubber
			)
			_wheel_meshes.append(wheel)
			if axle_z < 0.0:
				_front_wheels.append(wheel)
			_cylinder_part(
				"Alloy hub", 0.17, 0.265,
				Vector3(side * 0.96, 0.42, axle_z),
				Vector3(0, 0, deg_to_rad(90)), alloy
			)
			for spoke_index in range(5):
				var spoke_angle := TAU * float(spoke_index) / 5.0
				var spoke := MeshInstance3D.new()
				spoke.name = "Alloy wheel spoke"
				var spoke_mesh := BoxMesh.new()
				spoke_mesh.size = Vector3(0.045, 0.025, 0.23)
				spoke.mesh = spoke_mesh
				spoke.position = Vector3(
					sin(spoke_angle) * 0.09, 0, cos(spoke_angle) * 0.09)
				spoke.rotation.y = spoke_angle
				spoke.material_override = alloy
				wheel.add_child(spoke)

	var left_headlight := SpotLight3D.new()
	left_headlight.name = "Left LED headlight"
	left_headlight.position = Vector3(-0.55, 0.91, -2.12)
	left_headlight.light_color = Color(0.78, 0.86, 1.0)
	left_headlight.light_energy = 1.3
	left_headlight.spot_range = 28.0
	left_headlight.spot_angle = 24.0
	left_headlight.shadow_enabled = false
	add_child(left_headlight)
	var right_headlight := SpotLight3D.new()
	right_headlight.name = "Right LED headlight"
	right_headlight.position = Vector3(0.55, 0.91, -2.12)
	right_headlight.light_color = Color(0.78, 0.86, 1.0)
	right_headlight.light_energy = 1.3
	right_headlight.spot_range = 28.0
	right_headlight.spot_angle = 24.0
	right_headlight.shadow_enabled = false
	add_child(right_headlight)

func _hull_part(part_name: String, material: StandardMaterial3D) -> MeshInstance3D:
	var z_sections: Array[float] = [-2.24, -2.04, -1.68, -1.10, -0.48,
		0.35, 1.02, 1.62, 2.02, 2.22]
	var cross_sections: Array[Vector4] = [
		Vector4(0.54, 0.48, 0.60, 0.80),
		Vector4(0.76, 0.68, 0.47, 0.96),
		Vector4(0.89, 0.82, 0.42, 1.03),
		Vector4(0.95, 0.87, 0.42, 1.04),
		Vector4(0.96, 0.91, 0.42, 1.02),
		Vector4(0.96, 0.92, 0.42, 1.02),
		Vector4(0.97, 0.90, 0.43, 1.04),
		Vector4(0.95, 0.85, 0.45, 1.04),
		Vector4(0.83, 0.74, 0.48, 0.98),
		Vector4(0.61, 0.53, 0.59, 0.83),
	]
	var rings: Array[PackedVector3Array] = []
	for section_index in range(z_sections.size()):
		var section := cross_sections[section_index]
		var y := z_sections[section_index]
		rings.append(PackedVector3Array([
			Vector3(-section.x * 0.82, section.z, y),
			Vector3(section.x * 0.82, section.z, y),
			Vector3(section.x, section.z + 0.12, y),
			Vector3(section.y, section.w - 0.12, y),
			Vector3(section.y * 0.82, section.w, y),
			Vector3(-section.y * 0.82, section.w, y),
			Vector3(-section.y, section.w - 0.12, y),
			Vector3(-section.x, section.z + 0.12, y),
		]))

	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)
	for cap_index in [0, rings.size() - 1]:
		var cap := rings[cap_index]
		if cap_index == 0:
			for edge_index in range(1, cap.size() - 1):
				surface.add_vertex(cap[0])
				surface.add_vertex(cap[edge_index])
				surface.add_vertex(cap[edge_index + 1])
		else:
			for edge_index in range(1, cap.size() - 1):
				surface.add_vertex(cap[0])
				surface.add_vertex(cap[edge_index + 1])
				surface.add_vertex(cap[edge_index])
	for section_index in range(rings.size() - 1):
		for edge_index in range(rings[section_index].size()):
			var next_edge := (edge_index + 1) % rings[section_index].size()
			var first := rings[section_index]
			var second := rings[section_index + 1]
			surface.add_vertex(first[edge_index])
			surface.add_vertex(first[next_edge])
			surface.add_vertex(second[next_edge])
			surface.add_vertex(first[edge_index])
			surface.add_vertex(second[next_edge])
			surface.add_vertex(second[edge_index])
	surface.index()
	surface.generate_normals()

	var instance := MeshInstance3D.new()
	instance.name = part_name
	instance.mesh = surface.commit()
	instance.material_override = material
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	add_child(instance)
	return instance

func _box_part(
	part_name: String,
	size: Vector3,
	position: Vector3,
	material: Material,
	rotation: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.name = part_name
	mesh_instance.position = position
	mesh_instance.rotation = rotation
	mesh_instance.material_override = material
	add_child(mesh_instance)
	return mesh_instance

func _cylinder_part(
	part_name: String,
	radius: float,
	height: float,
	position: Vector3,
	rotation: Vector3,
	material: Material
) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 20
	mesh_instance.mesh = mesh
	mesh_instance.name = part_name
	mesh_instance.position = position
	mesh_instance.rotation = rotation
	mesh_instance.material_override = material
	add_child(mesh_instance)
	return mesh_instance

func _torus_part(
	part_name: String,
	outer_radius: float,
	inner_radius: float,
	position: Vector3,
	material: Material
) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.outer_radius = outer_radius
	mesh.inner_radius = inner_radius
	mesh_instance.mesh = mesh
	mesh_instance.name = part_name
	mesh_instance.position = position
	mesh_instance.rotation.x = deg_to_rad(90.0)
	mesh_instance.material_override = material
	add_child(mesh_instance)
	return mesh_instance

func _sphere_part(
	part_name: String,
	position: Vector3,
	part_scale: Vector3,
	material: Material
) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = part_name
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	mesh_instance.mesh = sphere
	mesh_instance.position = position
	mesh_instance.scale = part_scale
	mesh_instance.material_override = material
	add_child(mesh_instance)
	return mesh_instance

func _material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material
