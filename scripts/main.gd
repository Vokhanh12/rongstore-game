@tool
extends Node2D

@export var auto_fit_roadwalk: bool = false
@export var roadwalk_y_offset: float = 0.0
@export var pan_left_limit: float = -500.0
@export var pan_right_limit: float = 500.0

@onready var rain_controller: Node = $RainController
@onready var rain_particles: GPUParticles2D = $RainParticles
@onready var fullscreen_rain: ColorRect = $CanvasLayer/FullscreenRain
@onready var ambient_overlay: ColorRect = get_node_or_null("CanvasLayer/AmbientOverlay")
@onready var scene_camera: Camera2D = get_node_or_null("Camera2D")
@onready var roadwalk_sprite: Sprite2D = get_node_or_null("Ground/RoadwalkSprite")
@onready var pavement: CanvasItem = get_node_or_null("Ground/Pavement")
@onready var curb: CanvasItem = get_node_or_null("Ground/Curb")
@onready var water_road: CanvasItem = get_node_or_null("Ground/WaterRoad")
@onready var zone_c: Area2D = get_node_or_null("Ground/RoadwalkSprite/House/ZoneC")
@onready var zone_c_shape: CollisionShape2D = get_node_or_null("Ground/RoadwalkSprite/House/ZoneC/CollisionShape2D")
@onready var awning_sprite: Sprite2D = get_node_or_null("Ground/RoadwalkSprite/House/ZoneC/AwningSprite")
var _design_size: Vector2 = Vector2(
	float(ProjectSettings.get_setting("display/window/size/viewport_width", 1024)),
	float(ProjectSettings.get_setting("display/window/size/viewport_height", 1536))
)
var _dragging_pan: bool = false
var _camera_base_x: float = 0.0

func _ready() -> void:
	randomize()
	_setup_roadwalk_texture()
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

func _input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return

	if scene_camera == null:
		return

	if event is InputEventScreenTouch and event.pressed:
		_try_place_awning_at_zone_c(event.position)
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and _try_place_awning_at_zone_c(event.position):
			_dragging_pan = false
			return
		_dragging_pan = event.pressed
		return

	if event is InputEventMouseMotion and _dragging_pan:
		_pan_camera_x(-event.relative.x)
		return

	if event is InputEventScreenDrag:
		_pan_camera_x(-event.relative.x)

func _try_place_awning_at_zone_c(screen_pos: Vector2) -> bool:
	if zone_c == null or awning_sprite == null:
		return false

	var world_pos: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * screen_pos
	var query: PhysicsPointQueryParameters2D = PhysicsPointQueryParameters2D.new()
	query.position = world_pos
	query.collide_with_areas = true
	query.collide_with_bodies = false

	var hits: Array[Dictionary] = get_world_2d().direct_space_state.intersect_point(query, 16)
	for hit: Dictionary in hits:
		if hit.get("collider") == zone_c:
			_place_awning_in_zone_c()
			return true

	return false

func _place_awning_in_zone_c() -> void:
	if zone_c == null or awning_sprite == null:
		return

	var tex: Texture2D = preload("res://assets/awning.png")
	if tex == null:
		return

	awning_sprite.texture = tex
	awning_sprite.visible = true

	if zone_c_shape and zone_c_shape.shape is RectangleShape2D:
		var rect := zone_c_shape.shape as RectangleShape2D
		var tex_size := tex.get_size()

		if tex_size.x > 0.0 and tex_size.y > 0.0:
			var sx := rect.size.x / tex_size.x
			var sy := rect.size.y / tex_size.y

			awning_sprite.global_position = zone_c_shape.global_position
			awning_sprite.scale = Vector2(sx, sy)
			
			print("Rect size:", rect.size)
			print("Global scale:", zone_c_shape.global_scale)
			print("Final scale:", sx, sy)
	else:
		awning_sprite.global_position = zone_c.global_position

func _pan_camera_x(delta_x: float) -> void:
	var current_offset: float = scene_camera.position.x - _camera_base_x
	var next_offset: float = clampf(current_offset + delta_x, pan_left_limit, pan_right_limit)
	scene_camera.position.x = _camera_base_x + next_offset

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
