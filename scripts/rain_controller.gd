extends Node

@export var use_particles: bool = true
@export_range(0.0, 1.0, 0.01) var rain_intensity: float = 0.74

var _particles: GPUParticles2D
var _fullscreen_rain: ColorRect

func setup(particles: GPUParticles2D, fullscreen_rain: ColorRect) -> void:
	_particles = particles
	_fullscreen_rain = fullscreen_rain
	_apply_mode()

func _ready() -> void:
	_apply_mode()

func _process(_delta: float) -> void:
	_update_particles()
	_update_fullscreen_shader()

func toggle_rain_mode() -> void:
	use_particles = not use_particles
	_apply_mode()

func set_intensity(value: float) -> void:
	rain_intensity = clamp(value, 0.0, 1.0)
	_update_particles()
	_update_fullscreen_shader()

func _apply_mode() -> void:
	if _particles:
		_particles.visible = use_particles
		_particles.emitting = use_particles
	if _fullscreen_rain:
		_fullscreen_rain.visible = not use_particles

func _update_particles() -> void:
	if not _particles:
		return
	_particles.amount = int(300 + rain_intensity * 640.0)
	_particles.lifetime = lerp(0.95, 1.45, rain_intensity)

func _update_fullscreen_shader() -> void:
	if not _fullscreen_rain:
		return
	var mat := _fullscreen_rain.material as ShaderMaterial
	if mat == null:
		return
	mat.set_shader_parameter("rain_density", 0.24 + rain_intensity * 0.48)
	mat.set_shader_parameter("rain_speed", 1.25 + rain_intensity * 1.55)
	mat.set_shader_parameter("line_length", 0.052 + rain_intensity * 0.050)
