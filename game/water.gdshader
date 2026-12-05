shader_type spatial;
render_mode unshaded;
uniform vec4 dusk_tint : source_color = vec4(0.11, 0.40, 0.39, 1.0);
varying vec2 world_xz;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float r = length(world_xz / vec2(9.75, 6.5));
	float ripples = sin(world_xz.y * 4.9 + sin(world_xz.x * 0.77 + TIME * 0.37) * 1.5 - TIME * 0.62);
	float lines = smoothstep(0.79, 1.0, ripples) * smoothstep(0.16, 0.85, sin(world_xz.x * 1.15 + world_xz.y * 0.31));
	float shallow = 1.0 - smoothstep(0.98, 1.65, r);
	vec3 water = mix(dusk_tint.rgb * 0.61, dusk_tint.rgb * 1.44, shallow);
	float shore = (1.0 - smoothstep(0.0, 0.035, abs(r - 1.035 - 0.014 * sin(world_xz.x * 1.8 - TIME)))) * 0.24;
	ALBEDO = water + (lines * 0.15 + shore) * vec3(0.62, 0.91, 0.77);
}
