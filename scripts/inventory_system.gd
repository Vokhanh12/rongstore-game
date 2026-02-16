extends Node

@export var brass_lantern_fill: float = 1.35

enum ItemType {
	NONE,
	AWNING,
	BRASS_LANTERN,
}

var _zone_c: Area2D
var _zone_c_shape: CollisionShape2D
var _awning_sprite: Sprite2D

var _zone_g: Area2D
var _zone_g_shape: CollisionShape2D
var _brass_sprite: Sprite2D
var _brass_light: PointLight2D

var _btn_inventory: Button
var _inventory_panel: PanelContainer
var _status_label: Label

var _selected_item: int = ItemType.NONE
var _is_night: bool = true
var _brass_light_on: bool = true

const AWNING_TEX: Texture2D = preload("res://assets/awning.png")
const BRASS_TEX: Texture2D = preload("res://assets/brass_latern.png")

func _ready() -> void:
	if Engine.is_editor_hint():
		return

	_zone_c = get_node_or_null("../Ground/RoadwalkSprite/House/ZoneC") as Area2D
	_zone_c_shape = get_node_or_null("../Ground/RoadwalkSprite/House/ZoneC/CollisionShape2D") as CollisionShape2D
	_awning_sprite = get_node_or_null("../Ground/RoadwalkSprite/House/ZoneC/AwningSprite") as Sprite2D

	_zone_g = get_node_or_null("../Ground/RoadwalkSprite/House/ZoneG") as Area2D
	_zone_g_shape = get_node_or_null("../Ground/RoadwalkSprite/House/ZoneG/CollisionShape2D") as CollisionShape2D
	_brass_sprite = get_node_or_null("../Ground/RoadwalkSprite/House/ZoneG/BrassLanternSprite") as Sprite2D
	_brass_light = get_node_or_null("../Ground/RoadwalkSprite/House/ZoneG/BrassLanternLight") as PointLight2D

	var main_node: Node = get_parent()
	if main_node != null and main_node.has_signal("time_of_day_changed"):
		main_node.connect("time_of_day_changed", Callable(self, "_on_time_of_day_changed"))
		if main_node.has_method("is_night_mode"):
			_is_night = bool(main_node.call("is_night_mode"))

	_ensure_inventory_ui()
	_update_brass_light_state()

func _input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
	if get_viewport().is_input_handled():
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if _try_toggle_lantern(event.position):
			get_viewport().set_input_as_handled()
			return
		if _selected_item == ItemType.NONE:
			return
		if _try_place_selected(event.position):
			get_viewport().set_input_as_handled()
		return

	if event is InputEventScreenTouch and event.pressed:
		if _try_toggle_lantern(event.position):
			get_viewport().set_input_as_handled()
			return
		if _selected_item == ItemType.NONE:
			return
		if _try_place_selected(event.position):
			get_viewport().set_input_as_handled()

func is_item_selected() -> bool:
	return _selected_item != ItemType.NONE

func _ensure_inventory_ui() -> void:
	var canvas_layer: CanvasLayer = get_node_or_null("../CanvasLayer") as CanvasLayer
	if canvas_layer == null:
		return

	_btn_inventory = Button.new()
	_btn_inventory.name = "BtnInventory"
	_btn_inventory.text = "Kho do"
	_btn_inventory.custom_minimum_size = Vector2(96, 40)
	_btn_inventory.position = Vector2(20, 86)
	_btn_inventory.pressed.connect(_on_toggle_inventory)
	canvas_layer.add_child(_btn_inventory)

	_inventory_panel = PanelContainer.new()
	_inventory_panel.name = "InventoryPanel"
	_inventory_panel.visible = false
	_inventory_panel.position = Vector2(20, 134)
	_inventory_panel.custom_minimum_size = Vector2(220, 160)
	canvas_layer.add_child(_inventory_panel)

	var vb: VBoxContainer = VBoxContainer.new()
	_inventory_panel.add_child(vb)

	_status_label = Label.new()
	_status_label.text = "Item: None"
	vb.add_child(_status_label)

	var awning_btn: Button = Button.new()
	awning_btn.text = "Awning -> Zone C"
	awning_btn.pressed.connect(_on_pick_awning)
	vb.add_child(awning_btn)

	var brass_btn: Button = Button.new()
	brass_btn.text = "Brass lantern -> Zone G"
	brass_btn.pressed.connect(_on_pick_brass)
	vb.add_child(brass_btn)

	var clear_btn: Button = Button.new()
	clear_btn.text = "Bo chon"
	clear_btn.pressed.connect(_on_clear_pick)
	vb.add_child(clear_btn)

func _on_toggle_inventory() -> void:
	if _inventory_panel != null:
		_inventory_panel.visible = not _inventory_panel.visible

func _on_pick_awning() -> void:
	_selected_item = ItemType.AWNING
	if _status_label != null:
		_status_label.text = "Item: Awning (click Zone C)"

func _on_pick_brass() -> void:
	_selected_item = ItemType.BRASS_LANTERN
	if _status_label != null:
		_status_label.text = "Item: Brass lantern (click Zone G)"

func _on_clear_pick() -> void:
	_selected_item = ItemType.NONE
	if _status_label != null:
		_status_label.text = "Item: None"

func _try_toggle_lantern(screen_pos: Vector2) -> bool:
	if _brass_sprite == null or not _brass_sprite.visible:
		return false
	if _brass_sprite.texture == null:
		return false

	var world_pos: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * screen_pos
	var local_pos: Vector2 = _brass_sprite.to_local(world_pos)
	var tex_size: Vector2 = _brass_sprite.texture.get_size()
	if tex_size.x <= 0.0 or tex_size.y <= 0.0:
		return false

	var half_w: float = tex_size.x * absf(_brass_sprite.scale.x) * 0.5
	var half_h: float = tex_size.y * absf(_brass_sprite.scale.y) * 0.5
	var in_rect: bool = local_pos.x >= -half_w and local_pos.x <= half_w and local_pos.y >= -half_h and local_pos.y <= half_h
	if not in_rect:
		return false

	_brass_light_on = not _brass_light_on
	_update_brass_light_state()
	if _status_label != null:
		_status_label.text = "Brass: %s" % ("ON" if _brass_light_on else "OFF")
	return true

func _try_place_selected(screen_pos: Vector2) -> bool:
	match _selected_item:
		ItemType.AWNING:
			if _point_hits_area(screen_pos, _zone_c):
				_place_awning()
				return true
		ItemType.BRASS_LANTERN:
			if _point_hits_area(screen_pos, _zone_g):
				_place_brass_lantern()
				return true
		_:
			pass
	return false

func _point_hits_area(screen_pos: Vector2, area: Area2D) -> bool:
	if area == null or _zone_c == null:
		return false

	var world_pos: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * screen_pos
	var query: PhysicsPointQueryParameters2D = PhysicsPointQueryParameters2D.new()
	query.position = world_pos
	query.collide_with_areas = true
	query.collide_with_bodies = false

	var hits: Array[Dictionary] = _zone_c.get_world_2d().direct_space_state.intersect_point(query, 16)
	for hit: Dictionary in hits:
		if hit.get("collider") == area:
			return true
	return false

func _place_awning() -> void:
	if _awning_sprite == null or _zone_c_shape == null:
		return
	if not (_zone_c_shape.shape is RectangleShape2D):
		return

	var rect: RectangleShape2D = _zone_c_shape.shape as RectangleShape2D
	var tex_size: Vector2 = AWNING_TEX.get_size()
	if tex_size.x <= 0.0 or tex_size.y <= 0.0:
		return

	_awning_sprite.texture = AWNING_TEX
	_awning_sprite.position = _zone_c_shape.position
	_awning_sprite.scale = Vector2(rect.size.x / tex_size.x, rect.size.y / tex_size.y)
	_awning_sprite.visible = true

func _place_brass_lantern() -> void:
	if _brass_sprite == null or _zone_g_shape == null:
		return
	if not (_zone_g_shape.shape is RectangleShape2D):
		return

	var rect: RectangleShape2D = _zone_g_shape.shape as RectangleShape2D
	var tex_size: Vector2 = BRASS_TEX.get_size()
	if tex_size.x <= 0.0 or tex_size.y <= 0.0:
		return

	var fit: float = minf((rect.size.x / tex_size.x), (rect.size.y / tex_size.y)) * brass_lantern_fill
	_brass_sprite.texture = BRASS_TEX
	_brass_sprite.position = _zone_g_shape.position
	_brass_sprite.scale = Vector2.ONE * fit
	_brass_sprite.visible = true
	_brass_light_on = true
	_update_brass_light_state()

func _on_time_of_day_changed(value: int) -> void:
	_is_night = value == 3
	_update_brass_light_state()

func _update_brass_light_state() -> void:
	if _brass_light == null:
		return
	if _brass_sprite == null:
		_brass_light.visible = false
		return
	_brass_light.visible = _is_night and _brass_sprite.visible and _brass_light_on
