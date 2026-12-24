shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
// a slow river at night: dark, glossy, with long smears of lamplight
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(0.085, 0.215, 0.235);
uniform vec3 sky : source_color = vec3(0.24, 0.28, 0.40);
uniform vec3 glow : source_color = vec3(0.85, 0.42, 0.22);
uniform vec2 flow = vec2(0.020, 0.004);
uniform float chop = 1.0;
uniform float rill = 0.0;                                                      // 1: a brook running down a slope; COLOR.r = how white
uniform sampler2D glass : source_color, filter_linear, repeat_disable;         // what a camera under the water sees (see Mirror)
uniform float clear = 0.0;                                                     // 1 where there is such a camera
varying vec3 wp;
float h(vec2 p) {
	return texture(noise, p * vec2(0.09, 0.17) + TIME * flow).r * 0.6
		+ texture(noise, p * vec2(0.23, 0.42) - TIME * flow * 1.7).r * 0.28
		+ texture(noise, p * vec2(0.71, 1.20) + TIME * flow * vec2(2.9, -3.0)).r * 0.12;
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	float e = 0.05;
	float c = h(p);
	vec3 n = normalize(vec3((c - h(p + vec2(e, 0.0))) * 1.5 * chop, 1.0, (c - h(p + vec2(0.0, e))) * 1.5 * chop));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	float f = 0.13 + 0.87 * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 3.0);   // seen from high up, so more sky than nature gives
	vec3 r = reflect(-v, n);
	float west = smoothstep(0.2, 0.95, dot(normalize(r.xz + vec2(1e-4)), normalize(vec2(-0.85, -0.52)))) * smoothstep(0.75, 0.2, r.y);
	ALBEDO = deep * (0.7 + 0.6 * c);
	EMISSION = mix(sky, glow, west) * f * 0.55 + sky * smoothstep(0.50, 0.72, c) * 0.10;
	vec4 m = texture(glass, vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + n.xz * vec2(0.10, -0.42)) * clear;
	EMISSION = mix(EMISSION, m.rgb * (0.42 + 0.58 * f), clamp(m.a, 0.0, 1.0) * 0.9);
	ROUGHNESS = 0.07;
	SPECULAR = 0.65;
	if (rill > 0.5) {
		float l = p.y - wp.y;                                                  // metres along the water, over a fall as well
		float s = texture(noise, vec2(p.x * 1.3 + c * 0.9, l * 0.34 - TIME * 0.30)).r * 0.45 + texture(noise, vec2(p.x * 3.1 + c, l * 0.90 - TIME * 0.62)).r * 0.55;
		float t = texture(noise, vec2(p.x * 1.05, l * 0.10 - TIME * 0.34)).r * 0.55 + texture(noise, vec2(p.x * 2.9 + 0.4, l * 0.22 - TIME * 0.52)).r * 0.45;      // threads
		float k = smoothstep(0.35, 0.9, COLOR.r);
		float w = mix(smoothstep(0.62 - 0.40 * COLOR.r, 0.95 - 0.38 * COLOR.r, s) * (0.10 + 0.72 * COLOR.r), smoothstep(0.30, 0.66, t) * 0.85 + 0.06, k);
		ALBEDO = mix(ALBEDO, mix(vec3(0.36, 0.47, 0.56), vec3(0.42, 0.52, 0.60) * (0.45 + 0.9 * t), k), w);
		EMISSION = mix(EMISSION, vec3(0.05, 0.085, 0.115), w);
		ROUGHNESS = mix(0.07, 0.7, w);
	}
	METALLIC = 0.0;
}
