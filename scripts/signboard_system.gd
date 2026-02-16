extends Node

const TARGET_SIZE_5_1: Vector2i = Vector2i(1500, 300)
const TARGET_SIZE_6_1: Vector2i = Vector2i(1800, 300)
const RATIO_TOLERANCE: float = 0.05
const SIGN_BLEED_PX: float = 2.0

enum SignRatio {
	RATIO_5_1,
	RATIO_6_1,
}

var _house: Node2D
var _zone_c: Area2D
var _zone_c_shape: CollisionShape2D

var _sign_container: Node2D
var _sign_bg: Polygon2D
var _sign_outline: Line2D
var _sign_display: Sprite2D
var _sign_frame_area: Area2D
var _sign_frame_shape: CollisionShape2D

var _crop_ui: Control
var _crop_panel: PanelContainer
var _warning_label: Label
var _ratio_option: OptionButton
var _crop_frame: Panel
var _crop_image: TextureRect
var _zoom_slider: HSlider
var _file_dialog: FileDialog

var _active_ratio: int = SignRatio.RATIO_6_1
var _source_image: Image
var _source_texture: Texture2D
var _fit_scale: float = 1.0
var _crop_pan_x: float = 0.0
var _dragging_crop: bool = false
var _sign_frame_size: Vector2 = Vector2(360.0, 60.0)
var _crop_drag_started: bool = false

func _ready() -> void:
	if Engine.is_editor_hint():
		return

	if not _cache_scene_refs():
		push_warning("Signboard system disabled: missing House/ZoneC.")
		return

	_ensure_sign_nodes()
	_ensure_crop_ui()
	_sync_sign_geometry_from_zone()

func _input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or _zone_c == null:
		return
	var inventory_node: Node = get_node_or_null("../InventorySystem")
	if inventory_node != null and inventory_node.has_method("is_item_selected"):
		if bool(inventory_node.call("is_item_selected")):
			return

	if _crop_ui != null and _crop_ui.visible:
		if _handle_crop_input(event):
			get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if _handle_world_press(event.position):
			get_viewport().set_input_as_handled()
		return

	if event is InputEventScreenTouch and event.pressed:
		if _handle_world_press(event.position):
			get_viewport().set_input_as_handled()

func _cache_scene_refs() -> bool:
	_house = get_node_or_null("../Ground/RoadwalkSprite/House") as Node2D
	_zone_c = get_node_or_null("../Ground/RoadwalkSprite/House/ZoneC") as Area2D
	_zone_c_shape = get_node_or_null("../Ground/RoadwalkSprite/House/ZoneC/CollisionShape2D") as CollisionShape2D
	return _house != null and _zone_c != null and _zone_c_shape != null

func _ensure_sign_nodes() -> void:
	_sign_container = _house.get_node_or_null("SignContainer") as Node2D
	if _sign_container == null:
		_sign_container = Node2D.new()
		_sign_container.name = "SignContainer"
		_house.add_child(_sign_container)

	_sign_bg = _sign_container.get_node_or_null("SignBG") as Polygon2D
	if _sign_bg == null:
		_sign_bg = Polygon2D.new()
		_sign_bg.name = "SignBG"
		_sign_bg.color = Color(0.95, 0.80, 0.18, 0.32)
		_sign_container.add_child(_sign_bg)

	_sign_display = _sign_container.get_node_or_null("SignDisplay") as Sprite2D
	if _sign_display == null:
		_sign_display = Sprite2D.new()
		_sign_display.name = "SignDisplay"
		_sign_display.centered = true
		_sign_display.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_sign_container.add_child(_sign_display)

	_sign_outline = _sign_container.get_node_or_null("SignOutline") as Line2D
	if _sign_outline == null:
		_sign_outline = Line2D.new()
		_sign_outline.name = "SignOutline"
		_sign_outline.width = 4.0
		_sign_outline.default_color = Color(1.0, 0.70, 0.18, 0.95)
		_sign_outline.closed = true
		_sign_container.add_child(_sign_outline)

	_sign_frame_area = _sign_container.get_node_or_null("SignFrameArea") as Area2D
	if _sign_frame_area == null:
		_sign_frame_area = Area2D.new()
		_sign_frame_area.name = "SignFrameArea"
		_sign_container.add_child(_sign_frame_area)

	_sign_frame_shape = _sign_frame_area.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if _sign_frame_shape == null:
		_sign_frame_shape = CollisionShape2D.new()
		_sign_frame_shape.name = "CollisionShape2D"
		_sign_frame_shape.shape = RectangleShape2D.new()
		_sign_frame_area.add_child(_sign_frame_shape)

	_sign_container.visible = false

func _ensure_crop_ui() -> void:
	var canvas_layer: CanvasLayer = get_node_or_null("../CanvasLayer") as CanvasLayer
	if canvas_layer == null:
		canvas_layer = CanvasLayer.new()
		canvas_layer.name = "CanvasLayer"
		get_parent().add_child(canvas_layer)

	_crop_ui = canvas_layer.get_node_or_null("SignCropUI") as Control
	if _crop_ui == null:
		_crop_ui = Control.new()
		_crop_ui.name = "SignCropUI"
		_crop_ui.visible = false
		_crop_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
		canvas_layer.add_child(_crop_ui)

	var dimmer: ColorRect = ColorRect.new()
	dimmer.name = "Dimmer"
	dimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.03, 0.03, 0.04, 0.78)
	_crop_ui.add_child(dimmer)

	_crop_panel = PanelContainer.new()
	_crop_panel.name = "CropPanel"
	_crop_panel.custom_minimum_size = Vector2(860.0, 520.0)
	_crop_panel.anchor_left = 0.5
	_crop_panel.anchor_top = 0.5
	_crop_panel.anchor_right = 0.5
	_crop_panel.anchor_bottom = 0.5
	_crop_ui.add_child(_crop_panel)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_crop_panel.add_child(root_vbox)

	_warning_label = Label.new()
	_warning_label.name = "WarningLabel"
	_warning_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_warning_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_warning_label.add_theme_color_override("font_color", Color(1.0, 0.87, 0.44, 1.0))
	root_vbox.add_child(_warning_label)

	var ratio_row: HBoxContainer = HBoxContainer.new()
	root_vbox.add_child(ratio_row)

	var ratio_label: Label = Label.new()
	ratio_label.text = "Ratio"
	ratio_row.add_child(ratio_label)

	_ratio_option = OptionButton.new()
	_ratio_option.add_item("5:1", SignRatio.RATIO_5_1)
	_ratio_option.add_item("6:1", SignRatio.RATIO_6_1)
	_ratio_option.selected = 1
	_ratio_option.item_selected.connect(_on_ratio_selected)
	ratio_row.add_child(_ratio_option)

	_crop_frame = Panel.new()
	_crop_frame.name = "CropFrame"
	_crop_frame.clip_contents = true
	_crop_frame.custom_minimum_size = Vector2(780.0, 130.0)
	_crop_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_crop_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(_crop_frame)

	_crop_image = TextureRect.new()
	_crop_image.name = "CropImage"
	_crop_image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_crop_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_crop_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_crop_frame.add_child(_crop_image)

	var zoom_row: HBoxContainer = HBoxContainer.new()
	root_vbox.add_child(zoom_row)

	var zoom_label: Label = Label.new()
	zoom_label.text = "Zoom"
	zoom_row.add_child(zoom_label)

	_zoom_slider = HSlider.new()
	_zoom_slider.min_value = 0.8
	_zoom_slider.max_value = 2.0
	_zoom_slider.step = 0.01
	_zoom_slider.value = 1.0
	_zoom_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_zoom_slider.value_changed.connect(_on_zoom_changed)
	zoom_row.add_child(_zoom_slider)

	var button_row: HBoxContainer = HBoxContainer.new()
	root_vbox.add_child(button_row)

	var cancel_btn: Button = Button.new()
	cancel_btn.text = "Cancel"
	cancel_btn.pressed.connect(_on_cancel_pressed)
	button_row.add_child(cancel_btn)

	var confirm_btn: Button = Button.new()
	confirm_btn.text = "Confirm"
	confirm_btn.pressed.connect(_on_confirm_pressed)
	button_row.add_child(confirm_btn)

	_file_dialog = FileDialog.new()
	_file_dialog.name = "SignFileDialog"
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.use_native_dialog = true
	_file_dialog.add_filter("*.png,*.jpg,*.jpeg,*.webp ; Image files")
	_file_dialog.file_selected.connect(_on_file_selected)
	canvas_layer.add_child(_file_dialog)

func _sync_sign_geometry_from_zone() -> void:
	if _zone_c_shape == null:
		return
	if not (_zone_c_shape.shape is RectangleShape2D):
		return

	var rect: RectangleShape2D = _zone_c_shape.shape as RectangleShape2D
	_sign_frame_size = rect.size
	_sign_container.position = _zone_c.position + _zone_c_shape.position

	var half: Vector2 = _sign_frame_size * 0.5
	_sign_bg.polygon = PackedVector2Array([
		Vector2(-half.x, -half.y),
		Vector2(half.x, -half.y),
		Vector2(half.x, half.y),
		Vector2(-half.x, half.y),
	])
	_sign_outline.points = PackedVector2Array([
		Vector2(-half.x, -half.y),
		Vector2(half.x, -half.y),
		Vector2(half.x, half.y),
		Vector2(-half.x, half.y),
	])

	var click_shape: RectangleShape2D = _sign_frame_shape.shape as RectangleShape2D
	click_shape.size = _sign_frame_size

	if _sign_display.texture != null:
		var tex_size: Vector2 = _sign_display.texture.get_size()
		if tex_size.x > 0.0 and tex_size.y > 0.0:
			_sign_display.scale = Vector2(_sign_frame_size.x / tex_size.x, _sign_frame_size.y / tex_size.y)

func _handle_world_press(screen_pos: Vector2) -> bool:
	if _sign_container.visible and _point_hits_area(screen_pos, _sign_frame_area):
		_open_file_dialog()
		return true

	if _point_hits_area(screen_pos, _zone_c):
		_sign_container.visible = true
		_sync_sign_geometry_from_zone()
		return true

	return false

func _point_hits_area(screen_pos: Vector2, area: Area2D) -> bool:
	if area == null or _house == null:
		return false

	var world_pos: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * screen_pos
	var query: PhysicsPointQueryParameters2D = PhysicsPointQueryParameters2D.new()
	query.position = world_pos
	query.collide_with_areas = true
	query.collide_with_bodies = false

	var hits: Array[Dictionary] = _house.get_world_2d().direct_space_state.intersect_point(query, 16)
	for hit: Dictionary in hits:
		if hit.get("collider") == area:
			return true
	return false

func _open_file_dialog() -> void:
	if _file_dialog == null:
		return
	_file_dialog.popup_centered_ratio(0.85)

func _on_file_selected(path: String) -> void:
	var image: Image = Image.new()
	var err: Error = image.load(path)
	if err != OK:
		_show_warning("Failed to load image: %s" % path)
		return

	_source_image = image
	_source_texture = ImageTexture.create_from_image(_source_image)
	_validate_image(_source_image)
	_open_crop_ui()

func _validate_image(image: Image) -> void:
	var width: int = image.get_width()
	var height: int = image.get_height()
	if height <= 0:
		_show_warning("Invalid image dimensions")
		return

	var ratio: float = float(width) / float(height)
	var ratio_5_delta: float = absf(ratio - 5.0) / 5.0
	var ratio_6_delta: float = absf(ratio - 6.0) / 6.0

	var warnings: PackedStringArray = PackedStringArray()
	if ratio_5_delta > RATIO_TOLERANCE and ratio_6_delta > RATIO_TOLERANCE:
		warnings.append("Image ratio is not close to 5:1 or 6:1 (allowed ±5%).")
	if width < 800:
		warnings.append("Image may appear blurry (width < 800px).")

	if warnings.is_empty():
		_warning_label.text = ""
	else:
		_warning_label.text = "\n".join(warnings)

func _show_warning(message: String) -> void:
	if _warning_label != null:
		_warning_label.text = message

func _open_crop_ui() -> void:
	if _crop_ui == null or _source_texture == null:
		return

	_crop_ui.visible = true
	_dragging_crop = false
	_crop_drag_started = false
	_crop_pan_x = 0.0
	_zoom_slider.value = 1.0
	_update_crop_frame_size()
	call_deferred("_after_crop_ui_shown")

func _close_crop_ui() -> void:
	if _crop_ui != null:
		_crop_ui.visible = false
	_dragging_crop = false
	_crop_drag_started = false

func _after_crop_ui_shown() -> void:
	_update_crop_frame_size()
	_recenter_crop_panel()
	_refresh_crop_preview()

func _update_crop_frame_size() -> void:
	if _crop_frame == null:
		return

	var ratio: float = 6.0
	if _active_ratio == SignRatio.RATIO_5_1:
		ratio = 5.0

	var max_width: float = minf(get_viewport().get_visible_rect().size.x * 0.82, 860.0)
	var frame_size: Vector2 = Vector2(max_width, max_width / ratio)
	_crop_frame.custom_minimum_size = frame_size
	_crop_frame.size = frame_size

func _recenter_crop_panel() -> void:
	if _crop_panel == null:
		return
	var panel_size: Vector2 = _crop_panel.get_combined_minimum_size()
	_crop_panel.offset_left = -panel_size.x * 0.5
	_crop_panel.offset_top = -panel_size.y * 0.5
	_crop_panel.offset_right = panel_size.x * 0.5
	_crop_panel.offset_bottom = panel_size.y * 0.5

func _refresh_crop_preview() -> void:
	if _source_texture == null or _crop_image == null or _crop_frame == null:
		return

	var frame_size: Vector2 = _crop_frame.size
	if frame_size.x <= 0.0 or frame_size.y <= 0.0:
		return

	var source_size: Vector2 = _source_texture.get_size()
	if source_size.x <= 0.0 or source_size.y <= 0.0:
		return

	_fit_scale = maxf(frame_size.x / source_size.x, frame_size.y / source_size.y)
	_apply_crop_transform()

func _apply_crop_transform() -> void:
	if _source_texture == null:
		return

	var frame_size: Vector2 = _crop_frame.size
	var source_size: Vector2 = _source_texture.get_size()
	var display_scale: float = _fit_scale * float(_zoom_slider.value)
	var display_size: Vector2 = source_size * display_scale

	var min_pan_x: float = frame_size.x - display_size.x
	var max_pan_x: float = 0.0
	var pos_x: float
	if display_size.x <= frame_size.x:
		pos_x = (frame_size.x - display_size.x) * 0.5
		_crop_pan_x = pos_x
	else:
		_crop_pan_x = clampf(_crop_pan_x, min_pan_x, max_pan_x)
		pos_x = _crop_pan_x

	var pos_y: float = (frame_size.y - display_size.y) * 0.5

	_crop_image.texture = _source_texture
	_crop_image.position = Vector2(pos_x, pos_y)
	_crop_image.size = display_size

func _handle_crop_input(event: InputEvent) -> bool:
	if _crop_ui == null or not _crop_ui.visible:
		return false

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if _crop_frame.get_global_rect().has_point(event.position):
				_dragging_crop = true
				_crop_drag_started = true
				return true
		else:
			var consumed: bool = _dragging_crop or _crop_drag_started
			_dragging_crop = false
			_crop_drag_started = false
			return consumed

	if event is InputEventMouseMotion and _dragging_crop:
		_crop_pan_x += event.relative.x
		_apply_crop_transform()
		return true

	if event is InputEventScreenTouch:
		if event.pressed and _crop_frame.get_global_rect().has_point(event.position):
			_dragging_crop = true
			_crop_drag_started = true
			return true
		if not event.pressed:
			var consumed_touch: bool = _dragging_crop or _crop_drag_started
			_dragging_crop = false
			_crop_drag_started = false
			return consumed_touch

	if event is InputEventScreenDrag and _dragging_crop:
		_crop_pan_x += event.relative.x
		_apply_crop_transform()
		return true

	return false

func _on_ratio_selected(index: int) -> void:
	var id: int = _ratio_option.get_item_id(index)
	if id == SignRatio.RATIO_5_1:
		_active_ratio = SignRatio.RATIO_5_1
	else:
		_active_ratio = SignRatio.RATIO_6_1
	_update_crop_frame_size()
	call_deferred("_refresh_crop_preview")

func _on_zoom_changed(_value: float) -> void:
	_apply_crop_transform()

func _on_cancel_pressed() -> void:
	_close_crop_ui()

func _on_confirm_pressed() -> void:
	var final_image: Image = _build_cropped_output()
	if final_image == null:
		return
	_apply_sign_texture(final_image)
	_close_crop_ui()

func _build_cropped_output() -> Image:
	if _source_image == null or _crop_image == null or _crop_frame == null:
		return null

	var display_scale: float = _fit_scale * float(_zoom_slider.value)
	if display_scale <= 0.0:
		return null

	var frame_size: Vector2 = _crop_frame.size
	var img_pos: Vector2 = _crop_image.position

	var src_x: float = -img_pos.x / display_scale
	var src_y: float = -img_pos.y / display_scale
	var src_w: float = frame_size.x / display_scale
	var src_h: float = frame_size.y / display_scale

	var max_x: int = _source_image.get_width() - 1
	var max_y: int = _source_image.get_height() - 1
	if max_x < 0 or max_y < 0:
		return null

	var ix: int = clampi(int(floor(src_x)), 0, max_x)
	var iy: int = clampi(int(floor(src_y)), 0, max_y)
	var iw: int = clampi(int(ceil(src_w)), 1, _source_image.get_width() - ix)
	var ih: int = clampi(int(ceil(src_h)), 1, _source_image.get_height() - iy)

	var region: Image = _source_image.get_region(Rect2i(ix, iy, iw, ih))
	var target_size: Vector2i = TARGET_SIZE_6_1
	if _active_ratio == SignRatio.RATIO_5_1:
		target_size = TARGET_SIZE_5_1

	region.resize(target_size.x, target_size.y, Image.INTERPOLATE_LANCZOS)
	return region

func _apply_sign_texture(image: Image) -> void:
	if _sign_display == null:
		return

	var tex: ImageTexture = ImageTexture.create_from_image(image)
	_sign_display.texture = tex
	_sign_display.position = Vector2.ZERO
	var target_w: float = _sign_frame_size.x + SIGN_BLEED_PX * 2.0
	var target_h: float = _sign_frame_size.y + SIGN_BLEED_PX * 2.0
	_sign_display.scale = Vector2(target_w / float(image.get_width()), target_h / float(image.get_height()))
	_sign_container.visible = true
