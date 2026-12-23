shader_type canvas_item;

uniform float grain_amount : hint_range(0.0, 0.3) = 0.055;
uniform float vignette_strength : hint_range(0.0, 1.5) = 0.82;
uniform float danger_pulse : hint_range(0.0, 1.0) = 0.0;
uniform float chromatic_amount : hint_range(0.0, 0.01) = 0.002;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = UV;
	vec2 centered = uv - 0.5;
	float dist = length(centered * vec2(1.22, 1.0));
	float vig = smoothstep(0.28, 0.86, dist) * vignette_strength;

	// Subtle ordered dithering + fine cinema film grain (prevents fog banding on mobile)
	float t = floor(TIME * 20.0);
	float n = (hash12(uv * vec2(720.0, 405.0) + t) - 0.5) * 2.0;
	float grain_alpha = abs(n) * (grain_amount + danger_pulse * 0.06);

	// Subtle edge color tinting mimicking PC lens chromatic fringing + cold shadow grade
	vec3 edge_tint = vec3(
		0.02 + chromatic_amount * 22.0 * max(0.0, centered.x),
		0.028,
		0.032 + chromatic_amount * 26.0 * max(0.0, -centered.x)
	);
	vec3 base_col = mix(edge_tint, vec3(0.30, 0.04, 0.03), danger_pulse * smoothstep(0.26, 0.84, dist));
	float alpha = clamp(vig + grain_alpha + danger_pulse * 0.12 * (0.5 + 0.5 * sin(TIME * 7.5)), 0.0, 0.94);
	COLOR = vec4(base_col, alpha);
}
