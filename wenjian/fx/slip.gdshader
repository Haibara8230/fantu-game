shader_type spatial;
render_mode cull_disabled;
// a paper charm hanging from a chain: yellow paper, a red mark, scorched at the lower end, moved by the wind
varying float id;
void vertex() {
	id = fract(float(INSTANCE_ID) * 0.618);
	float low = UV.y;
	float t = TIME * (1.8 + id) + id * 20.0;
	VERTEX.z += low * low * 0.11 * (0.7 + sin(t) + 0.4 * sin(t * 2.7));
	VERTEX.x += low * 0.02 * sin(t * 1.3);
}
void fragment() {
	vec2 u = vec2(UV.x - 0.5, UV.y);
	float burnt = 0.80 + 0.10 * sin(UV.x * 9.0 + id * 30.0) + 0.05 * sin(UV.x * 31.0) - 0.35 * step(0.6, id);
	if (UV.y > burnt) { discard; }
	float line = smoothstep(0.07, 0.03, abs(u.x + 0.10 * sin(u.y * 24.0 + id * 9.0))) * step(0.12, u.y) * step(u.y, 0.72);
	line = max(line, smoothstep(0.03, 0.015, abs(u.y - 0.12)) * step(abs(u.x), 0.32));
	vec3 c = mix(vec3(0.62, 0.43, 0.13), vec3(0.46, 0.02, 0.01), line);
	float edge = smoothstep(burnt - 0.13, burnt, UV.y);
	ALBEDO = c * mix(1.0, 0.06, edge);
	EMISSION = vec3(1.6, 0.35, 0.05) * smoothstep(burnt - 0.03, burnt, UV.y) * step(0.45, id);
	ROUGHNESS = 0.9;
}
