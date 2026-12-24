shader_type spatial;
render_mode cull_back, diffuse_burley;
// snow over stone. COLOR.r = how far swept or trodden, COLOR.g = in the lee, darker
#include "res://fx/pave.gdshaderinc"
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D pave : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pave_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float tile = 3.6;
uniform vec3 snow : source_color = vec3(0.86, 0.90, 0.95);
uniform vec3 wet = vec3(0.42, 0.45, 0.48);
uniform vec3 crag : source_color = vec3(0.62, 0.64, 0.68);     // colour of that bare rock
uniform float meadow = 0.0;                     // 1: short grass instead of snow
uniform float mud = 0.0;                        // 1: where people walk there is wet earth, not stone
uniform float track = 0.0;                      // 1: paving down the middle of that wet earth, where COLOR.b says so
uniform sampler2D cut : source_color, repeat_enable, filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D cut_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float own_cut = 0.0;                    // 1: steep ground has its own stone, not the paving
uniform sampler2D seal : source_color, filter_linear_mipmap_anisotropic, hint_default_white;      // one great figure laid into the paving
uniform sampler2D seal_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 seal_at = vec3(0.0);               // its middle (x, z) and half its side; 0: none
uniform float ember = 0.0;                      // fire showing through cracks, where COLOR.b says so
uniform float combed = 0.0;                     // 1: ridges left by the wind
uniform sampler2D soil : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D soil_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D turf : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D turf_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float real = 0.0;                       // 1: earth and grass have pictures of their own
uniform float dirt = 0.0;                       // 1: what is not paved is plain earth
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
	vec3 gn = normalize(cross(dFdx(wp), dFdy(wp)));         // of the face itself, not smoothed
	float aside = rocky * step(abs(gn.y), 0.74);
	// on a steep face everything is laid on from the side, or it would be drawn out into threads
	vec2 su = abs(gn.x) > abs(gn.z) ? wp.zy : wp.xy;
	vec2 uv = UV;
	if (aside > 0.5) { p = su; uv = su / tile; }
	float n = texture(noise, p * 0.13).r * 0.6 + texture(noise, p * 0.61).r * 0.4;
	vec3 st = textureGrad(pave, uv, dFdx(uv), dFdy(uv)).rgb;
	vec2 su2 = (wp.xz - seal_at.xy) / max(seal_at.z, 0.01) * 0.5 + 0.5;
	bool sealed = seal_at.z > 0.0 && max(abs(su2.x - 0.5), abs(su2.y - 0.5)) < 0.5;
	vec2 sx = dFdx(wp.xz) / max(seal_at.z, 0.01) * 0.5, sy = dFdy(wp.xz) / max(seal_at.z, 0.01) * 0.5;
	if (sealed) { st = textureGrad(seal, su2, sx, sy).rgb; }
	if (own_cut * aside > 0.5) { st = textureGrad(cut, su * 0.21, dFdx(su) * 0.21, dFdy(su) * 0.21).rgb; }
	// how much rock shows follows the rounded slope, and snow holds on in patches and runs down the cracks
	float hang = texture(noise, vec2(wp.x + wp.z, wp.y * 0.35) * 0.42).r;
	float steep = rocky * smoothstep(0.93, 0.70, normalize(wn).y + (n - 0.5) * 0.34 + (hang - 0.5) * 0.40);
	st *= mix(vec3(1.0), crag, steep);
	float st_rough = 0.42, st_water = 0.0;
	if (own > 0.5 && !sealed && aside < 0.5) { pave_stone(uv, p, noise, st, st_rough, st_water); }
	// snow stays longest in the joints and hollows of the stone
	float joint = own > 0.5 ? 1.0 - smoothstep(0.0, 0.30, texture(ids, uv).g) : 1.0 - smoothstep(0.10, 0.34, dot(st, vec3(0.33)));
	float bare = smoothstep(0.42, 0.60, COLOR.r + (n - 0.5) * 0.55 - joint * 0.16);
	bare = max(bare, steep);
	float slush = smoothstep(0.16, 0.44, COLOR.r + (n - 0.5) * 0.35) * (1.0 - bare);
	float e = 0.06;
	float c = h(p);
	vec3 sn = normalize(vec3((c - h(p + vec2(e, 0.0))) * 5.0, (c - h(p + vec2(0.0, e))) * 5.0, 1.0));
	vec3 pn = texture(pave_n, uv).rgb * 2.0 - 1.0;
	pn.y *= 1.0 - 2.0 * own;               // up in the picture is away from the camera here
	if (sealed) { pn = textureGrad(seal_n, su2, sx, sy).rgb * 2.0 - 1.0; }
	if (own_cut * aside > 0.5) { pn = textureGrad(cut_n, su * 0.21, dFdx(su) * 0.21, dFdy(su) * 0.21).rgb * 2.0 - 1.0; }
	pn = normalize(mix(pn, vec3(0.0, 0.0, 1.0), st_water * 0.9));
	// long low ridges where the wind has combed the snow
	float w0 = texture(noise, p * vec2(0.10, 0.42) + 0.3).r, w1 = texture(noise, (p + vec2(0.0, 0.10)) * vec2(0.10, 0.42) + 0.3).r;
	sn = normalize(sn + vec3(0.0, (w0 - w1) * 3.2 * combed, 0.0));
	// only the grain of the pictures is taken; the colours stay the scene's own
	vec2 ue = p / 2.7 + (texture(noise, p * 0.021).rg - 0.5) * 0.5, ug = p / 2.3 + (texture(noise, p * 0.027 + 0.4).rg - 0.5) * 0.5;
	vec3 earth = vec3(1.0), sward = vec3(1.0);
	if (real > 0.5 && meadow + dirt + mud > 0.01) {
		earth = texture(soil, ue).rgb / textureLod(soil, ue, 11.0).rgb;
		sward = texture(turf, ug).rgb / textureLod(turf, ug, 11.0).rgb;
		sward = mix(vec3(dot(sward, vec3(0.33))), sward, 0.8);
		float open_ = max(dirt, max(smoothstep(0.18, 0.46, COLOR.r + (n - 0.5) * 0.3) * (1.0 - mud), mud * smoothstep(0.10, 0.24, COLOR.r + (n - 0.5) * 0.22)));
		vec3 rn = mix(texture(turf_n, ug).rgb, texture(soil_n, ue).rgb, open_) * 2.0 - 1.0;
		sn = normalize(vec3(sn.xy * 0.5 + rn.xy * vec2(1.0, -1.0) * 1.3 * min(1.0, meadow + dirt + mud), 1.0));
	}
	vec3 nn = normalize(mix(sn, pn, max(bare, track * smoothstep(0.40, 0.58, COLOR.b + (n - 0.5) * 0.75 - joint * 0.25))));
	NORMAL_MAP = vec3(nn.x * 0.5 + 0.5, nn.y * 0.5 + 0.5, nn.z * 0.5 + 0.5);
	vec3 s = snow * (0.93 + 0.14 * c) * mix(1.0, 0.80 + 0.40 * w0, combed * 0.6) * mix(vec3(1.0), vec3(0.76, 0.80, 0.86), slush);
	s *= mix(vec3(1.0), earth, dirt);
	if (meadow > 0.5) {
		// lush in patches, dry and yellow in others, and a fine grain of blades that lean one way
		float big = texture(noise, p * 0.041 + 0.37).r;
		float mid = texture(noise, p * 0.17).r;
		float fine = texture(noise, vec2(p.x * 0.83 + p.y * 0.56, p.y * 0.38 - p.x * 0.26) * 1.27).r * 0.5 + texture(noise, vec2(p.x * 0.94 - p.y * 0.34, p.y * 0.41 + p.x * 0.15) * 3.13 + 0.2).r * 0.5;
		vec3 g = mix(snow * vec3(0.72, 0.92, 0.70), snow * vec3(1.30, 1.12, 0.86), smoothstep(0.36, 0.64, big * 0.6 + mid * 0.4));
		g *= mix(mix(0.62, 1.34, smoothstep(0.30, 0.70, fine)), 0.98, smoothstep(17.0, 30.0, length(VERTEX)));
		g *= mix(vec3(1.0), sward, 0.85);
		s = mix(g, vec3(0.17, 0.125, 0.08) * earth, smoothstep(0.18, 0.46, COLOR.r + (n - 0.5) * 0.3) * 0.75 * (1.0 - mud));     // trodden to earth beside the path
	}
	float soak = mud * smoothstep(0.10, 0.24, COLOR.r + (n - 0.5) * 0.22);
	float laid = track * smoothstep(0.40, 0.58, COLOR.b + (n - 0.5) * 0.75 - joint * 0.25);
	bare = mix(bare * (1.0 - mud), 1.0, laid);
	slush = mix(slush, soak, mud);
	s = mix(s, vec3(0.112, 0.078, 0.050) * (0.45 + 0.75 * texture(noise, p * vec2(0.23, 0.9)).r + 0.45 * texture(noise, p * vec2(1.7, 3.1) + 0.4).r) * mix(1.0, 0.66, smoothstep(0.26, 0.36, COLOR.r)) * earth, soak);
	ALBEDO = mix(s, st * wet * 1.7, bare) * mix(1.0, 0.72, COLOR.g);
	ROUGHNESS = mix(mix(0.88, 0.62 - 0.06 * mud, slush), mix(st_rough, 0.86, own_cut * aside), bare);
	SPECULAR = mix(0.28, 0.5, bare);
	float glow = 0.0;
	if (ember > 0.0) {
		vec2 q = p + (vec2(texture(noise, p * 0.23).r, texture(noise, p * 0.23 + 0.5).r) - 0.5) * 1.3;
		// distance to the crack in metres: value over slope, so that it is a line everywhere and never a pool
		float v0 = texture(noise, q * 0.071).r, v1 = texture(noise, q * 0.071 + vec2(0.006, 0.0)).r, v2 = texture(noise, q * 0.071 + vec2(0.0, 0.006)).r;
		float r = abs(v0 - 0.5) / max(length(vec2(v1 - v0, v2 - v0)) / 0.006 * 0.071, 0.05);
		float some = smoothstep(0.53, 0.68, texture(noise, p * 0.047 + 0.2).r) * COLOR.b * smoothstep(0.85, 0.6, abs(gn.x));
		float wide = 0.022 + 0.050 * texture(noise, p * 0.9).r;
		ALBEDO *= mix(1.0, 0.22, smoothstep(wide * 3.6, wide, r) * some);
		float beat = 0.62 + 0.38 * sin(TIME * 0.9 + texture(noise, p * 0.06).r * 17.0);
		glow = smoothstep(wide, wide * 0.25, r) * smoothstep(0.25, 0.7, some) * beat + 0.10 * smoothstep(wide * 5.0, 0.0, r) * some * beat;
	}
	// here and there a crystal faces the light
	vec2 g = floor(p * 46.0);
	float tw = step(0.9965, hash(g)) * step(0.55, fract(hash(g + 7.0) + dot(VIEW, vec3(1.7, 2.3, 0.9)) * 1.6));
	EMISSION = vec3(0.55, 0.70, 0.90) * tw * (1.0 - bare) * (1.0 - slush) * (1.0 - meadow) * 0.9 * (1.0 - smoothstep(18.0, 30.0, length(VERTEX))) * (1.0 - step(0.001, ember));
	EMISSION += vec3(2.6, 0.50, 0.06) * glow * ember;
}
