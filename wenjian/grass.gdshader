shader_type spatial;
render_mode cull_disabled;
varying float h;
void vertex() {
	h = UV.y;
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float s = sin(TIME * 1.6 + w.x * 1.7 + w.z * 1.3) * 0.5 + sin(TIME * 3.1 + w.x * 4.0) * 0.2;
	VERTEX.x += s * 0.05 * h * h;
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	ALBEDO = mix(vec3(0.018, 0.026, 0.012), vec3(0.115, 0.145, 0.055), h) * (0.7 + 0.6 * COLOR.r);
	ROUGHNESS = 0.9;
	BACKLIGHT = vec3(0.05, 0.07, 0.02);
}
