shader_type canvas_item;
render_mode unshaded;

// Painted sunset over the Valley of Elah. Everything is procedural so the menu
// stays crisp at any resolution and adds no textures to the download.

uniform float aspect = 1.7777778;
uniform vec4 sky_top : source_color = vec4(0.055, 0.043, 0.110, 1.0);
uniform vec4 sky_mid : source_color = vec4(0.240, 0.090, 0.150, 1.0);
uniform vec4 horizon : source_color = vec4(0.950, 0.550, 0.290, 1.0);
uniform vec4 sun_color : source_color = vec4(1.000, 0.870, 0.650, 1.0);
uniform vec4 far_hills : source_color = vec4(0.340, 0.150, 0.190, 1.0);
uniform vec4 mid_hills : source_color = vec4(0.190, 0.080, 0.120, 1.0);
uniform vec4 near_dunes : source_color = vec4(0.075, 0.038, 0.055, 1.0);
uniform vec4 front_dune : source_color = vec4(0.035, 0.020, 0.030, 1.0);
uniform vec2 sun_position = vec2(0.585, 0.425);
uniform float sun_radius = 0.16;
uniform float dust_amount = 0.55;


float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}


float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}


float fbm(vec2 p) {
	float value = 0.0;
	float amp = 0.5;
	mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int i = 0; i < 4; i++) {
		value += amp * value_noise(p);
		p = rot * p * 2.03 + vec2(17.1, 9.7);
		amp *= 0.5;
	}
	return value;
}


void fragment() {
	vec2 uv = UV;
	vec2 centered = vec2((uv.x - 0.5) * aspect, uv.y - 0.5);
	float t = TIME * 0.02;

	// --- Sky gradient -------------------------------------------------------
	float h = clamp(uv.y / 0.78, 0.0, 1.0);
	vec3 col = mix(sky_top.rgb, sky_mid.rgb, smoothstep(0.0, 0.52, h));
	col = mix(col, horizon.rgb, smoothstep(0.38, 0.96, h));

	// Thin, warm cloud bands drifting slowly near the top.
	float clouds = fbm(vec2(uv.x * aspect * 1.6 + t, uv.y * 3.2 + 1.7));
	float cloud_mask = smoothstep(0.52, 0.80, clouds)
		* smoothstep(0.04, 0.26, uv.y)
		* (1.0 - smoothstep(0.45, 0.66, uv.y));
	col += vec3(0.95, 0.48, 0.34) * cloud_mask * 0.10;

	// --- Setting sun --------------------------------------------------------
	vec2 sun_uv = vec2(sun_position.x, sun_position.y);
	vec2 d = vec2((uv.x - sun_uv.x) * aspect, uv.y - sun_uv.y);
	float r = length(d);
	float glow = exp(-r * 4.0) * 0.48 + exp(-r * 9.0) * 0.36;
	col += mix(sun_color.rgb, horizon.rgb, 0.35) * glow * 0.72;

	float disc = 1.0 - smoothstep(sun_radius - 0.0025, sun_radius + 0.0025, r);
	float sun_core = 1.0 - smoothstep(0.0, sun_radius, r);
	vec3 sun_fill = mix(sun_color.rgb, vec3(1.0, 0.97, 0.90), sun_core * 0.35);
	col = mix(col, sun_fill, disc);

	// Warm band hugging the horizon behind the hills.
	float horizon_glow = exp(-abs(uv.y - 0.66) * 16.0);
	col += vec3(0.95, 0.48, 0.24) * horizon_glow
		* (0.16 + 0.14 * exp(-abs(uv.x - sun_uv.x) * 2.6));

	// --- Layered hills and dunes -------------------------------------------
	float x = uv.x;

	float far_line = 0.665 - 0.050 * fbm(vec2(x * 2.8 + 4.0, 1.3)) - 0.018 * sin(x * 9.0 + 1.2);
	float far_mask = smoothstep(far_line - 0.003, far_line + 0.003, uv.y);
	vec3 far_col = mix(far_hills.rgb, horizon.rgb, 0.30)
		* (0.92 + 0.12 * fbm(vec2(x * 9.0, uv.y * 7.0)));
	col = mix(col, far_col, far_mask);

	float mid_wave = 0.6 * fbm(vec2(x * 2.1 + 11.0, 7.4)) + 0.4 * sin(x * 4.2 + 2.3);
	float mid_line = 0.735 - 0.055 * mid_wave - 0.012 * sin(x * 13.0 + TIME * 0.05);
	float mid_mask = smoothstep(mid_line - 0.004, mid_line + 0.004, uv.y);
	vec3 mid_col = mix(mid_hills.rgb, far_col, 0.12)
		* (0.90 + 0.15 * fbm(vec2(x * 7.0 + 3.0, uv.y * 6.0 + 2.0)));
	col = mix(col, mid_col, mid_mask);

	float near_wave = 0.55 + 0.45 * sin(x * 3.2 - 0.8 + t * 0.3);
	float near_line = 0.835 - 0.040 * near_wave - 0.016 * fbm(vec2(x * 1.9 + 21.0, 3.7));
	float near_mask = smoothstep(near_line - 0.006, near_line + 0.006, uv.y);
	vec3 near_col = near_dunes.rgb * (0.90 + 0.22 * fbm(vec2(x * 5.0, uv.y * 9.0)));
	col = mix(col, near_col, near_mask);

	float front_line = 0.915 - 0.028 * sin(x * 2.4 + 0.4) - 0.012 * fbm(vec2(x * 3.4 + 8.0, 0.6));
	float front_mask = smoothstep(front_line - 0.004, front_line + 0.004, uv.y);
	float front_rim = smoothstep(front_line - 0.022, front_line, uv.y) * (1.0 - front_mask);
	col = mix(col, front_dune.rgb, front_mask);
	col += vec3(0.95, 0.52, 0.28) * front_rim * 0.22;

	// --- Warm dust motes drifting across the valley -------------------------
	vec2 dust_uv = vec2(uv.x * aspect, uv.y) * vec2(8.0, 5.0) + vec2(TIME * 0.035, -TIME * 0.02);
	vec2 dust_cell = floor(dust_uv);
	vec2 dust_f = fract(dust_uv) - 0.5;
	float dust_rand = hash21(dust_cell + 3.1);
	vec2 dust_offset = vec2(hash21(dust_cell + 7.7), hash21(dust_cell + 13.4)) - 0.5;
	float dust_d = length(dust_f - dust_offset * 0.55);
	float dust = (1.0 - smoothstep(0.0, 0.07, dust_d)) * step(0.72, dust_rand);
	dust *= smoothstep(0.25, 0.60, uv.y) * (1.0 - smoothstep(0.88, 0.96, uv.y));
	col += vec3(1.0, 0.76, 0.48) * dust * 0.30 * dust_amount;

	// --- Readability shading, vignette and grain ----------------------------
	float left_shade = 1.0 - smoothstep(0.02, 0.62, uv.x);
	col *= mix(1.0, 0.58, left_shade * 0.82);

	float bottom_shade = smoothstep(0.62, 1.0, uv.y);
	col *= mix(1.0, 0.72, bottom_shade);

	float vig = 1.0 - smoothstep(0.35, 1.25, length(centered));
	col *= mix(0.84, 1.0, vig);

	float grain = hash21(uv * vec2(1280.0, 720.0) + fract(TIME) * 113.0) - 0.5;
	col += grain * 0.022;

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
