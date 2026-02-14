shader_type canvas_item;

uniform vec4 base_color : source_color = vec4(0.62, 0.57, 0.50, 1.0);
uniform vec4 speck_color : source_color = vec4(0.48, 0.44, 0.38, 1.0);
uniform float grain : hint_range(4.0, 120.0) = 62.0;
uniform float contrast : hint_range(0.0, 1.0) = 0.28;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 grid_uv = floor(UV * grain);
	float n = hash(grid_uv);
	float speck = smoothstep(0.5 - contrast, 0.5 + contrast, n);
	vec3 col = mix(base_color.rgb, speck_color.rgb, speck * 0.22);
	float vertical = 0.96 + UV.y * 0.08;
	COLOR = vec4(col * vertical, base_color.a);
}
