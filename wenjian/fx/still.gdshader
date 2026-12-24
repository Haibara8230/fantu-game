shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
// water that does not freeze: black, still, with the moon in it. Rings where flakes land, thin ice along the rim.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(0.012, 0.030, 0.045);
uniform vec3 sky : source_color = vec3(0.055, 0.095, 0.165);
uniform vec3 moon : source_color = vec3(0.80, 0.90, 1.0);
uniform vec3 moon_at = vec3(-0.16, 0.45, -0.88);
uniform vec4 rim = vec4(0.5, -10.4, 9.6, 5.4);          // middle and half axes, in the ground's own space
uniform mat4 to_ground;
uniform sampler2D glass : source_color, filter_linear, repeat_disable;         // what a camera under the water sees (see Mirror)
uniform float clear = 0.0;                                                     // 1 where there is such a camera
varying vec3 wp;
varying vec2 gp;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 hash2(vec2 p) { return vec2(hash(p), hash(p + 19.7)); }
float shore(vec2 g) {
	return (length((g - rim.xy) / rim.zw) - 1.0) * 5.8 + 0.30 * sin(g.x * 1.1) + 0.18 * sin(g.x * 2.7 + 1.0);
}
float h(vec2 p) {
	return texture(noise, p * 0.16 + TIME * vec2(0.004, 0.002)).r * 0.6 + texture(noise, p * 0.47 - TIME * vec2(0.007, -0.004)).r * 0.4;
}
// slope of the rings left by flakes
vec2 rings(vec2 p) {
	vec2 o = vec2(0.0);
	for (int k = 0; k < 3; k++) {
		vec2 q = p * (0.55 + 0.21 * float(k)) + float(k) * 13.7;
		vec2 c = floor(q);
		float life = fract(TIME * 0.22 + hash(c + float(k) * 5.0));
		vec2 at = 0.3 + 0.4 * hash2(c + floor(TIME * 0.22 + hash(c + float(k) * 5.0)) * 3.1);
		vec2 d = fract(q) - at;
		float l = length(d);
		float r = life * 0.30;
		float w = sin((l - r) * 70.0) * smoothstep(0.075, 0.0, abs(l - r)) * (1.0 - life) * smoothstep(0.0, 0.08, life);
		o += d / max(l, 0.001) * w;
	}
	return o;
}
// distance to the edge between two plates, and which plate
vec3 plates(vec2 p) {
	vec2 c = floor(p), f = fract(p);
	float a = 9.0, b = 9.0;
	vec2 id = vec2(0.0);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		float d = length(g + hash2(c + g) - f);
		if (d < a) { b = a; a = d; id = c + g; } else if (d < b) { b = d; }
	}
	return vec3(b - a, id);
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	gp = (to_ground * vec4(wp, 1.0)).xz;
}
void fragment() {
	vec2 p = wp.xz;
	float e = 0.06;
	float c = h(p);
	vec2 sl = vec2(c - h(p + vec2(e, 0.0)), c - h(p + vec2(0.0, e))) * 0.55 + rings(p) * 0.055;
	float s = shore(gp);
	// ice: plates that thin out towards the middle
	vec3 v = plates(gp * vec2(0.85, 1.05) + 0.22 * vec2(sin(gp.y * 1.7), sin(gp.x * 1.3)));
	float keep = smoothstep(-0.9 - 1.9 * hash(v.yz), -0.55 - 1.7 * hash(v.yz), s);
	float crack = smoothstep(0.03, 0.085, v.x);
	float ice = keep * crack;
	float edge = keep * smoothstep(0.03, 0.06, v.x) * (1.0 - smoothstep(0.06, 0.17, v.x));
	vec3 n = normalize(vec3(sl.x, 1.0, sl.y));
	n = normalize(mix(n, vec3((c - 0.5) * 0.10, 1.0, 0.0), ice));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 view = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 r = reflect(-view, n);
	float f = 0.16 + 0.84 * pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 3.0);
	float cl = texture(noise, r.xz / max(r.y, 0.2) * 0.55 + TIME * 0.0015).r;
	float m = dot(r, normalize(moon_at));
	float disc = smoothstep(0.99925, 0.99965, m);
	float halo = pow(max(m, 0.0), 220.0) * 0.55 + pow(max(m, 0.0), 26.0) * 0.16;
	vec3 up = sky * (0.55 + 1.5 * smoothstep(0.35, 0.75, cl)) + moon * (disc * 2.6 + halo * (0.5 + 0.8 * cl));
	float fine = texture(noise, gp * 0.9).r;
	vec3 plate = mix(vec3(0.20, 0.30, 0.40), vec3(0.66, 0.76, 0.88), smoothstep(0.42, 0.62, fine + 0.22 * (s + 1.2) + 0.25 * (hash(v.yz) - 0.5)));
	ALBEDO = mix(deep, plate, ice * 0.86) + vec3(0.30, 0.38, 0.46) * edge * 0.5;
	vec4 g = texture(glass, vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + n.xz * vec2(0.08, -0.17)) * clear;
	up = mix(up * f, g.rgb * (0.45 + 0.55 * f), clamp(g.a, 0.0, 1.0) * 0.92);
	EMISSION = up * mix(1.0, 0.16, ice);
	ROUGHNESS = mix(0.06, 0.42, ice);
	SPECULAR = mix(0.6, 0.45, ice);
}
