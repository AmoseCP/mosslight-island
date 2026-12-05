shader_type spatial;
render_mode diffuse_burley;

uniform sampler2D soil : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 surface = texture(soil, world_pos.xz * 0.64).rgb;
	float grain = dot(surface, vec3(0.30, 0.59, 0.11));
	float canopy = sin(world_pos.x * 0.64 + world_pos.z * 0.58) * sin(world_pos.z * 0.8);
	ALBEDO = COLOR.rgb * (0.84 + 0.37 * grain + 0.065 * canopy);
	ROUGHNESS = 0.94;
}
