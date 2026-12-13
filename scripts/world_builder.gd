extends RefCounted
class_name WorldBuilder

const CITY_LIMIT := 270.0
const ROAD_SPACING := 72.0
const ROAD_WIDTH := 15.0

var parking_spots: Array[Vector3] = []
var _rng := RandomNumberGenerator.new()

func build(root: Node3D) -> void:
	_rng.seed = 1987
	_add_ground(root)
	_add_roads(root)
	_add_city_blocks(root)
	_add_street_props(root)
	_add_parking(root)
	_add_hills(root)

func _add_ground(root: Node3D) -> void:
	var ground := _static_box(
		"City ground",
		Vector3(570, 0.5, 570),
		Vector3(0, -0.30, 0),
		_material(Color(0.12, 0.22, 0.16), 0.92)
	)
	root.add_child(ground)

func _add_roads(root: Node3D) -> void:
	var sidewalk := _material(Color(0.36, 0.38, 0.39), 0.86)
	var line_material := _material(Color(0.88, 0.82, 0.58), 0.75)
	var edge_material := _material(Color(0.84, 0.86, 0.82), 0.72)
	var horizontal_dashes: Array[Transform3D] = []
	var vertical_dashes: Array[Transform3D] = []
	var horizontal_solids: Array[Transform3D] = []
	var vertical_solids: Array[Transform3D] = []
	var horizontal_edges: Array[Transform3D] = []
	var vertical_edges: Array[Transform3D] = []
	var horizontal_sidewalks: Array[Transform3D] = []
	var vertical_sidewalks: Array[Transform3D] = []
	for grid_index in range(-3, 4):
		var road_coord := float(grid_index) * ROAD_SPACING
		var horizontal_width := _road_width(grid_index)
		var vertical_width := _road_width(grid_index + 1)
		var horizontal := _static_box(
			"Road east west",
			Vector3(CITY_LIMIT * 2.0, 0.12, horizontal_width),
			Vector3(0, 0.0, road_coord),
			_material(Color(0.105, 0.12, 0.14).lightened(float(posmod(grid_index, 3)) * 0.025), 0.91)
		)
		root.add_child(horizontal)
		var vertical := _static_box(
			"Road north south",
			Vector3(vertical_width, 0.12, CITY_LIMIT * 2.0),
			Vector3(road_coord, 0.0, 0),
			_material(Color(0.105, 0.12, 0.14).lightened(float(posmod(grid_index + 1, 3)) * 0.025), 0.91)
		)
		root.add_child(vertical)

		for side in [-1.0, 1.0]:
			var horizontal_edge := horizontal_width * 0.5 + 1.1
			var vertical_edge := vertical_width * 0.5 + 1.1
			var horizontal_start := -CITY_LIMIT
			var vertical_start := -CITY_LIMIT
			for crossing_index in range(-3, 4):
				var crossing_coord := float(crossing_index) * ROAD_SPACING
				var horizontal_end := crossing_coord - _road_width(crossing_index + 1) * 0.5 - 0.12
				var vertical_end := crossing_coord - _road_width(crossing_index) * 0.5 - 0.12
				if horizontal_end > horizontal_start:
					var horizontal_length := horizontal_end - horizontal_start
					horizontal_sidewalks.append(Transform3D(
						Basis.IDENTITY.scaled(Vector3(horizontal_length / ROAD_SPACING, 1, 1)),
						Vector3((horizontal_start + horizontal_end) * 0.5,
							0.01, road_coord + side * horizontal_edge)
					))
				if vertical_end > vertical_start:
					var vertical_length := vertical_end - vertical_start
					vertical_sidewalks.append(Transform3D(
						Basis.IDENTITY.scaled(Vector3(1, 1, vertical_length / ROAD_SPACING)),
						Vector3(road_coord + side * vertical_edge, 0.01,
							(vertical_start + vertical_end) * 0.5)
					))
				horizontal_start = crossing_coord + _road_width(crossing_index + 1) * 0.5 + 0.12
				vertical_start = crossing_coord + _road_width(crossing_index) * 0.5 + 0.12
			if horizontal_start < CITY_LIMIT:
				var length := CITY_LIMIT - horizontal_start
				horizontal_sidewalks.append(Transform3D(
					Basis.IDENTITY.scaled(Vector3(length / ROAD_SPACING, 1, 1)),
					Vector3((horizontal_start + CITY_LIMIT) * 0.5,
						0.01, road_coord + side * horizontal_edge)
				))
			if vertical_start < CITY_LIMIT:
				var length := CITY_LIMIT - vertical_start
				vertical_sidewalks.append(Transform3D(
					Basis.IDENTITY.scaled(Vector3(1, 1, length / ROAD_SPACING)),
					Vector3(road_coord + side * vertical_edge, 0.01,
						(vertical_start + CITY_LIMIT) * 0.5)
				))

		for dash_index in range(-19, 20):
			var dash_x := float(dash_index) * 13.0
			var dash_z := float(dash_index) * 13.0
			if posmod(grid_index, 3) == 0:
				if dash_index == 0:
					for divider_side in [-1.0, 1.0]:
						horizontal_solids.append(Transform3D(Basis.IDENTITY,
							Vector3(0, 0.075, road_coord + divider_side * 0.18)))
						vertical_solids.append(Transform3D(Basis.IDENTITY,
							Vector3(road_coord + divider_side * 0.18, 0.075, 0)))
			elif posmod(grid_index, 3) == 1:
				for lane_side in [-1.0, 1.0]:
					horizontal_dashes.append(Transform3D(Basis.IDENTITY,
						Vector3(dash_x, 0.075, road_coord + lane_side * horizontal_width * 0.25)))
					vertical_dashes.append(Transform3D(Basis.IDENTITY,
						Vector3(road_coord + lane_side * vertical_width * 0.25, 0.075, dash_z)))
			else:
				horizontal_dashes.append(Transform3D(Basis.IDENTITY, Vector3(dash_x, 0.075, road_coord)))
				vertical_dashes.append(Transform3D(Basis.IDENTITY, Vector3(road_coord, 0.075, dash_z)))
		for side in [-1.0, 1.0]:
			horizontal_edges.append(Transform3D(Basis.IDENTITY,
				Vector3(0, 0.075, road_coord + side * (horizontal_width * 0.5 - 0.5))))
			vertical_edges.append(Transform3D(Basis.IDENTITY,
				Vector3(road_coord + side * (vertical_width * 0.5 - 0.5), 0.075, 0)))
	_add_multimesh_boxes(root, "Road markings east west", Vector3(5.0, 0.035, 0.16),
		horizontal_dashes, line_material)
	_add_multimesh_boxes(root, "Road markings north south", Vector3(0.16, 0.035, 5.0),
		vertical_dashes, line_material)
	_add_multimesh_boxes(root, "Double avenue dividers east west",
		Vector3(CITY_LIMIT * 2.0, 0.035, 0.14), horizontal_solids, line_material)
	_add_multimesh_boxes(root, "Double avenue dividers north south",
		Vector3(0.14, 0.035, CITY_LIMIT * 2.0), vertical_solids, line_material)
	_add_multimesh_boxes(root, "Road shoulders east west",
		Vector3(CITY_LIMIT * 2.0, 0.025, 0.12), horizontal_edges, edge_material)
	_add_multimesh_boxes(root, "Road shoulders north south",
		Vector3(0.12, 0.025, CITY_LIMIT * 2.0), vertical_edges, edge_material)
	_add_multimesh_boxes(root, "Sidewalks east west", Vector3(ROAD_SPACING, 0.20, 2.2),
		horizontal_sidewalks, sidewalk)
	_add_multimesh_boxes(root, "Sidewalks north south", Vector3(2.2, 0.20, ROAD_SPACING),
		vertical_sidewalks, sidewalk)

func _road_width(grid_index: int) -> float:
	return ROAD_WIDTH + float(posmod(grid_index, 3) - 1) * 2.0

func _add_city_blocks(root: Node3D) -> void:
	var palettes := [
		Color(0.34, 0.40, 0.46),
		Color(0.47, 0.40, 0.34),
		Color(0.37, 0.46, 0.43),
		Color(0.40, 0.37, 0.48),
		Color(0.50, 0.48, 0.40),
		Color(0.30, 0.38, 0.48),
	]
	for block_x in range(-3, 3):
		for block_z in range(-3, 3):
			var center_x := (float(block_x) + 0.5) * ROAD_SPACING
			var center_z := (float(block_z) + 0.5) * ROAD_SPACING
			for building_index in range(_rng.randi_range(1, 3)):
				var size_x := _rng.randf_range(12.0, 21.0)
				var size_z := _rng.randf_range(12.0, 20.0)
				var building_height := _rng.randf_range(12.0, 48.0)
				var offset_x := _rng.randf_range(-15.0, 15.0)
				var offset_z := _rng.randf_range(-15.0, 15.0)
				var location := Vector3(center_x + offset_x, 0.12, center_z + offset_z)
				_add_building(root, location, Vector3(size_x, building_height, size_z),
					palettes[_rng.randi_range(0, palettes.size() - 1)])

func _add_building(root: Node3D, location: Vector3, size: Vector3, tint: Color) -> void:
	var building := StaticBody3D.new()
	building.name = "Building"
	building.position = location + Vector3(0, size.y * 0.5, 0)
	var box := BoxShape3D.new()
	box.size = size
	var collision := CollisionShape3D.new()
	collision.shape = box
	building.add_child(collision)
	var mesh := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh.mesh = box_mesh
	mesh.material_override = _material(tint, 0.76, 0.12)
	building.add_child(mesh)
	root.add_child(building)

	var window_mat := _material(Color(0.11, 0.22, 0.30), 0.25, 0.30)
	var floors := mini(5, int(size.y / 5.0))
	var front_windows: Array[Transform3D] = []
	var side_windows: Array[Transform3D] = []
	for floor_index in range(floors):
		for side in [-1.0, 1.0]:
			var y := 1.8 + floor_index * 3.0
			front_windows.append(Transform3D(
				Basis.IDENTITY,
				location + Vector3(side * size.x * 0.22, y, -size.z * 0.5 - 0.06)
			))
			front_windows.append(Transform3D(
				Basis(Vector3.UP, PI),
				location + Vector3(side * size.x * 0.22, y, size.z * 0.5 + 0.06)
			))
			side_windows.append(Transform3D(
				Basis.IDENTITY,
				location + Vector3(-size.x * 0.5 - 0.06, y, side * size.z * 0.22)
			))
			side_windows.append(Transform3D(
				Basis.IDENTITY,
				location + Vector3(size.x * 0.5 + 0.06, y, side * size.z * 0.22)
			))
	_add_multimesh_boxes(root, "Front and rear facade windows",
		Vector3(size.x * 0.27, 1.35, 0.10), front_windows, window_mat)
	_add_multimesh_boxes(root, "Side facade windows",
		Vector3(0.10, 1.35, size.z * 0.27), side_windows, window_mat)

	var roof := _mesh_box(
		"Roof detail",
		Vector3(size.x * 0.23, 1.2, size.z * 0.20),
		location + Vector3(size.x * 0.18, size.y + 0.72, 0),
		_material(tint.darkened(0.18), 0.92)
	)
	root.add_child(roof)
	var trim := _mesh_box(
		"Building roof trim",
		Vector3(size.x + 0.6, 0.22, size.z + 0.6),
		location + Vector3(0, size.y - 0.12, 0),
		_material(tint.lightened(0.16), 0.64, 0.18)
	)
	root.add_child(trim)
	if size.y > 20.0:
		var sign_material := _material(
			[Color(0.08, 0.42, 0.72), Color(0.73, 0.13, 0.12),
			 Color(0.82, 0.46, 0.08)][_rng.randi_range(0, 2)],
			0.35
		)
		sign_material.emission_enabled = true
		sign_material.emission = sign_material.albedo_color * 0.3
		var sign := _mesh_box(
			"Building sign",
			Vector3(size.x * 0.52, 1.0, 0.16),
			location + Vector3(0, minf(size.y - 2.0, 5.5), -size.z * 0.5 - 0.12),
			sign_material
		)
		root.add_child(sign)

func _add_street_props(root: Node3D) -> void:
	var pole_material := _material(Color(0.12, 0.14, 0.17), 0.8, 0.4)
	var lamp_material := _material(Color(1.0, 0.78, 0.42), 0.3)
	lamp_material.emission_enabled = true
	lamp_material.emission = Color(0.45, 0.23, 0.06)
	var tree_material := _material(Color(0.10, 0.28, 0.16), 0.9)
	var trunk_material := _material(Color(0.28, 0.20, 0.13), 0.9)
	var crosswalk_material := _material(Color(0.74, 0.77, 0.75), 0.80)
	var horizontal_crossings: Array[Transform3D] = []
	var vertical_crossings: Array[Transform3D] = []
	for road_index in range(-3, 4):
		var road_coord := float(road_index) * ROAD_SPACING
		for crossing_index in range(-3, 4):
			var crossing_coord := float(crossing_index) * ROAD_SPACING
			for offset_index in range(-4, 5):
				var offset := float(offset_index) * 0.85
				for side in [-1.0, 1.0]:
					horizontal_crossings.append(Transform3D(
						Basis.IDENTITY,
						Vector3(road_coord + offset, 0.09, crossing_coord + side * 10.1)
					))
					vertical_crossings.append(Transform3D(
						Basis.IDENTITY,
						Vector3(crossing_coord + side * 10.1, 0.09, road_coord + offset)
					))
		for segment_index in range(-3, 4):
			if (road_index + segment_index) % 2 != 0:
				continue
			var x := float(road_index) * ROAD_SPACING + 10.5
			var z := float(segment_index) * ROAD_SPACING + 20.0
			var pole := _mesh_box("Street lamp", Vector3(0.16, 7.0, 0.16),
				Vector3(x, 3.5, z), pole_material)
			root.add_child(pole)
			var head := _mesh_box("Lamp head", Vector3(0.9, 0.18, 0.34),
				Vector3(x - 0.32, 7.0, z), lamp_material)
			root.add_child(head)
			var tree_pos := Vector3(float(road_index) * ROAD_SPACING - 10.5, 0, z + 12.0)
			var trunk := _mesh_box("Tree trunk", Vector3(0.65, 3.0, 0.65),
				tree_pos + Vector3(0, 1.5, 0), trunk_material)
			root.add_child(trunk)
			var crown := MeshInstance3D.new()
			var crown_mesh := SphereMesh.new()
			crown_mesh.radius = 2.3
			crown_mesh.height = 4.6
			crown.mesh = crown_mesh
			crown.position = tree_pos + Vector3(0, 4.0, 0)
			crown.material_override = tree_material
			root.add_child(crown)
			_add_traffic_light(root, road_coord, z, pole_material)
			if (road_index + segment_index) % 3 == 0:
				_add_bench(root, Vector3(x + 10.5, 0.0, z - 11.4), pole_material, trunk_material)
	_add_multimesh_boxes(root, "Pedestrian crossings east west",
		Vector3(0.62, 0.035, 3.0), horizontal_crossings, crosswalk_material)
	_add_multimesh_boxes(root, "Pedestrian crossings north south",
		Vector3(3.0, 0.035, 0.62), vertical_crossings, crosswalk_material)

func _add_bench(root: Node3D, position: Vector3, metal: Material, wood: Material) -> void:
	var bench := Node3D.new()
	bench.name = "Street bench"
	bench.position = position
	var seat := _mesh_box("Bench seat", Vector3(2.0, 0.12, 0.55), Vector3(0, 0.48, 0), wood)
	bench.add_child(seat)
	var back := _mesh_box("Bench back", Vector3(2.0, 0.58, 0.10),
		Vector3(0, 0.87, 0.23), wood)
	bench.add_child(back)
	for side in [-1.0, 1.0]:
		var leg := _mesh_box("Bench leg", Vector3(0.10, 0.42, 0.10),
			Vector3(side * 0.78, 0.22, 0), metal)
		bench.add_child(leg)
	root.add_child(bench)

func _add_traffic_light(root: Node3D, x: float, z: float, pole_material: Material) -> void:
	var signal_pole := _mesh_box(
		"Traffic signal pole",
		Vector3(0.14, 4.7, 0.14),
		Vector3(x + 10.0, 2.35, z + 6.0),
		pole_material
	)
	root.add_child(signal_pole)
	var housing := _mesh_box(
		"Traffic signal housing",
		Vector3(0.46, 1.20, 0.34),
		Vector3(x + 10.0, 4.85, z + 6.0),
		_material(Color(0.055, 0.065, 0.075), 0.46)
	)
	root.add_child(housing)
	for index in range(3):
		var lamp_material := _material(
			[Color(0.92, 0.10, 0.06), Color(0.95, 0.65, 0.08),
			 Color(0.13, 0.78, 0.28)][index],
			0.3
		)
		lamp_material.emission_enabled = true
		lamp_material.emission = lamp_material.albedo_color * 0.25
		var lens := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.13
		sphere.height = 0.26
		lens.mesh = sphere
		lens.position = Vector3(x + 10.0, 5.27 - index * 0.40, z + 5.80)
		lens.material_override = lamp_material
		root.add_child(lens)

func _add_parking(root: Node3D) -> void:
	var stripe_mat := _material(Color(0.93, 0.92, 0.82), 0.72)
	var parking_center := Vector3(12.0, 0.12, 0.0)
	for slot_index in range(5):
		var slot_x := parking_center.x + float(slot_index) * 3.1
		for side in [-1.0, 1.0]:
			var stripe := _mesh_box(
				"Parking bay marking",
				Vector3(0.10, 0.04, 5.1),
				Vector3(slot_x + side * 1.35, 0.14, parking_center.z),
				stripe_mat
			)
			root.add_child(stripe)
		parking_spots.append(Vector3(slot_x, 0.0, parking_center.z))
	var sign_post := _mesh_box(
		"Parking sign post",
		Vector3(0.14, 3.4, 0.14),
		Vector3(parking_center.x - 3.5, 1.7, parking_center.z - 3.8),
		_material(Color(0.48, 0.50, 0.51), 0.55)
	)
	root.add_child(sign_post)
	var sign := _mesh_box(
		"P sign",
		Vector3(1.0, 1.1, 0.12),
		Vector3(parking_center.x - 3.5, 3.2, parking_center.z - 3.8),
		_material(Color(0.04, 0.22, 0.72), 0.35)
	)
	root.add_child(sign)

func _add_hills(root: Node3D) -> void:
	var hill_material := _material(Color(0.14, 0.25, 0.19), 1.0)
	for index in range(20):
		var mound := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = _rng.randf_range(18.0, 40.0)
		sphere.height = sphere.radius * 1.6
		mound.mesh = sphere
		var side := -1.0 if index % 2 == 0 else 1.0
		mound.position = Vector3(side * _rng.randf_range(300.0, 370.0),
			-5.0, _rng.randf_range(-360.0, 360.0))
		mound.material_override = hill_material
		root.add_child(mound)

func _static_box(node_name: String, size: Vector3, position: Vector3, material: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = position
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	var mesh := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh.mesh = box_mesh
	mesh.material_override = material
	body.add_child(mesh)
	return body

func _mesh_box(node_name: String, size: Vector3, position: Vector3, material: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = node_name
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.position = position
	mesh.material_override = material
	return mesh

func _add_multimesh_boxes(
	root: Node3D,
	node_name: String,
	box_size: Vector3,
	transforms: Array[Transform3D],
	material: Material
) -> void:
	if transforms.is_empty():
		return
	var box := BoxMesh.new()
	box.size = box_size
	var multi_mesh := MultiMesh.new()
	multi_mesh.transform_format = MultiMesh.TRANSFORM_3D
	multi_mesh.mesh = box
	multi_mesh.instance_count = transforms.size()
	multi_mesh.visible_instance_count = transforms.size()
	for index in range(transforms.size()):
		multi_mesh.set_instance_transform(index, transforms[index])
	var instance := MultiMeshInstance3D.new()
	instance.name = node_name
	instance.multimesh = multi_mesh
	instance.material_override = material
	root.add_child(instance)

func _material(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material
