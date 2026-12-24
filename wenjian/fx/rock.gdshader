shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
// Loose rock. The model gives the shape and where it is light or dark; the grain of real stone is laid over it from three sides,
// moss (or snow) lies on whatever looks up, and the foot goes into the ground without a hard edge.
uniform sampler2D own : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap;
uniform float bumpy = 0.0;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D green : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.6);
uniform vec3 moss_tint : source_color = vec3(0.62, 0.72, 0.40);
uniform float size = 0.55;
uniform float moss = 0.0;
uniform float snow = 0.0;
uniform float foot = 0.0;      // height of the ground it stands on
uniform float wet = 0.0;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec3 n = normalize(wn);
	vec3 k = pow(abs(n), vec3(5.0));
	k /= k.x + k.y + k.z;
	vec3 p = wp * size;
	vec3 c = texture(grain, p.zy).rgb * k.x + texture(grain, p.xz).rgb * k.y + texture(grain, p.xy).rgb * k.z;
	vec2 a = texture(grain_n, p.zy).xy * 2.0 - 1.0, b = texture(grain_n, p.xz).xy * 2.0 - 1.0, d = texture(grain_n, p.xy).xy * 2.0 - 1.0;
	vec3 o = (vec3(0.0, a.y, a.x) * k.x + vec3(b.x, 0.0, b.y) * k.y + vec3(d.x, d.y, 0.0) * k.z) * 1.15;
	float l = dot(texture(own, UV).rgb, vec3(0.3, 0.6, 0.1));
	float big = texture(noise, wp.xz * 0.16 + wp.y * 0.11).r;
	vec3 al = c * tint * (0.62 + 1.7 * smoothstep(0.0, 0.42, l)) * (0.78 + 0.44 * big);
	float up = n.y + (big - 0.5) * 0.9 + (texture(noise, wp.xz * 0.9).r - 0.5) * 0.7;
	float patch_ = texture(noise, wp.xz * 0.42 + 0.3).r * 0.55 + texture(noise, wp.xz * 1.7).r * 0.30 + (0.5 - dot(c, vec3(0.333))) * 0.6;
	float m = smoothstep(0.30, 0.62, n.y) * smoothstep(0.62 - 0.42 * moss, 0.76 - 0.36 * moss, patch_) * step(0.01, moss);
	vec3 g = texture(green, wp.xz * 0.9).rgb * moss_tint;
	al = mix(al, g * (0.8 + 1.1 * dot(c, vec3(0.5))), m);
	float s = smoothstep(0.42, 0.66, up) * snow;
	al = mix(al, vec3(0.80, 0.86, 0.94), s);
	al *= mix(0.45, 1.0, smoothstep(-0.04, 0.16, wp.y - foot + (big - 0.5) * 0.2));
	vec3 w = normalize(n + o * (1.0 - 0.75 * max(m, s)));
	NORMAL = normalize((VIEW_MATRIX * vec4(w, 0.0)).xyz);
	NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), texture(bumps, UV).xyz, bumpy);
	NORMAL_MAP_DEPTH = 0.8;
	ALBEDO = al * (1.0 - 0.28 * wet);
	ROUGHNESS = mix(0.88, 0.34, wet * (1.0 - m));
	SPECULAR = 0.35;
}
