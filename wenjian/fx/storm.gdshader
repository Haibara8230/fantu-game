shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// 劫云 as it lies on the ground: a wheel of shadow with veins of light running in it
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float strength = 0.0;
uniform vec3 vein : source_color = vec3(0.35, 0.42, 1.0);
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p), a = atan(p.y, p.x);
	float turn = a + 2.6 * log(r + 0.06) + TIME * 0.22;
	vec2 q = vec2(cos(turn), sin(turn)) * r;
	float n = texture(noise, q * 0.9).r * 0.6 + texture(noise, q * 2.3 + 0.37).r * 0.4;
	float dark = smoothstep(0.30, 0.62, n) * smoothstep(1.0, 0.55, r) * smoothstep(0.05, 0.25, r);
	float v = 1.0 - smoothstep(0.0, 0.035, abs(texture(noise, q * 1.5 + 0.11).r - 0.48));
	v *= smoothstep(0.55, 0.9, texture(noise, vec2(a * 0.6, r * 1.4 - TIME * 0.35)).r + 0.25 * sin(TIME * 5.0 + r * 9.0)) * smoothstep(1.0, 0.5, r);
	ALBEDO = vein * v * 2.6;
	ALPHA = clamp(dark * 0.50 + v * 0.75, 0.0, 1.0) * strength;
}
