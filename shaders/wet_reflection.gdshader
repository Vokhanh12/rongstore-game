shader_type canvas_item;

uniform float fade_strength : hint_range(0.0, 1.0) = 0.75;
uniform float ripple_strength : hint_range(0.0, 0.08) = 0.02;
uniform vec4 tint : source_color = vec4(0.03, 0.08, 0.12, 1.0);

void fragment() {
	vec2 uv = UV;
	float grad = smoothstep(0.0, 1.0, uv.y);
	float ripple = sin((uv.x * 42.0) + (TIME * 2.2)) * ripple_strength * (1.0 - uv.y);
	float ripple2 = sin((uv.x * 19.0) - (TIME * 1.3)) * ripple_strength * 0.7 * (1.0 - uv.y);
	float alpha = clamp((grad * fade_strength) + ripple + ripple2, 0.0, 0.9);
	COLOR = vec4(tint.rgb, alpha);
}
