shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
// sprigs on a tree: cut out of a picture, lit as one round crown, never quite still. COLOR.rgb = shade, COLOR.a = 0 at the foot, 1 at the tip
uniform sampler2D sprigs : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tint = vec3(1.0);
uniform float keep = 0.38;                      // how much of the leaf is kept as it gets small
uniform float wind = 1.0;
uniform float snow = 0.0;                       // it lies on whatever looks up
uniform float ash = 0.0;                        // 1: hardly any colour left
instance uniform float thin = 0.0;              // he stands behind it
varying vec3 shade;
varying float top;
float dots(vec2 p) { return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715)))); }
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = 1.0 / length(MODEL_MATRIX[1].xyz);
	float gust = 0.55 + 0.45 * sin(TIME * 0.43 + w.x * 0.12 + w.z * 0.08);
	vec3 s = vec3(sin(TIME * 1.35 + w.x * 0.9 + w.y * 0.6), 0.35 * sin(TIME * 2.3 + w.z * 1.7 + w.x), cos(TIME * 1.12 + w.z * 0.8 + w.y * 0.4)) * 0.050;
	s += vec3(sin(TIME * 5.3 + w.y * 6.0 + w.x * 5.0), cos(TIME * 4.7 + w.z * 6.0), sin(TIME * 4.1 + w.x * 6.0)) * 0.012;
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * s) * wind * gust * (0.25 + 0.75 * COLOR.a);
	shade = COLOR.rgb * 1.3;
	top = normalize(mat3(MODEL_MATRIX) * NORMAL).y + 0.35 * sin(w.x * 3.1 + w.z * 2.3);
}
void fragment() {
	vec4 c = texture(sprigs, UV);
	// far off the cut edge must not eat the leaf
	vec2 q = UV * vec2(textureSize(sprigs, 0));
	float far = max(0.0, 0.5 * log2(max(dot(dFdx(q), dFdx(q)), dot(dFdy(q), dFdy(q)))));
	if (c.a * (1.0 + far * keep) < 0.45 || dots(FRAGCOORD.xy) < thin) { discard; }
	vec3 a = c.rgb * shade * tint;
	a = mix(a, vec3(0.84, 0.89, 0.95) * (0.62 + 0.5 * c.g) * min(shade.g * 1.15, 1.1), snow * smoothstep(0.42, 0.78, top + (c.g - 0.3) * 0.5));
	ALBEDO = mix(a, vec3(dot(a, vec3(0.33))) * vec3(0.9, 0.86, 0.84), ash);
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 0.001, 0.0, 0.0)).xyz + NORMAL);
	ROUGHNESS = 0.8;
	BACKLIGHT = ALBEDO * 0.32;
}
