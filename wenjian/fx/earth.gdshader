shader_type spatial;
render_mode cull_back, diffuse_burley;
// forest floor; COLOR.r = how trodden, COLOR.g = dark under the trees
uniform sampler2D col : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 wp;
void vertex() {
	wp = VERTEX;
	UV = VERTEX.xz / 5.0;
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	vec2 w = UV + (texture(noise, wp.xz * 0.03).rg - 0.5) * 0.25;
	vec3 c = texture(col, w).rgb;
	float n = texture(noise, wp.xz * 0.21).r;
	float worn = smoothstep(0.30, 0.75, COLOR.r + (n - 0.5) * 0.7);
	float g = dot(c, vec3(0.35, 0.45, 0.2));
	vec3 dirt = vec3(0.118, 0.090, 0.060) * (0.45 + 3.6 * g);
	c = mix(c * vec3(0.80, 0.92, 0.80), dirt, worn * 0.74);
	ALBEDO = c * mix(1.0, 0.45, COLOR.g);
	NORMAL_MAP = texture(bumps, w).rgb;
	NORMAL_MAP_DEPTH = mix(1.2, 0.7, worn);
	ROUGHNESS = mix(0.92, 0.72, worn);
	SPECULAR = 0.35;
}
