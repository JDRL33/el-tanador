shader_type spatial;
render_mode unshaded, cull_disabled;

// Stylized flowing stream (arroyo). A long PlaneMesh whose UV.x spans the
// width (banks at UV.x = 0 and 1) and whose UV.y runs along the current.

uniform float flow_speed = 0.25;
uniform float alpha = 0.93;
uniform vec4 deep_color : source_color = vec4(0.07, 0.28, 0.35, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.24, 0.58, 0.58, 1.0);
uniform vec4 sky_color : source_color = vec4(1.0, 0.8, 0.62, 1.0);
uniform vec4 foam_color : source_color = vec4(0.94, 0.97, 0.95, 1.0);
uniform float foam_width = 0.13;
uniform float wave_scale = 24.0;
uniform float wave_speed = 0.9;
uniform float sparkle = 0.6;
uniform float emission_energy = 0.2;

void fragment() {
	float x = UV.x;
	float v = UV.y;
	float across = x * 2.0 - 1.0;
	float edge = abs(across);
	float t = TIME * wave_speed;

	// Ripples elongated along the current and drifting downstream.
	float v1 = v * wave_scale - t * flow_speed * 2.6;
	float n1 = sin(x * 10.0 + sin(v1 * 1.3) * 1.7 + t * 0.5) * 0.5 + 0.5;
	float n2 = sin(v1 * 2.3 + x * 4.5 - t * 0.8) * 0.5 + 0.5;
	float n3 = sin(v1 * 5.1 + n1 * 3.2 + t * 1.1) * 0.5 + 0.5;
	float ripple = n1 * 0.4 + n2 * 0.35 + n3 * 0.25;

	// Deeper, cooler water in the middle; shallower and warmer at the banks.
	float depth = 1.0 - smoothstep(0.15, 1.0, edge);
	vec3 base = mix(shallow_color.rgb, deep_color.rgb, smoothstep(0.2, 0.95, depth * 0.78 + ripple * 0.3));

	// Warm sky sheen in drifting bands.
	float sheen = smoothstep(0.55, 0.95, ripple * 0.72 + (1.0 - depth) * 0.22 + v * 0.08);
	base = mix(base, sky_color.rgb, sheen * 0.26);

	// Foam streaks carried by the current.
	float streak = smoothstep(0.075, 0.0, abs(fract(v * wave_scale * 1.35 - t * flow_speed * 3.2 + n1 * 0.4) - 0.5)) * 0.11;
	base += vec3(0.82, 0.94, 0.96) * streak * (0.5 + depth * 0.5);

	// Sparkling glints.
	float sp = pow(max(0.0, n1 * n3 * 2.25 - 1.05), 2.0) * sparkle * 8.0;
	base += vec3(1.0, 0.96, 0.86) * sp;

	// Foam along both banks, broken up along the stream.
	float bank_noise = (sin(v * wave_scale * 2.7 + t * 0.9) * 0.5 + 0.5) * 0.045 + (n3 - 0.5) * 0.06;
	float foam = smoothstep(1.0 - foam_width - bank_noise, 1.0 - foam_width + 0.035, edge + bank_noise * 0.7);
	base = mix(base, foam_color.rgb, foam * 0.82);

	// Soft alpha at the stream ends and feathered banks.
	float end_fade = smoothstep(0.0, 0.07, v) * smoothstep(1.0, 0.93, v);
	float edge_alpha = 1.0 - smoothstep(0.95, 1.0, edge + bank_noise * 0.5);
	ALBEDO = base;
	ALPHA = clamp(alpha * end_fade * edge_alpha, 0.0, 1.0);
	EMISSION = base * emission_energy;
}
