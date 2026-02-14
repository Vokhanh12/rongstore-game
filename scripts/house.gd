extends Node2D

@onready var windows_root: Node = $Windows
@onready var warm_light: PointLight2D = $WarmLight

var _window_materials: Array[ShaderMaterial] = []

func _ready() -> void:
	randomize()
	_prepare_window_materials()
	_randomize_tree_phase()

func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	var flicker := 1.0 + sin(t * 1.7) * 0.035 + sin(t * 2.6 + 1.1) * 0.02
	warm_light.energy = 0.95 * flicker
	for mat in _window_materials:
		mat.set_shader_parameter("flicker_strength", 0.055 + sin(t * 0.7) * 0.01)

func _prepare_window_materials() -> void:
	_window_materials.clear()
	for child in windows_root.get_children():
		if child is ColorRect and child.material is ShaderMaterial:
			var unique_mat := (child.material as ShaderMaterial).duplicate() as ShaderMaterial
			unique_mat.set_shader_parameter("seed", randf() * 10.0)
			child.material = unique_mat
			_window_materials.append(unique_mat)

func _randomize_tree_phase() -> void:
	for tree in get_tree().get_nodes_in_group("tree_sway"):
		if tree is CanvasItem and tree.material is ShaderMaterial:
			var unique_mat := (tree.material as ShaderMaterial).duplicate() as ShaderMaterial
			unique_mat.set_shader_parameter("phase", randf() * TAU)
			tree.material = unique_mat
