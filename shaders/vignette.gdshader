shader_type canvas_item;

// Soft cinematic vignette drawn behind the HUD.

uniform vec4 vignette_color : source_color = vec4(0.035, 0.02, 0.035, 1.0);
uniform float strength = 0.42;
uniform float inner_radius = 0.42;
uniform float outer_radius = 0.98;

void fragment() {
	vec2 uv = (UV - 0.5) * vec2(1.12, 1.0);
	float d = length(uv) / 0.7071;
	float v = smoothstep(inner_radius, outer_radius, d);
	COLOR = vec4(vignette_color.rgb, v * strength);
}
