shader_type spatial;
render_mode cull_back, diffuse_lambert_wrap;
// a standing person: weight shifts, chest breathes, hem follows late
uniform sampler2D cloth : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic;
uniform float low = 0.0;
uniform float tall = 1.0;
uniform float beat = 0.0;
uniform vec3 tint = vec3(1.0);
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
