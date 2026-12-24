shader_type spatial;
// a white paper lantern with a candle in it: brightest low in the middle, darker over the bamboo hoops
uniform vec3 light = vec3(1.0, 0.8, 0.56);
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	float up = p.y / 0.18;
	float hoop = smoothstep(0.55, 1.0, abs(sin(p.y * 62.0)));
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float glow = mix(0.30, 1.25, pow(face, 1.6)) * (1.0 - 0.45 * smoothstep(-0.2, 1.0, up)) * (1.0 - 0.28 * hoop);
	ALBEDO = vec3(0.70, 0.64, 0.54);
	ROUGHNESS = 0.9;
	EMISSION = mix(light * light, light, pow(face, 2.0)) * glow * 0.95;
}
