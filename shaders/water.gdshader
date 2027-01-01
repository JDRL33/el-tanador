shader_type spatial;

// Stylized flowing brook water for the pasture and the Valley of Elah.

uniform vec4 deep_color : source_color = vec4(0.08, 0.32, 0.42, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.38, 0.78, 0.82, 1.0);
uniform vec4 foam_color : source_color = vec4(0.95, 0.98, 0.95, 1.0);
uniform float flow_speed = 0.22;
uniform float wave_scale = 6.0;
uniform float alpha = 0.9;


float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}


float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}


void fragment() {
	vec2 wobble = vec2(sin(TIME * 0.9 + UV.y * 9.0), cos(TIME * 0.7 + UV.x * 7.0)) * 0.035;
	vec2 flow_uv = UV * vec2(wave_scale, wave_scale * 2.2) + vec2(0.0, -TIME * flow_speed * 4.0) + wobble * wave_scale;
	float ripples = noise(flow_uv) * 0.65 + noise(flow_uv * 2.3 + 4.0) * 0.35;
	float foam = smoothstep(0.72, 0.86, ripples);
	float shallow = smoothstep(0.2, 0.85, UV.y) * 0.5 + smoothstep(0.35, 0.7, ripples) * 0.5;

	vec3 color = mix(deep_color.rgb, shallow_color.rgb, shallow);
	color = mix(color, foam_color.rgb, foam * 0.55);

	ALBEDO = color;
	ROUGHNESS = 0.18;
	METALLIC = 0.15;
	EMISSION = color * 0.18;
	ALPHA = mix(alpha, 1.0, foam);
}
