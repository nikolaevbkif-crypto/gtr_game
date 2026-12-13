extends Node3D

const CarControllerScript = preload("res://scripts/car_controller.gd")
const WorldBuilderScript = preload("res://scripts/world_builder.gd")
const TrafficCarScript = preload("res://scripts/traffic_car.gd")
const GameHUDScript = preload("res://scripts/game_hud.gd")
const MissionManagerScript = preload("res://scripts/mission_manager.gd")
const MiniMapScript = preload("res://scripts/mini_map.gd")

var car: CarController
var chase_camera: Camera3D
var hud: GameHUD
var mission_manager: MissionManager
var parking_spots: Array[Vector3] = []
var trip_distance := 0.0
var _day_clock := 0.0
var _spawn_transform := Transform3D.IDENTITY
var _world_environment: WorldEnvironment
var _sun: DirectionalLight3D
var _performance_timer := 0.0
var _performance_frames := 0
var _render_scale := 1.0
var _target_fps := 144.0
var _camera_mode := 0
var _career := ConfigFile.new()
var credits := 0

func _ready() -> void:
	var load_error := _career.load("user://career.cfg")
	if load_error == OK:
		credits = int(_career.get_value("career", "credits", 0))
	elif load_error != ERR_FILE_NOT_FOUND:
		push_warning("Could not load career progress: %s" % error_string(load_error))
	var refresh_rate := DisplayServer.screen_get_refresh_rate()
	if refresh_rate > 0.0:
		_target_fps = minf(144.0, refresh_rate)
	Engine.max_fps = int(_target_fps)
	Engine.physics_ticks_per_second = 60
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_configure_render_quality()
	_build_environment()
	var city := WorldBuilderScript.new()
	city.build(self)
	parking_spots = city.parking_spots
	_build_car()
	mission_manager = MissionManagerScript.new()
	add_child(mission_manager)
	_build_traffic()
	_build_camera()
	_build_hud()
	_spawn_transform = car.global_transform
	hud.set_credits(credits)
	mission_manager.reward_awarded.connect(_on_reward_awarded)
	mission_manager.start_next(car, parking_spots)

func _process(delta: float) -> void:
	if not is_instance_valid(car):
		return
	_day_clock = fmod(_day_clock + delta / 240.0, 1.0)
	_sun.rotation_degrees = Vector3(-24.0 - sin(_day_clock * TAU) * 28.0,
		35.0 + _day_clock * 360.0, -8.0)
	_update_camera(delta)
	mission_manager.update_mission(delta, car)
	trip_distance += absf(car.speed_mps) * delta / 1000.0
	hud.update_drive(car.speed_mps * 3.6, car.nitro_amount, trip_distance,
		_gear(), Engine.get_frames_per_second(), _render_scale,
		mission_manager.time_left if mission_manager.active else -1.0)
	hud.update_map(car.global_position, car.rotation.y, mission_manager.get_map_targets())
	_update_adaptive_quality(delta)

func _configure_render_quality() -> void:
	var viewport := get_viewport()
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	viewport.msaa_3d = Viewport.MSAA_2X
	var display_size := DisplayServer.screen_get_size()
	if display_size.x > 0 and display_size.y > 0:
		_render_scale = minf(1.0,
			minf(float(display_size.x) / 2400.0, float(display_size.y) / 1080.0))
	if OS.has_feature("mobile"):
		_render_scale = maxf(0.65, _render_scale)
	viewport.scaling_3d_scale = _render_scale

func _update_adaptive_quality(delta: float) -> void:
	_performance_timer += delta
	_performance_frames += 1
	if _performance_timer < 2.0:
		return
	var measured_fps := float(_performance_frames) / _performance_timer
	_performance_timer = 0.0
	_performance_frames = 0
	if measured_fps < _target_fps * 0.62:
		_render_scale = maxf(0.60, _render_scale - 0.10)
	elif measured_fps < _target_fps * 0.78:
		_render_scale = maxf(0.70, _render_scale - 0.05)
	elif measured_fps > _target_fps * 0.94:
		_render_scale = minf(1.0, _render_scale + 0.05)
	get_viewport().scaling_3d_scale = _render_scale

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("reset_car"):
		_reset_car()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_C:
		_toggle_camera()

func _build_environment() -> void:
	_world_environment = WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.11, 0.31, 0.58)
	sky_material.sky_horizon_color = Color(0.74, 0.79, 0.83)
	sky_material.ground_bottom_color = Color(0.12, 0.17, 0.13)
	sky_material.ground_horizon_color = Color(0.48, 0.53, 0.48)
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.72
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.35
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.52, 0.62, 0.72)
	environment.fog_density = 0.0016
	_world_environment.environment = environment
	add_child(_world_environment)

	_sun = DirectionalLight3D.new()
	_sun.name = "City sunlight"
	_sun.rotation_degrees = Vector3(-35, 35, -8)
	_sun.light_color = Color(1.0, 0.91, 0.77)
	_sun.light_energy = 1.15
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 110.0
	add_child(_sun)

func _build_car() -> void:
	car = CarControllerScript.new()
	car.position = Vector3(0, 0.0, 24)
	add_child(car)

func _build_traffic() -> void:
	var colors := [
		Color(0.10, 0.32, 0.82), Color(0.78, 0.12, 0.11),
		Color(0.80, 0.72, 0.16), Color(0.20, 0.48, 0.34),
		Color(0.36, 0.38, 0.43), Color(0.74, 0.31, 0.12),
	]
	for index in range(12):
		var traffic: TrafficCar = TrafficCarScript.new()
		var road_line := float((index % 5) - 2) * 72.0
		if index % 2 == 0:
			traffic.direction = Vector3(0, 0, 1 if index % 4 == 0 else -1)
			traffic.position = Vector3(road_line + (3.2 if index % 4 == 0 else -3.2),
				0.0, float(index * 31 % 380) - 190.0)
		else:
			traffic.direction = Vector3(1 if index % 4 == 1 else -1, 0, 0)
			traffic.position = Vector3(float(index * 29 % 380) - 190.0, 0.0,
				road_line + (3.2 if index % 4 == 1 else -3.2))
		traffic.speed = 5.0 + float(index % 4) * 1.8
		traffic.vehicle_style = index % 2
		if traffic.direction.z > 0.0:
			traffic.rotation.y = PI
		elif traffic.direction.x > 0.0:
			traffic.rotation.y = -PI * 0.5
		elif traffic.direction.x < 0.0:
			traffic.rotation.y = PI * 0.5
		traffic.paint_color = colors[index % colors.size()]
		add_child(traffic)

func _build_camera() -> void:
	chase_camera = Camera3D.new()
	chase_camera.name = "Chase camera"
	chase_camera.current = true
	chase_camera.fov = 70.0
	chase_camera.near = 0.1
	chase_camera.far = 700.0
	chase_camera.position = car.global_position + Vector3(0, 5.2, 10.5)
	add_child(chase_camera)
	chase_camera.look_at(car.global_position + Vector3(0, 1.0, -5.0), Vector3.UP)

func _update_camera(delta: float) -> void:
	var forward := -car.global_transform.basis.z
	var target_position: Vector3
	var look_target: Vector3
	if _camera_mode == 1:
		target_position = car.global_position + Vector3.UP * 1.55 + forward * 0.25
		look_target = target_position + forward * 24.0 + Vector3.UP * 0.4
	else:
		target_position = car.global_position - forward * 9.0 + Vector3.UP * 4.1
		look_target = car.global_position + forward * 6.0 + Vector3.UP * 1.2
	var blend := 1.0 - exp(-delta * 4.0)
	chase_camera.global_position = chase_camera.global_position.lerp(target_position, blend)
	chase_camera.look_at(look_target, Vector3.UP)

func _build_hud() -> void:
	hud = GameHUDScript.new()
	add_child(hud)
	hud.gas_changed.connect(func(value: float): car.throttle_input = value)
	hud.brake_changed.connect(func(value: float): car.brake_input = value)
	hud.steering_changed.connect(func(value: float): car.steer_input = value)
	hud.handbrake_changed.connect(func(value: float): car.handbrake_input = value)
	hud.nitro_changed.connect(func(value: float): car.nitro_input = value)
	hud.reset_requested.connect(_reset_car)
	hud.camera_requested.connect(_toggle_camera)
	hud.paint_requested.connect(car.cycle_paint)
	hud.mission_next_requested.connect(_start_next_mission)
	mission_manager.mission_updated.connect(_on_mission_updated)
	mission_manager.mission_message.connect(_on_mission_message)

func _on_reward_awarded(points: int) -> void:
	credits += points
	_career.set_value("career", "credits", credits)
	var error := _career.save("user://career.cfg")
	if error != OK:
		push_warning("Could not save career progress: %s" % error_string(error))
	hud.set_credits(credits)

func _gear() -> String:
	if car.speed_mps < -0.5:
		return "R"
	if absf(car.speed_mps) < 0.4:
		return "P"
	var kmh := absf(car.speed_mps) * 3.6
	if kmh < 28:
		return "1"
	if kmh < 56:
		return "2"
	if kmh < 88:
		return "3"
	if kmh < 125:
		return "4"
	return "5"

func _reset_car() -> void:
	car.reset_to(_spawn_transform)

func _toggle_camera() -> void:
	_camera_mode = 1 - _camera_mode

func _start_next_mission() -> void:
	mission_manager.start_next(car, parking_spots)

func _on_mission_updated(
	title: String,
	description: String,
	progress: int,
	goal: int,
	time_left: float
) -> void:
	hud.set_mission(title, description, progress, goal)

func _on_mission_message(text: String, success: bool) -> void:
	hud.show_message(text, 3.0, success)
