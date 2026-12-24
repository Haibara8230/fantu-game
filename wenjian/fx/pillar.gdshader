shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// the last stroke gathering over him: a rope of light that twists downward; `part` is what is left of it
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.45, 0.55, 1.0);
uniform float part = 1.0;
uniform float hot = 0.0;
void fragment() {
	float edge = pow(clamp(abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0), 1.6);
	float a = texture(noise, vec2(UV.x * 2.0 + UV.y * 1.7, UV.y * 0.7 - TIME * 1.7)).r;
	float b = texture(noise, vec2(UV.x * 3.0 - UV.y * 2.3, UV.y * 1.1 - TIME * 2.6)).r;
	float v = smoothstep(0.42, 0.62, a) * 0.6 + (1.0 - smoothstep(0.0, 0.05, abs(b - 0.5))) * 1.5;
	float ends = smoothstep(0.0, 0.18, UV.y) * smoothstep(1.0, 0.86, UV.y);
	ALBEDO = mix(tint, vec3(1.0), 0.25 * v) * (0.16 + v) * edge * ends * (0.8 + 0.9 * hot);
}
