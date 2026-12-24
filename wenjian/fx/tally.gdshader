shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
// tallies scratched into burnt brick; here and there fire shows through them, and the glow wanders
uniform sampler2D marks : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float lit = 1.0;
void fragment() {
	float m = texture(marks, UV).r;
	float w = smoothstep(0.56, 0.70, texture(noise, UV * 0.9 + vec2(TIME * 0.013, TIME * 0.008)).r);
	ALBEDO = vec3(0.62, 0.55, 0.50);
	ROUGHNESS = 0.9;
	EMISSION = vec3(1.5, 0.42, 0.08) * w * lit;
	ALPHA = m * (0.62 + 0.38 * w) * smoothstep(0.02, 0.12, UV.y + 0.6);
}
