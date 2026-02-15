shader_type canvas_item;

uniform float sway_strength : hint_range(0.0, 16.0) = 5.0;
uniform float sway_speed : hint_range(0.0, 4.0) = 1.05;
uniform float sway_frequency : hint_range(0.0, 12.0) = 6.0;
uniform float phase : hint_range(0.0, 6.28318) = 0.0;
uniform float trunk_lock : hint_range(0.0, 1.0) = 0.2;
uniform float flutter_strength : hint_range(0.0, 4.0) = 0.6;

void vertex() {
	float top_influence = pow(clamp(1.0 - UV.y, 0.0, 1.0), 1.35);
	float trunk_mask = smoothstep(trunk_lock, 1.0, top_influence);
	float wave = sin(TIME * sway_speed + UV.y * sway_frequency + phase);
	float flutter = sin(TIME * (sway_speed * 1.9) + UV.x * 9.0 + phase * 1.7);
	VERTEX.x += (wave * sway_strength + flutter * flutter_strength) * trunk_mask;
}

void fragment() {
	COLOR = texture(TEXTURE, UV) * COLOR;
}
