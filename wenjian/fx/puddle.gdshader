shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley;
// standing rain water on a road: a ragged edge, the sky in it, rings where drops fall
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 mud : source_color = vec3(0.070, 0.058, 0.044);
uniform vec3 sky : source_color = vec3(0.66, 0.74, 0.82);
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
	float n = texture(noise, wp.xz * 0.21).r * 0.7 + texture(noise, wp.xz * 0.9).r * 0.3;
	float a = smoothstep(0.0, 0.34, 1.0 - length(q) - (n - 0.35) * 0.9);
	vec2 s = rings(wp.xz * 3.1, 1.7) + rings(wp.xz * 4.3 + 7.7, 2.1);
	vec3 nn = normalize(vec3(s.x * 0.55, 1.0, s.y * 0.55));
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	float f = 0.20 + 0.80 * pow(1.0 - clamp(dot(nn, v), 0.0, 1.0), 2.4);
	ALBEDO = mud;
	EMISSION = sky * f * (0.75 + 0.5 * n);
	ROUGHNESS = 0.05;
	SPECULAR = 0.7;
	ALPHA = a * 0.86;
}
