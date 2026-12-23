shader_type canvas_item;

uniform float grain_amount : hint_range(0.0, 0.3) = 0.055;
uniform float vignette_strength : hint_range(0.0, 1.5) = 0.72;
uniform float danger_pulse : hint_range(0.0, 1.0) = 0.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = UV;
	vec2 centered = uv - 0.5;
	float dist = length(centered * vec2(1.18, 1.0));
	float vig = smoothstep(0.32, 0.85, dist) * vignette_strength;

	float t = floor(TIME * 18.0);
	float n = (hash12(uv * vec2(640.0, 360.0) + t) - 0.5) * 2.0;
	float grain_alpha = abs(n) * (grain_amount + danger_pulse * 0.08);

	vec3 base_col = mix(vec3(0.02, 0.025, 0.022), vec3(0.32, 0.03, 0.025), danger_pulse * smoothstep(0.28, 0.82, dist));
	float alpha = clamp(vig + grain_alpha + danger_pulse * 0.14 * (0.5 + 0.5 * sin(TIME * 9.0)), 0.0, 0.92);
	COLOR = vec4(base_col, alpha);
}
