extends CanvasLayer
class_name GameHUD

const MiniMapScript = preload("res://scripts/mini_map.gd")

signal gas_changed(value: float)
signal brake_changed(value: float)
signal steering_changed(value: float)
signal handbrake_changed(value: float)
signal nitro_changed(value: float)
signal reset_requested
signal camera_requested
signal paint_requested
signal mission_next_requested

var _speed_label: Label
var _gear_label: Label
var _performance_label: Label
var _distance_label: Label
var _credits_label: Label
var _nitro_bar: ProgressBar
var _mission_title: Label
var _mission_description: Label
var _mission_progress: ProgressBar
var _mission_status: Label
var _top_panel: PanelContainer
var _mission_panel: PanelContainer
var _speed_panel: PanelContainer
var _mini_map: CityMiniMap
var _controls: HBoxContainer
var _hint: Label
var _reset_button: Button
var _touch_buttons: Array[Button] = []
var _upper_buttons: Array[Button] = []
var _ui_scale := 1.0
var _touch_device := false
var _message_timer := 0.0

func _ready() -> void:
	layer = 5
	_touch_device = DisplayServer.is_touchscreen_available()
	_build_ui()
	get_viewport().size_changed.connect(_layout_ui)
	_layout_ui()

func update_drive(
	speed_kmh: float,
	nitro: float,
	distance_km: float,
	gear: String,
	fps: int,
	render_scale: float,
	mission_time: float
) -> void:
	_speed_label.text = "%03d" % int(absf(speed_kmh))
	_gear_label.text = gear
	_performance_label.text = "%d FPS  •  %d%%" % [fps, int(render_scale * 100.0)]
	_distance_label.text = "ПОЕЗДКА  %.2f км" % distance_km
	_nitro_bar.value = nitro
	if mission_time >= 0.0:
		_mission_status.text = "ОСТАЛОСЬ  %02d:%02d" % [
			int(mission_time) / 60,
			int(mission_time) % 60
		]
	elif _message_timer <= 0.0:
		_mission_status.text = "ВЫБЕРИ СЛЕДУЮЩЕЕ ЗАДАНИЕ"
	if _message_timer > 0.0:
		_message_timer -= get_process_delta_time()
		if _message_timer <= 0.0 and mission_time >= 0.0:
			_mission_status.text = "ОСТАЛОСЬ  %02d:%02d" % [
				int(mission_time) / 60,
				int(mission_time) % 60
			]

func set_credits(total: int) -> void:
	_credits_label.text = "КРЕДИТЫ  %06d" % total

func update_map(car_position: Vector3, car_heading: float, targets: Array[Vector3]) -> void:
	_mini_map.update_map(car_position, car_heading, targets)

func set_mission(title: String, description: String, progress: int, goal: int) -> void:
	_mission_title.text = title
	_mission_description.text = description
	_mission_progress.max_value = maxf(1.0, float(goal))
	_mission_progress.value = progress

func show_message(text: String, duration: float = 3.0, success: bool = true) -> void:
	_message_timer = duration
	_mission_status.text = text
	_mission_status.add_theme_color_override(
		"font_color",
		Color(0.35, 1.0, 0.64) if success else Color(1.0, 0.36, 0.32)
	)

func _build_ui() -> void:
	var safe_area := Control.new()
	safe_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	safe_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(safe_area)

	_top_panel = PanelContainer.new()
	_top_panel.position = Vector2(24, 24)
	_top_panel.custom_minimum_size = Vector2(330, 142)
	_top_panel.add_theme_stylebox_override(
		"panel", _panel_style(Color(0.025, 0.045, 0.075, 0.90)))
	safe_area.add_child(_top_panel)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 3)
	_top_panel.add_child(info)

	var title := Label.new()
	title.text = "GT-R  |  CITY DRIVE"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.48, 0.84, 1.0))
	info.add_child(title)
	_distance_label = Label.new()
	_distance_label.text = "ПОЕЗДКА  0.00 км"
	_distance_label.add_theme_font_size_override("font_size", 18)
	info.add_child(_distance_label)
	_credits_label = Label.new()
	_credits_label.text = "КРЕДИТЫ  000000"
	_credits_label.add_theme_font_size_override("font_size", 15)
	_credits_label.add_theme_color_override("font_color", Color(1.0, 0.83, 0.38))
	info.add_child(_credits_label)
	_nitro_bar = ProgressBar.new()
	_nitro_bar.custom_minimum_size = Vector2(280, 18)
	_nitro_bar.max_value = 100
	_nitro_bar.value = 100
	_nitro_bar.show_percentage = false
	info.add_child(_nitro_bar)

	_mission_panel = PanelContainer.new()
	_mission_panel.position = Vector2(24, 180)
	_mission_panel.custom_minimum_size = Vector2(330, 128)
	_mission_panel.add_theme_stylebox_override(
		"panel", _panel_style(Color(0.025, 0.045, 0.075, 0.88)))
	safe_area.add_child(_mission_panel)
	var mission_box := VBoxContainer.new()
	mission_box.add_theme_constant_override("separation", 3)
	_mission_panel.add_child(mission_box)
	_mission_title = Label.new()
	_mission_title.text = "ЗАДАНИЕ"
	_mission_title.add_theme_font_size_override("font_size", 18)
	_mission_title.add_theme_color_override("font_color", Color(0.45, 0.83, 1.0))
	mission_box.add_child(_mission_title)
	_mission_description = Label.new()
	_mission_description.text = "Свободная поездка по городу"
	_mission_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mission_description.add_theme_font_size_override("font_size", 15)
	mission_box.add_child(_mission_description)
	_mission_progress = ProgressBar.new()
	_mission_progress.custom_minimum_size = Vector2(280, 18)
	_mission_progress.max_value = 1
	_mission_progress.show_percentage = false
	mission_box.add_child(_mission_progress)
	_mission_status = Label.new()
	_mission_status.text = "НАЖМИ «ЗАДАНИЕ»"
	_mission_status.add_theme_font_size_override("font_size", 13)
	_mission_status.add_theme_color_override("font_color", Color(1.0, 0.83, 0.37))
	mission_box.add_child(_mission_status)

	_speed_panel = PanelContainer.new()
	_speed_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_speed_panel.position = Vector2(-140, 24)
	_speed_panel.custom_minimum_size = Vector2(118, 86)
	_speed_panel.add_theme_stylebox_override(
		"panel", _panel_style(Color(0.025, 0.045, 0.075, 0.90)))
	safe_area.add_child(_speed_panel)
	var speed_box := VBoxContainer.new()
	speed_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_speed_panel.add_child(speed_box)
	_speed_label = Label.new()
	_speed_label.text = "000"
	_speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speed_label.add_theme_font_size_override("font_size", 31)
	_speed_label.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	speed_box.add_child(_speed_label)
	var kmh := Label.new()
	kmh.text = "КМ/Ч"
	kmh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kmh.add_theme_font_size_override("font_size", 12)
	kmh.add_theme_color_override("font_color", Color(0.63, 0.72, 0.80))
	speed_box.add_child(kmh)

	_gear_label = Label.new()
	_gear_label.text = "P"
	_gear_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_gear_label.custom_minimum_size = Vector2(50, 38)
	_gear_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gear_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_gear_label.add_theme_font_size_override("font_size", 20)
	_gear_label.add_theme_color_override("font_color", Color(1.0, 0.79, 0.24))
	safe_area.add_child(_gear_label)
	_performance_label = Label.new()
	_performance_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_performance_label.custom_minimum_size = Vector2(100, 22)
	_performance_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_performance_label.add_theme_font_size_override("font_size", 12)
	_performance_label.add_theme_color_override("font_color", Color(0.83, 0.91, 1.0, 0.84))
	safe_area.add_child(_performance_label)

	_mini_map = MiniMapScript.new()
	_mini_map.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_mini_map.position = Vector2(-500, 24)
	_mini_map.custom_minimum_size = Vector2(230, 178)
	_mini_map.size = Vector2(230, 178)
	safe_area.add_child(_mini_map)

	_add_top_button(safe_area, "КАМЕРА", camera_requested.emit)
	_add_top_button(safe_area, "ЦВЕТ", paint_requested.emit)
	_add_top_button(safe_area, "ЗАДАНИЯ", mission_next_requested.emit)

	_controls = HBoxContainer.new()
	_controls.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_controls.anchor_top = 1.0
	_controls.anchor_bottom = 1.0
	_controls.offset_left = 22
	_controls.offset_top = -242
	_controls.offset_right = -22
	_controls.offset_bottom = -18
	_controls.add_theme_constant_override("separation", 12)
	safe_area.add_child(_controls)

	var left_stack := VBoxContainer.new()
	left_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_stack.alignment = BoxContainer.ALIGNMENT_END
	left_stack.add_theme_constant_override("separation", 10)
	_controls.add_child(left_stack)
	var steering_row := HBoxContainer.new()
	steering_row.add_theme_constant_override("separation", 10)
	left_stack.add_child(steering_row)
	_add_hold_button(steering_row, "←", Vector2(126, 126),
		Color(0.10, 0.22, 0.38, 0.92),
		func(value: float): steering_changed.emit(-value))
	_add_hold_button(steering_row, "→", Vector2(126, 126),
		Color(0.10, 0.22, 0.38, 0.92),
		func(value: float): steering_changed.emit(value))

	var right_stack := VBoxContainer.new()
	right_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_stack.alignment = BoxContainer.ALIGNMENT_END
	right_stack.add_theme_constant_override("separation", 10)
	_controls.add_child(right_stack)
	var pedals := HBoxContainer.new()
	pedals.alignment = BoxContainer.ALIGNMENT_END
	pedals.add_theme_constant_override("separation", 10)
	right_stack.add_child(pedals)
	_add_hold_button(pedals, "ТОРМОЗ", Vector2(112, 118),
		Color(0.58, 0.12, 0.12, 0.94),
		func(value: float): brake_changed.emit(value))
	_add_hold_button(pedals, "N₂O", Vector2(96, 86),
		Color(0.08, 0.26, 0.55, 0.94),
		func(value: float): nitro_changed.emit(value))
	_add_hold_button(pedals, "ГАЗ", Vector2(112, 140),
		Color(0.08, 0.40, 0.22, 0.96),
		func(value: float): gas_changed.emit(value))
	var secondary_controls := HBoxContainer.new()
	secondary_controls.alignment = BoxContainer.ALIGNMENT_END
	secondary_controls.add_theme_constant_override("separation", 10)
	right_stack.add_child(secondary_controls)
	_add_hold_button(secondary_controls, "РУЧНИК", Vector2(140, 54),
		Color(0.14, 0.16, 0.20, 0.94),
		func(value: float): handbrake_changed.emit(value))

	_reset_button = Button.new()
	_reset_button.text = "↻"
	_reset_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_reset_button.custom_minimum_size = Vector2(54, 54)
	_reset_button.add_theme_font_size_override("font_size", 25)
	_reset_button.add_theme_stylebox_override(
		"normal", _panel_style(Color(0.05, 0.07, 0.11, 0.92)))
	_reset_button.pressed.connect(func(): reset_requested.emit())
	safe_area.add_child(_reset_button)

	_hint = Label.new()
	_hint.text = "УПРАВЛЕНИЕ: КНОПКИ  •  ВЫБИРАЙ ЗАДАНИЯ В МЕНЮ"
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	_hint.offset_top = -270
	_hint.offset_bottom = -248
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 13)
	_hint.add_theme_color_override("font_color", Color(0.88, 0.93, 1.0, 0.82))
	safe_area.add_child(_hint)
	if _touch_device:
		_hint.hide()

func _add_hold_button(
	parent: Node,
	text: String,
	size: Vector2,
	color: Color,
	callback: Callable
) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = size
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", Color.WHITE)
	button.add_theme_stylebox_override("normal", _panel_style(color))
	button.add_theme_stylebox_override("pressed", _panel_style(color.lightened(0.25)))
	button.button_down.connect(func(): callback.call(1.0))
	button.button_up.connect(func(): callback.call(0.0))
	parent.add_child(button)
	_touch_buttons.append(button)

func _add_top_button(parent: Control, text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	button.custom_minimum_size = Vector2(126, 48)
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_stylebox_override(
		"normal", _panel_style(Color(0.05, 0.08, 0.13, 0.90)))
	button.pressed.connect(action)
	parent.add_child(button)
	_upper_buttons.append(button)

func _layout_ui() -> void:
	if not is_instance_valid(_top_panel):
		return
	var view_size := get_viewport().get_visible_rect().size
	_ui_scale = clampf(minf(view_size.x / 1900.0, view_size.y / 900.0), 0.88, 1.35)
	if _touch_device:
		_ui_scale = maxf(_ui_scale, 1.05)

	_top_panel.position = Vector2(24, 24) * _ui_scale
	_top_panel.custom_minimum_size = Vector2(330, 142) * _ui_scale
	_mission_panel.position = Vector2(24, 180) * _ui_scale
	_mission_panel.custom_minimum_size = Vector2(330, 128) * _ui_scale
	_speed_panel.position = Vector2(-150, 24) * _ui_scale
	_speed_panel.custom_minimum_size = Vector2(128, 94) * _ui_scale
	_gear_label.position = Vector2(-76, 126) * _ui_scale
	_gear_label.custom_minimum_size = Vector2(56, 42) * _ui_scale
	_performance_label.position = Vector2(-260, 18) * _ui_scale
	_performance_label.custom_minimum_size = Vector2(100, 24) * _ui_scale
	_mini_map.position = Vector2(-500, 24) * _ui_scale
	_mini_map.custom_minimum_size = Vector2(230, 178) * _ui_scale
	_mini_map.size = Vector2(230, 178) * _ui_scale
	for index in range(_upper_buttons.size()):
		_upper_buttons[index].position = Vector2(-150, 184 + 58 * index) * _ui_scale
		_upper_buttons[index].custom_minimum_size = Vector2(126, 48) * _ui_scale
	_controls.offset_left = 22 * _ui_scale
	_controls.offset_right = -22 * _ui_scale
	_controls.offset_top = -242 * _ui_scale
	_controls.offset_bottom = -18 * _ui_scale

	var button_sizes := [
		Vector2(126, 126), Vector2(126, 126),
		Vector2(112, 118), Vector2(96, 86), Vector2(112, 140),
		Vector2(140, 54),
	]
	for index in range(mini(_touch_buttons.size(), button_sizes.size())):
		_touch_buttons[index].custom_minimum_size = button_sizes[index] * _ui_scale
		var button_font_size := 36 if index < 2 else 18
		_touch_buttons[index].add_theme_font_size_override(
			"font_size", int(button_font_size * _ui_scale))
	_mission_progress.custom_minimum_size = Vector2(280, 18) * _ui_scale
	_reset_button.position = Vector2(-72, -320) * _ui_scale
	_reset_button.custom_minimum_size = Vector2(58, 58) * _ui_scale
	_hint.offset_top = -270 * _ui_scale
	_hint.offset_bottom = -248 * _ui_scale

func _panel_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = 14
	style.corner_radius_top_right = 14
	style.corner_radius_bottom_left = 14
	style.corner_radius_bottom_right = 14
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.45, 0.70, 0.90, 0.55)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style
