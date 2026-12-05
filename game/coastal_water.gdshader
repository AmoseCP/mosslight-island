shader_type spatial;
render_mode unshaded;

uniform bool river = false;
varying vec2 world_point;

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = world_point;
	float tide = p.x - (8.0 + 3.7 * sin(p.y * 0.047) + 2.0 * cos(p.y * 0.105));
	float shallow = river ? 0.28 : 1.0 - smoothstep(0.0, 37.0, tide);
	float chop = sin(p.x * 1.1 + 0.48 * sin(p.y * 0.61 + TIME * 0.36) - TIME * 0.76);
	float glints = smoothstep(0.86, 1.0, chop) * smoothstep(0.24, 0.93, sin(p.y * 0.53 + p.x * 0.17));
	float incoming = mod(tide + TIME * 1.30 + 2.0, 7.0) - 3.5;
	float foam = (1.0 - smoothstep(0.14, 0.52, abs(incoming + sin(p.y * 0.31) * 0.48)))
		* (1.0 - smoothstep(0.3, 5.5, abs(tide)));
	float distance_to_camera = length((CAMERA_POSITION_WORLD.xz - p));
	vec3 sea = mix(vec3(0.09, 0.41, 0.62), vec3(0.20, 0.67, 0.69), shallow);
	if (river) {
		sea = mix(vec3(0.12, 0.41, 0.43), vec3(0.38, 0.71, 0.68), glints * 0.7);
	}
	sea += 0.16 * glints + (river ? 0.0 : foam * 0.44);
	ALBEDO = mix(sea, vec3(0.54, 0.76, 0.85), (1.0 - exp(-distance_to_camera * 0.003)) * 0.73);
}
