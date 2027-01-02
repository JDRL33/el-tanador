shader_type spatial;

// Stylized "painterly" lighting for characters and props: soft cel bands,
// warm key rim light, cool sky-side rim, crisp stylized speculars and optional
// woven stripe detail. Runs on the Compatibility renderer.

uniform vec4 albedo_color : source_color = vec4(0.8, 0.7, 0.58, 1.0);
uniform vec4 shadow_tint : source_color = vec4(0.42, 0.36, 0.58, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 0.74, 0.46, 1.0);
uniform float rim_strength = 0.35;
uniform float rim_power = 2.8;
uniform vec4 cool_rim_color : source_color = vec4(0.46, 0.62, 1.0, 1.0);
uniform float cool_rim_strength = 0.16;
uniform float specular_strength = 0.18;
uniform float shininess = 20.0;
uniform vec4 specular_color : source_color = vec4(1.0, 0.95, 0.85, 1.0);
uniform float band_softness = 0.07;
uniform float wrap = 0.3;
uniform float shadow_floor = 0.35;
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_strength = 0.0;
uniform float metallic_tint = 0.0;
uniform float diffuse_gain = 0.76;
uniform float rim_gain = 0.55;
uniform float specular_gain = 0.68;
uniform float sheen = 0.0;
uniform float pattern_strength = 0.0;
uniform float pattern_scale = 12.0;
uniform vec4 pattern_color : source_color = vec4(0.3, 0.25, 0.2, 1.0);
uniform float ambient_boost = 0.0;
uniform vec4 ambient_color : source_color = vec4(0.32, 0.38, 0.55, 1.0);


void fragment() {
	vec3 col = albedo_color.rgb;
	if (pattern_strength > 0.0001) {
		float f = abs(fract(UV.y * pattern_scale) - 0.5) * 2.0;
		float stripe = smoothstep(0.8, 0.94, f);
		col = mix(col, pattern_color.rgb, stripe * pattern_strength);
	}
	ALBEDO = col;
	ROUGHNESS = 0.82;
	METALLIC = metallic_tint;
	if (emission_strength > 0.0) {
		EMISSION = emission_color.rgb * emission_strength;
	}
}


void light() {
	float ndl = dot(NORMAL, LIGHT);
	float half_lambert = clamp((ndl + wrap) / (1.0 + wrap), 0.0, 1.0);

	// Three-band cel shading with soft edges.
	float band_low = smoothstep(0.22 - band_softness, 0.22 + band_softness, half_lambert);
	float band_high = smoothstep(0.68 - band_softness, 0.68 + band_softness, half_lambert);
	float band = shadow_floor + (1.0 - shadow_floor) * (band_low * 0.55 + band_high * 0.45);

	vec3 light = LIGHT_COLOR.rgb * ATTENUATION;
	DIFFUSE_LIGHT += light * mix(shadow_tint.rgb, vec3(1.0), band) * band * diffuse_gain;

	// Soft sky-side fill so shadowed volumes stay readable and colorful.
	DIFFUSE_LIGHT += ambient_color.rgb * band * band * ambient_boost * mix(shadow_tint.rgb, vec3(1.0), 0.55);

	// Crisp specular plate.
	vec3 half_vec = normalize(LIGHT + VIEW);
	float spec = pow(max(dot(NORMAL, half_vec), 0.0), shininess);
	float spec_band = smoothstep(0.42, 0.56, spec) * specular_strength;
	SPECULAR_LIGHT += light * spec_band * specular_color.rgb * specular_gain;

	// Painterly rim light: warmer where the key light reaches the silhouette.
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	float rim_side = clamp(ndl * 0.5 + 0.65, 0.0, 1.0);
	DIFFUSE_LIGHT += light * rim_color.rgb * rim * rim_strength * rim_side * rim_gain;

	// Cool counter-rim on the shadow side (reads like sky bounce).
	DIFFUSE_LIGHT += cool_rim_color.rgb * rim * (1.0 - rim_side) * cool_rim_strength * light;

	// Soft edge sheen for hair, wool and silk.
	if (sheen > 0.0001) {
		float sheen_band = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
		SPECULAR_LIGHT += light * sheen_band * sheen * 0.4;
	}
}
