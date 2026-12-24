shader_type spatial;
render_mode cull_back, diffuse_burley;
// snow over stone. COLOR.r = how far swept or trodden, COLOR.g = in the lee, darker
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D pave : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pave_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float tile = 3.6;
uniform vec3 snow : source_color = vec3(0.86, 0.90, 0.95);
uniform vec3 wet = vec3(0.42, 0.45, 0.48);
uniform vec3 crag : source_color = vec3(0.62, 0.64, 0.68);     // colour of that bare rock
uniform float rocky = 0.0;                      // 1: steep ground is bare rock, painted from the side
varying vec3 wp;
varying vec3 wn;
float h(vec2 p) {
	return texture(noise, p * 0.055).r * 0.62 + texture(noise, p * 0.19).r * 0.26 + texture(noise, p * 0.83).r * 0.12;
}
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() {
	wp = VERTEX;
	wn = NORMAL;
	UV = VERTEX.xz / tile;
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	vec2 p = wp.xz;
	float n = texture(noise, p * 0.13).r * 0.6 + texture(noise, p * 0.61).r * 0.4;
	vec3 st = texture(pave, UV).rgb;
	float steep = rocky * smoothstep(0.80, 0.55, normalize(wn).y);
	vec3 side = mix(texture(pave, wp.xy / tile).rgb, texture(pave, wp.zy / tile).rgb, smoothstep(0.4, 0.7, abs(normalize(wn).x)));
	st = mix(st, side * crag, steep);
	// snow stays longest in the joints and hollows of the stone
	float joint = 1.0 - smoothstep(0.10, 0.34, dot(st, vec3(0.33)));
	float bare = smoothstep(0.42, 0.60, COLOR.r + (n - 0.5) * 0.55 - joint * 0.16);
	bare = max(bare, steep);
	float slush = smoothstep(0.16, 0.44, COLOR.r + (n - 0.5) * 0.35) * (1.0 - bare);
	float e = 0.06;
	float c = h(p);
	vec3 sn = normalize(vec3((c - h(p + vec2(e, 0.0))) * 5.0, (c - h(p + vec2(0.0, e))) * 5.0, 1.0));
	vec3 pn = texture(pave_n, UV).rgb * 2.0 - 1.0;
	vec3 nn = normalize(mix(sn, pn, bare));
	NORMAL_MAP = vec3(nn.x * 0.5 + 0.5, nn.y * 0.5 + 0.5, nn.z * 0.5 + 0.5);
	vec3 s = snow * (0.93 + 0.14 * c) * mix(vec3(1.0), vec3(0.76, 0.80, 0.86), slush);
	ALBEDO = mix(s, st * wet * 1.7, bare) * mix(1.0, 0.72, COLOR.g);
	ROUGHNESS = mix(mix(0.88, 0.62, slush), 0.42, bare);
	SPECULAR = mix(0.28, 0.5, bare);
	// here and there a crystal faces the light
	vec2 g = floor(p * 46.0);
	float tw = step(0.9965, hash(g)) * step(0.55, fract(hash(g + 7.0) + dot(VIEW, vec3(1.7, 2.3, 0.9)) * 1.6));
	EMISSION = vec3(0.55, 0.70, 0.90) * tw * (1.0 - bare) * (1.0 - slush) * 0.9 * (1.0 - smoothstep(18.0, 30.0, length(VERTEX)));
}
