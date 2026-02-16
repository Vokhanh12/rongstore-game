@tool
extends Node2D

@export var auto_fit_roadwalk: bool = false
@export var roadwalk_y_offset: float = 0.0
@export var pan_left_limit: float = -500.0
@export var pan_right_limit: float = 500.0

enum TimeOfDay {
	MORNING,
	NOON,
	AFTERNOON,
	NIGHT,
}

signal time_of_day_changed(value: int)

@onready var rain_controller: Node = $RainController
@onready var rain_particles: GPUParticles2D = $RainParticles
@onready var fullscreen_rain: ColorRect = $CanvasLayer/FullscreenRain
@onready var ambient_overlay: ColorRect = get_node_or_null("CanvasLayer/AmbientOverlay")
@onready var sky: ColorRect = get_node_or_null("Sky")
@onready var distant_clouds: ColorRect = get_node_or_null("DistantClouds")
@onready var scene_camera: Camera2D = get_node_or_null("Camera2D")
@onready var roadwalk_sprite: Sprite2D = get_node_or_null("Ground/RoadwalkSprite")
@onready var pavement: CanvasItem = get_node_or_null("Ground/Pavement")
@onready var curb: CanvasItem = get_node_or_null("Ground/Curb")
@onready var water_road: CanvasItem = get_node_or_null("Ground/WaterRoad")
@onready var warm_light: PointLight2D = get_node_or_null("Ground/RoadwalkSprite/House/WarmLight")
@onready var night_house_bounce_light: PointLight2D = get_node_or_null("Ground/RoadwalkSprite/House/NightHouseBounceLight")
@onready var night_road_bounce_light: PointLight2D = get_node_or_null("Ground/RoadwalkSprite/NightRoadBounceLight")
@onready var btn_morning: Button = get_node_or_null("CanvasLayer/TimeControls/Buttons/BtnMorning")
@onready var btn_noon: Button = get_node_or_null("CanvasLayer/TimeControls/Buttons/BtnNoon")
@onready var btn_afternoon: Button = get_node_or_null("CanvasLayer/TimeControls/Buttons/BtnAfternoon")
@onready var btn_night: Button = get_node_or_null("CanvasLayer/TimeControls/Buttons/BtnNight")

var _design_size: Vector2 = Vector2(
	float(ProjectSettings.get_setting("display/window/size/viewport_width", 1024)),
	float(ProjectSettings.get_setting("display/window/size/viewport_height", 1536))
)
var _dragging_pan: bool = false
var _camera_base_x: float = 0.0
var _current_time_of_day: int = TimeOfDay.NIGHT

func _ready() -> void:
	randomize()
	_setup_roadwalk_texture()
	_connect_time_buttons()
	_apply_time_of_day(TimeOfDay.NIGHT)
	if scene_camera != null:
		_camera_base_x = scene_camera.position.x
	if Engine.is_editor_hint():
		return

	rain_controller.setup(rain_particles, fullscreen_rain)
	_randomize_tree_phase()
	if ambient_overlay != null:
		ambient_overlay.color = Color(0.03, 0.06, 0.10, 0.30)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_select"):
		rain_controller.toggle_rain_mode()
	if event.is_action_pressed("ui_up"):
		rain_controller.set_intensity(rain_controller.rain_intensity + 0.05)
	if event.is_action_pressed("ui_down"):
		rain_controller.set_intensity(rain_controller.rain_intensity - 0.05)

	if Engine.is_editor_hint():
		return
	if scene_camera == null:
		return
	if get_viewport().is_input_handled():
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging_pan = event.pressed
		return

	if event is InputEventMouseMotion and _dragging_pan:
		_pan_camera_x(-event.relative.x)
		return

	if event is InputEventScreenDrag:
		_pan_camera_x(-event.relative.x)

func _pan_camera_x(delta_x: float) -> void:
	var current_offset: float = scene_camera.position.x - _camera_base_x
	var next_offset: float = clampf(current_offset + delta_x, pan_left_limit, pan_right_limit)
	scene_camera.position.x = _camera_base_x + next_offset

func _connect_time_buttons() -> void:
	if btn_morning != null:
		btn_morning.pressed.connect(_on_morning_pressed)
	if btn_noon != null:
		btn_noon.pressed.connect(_on_noon_pressed)
	if btn_afternoon != null:
		btn_afternoon.pressed.connect(_on_afternoon_pressed)
	if btn_night != null:
		btn_night.pressed.connect(_on_night_pressed)

func _on_morning_pressed() -> void:
	_apply_time_of_day(TimeOfDay.MORNING)

func _on_noon_pressed() -> void:
	_apply_time_of_day(TimeOfDay.NOON)

func _on_afternoon_pressed() -> void:
	_apply_time_of_day(TimeOfDay.AFTERNOON)

func _on_night_pressed() -> void:
	_apply_time_of_day(TimeOfDay.NIGHT)

func _apply_time_of_day(value: int) -> void:
	_current_time_of_day = value
	if sky != null:
		sky.visible = true
	if distant_clouds != null:
		distant_clouds.visible = true

	match value:
		TimeOfDay.MORNING:
			if sky != null:
				sky.color = Color(0.66, 0.76, 0.86, 1.0)
			if distant_clouds != null:
				distant_clouds.color = Color(0.94, 0.96, 0.98, 0.22)
			if ambient_overlay != null:
				ambient_overlay.color = Color(0.98, 0.92, 0.80, 0.10)
			if fullscreen_rain != null:
				fullscreen_rain.modulate = Color(1.0, 1.0, 1.0, 1.0)
			if roadwalk_sprite != null:
				roadwalk_sprite.modulate = Color(0.96, 0.95, 0.92, 1.0)
			if warm_light != null:
				warm_light.visible = false
			if night_house_bounce_light != null:
				night_house_bounce_light.visible = false
			if night_road_bounce_light != null:
				night_road_bounce_light.visible = false
		TimeOfDay.NOON:
			if sky != null:
				sky.color = Color(0.58, 0.74, 0.95, 1.0)
			if distant_clouds != null:
				distant_clouds.color = Color(0.96, 0.98, 1.0, 0.18)
			if ambient_overlay != null:
				ambient_overlay.color = Color(1.0, 1.0, 1.0, 0.04)
			if fullscreen_rain != null:
				fullscreen_rain.modulate = Color(1.0, 1.0, 1.0, 1.0)
			if roadwalk_sprite != null:
				roadwalk_sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)
			if warm_light != null:
				warm_light.visible = false
			if night_house_bounce_light != null:
				night_house_bounce_light.visible = false
			if night_road_bounce_light != null:
				night_road_bounce_light.visible = false
		TimeOfDay.AFTERNOON:
			if sky != null:
				sky.color = Color(0.81, 0.64, 0.45, 1.0)
			if distant_clouds != null:
				distant_clouds.color = Color(0.89, 0.74, 0.57, 0.24)
			if ambient_overlay != null:
				ambient_overlay.color = Color(0.40, 0.24, 0.14, 0.16)
			if fullscreen_rain != null:
				fullscreen_rain.modulate = Color(1.0, 0.93, 0.86, 1.0)
			if roadwalk_sprite != null:
				roadwalk_sprite.modulate = Color(0.90, 0.78, 0.65, 1.0)
			if warm_light != null:
				warm_light.visible = true
				warm_light.energy = 0.55
			if night_house_bounce_light != null:
				night_house_bounce_light.visible = false
			if night_road_bounce_light != null:
				night_road_bounce_light.visible = false
		TimeOfDay.NIGHT:
			if sky != null:
				sky.color = Color(0.05, 0.07, 0.10, 1.0)
			if distant_clouds != null:
				distant_clouds.color = Color(0.16, 0.19, 0.22, 0.22)
			if ambient_overlay != null:
				ambient_overlay.color = Color(0.00, 0.00, 0.00, 0.42)
			if fullscreen_rain != null:
				fullscreen_rain.modulate = Color(0.70, 0.74, 0.78, 0.85)
			if roadwalk_sprite != null:
				roadwalk_sprite.modulate = Color(0.36, 0.40, 0.45, 1.0)
			if warm_light != null:
				warm_light.visible = false
			if night_house_bounce_light != null:
				night_house_bounce_light.visible = true
				night_house_bounce_light.energy = 0.42
			if night_road_bounce_light != null:
				night_road_bounce_light.visible = true
				night_road_bounce_light.energy = 0.30

	emit_signal("time_of_day_changed", value)

func is_night_mode() -> bool:
	return _current_time_of_day == TimeOfDay.NIGHT

func _randomize_tree_phase() -> void:
	for tree in get_tree().get_nodes_in_group("tree_sway"):
		if tree is CanvasItem and tree.material is ShaderMaterial:
			var unique_mat: ShaderMaterial = (tree.material as ShaderMaterial).duplicate() as ShaderMaterial
			unique_mat.set_shader_parameter("phase", randf() * TAU)
			tree.material = unique_mat

func _setup_roadwalk_texture() -> void:
	if roadwalk_sprite == null:
		return

	var tex: Texture2D = load("res://assets/roadwalk.png") as Texture2D
	if tex == null:
		tex = _load_first_roadwalk_image()
	if tex == null:
		return

	roadwalk_sprite.texture = tex
	if auto_fit_roadwalk:
		var scale_factor: float = _design_size.x / float(tex.get_width())
		roadwalk_sprite.scale = Vector2.ONE * scale_factor
		roadwalk_sprite.global_position = Vector2(0.0, _design_size.y - float(tex.get_height()) * scale_factor + roadwalk_y_offset)
	roadwalk_sprite.z_index = 1
	roadwalk_sprite.visible = true

	if pavement != null:
		pavement.visible = false
	if curb != null:
		curb.visible = false
	if water_road != null:
		water_road.visible = false

func _load_first_roadwalk_image() -> Texture2D:
	var dir: DirAccess = DirAccess.open("res://assets")
	if dir == null:
		return null

	for file_name: String in dir.get_files():
		var lower: String = file_name.to_lower()
		if not (lower.ends_with(".png") or lower.ends_with(".jpg") or lower.ends_with(".jpeg") or lower.ends_with(".webp")):
			continue
		if lower.contains("road") or lower.contains("walk") or lower.contains("sidewalk"):
			var tex: Texture2D = load("res://assets/%s" % file_name) as Texture2D
			if tex != null:
				return tex
	return null
