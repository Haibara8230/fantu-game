shader_type spatial;
render_mode diffuse_burley, cull_back;
// a flat white land under a finger of water. The sky lies in it, and so does the only shadow there is.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 salt : source_color = vec3(0.40, 0.47, 0.55);
uniform vec3 low : source_color = vec3(0.95, 0.80, 0.68);      // the sky near the horizon
uniform vec3 high : source_color = vec3(0.36, 0.52, 0.68);     // and overhead
uniform vec3 cloud : source_color = vec3(0.98, 0.95, 0.93);
uniform sampler2D glass : source_color, filter_linear, repeat_disable;         // what a camera under the water sees (see Mirror)
uniform float night = 0.0;
uniform vec3 lit = vec3(0.0, 0.0, -1.0);                          // x, z, radius: where it is still day
uniform vec4 steps[6];                                          // x, z, age, strength: where someone has just trodden
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	vec2 s = vec2(0.0);
	for (int i = 0; i < 6; i++) {
		vec2 d = p - steps[i].xy;
		float r = length(d) + 1e-3, w = r - steps[i].z * 1.15;
		s += d / r * sin(w * 26.0) * exp(-w * w * 26.0) * steps[i].w * exp(-steps[i].z * 1.3) * smoothstep(0.02, 0.2, r);
	}
	float e = 0.12;
	float c = texture(noise, p * 0.045 + TIME * 0.0016).r;
	vec2 g = vec2(c - texture(noise, (p + vec2(e, 0.0)) * 0.045 + TIME * 0.0016).r, c - texture(noise, (p + vec2(0.0, e)) * 0.045 + TIME * 0.0016).r);
	vec3 n = normalize(vec3(s.x * 0.16 + g.x * 0.5, 1.0, s.y * 0.16 + g.y * 0.5));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 r = reflect(-v, n);
	float dark = night * smoothstep(lit.z - 0.12, lit.z + 0.22, distance(p, lit.xy));
	// clouds hang on a plane far above
	vec2 q = (p + r.xz / max(r.y, 0.12) * 26.0) * 0.012 + vec2(TIME * 0.0011, 0.0);
	float cl = texture(noise, q).r * 0.62 + texture(noise, q * 2.7 + 0.3).r * 0.27 + texture(noise, q * 6.1).r * 0.11;
	float up = clamp(r.y, 0.0, 1.0);
	vec3 sky = mix(low, high, smoothstep(0.10, 0.80, up + (cl - 0.5) * 0.25));
	sky = mix(sky, mix(cloud, low, 0.35), smoothstep(0.47, 0.72, cl) * 0.85);
	float f = 0.40 + 0.55 * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 2.0);
	// people and stones, upside down
	vec4 m = texture(glass, vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + n.xz * vec2(0.55, -0.55) + (vec2(texture(noise, p * 0.9).r, texture(noise, p * 0.9 + 0.5).r) - 0.5) * 0.004);
	float far = 1.0 - smoothstep(26.0, 60.0, length(VERTEX));
	float seen = clamp(m.a, 0.0, 1.0) * far;
	// polygons of dried salt below the water
	float crust = texture(noise, p * 0.33).r * 0.5 + texture(noise, p * 1.4).r * 0.5;
	ALBEDO = salt * (0.86 + 0.28 * crust) * mix(1.0, 0.16, dark);
	// by night there are stars in it
	vec2 cell = floor(p * 2.6);
	float h = fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
	vec2 spot = vec2(fract(h * 57.3), fract(h * 91.7)) * 0.7 + 0.15;
	float star = step(0.80, h) * smoothstep(0.075, 0.0, distance(fract(p * 2.6 + n.xz * 1.5), spot)) * (0.55 + 0.45 * sin(TIME * (1.0 + 3.0 * fract(h * 13.0)) + h * 40.0));
	vec3 heavens = sky * f * 0.86 * mix(1.0, 0.075, dark) + vec3(0.75, 0.86, 1.0) * star * dark * 1.5;
	vec3 back = mix(heavens, m.rgb * mix(0.88, 0.60, dark), seen * 0.88);
	ALBEDO *= 1.0 - 0.72 * seen;
	EMISSION = back + vec3(1.0, 0.95, 0.85) * abs(s.x + s.y) * 0.05 * (1.0 - dark);
	ROUGHNESS = 0.10;
	SPECULAR = 0.55;
}
