extends CanvasLayer
class_name GameHUD

signal gas_changed(value: float)
signal brake_changed(value: float)
signal steering_changed(value: float)
signal handbrake_changed(value: float)
signal nitro_changed(value: float)
signal reset_requested
signal camera_requested
signal paint_requested

var _speed_label: Label
var _gear_label: Label
var _performance_label: Label
var _parking_label: Label
var _distance_label: Label
var _nitro_bar: ProgressBar
var _message_timer := 0.0
var _message := ""

func _ready() -> void:
	layer = 5
	_build_ui()

func update_drive(
	speed_kmh: float,
	nitro: float,
	distance_km: float,
	gear: String,
	fps: int,
	render_scale: float
) -> void:
	if not is_instance_valid(_speed_label):
		return
	_speed_label.text = "%03d" % int(absf(speed_kmh))
	_gear_label.text = gear
	_performance_label.text = "%d FPS  •  %d%%" % [fps, int(render_scale * 100.0)]
	_distance_label.text = "ПОЕЗДКА  %.2f км" % distance_km
	_nitro_bar.value = nitro
	if _message_timer > 0.0:
		_message_timer -= get_process_delta_time()
		if _message_timer <= 0.0:
			_parking_label.text = "НАЙДИ МЕСТО И ПРИПАРКУЙСЯ"

func set_parking_target(index: int, total: int) -> void:
	_parking_label.text = "ПАРКОВКА  %02d / %02d" % [index + 1, total]

func show_message(text: String, duration: float = 3.0) -> void:
	_message = text
	_message_timer = duration
	_parking_label.text = text

func _build_ui() -> void:
	var safe_area := Control.new()
	safe_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	safe_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(safe_area)

	var top_panel := PanelContainer.new()
	top_panel.position = Vector2(18, 24)
	top_panel.custom_minimum_size = Vector2(250, 122)
	top_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.025, 0.045, 0.075, 0.88)))
	safe_area.add_child(top_panel)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 2)
	top_panel.add_child(info)

	var title := Label.new()
	title.text = "GT-R  |  CITY DRIVE"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(0.48, 0.84, 1.0))
	info.add_child(title)
	_distance_label = Label.new()
	_distance_label.text = "ПОЕЗДКА  0.00 км"
	_distance_label.add_theme_font_size_override("font_size", 15)
	info.add_child(_distance_label)
	_parking_label = Label.new()
	_parking_label.text = "ПАРКОВКА  01 / 05"
	_parking_label.add_theme_font_size_override("font_size", 14)
	_parking_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.38))
	info.add_child(_parking_label)
	_nitro_bar = ProgressBar.new()
	_nitro_bar.custom_minimum_size = Vector2(210, 14)
	_nitro_bar.max_value = 100
	_nitro_bar.value = 100
	_nitro_bar.show_percentage = false
	info.add_child(_nitro_bar)

	var speed_panel := PanelContainer.new()
	speed_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	speed_panel.position = Vector2(-130, 24)
	speed_panel.custom_minimum_size = Vector2(112, 78)
	speed_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.025, 0.045, 0.075, 0.88)))
	safe_area.add_child(speed_panel)
	var speed_box := VBoxContainer.new()
	speed_box.alignment = BoxContainer.ALIGNMENT_CENTER
	speed_panel.add_child(speed_box)
	_speed_label = Label.new()
	_speed_label.text = "000"
	_speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speed_label.add_theme_font_size_override("font_size", 31)
	_speed_label.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	speed_box.add_child(_speed_label)
	var kmh := Label.new()
	kmh.text = "КМ/Ч"
	kmh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kmh.add_theme_font_size_override("font_size", 11)
	kmh.add_theme_color_override("font_color", Color(0.63, 0.72, 0.80))
	speed_box.add_child(kmh)
	_gear_label = Label.new()
	_gear_label.text = "D"
	_gear_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_gear_label.position = Vector2(-64, 112)
	_gear_label.custom_minimum_size = Vector2(46, 34)
	_gear_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gear_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_gear_label.add_theme_font_size_override("font_size", 20)
	_gear_label.add_theme_color_override("font_color", Color(1.0, 0.79, 0.24))
	safe_area.add_child(_gear_label)
	_performance_label = Label.new()
	_performance_label.text = "FPS"
	_performance_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_performance_label.position = Vector2(-226, 18)
	_performance_label.custom_minimum_size = Vector2(76, 20)
	_performance_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_performance_label.add_theme_font_size_override("font_size", 11)
	_performance_label.add_theme_color_override("font_color", Color(0.83, 0.91, 1.0, 0.84))
	safe_area.add_child(_performance_label)
	_add_top_button(safe_area, "ВИД", Vector2(-146, 160), camera_requested.emit)
	_add_top_button(safe_area, "ЦВЕТ", Vector2(-146, 210), paint_requested.emit)

	var controls := HBoxContainer.new()
	controls.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	controls.anchor_top = 1.0
	controls.anchor_bottom = 1.0
	controls.offset_left = 18
	controls.offset_top = -164
	controls.offset_right = -18
	controls.offset_bottom = -18
	controls.add_theme_constant_override("separation", 9)
	safe_area.add_child(controls)

	var left_stack := VBoxContainer.new()
	left_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_stack.alignment = BoxContainer.ALIGNMENT_END
	left_stack.add_theme_constant_override("separation", 8)
	controls.add_child(left_stack)
	var steering_row := HBoxContainer.new()
	steering_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	steering_row.add_theme_constant_override("separation", 8)
	left_stack.add_child(steering_row)
	_add_hold_button(steering_row, "◀", Vector2(82, 82), Color(0.07, 0.12, 0.19, 0.88),
		func(value: float): steering_changed.emit(-value))
	_add_hold_button(steering_row, "▶", Vector2(82, 82), Color(0.07, 0.12, 0.19, 0.88),
		func(value: float): steering_changed.emit(value))
	_add_hold_button(left_stack, "РУЧНИК", Vector2(132, 42), Color(0.14, 0.16, 0.20, 0.92),
		func(value: float): handbrake_changed.emit(value))

	var right_stack := VBoxContainer.new()
	right_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_stack.alignment = BoxContainer.ALIGNMENT_END
	right_stack.add_theme_constant_override("separation", 8)
	controls.add_child(right_stack)
	var pedals := HBoxContainer.new()
	pedals.alignment = BoxContainer.ALIGNMENT_END
	pedals.add_theme_constant_override("separation", 8)
	right_stack.add_child(pedals)
	_add_hold_button(pedals, "ТОРМОЗ", Vector2(88, 82), Color(0.58, 0.12, 0.12, 0.92),
		func(value: float): brake_changed.emit(value))
	_add_hold_button(pedals, "ГАЗ", Vector2(88, 100), Color(0.08, 0.40, 0.22, 0.94),
		func(value: float): gas_changed.emit(value))
	_add_hold_button(right_stack, "NITRO", Vector2(112, 42), Color(0.08, 0.26, 0.55, 0.94),
		func(value: float): nitro_changed.emit(value))

	var reset_button := Button.new()
	reset_button.text = "↻"
	reset_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	reset_button.position = Vector2(-62, -230)
	reset_button.custom_minimum_size = Vector2(48, 48)
	reset_button.add_theme_font_size_override("font_size", 25)
	reset_button.add_theme_stylebox_override("normal", _panel_style(Color(0.05, 0.07, 0.11, 0.90)))
	reset_button.pressed.connect(func(): reset_requested.emit())
	safe_area.add_child(reset_button)

	var hint := Label.new()
	hint.text = "WASD / СТРЕЛКИ  •  SHIFT — NITRO  •  R — ВЕРНУТЬ МАШИНУ"
	hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_left = 0
	hint.offset_top = -188
	hint.offset_right = 0
	hint.offset_bottom = -164
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 11)
	hint.add_theme_color_override("font_color", Color(0.88, 0.93, 1.0, 0.72))
	safe_area.add_child(hint)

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
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", Color.WHITE)
	button.add_theme_stylebox_override("normal", _panel_style(color))
	button.add_theme_stylebox_override("pressed", _panel_style(color.lightened(0.25)))
	button.button_down.connect(func(): callback.call(1.0))
	button.button_up.connect(func(): callback.call(0.0))
	parent.add_child(button)

func _add_top_button(parent: Control, text: String, position: Vector2, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	button.position = position
	button.custom_minimum_size = Vector2(90, 40)
	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_stylebox_override("normal", _panel_style(Color(0.05, 0.08, 0.13, 0.88)))
	button.pressed.connect(action)
	parent.add_child(button)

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
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style
