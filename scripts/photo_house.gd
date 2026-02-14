@tool
extends Node2D

@export var image_path: String = "res://assets/house.png"
@export var target_width: float = 560.0
@export var light_base_energy: float = 1.15

@onready var house_sprite: Sprite2D = $HouseSprite
@onready var warm_light: PointLight2D = $WarmLight

func _ready() -> void:
	randomize()
	_load_house_texture()
	set_process(not Engine.is_editor_hint())

func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	var flicker := 1.0 + sin(t * 1.9) * 0.06 + sin(t * 3.4 + 0.7) * 0.03
	warm_light.energy = light_base_energy * flicker

func _load_house_texture() -> void:
	var tex := load(image_path) as Texture2D
	if tex == null:
		tex = _load_first_house_image()
	if tex == null:
		push_warning("House image not found. Put a PNG/JPG/WebP image in res://assets/ (or set image_path).")
		return

	house_sprite.texture = tex
	var scale_factor := target_width / float(tex.get_width())
	house_sprite.scale = Vector2.ONE * scale_factor
	var scaled_height := float(tex.get_height()) * scale_factor
	house_sprite.position = Vector2(0.0, -scaled_height * 0.5)

func _load_first_house_image() -> Texture2D:
	var dir := DirAccess.open("res://assets")
	if dir == null:
		return null

	for file_name in dir.get_files():
		var lower := file_name.to_lower()
		if lower.ends_with(".png") or lower.ends_with(".jpg") or lower.ends_with(".jpeg") or lower.ends_with(".webp"):
			var tex := load("res://assets/%s" % file_name) as Texture2D
			if tex != null:
				return tex

	return null
