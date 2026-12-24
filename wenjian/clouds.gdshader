shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// The cloud sea: one flat sheet whose pixels walk down into a heightfield, so the billows have sides.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform float thick = 4.6;
uniform float open = 0.0;                       // 1: no terrace stands in the middle, the billows go everywhere
uniform vec2 drift = vec2(0.0034, 0.0012);
uniform vec3 lit : source_color = vec3(0.50, 0.555, 0.63);
uniform vec3 mid : source_color = vec3(0.115, 0.145, 0.195);
uniform vec3 shade : source_color = vec3(0.045, 0.058, 0.080);
uniform vec3 to_moon = vec3(-0.70, 0.68, -0.20);
varying vec3 wp;

float puff(vec2 p, float lod) {
	vec2 q = p * 0.0165 + TIME * drift;
	float w = textureLod(noise, q * 0.5 + 0.3, lod).r;
	float n = textureLod(noise, q + w * 0.05, lod).r * 0.76 + textureLod(noise, q * 2.9 - TIME * drift * 0.8 + w * 0.06, lod).r * 0.18 + textureLod(noise, q * 8.1 + TIME * drift, lod).r * 0.06;
	n = smoothstep(0.16, 0.80, n);
	float d = max(abs(p.x + p.y), abs(p.x - p.y)) * 0.7071;
	return n * mix(mix(0.42, 1.0, smoothstep(5.6, 9.5, d)), 1.0, open);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 v = normalize(wp - eye);
	vec3 s = v / -v.y;                              // one metre down per unit
	const int N = 64;
	float t = 0.0;
	float left = 1.0;                               // light still getting through
	float mean = 0.0;
	float tall = 0.0;
	for (int i = 0; i < N; i++) {
		vec3 q = wp + s * t;
		float hq = puff(q.xz, 0.0);
		float under = hq * thick - (thick - t);   // metres below the top of the cloud
		float st = under < 0.0 ? max(-under * 0.22, 0.05) : 0.075;
		if (under > 0.0) {
			float a = 1.0 - exp(-st * min(under * 9.0, 5.0));
			mean += left * a * t;
			tall += left * a * hq;
			left *= 1.0 - a;
			if (left < 0.04) { break; }
		}
		t += st;
		if (t > thick) { break; }
	}
	mean = (mean + left * min(t, thick));
	vec3 p = wp + s * mean;
	float h = tall + left * puff(p.xz, 0.0);
	float e = 0.7;
	vec3 n = normalize(vec3((puff(p.xz - vec2(e, 0.0), 1.0) - puff(p.xz + vec2(e, 0.0), 1.0)) * thick, e * 2.0, (puff(p.xz - vec2(0.0, e), 1.0) - puff(p.xz + vec2(0.0, e), 1.0)) * thick));
	vec3 m = normalize(to_moon);
	float sun = clamp(dot(n, m) * 0.75 + 0.25, 0.0, 1.0);
	float occ = clamp(1.0 - (puff(p.xz + m.xz * 1.6, 2.0) - h) * 2.6, 0.25, 1.0);
	float deep = smoothstep(0.20, 0.95, h);
	vec3 c = mix(shade, mid, deep);
	c = mix(c, lit, sun * sun * occ * deep * 0.85);
	float far = smoothstep(16.0, 60.0, length(p.xz));
	c = mix(c, mid * 0.8, far * 0.7);
	// melt into the rock instead of cutting it
	float dz = texture(depth_tex, SCREEN_UV).r;
	vec4 vp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, dz, 1.0);
	float behind = length(vp.xyz / vp.w) - length(p - eye);
	ALBEDO = c;
	ALPHA = smoothstep(0.0, 1.5, behind);
}
