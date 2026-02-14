shader_type canvas_item;

uniform vec4 warm_color : source_color = vec4(1.0, 0.68, 0.32, 1.0);
uniform float beam_softness : hint_range(0.5, 6.0) = 2.5;
uniform float flicker_strength : hint_range(0.0, 0.2) = 0.06;
uniform float seed : hint_range(0.0, 20.0) = 1.0;

void fragment() {
	vec2 uv = UV;
	float center_falloff = 1.0 - abs((uv.x - 0.5) * 2.0);
	center_falloff = pow(clamp(center_falloff, 0.0, 1.0), beam_softness);
	float vertical = smoothstep(1.0, 0.0, uv.y);
	float noise = sin((TIME * 1.7) + seed) * 0.5 + sin((TIME * 2.3) + seed * 1.8) * 0.25;
	float flicker = 1.0 + noise * flicker_strength;
	vec3 col = warm_color.rgb * (0.55 + center_falloff * 0.45) * vertical * flicker;
	COLOR = vec4(col, 1.0);
}
