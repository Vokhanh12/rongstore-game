shader_type canvas_item;

uniform float sway_strength : hint_range(0.0, 12.0) = 4.0;
uniform float sway_speed : hint_range(0.0, 4.0) = 1.2;
uniform float phase : hint_range(0.0, 6.28318) = 0.0;
uniform float desaturate : hint_range(0.0, 1.0) = 0.3;
uniform vec3 tint : source_color = vec3(0.10, 0.20, 0.16);

void vertex() {
	float influence = clamp((-VERTEX.y) / 420.0, 0.0, 1.0);
	float wave = sin((TIME * sway_speed) + (VERTEX.y * 0.02) + phase);
	VERTEX.x += wave * sway_strength * influence;
}

void fragment() {
	float gray = dot(tint, vec3(0.299, 0.587, 0.114));
	vec3 final_col = mix(tint, vec3(gray), desaturate);
	COLOR = vec4(final_col, 1.0);
}
