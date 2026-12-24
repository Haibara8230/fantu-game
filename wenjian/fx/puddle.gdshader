shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley;
// Standing rain water on a road: soaked mud round a ragged edge, then water with the place upside down in it (see Mirror),
// broken by the rings of falling drops.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D glass : source_color, filter_linear, repeat_disable;
uniform float clear = 0.0;
uniform vec3 mud : source_color = vec3(0.070, 0.058, 0.044);
uniform vec3 sky : source_color = vec3(0.66, 0.74, 0.82);
uniform float rain = 1.0;
uniform float dim = 1.0;
uniform float vivid = 1.0;     // how much of its colour a thing keeps in the water
varying vec3 wp;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
// slope of the rings that fall in the cells of one grid
vec2 rings(vec2 p, float speed) {
	vec2 c = floor(p);
	float k = floor(TIME * speed + hash(c) * 7.0), u = fract(TIME * speed + hash(c) * 7.0);
	vec2 o = c + 0.3 + 0.4 * vec2(hash(c + k * 1.7), hash(c + k * 2.3 + 5.0));
	vec2 d = p - o;
	float r = length(d) + 1e-4, w = r - u * 0.34;
	return d / r * sin(w * 70.0) * exp(-w * w * 500.0) * (1.0 - u);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float n = texture(noise, wp.xz * 0.13).r * 0.62 + texture(noise, wp.xz * 0.55).r * 0.28 + texture(noise, wp.xz * 2.1).r * 0.10;
	float h = 1.0 - length(q) - (n - 0.34) * 1.7;                          // how deep
	h = min(h, (1.0 - max(abs(q.x), abs(q.y))) * 4.0 - 0.1);
	float soaked = smoothstep(-0.10, 0.10, h), water = smoothstep(0.09, 0.15, h);
	vec2 s = (rings(wp.xz * 3.1, 1.7) + rings(wp.xz * 4.3 + 7.7, 2.1)) * rain;
	s += (vec2(texture(noise, wp.xz * 0.8 + TIME * 0.05).r, texture(noise, wp.zx * 0.8 - TIME * 0.04).r) - 0.45) * 0.05;
	vec3 nn = normalize(vec3(s.x * 0.55, 1.0, s.y * 0.55));
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	float f = 0.24 + 0.76 * pow(1.0 - clamp(dot(nn, v), 0.0, 1.0), 2.4);
	vec3 up = sky * (0.62 + 0.5 * texture(noise, wp.xz * 0.045 + vec2(TIME * 0.004, 0.0)).r) * dim;
	vec4 m = texture(glass, vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + s * vec2(0.022, -0.05)) * clear;
	vec3 seen = mix(vec3(dot(m.rgb, vec3(0.3, 0.6, 0.1))), m.rgb, vivid);
	up = mix(up, seen * 1.25 + up * (1.0 - vivid), clamp(m.a, 0.0, 1.0) * 0.92);
	NORMAL = normalize((VIEW_MATRIX * vec4(mix(vec3(0.0, 1.0, 0.0), nn, water), 0.0)).xyz);
	ALBEDO = mud * mix(1.0, 0.55, water);
	EMISSION = up * f * water;
	ROUGHNESS = mix(0.42, 0.05, water);
	SPECULAR = mix(0.4, 0.7, water);
	ALPHA = mix(soaked * 0.55, 0.94, water);
}
