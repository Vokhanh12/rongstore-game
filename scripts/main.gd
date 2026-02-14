@tool
extends Node2D

@export var auto_fit_roadwalk: bool = false
@export var roadwalk_y_offset: float = 0.0
@export var pan_left_limit: float = -260.0
@export var pan_right_limit: float = 260.0

@onready var rain_controller: Node = $RainController
@onready var rain_particles: GPUParticles2D = $RainParticles
@onready var fullscreen_rain: ColorRect = $CanvasLayer/FullscreenRain
@onready var ambient_overlay: ColorRect = get_node_or_null("CanvasLayer/AmbientOverlay")
@onready var scene_camera: Camera2D = get_node_or_null("Camera2D")
@onready var roadwalk_sprite: Sprite2D = get_node_or_null("Ground/RoadwalkSprite")
@onready var pavement: CanvasItem = get_node_or_null("Ground/Pavement")
@onready var curb: CanvasItem = get_node_or_null("Ground/Curb")
@onready var water_road: CanvasItem = get_node_or_null("Ground/WaterRoad")
var _design_size: Vector2 = Vector2(
	float(ProjectSettings.get_setting("display/window/size/viewport_width", 1024)),
	float(ProjectSettings.get_setting("display/window/size/viewport_height", 1536))
)
var _dragging_pan: bool = false

func _ready() -> void:
	randomize()
	_setup_roadwalk_texture()
	if scene_camera != null:
		scene_camera.position.x = clamp(scene_camera.position.x, pan_left_limit, pan_right_limit)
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

func _input(event: InputEvent) -> void:
	if scene_camera == null:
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
	scene_camera.position.x = clamp(scene_camera.position.x + delta_x, pan_left_limit, pan_right_limit)

func _randomize_tree_phase() -> void:
	for tree in get_tree().get_nodes_in_group("tree_sway"):
		if tree is CanvasItem and tree.material is ShaderMaterial:
			var unique_mat := (tree.material as ShaderMaterial).duplicate() as ShaderMaterial
			unique_mat.set_shader_parameter("phase", randf() * TAU)
			tree.material = unique_mat

func _setup_roadwalk_texture() -> void:
	if roadwalk_sprite == null:
		return

	var tex := load("res://assets/roadwalk.png") as Texture2D
	if tex == null:
		tex = _load_first_roadwalk_image()
	if tex == null:
		return

	roadwalk_sprite.texture = tex
	if auto_fit_roadwalk:
		var scale_factor := _design_size.x / float(tex.get_width())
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
	var dir := DirAccess.open("res://assets")
	if dir == null:
		return null

	for file_name in dir.get_files():
		var lower := file_name.to_lower()
		if not (lower.ends_with(".png") or lower.ends_with(".jpg") or lower.ends_with(".jpeg") or lower.ends_with(".webp")):
			continue
		if lower.contains("road") or lower.contains("walk") or lower.contains("sidewalk"):
			var tex := load("res://assets/%s" % file_name) as Texture2D
			if tex != null:
				return tex
	return null
