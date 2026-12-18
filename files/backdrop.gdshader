shader_type canvas_item;

uniform float warmth : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 low = vec3(0.055, 0.067, 0.086);
	vec3 high = mix(vec3(0.098, 0.125, 0.165), vec3(0.16, 0.11, 0.09), warmth);
	vec3 col = mix(high, low, smoothstep(0.0, 1.0, uv.y));
	float edge = distance(uv, vec2(0.5)) * 1.25;
	col *= 1.0 - smoothstep(0.35, 0.95, edge) * 0.55;   // vignette
	COLOR = vec4(col, 1.0);
}
