shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, cull_disabled, depth_draw_never, shadows_disabled;
// a crescent of sword light, lying flat and flying point-forward (+Y of the quad)
uniform sampler2D streak : repeat_enable, filter_linear_mipmap;
uniform float life = 0.0;
uniform vec3 tint = vec3(0.08, 0.46, 0.62);
uniform vec3 edge_tint = vec3(0.6, 0.97, 1.0);
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	float r = length(p - vec2(0.0, -0.35));
	float a = atan(p.x, p.y + 0.35);
	float ends = 1.0 - smoothstep(0.75, 1.32, abs(a));
	float outer = 1.0 - smoothstep(0.93, 0.97, r);
	float in_r = mix(0.52, 0.86, smoothstep(0.0, 1.35, abs(a)));
	float body = smoothstep(in_r, 0.96, r) * outer;
	float s = texture(streak, vec2(a * 0.35, r * 1.4 - TIME * 1.6)).r;
	float tail = smoothstep(0.15, 0.95, r) * outer * smoothstep(0.45, 0.8, s) * 0.35;
	float edge = smoothstep(0.86, 0.94, r) * outer;
	float gone = smoothstep(life * 1.25 - 0.25, life * 1.25, s * 0.8 + 0.2 * r + 0.001);
	ALBEDO = (tint * (body * body * 1.6 + tail) + edge_tint * edge * 2.2) * ends * gone * (1.0 - life * life);
}
