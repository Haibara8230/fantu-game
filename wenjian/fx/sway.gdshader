shader_type spatial;
render_mode cull_back, diffuse_lambert_wrap;
// a standing person: weight shifts, chest breathes, hem follows late
uniform sampler2D cloth : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic;
uniform float low = 0.0;
uniform float tall = 1.0;
uniform float beat = 0.0;
uniform vec3 tint = vec3(1.0);
uniform vec2 mid = vec2(0.0);                   // where the body's axis stands, in the model's own x and z
uniform float turn = 0.0;                       // yaw that makes the model look along +z
uniform float walk = 0.0;                       // 0 stands, 1 walks
uniform float pace = 0.0;                       // where in the stride he is, radians
uniform float hip = 0.47;                       // height of the hips and of the shoulders, as a part of the whole
uniform float shoulder = 0.78;
uniform float arm = 0.115;                      // how far from the axis the arms begin
uniform float four = 0.0;                       // 1: an animal on four legs
uniform float paper = 0.0;                      // one of those who came back
void vertex() {
	float h = clamp((VERTEX.y - low) / tall, 0.0, 1.0);
	float t = TIME + beat;
	float up = h * h;
	VERTEX.x += (sin(t * 0.9) * 0.010 + sin(t * 0.37) * 0.008) * up * tall;
	VERTEX.z += sin(t * 0.63 + 1.0) * 0.007 * up * tall;
	float chest = exp(-pow((h - 0.72) / 0.10, 2.0));
	VERTEX += NORMAL * chest * (0.5 + 0.5 * sin(t * 1.7)) * 0.006 * tall;
	float hem = exp(-pow((h - 0.16) / 0.12, 2.0));
	VERTEX.x += sin(t * 1.5 + VERTEX.z * 9.0) * 0.006 * hem * tall;
	vec2 q = VERTEX.xz - mid;
	float co = cos(turn), si = sin(turn);
	q = vec2(co * q.x + si * q.y, co * q.y - si * q.x);
	NORMAL.xz = vec2(co * NORMAL.x + si * NORMAL.z, co * NORMAL.z - si * NORMAL.x);
	TANGENT.xz = vec2(co * TANGENT.x + si * TANGENT.z, co * TANGENT.z - si * TANGENT.x);
	if (walk > 0.001) {
		float x = q.x / tall;
		float side = smoothstep(-0.035, 0.035, x) * 2.0 - 1.0;
		if (four > 0.5) { side *= smoothstep(-0.05, 0.05, q.y / tall) * 2.0 - 1.0; }
		// thigh swings from the hip, the shin folds while the foot travels forward
		float leg = max(hip - h, 0.0);
		float a = side * sin(pace) * 0.46 * walk * smoothstep(0.0, 0.10, leg);
		float fold = max(side * cos(pace), 0.0) * 0.75 * walk;
		float knee = hip * 0.52;
		float shin = max(knee - h, 0.0);
		q.y += sin(a) * leg * tall - sin(fold) * shin * tall;
		VERTEX.y += ((1.0 - cos(a)) * leg + (1.0 - cos(fold)) * shin * 0.8 + fold * 0.02 * step(h, knee)) * tall;
		if (four < 0.5) {
			// arms go the other way
			float out_ = smoothstep(arm, arm + 0.045, abs(x)) * smoothstep(hip - 0.16, hip - 0.08, h) * step(h, shoulder);
			float b = -side * sin(pace) * 0.36 * walk * out_;
			q.y += sin(b) * (shoulder - h) * tall;
			VERTEX.y += (1.0 - cos(b)) * (shoulder - h) * tall;
			// the trunk leans into it and turns a little
			q.y += h * h * 0.045 * walk * tall;
			q.y += side * sin(pace) * -0.012 * walk * smoothstep(hip, shoulder, h) * tall;
		}
		VERTEX.y += (abs(cos(pace)) - 0.6) * 0.014 * walk * tall;
		q.x += cos(pace) * 0.008 * walk * smoothstep(0.0, hip, h) * tall;
	}
	VERTEX.xz = q;
}
void fragment() {
	vec3 c = texture(cloth, UV).rgb * tint;
	if (paper > 0.5) {
		float l = dot(c, vec3(0.30, 0.55, 0.15));
		float ink = smoothstep(0.02, 0.16, l);
		c = mix(vec3(0.05, 0.05, 0.06), vec3(0.80, 0.77, 0.70), ink) * mix(vec3(1.0), normalize(c + 0.08) * 1.5, 0.30);
		EMISSION = c * vec3(1.0, 0.62, 0.34) * 0.16;
	}
	ALBEDO = c;
	NORMAL_MAP = texture(bumps, UV).rgb;
	NORMAL_MAP_DEPTH = 0.8;
	ROUGHNESS = 0.82;
	SPECULAR = 0.3;
}
