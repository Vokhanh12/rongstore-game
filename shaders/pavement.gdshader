shader_type canvas_item;

uniform vec4 base_color : source_color = vec4(0.12, 0.11, 0.10, 1.0);
uniform vec4 wet_color : source_color = vec4(0.26, 0.21, 0.16, 1.0);
uniform vec4 line_color : source_color = vec4(0.08, 0.07, 0.06, 1.0);
uniform float tile_x = 16.0;
uniform float tile_y = 5.5;
uniform float line_w : hint_range(0.002, 0.08) = 0.02;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(91.31, 217.72))) * 15731.73);
}

void fragment() {
	vec2 g = UV * vec2(tile_x, tile_y);
	vec2 f = fract(g);
	vec2 id = floor(g);
	float line_h = smoothstep(line_w, 0.0, min(f.y, 1.0 - f.y));
	float line_v = smoothstep(line_w, 0.0, min(f.x, 1.0 - f.x));
	float grout = max(line_h, line_v);

	float n = hash(id);
	vec3 tile_col = mix(base_color.rgb, wet_color.rgb, n * 0.45);
	float sheen = smoothstep(0.15, 1.0, UV.y) * 0.32;
	tile_col += vec3(sheen);
	vec3 col = mix(tile_col, line_color.rgb, grout * 0.8);
	COLOR = vec4(col, 1.0);
}
