shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, cull_disabled, depth_draw_never, shadows_disabled;
// UV.x: 1 fresh, 0 gone.  UV.y: 0 at the guard, 1 past the point of the blade.
uniform vec3 tint = vec3(0.10, 0.50, 0.66);
uniform vec3 edge_tint = vec3(0.55, 0.95, 1.0);
uniform sampler2D streak : repeat_enable, filter_linear_mipmap;
void fragment() {
	float x = clamp(UV.x, 0.0, 1.0);
	float y = clamp(UV.y, 0.0, 1.0);
	float s = texture(streak, vec2(x * 0.55 + TIME * 0.4, y * 0.9)).r;
	float rim = smoothstep(0.80, 0.93, y) * (1.0 - smoothstep(0.95, 1.0, y));
	float body = pow(y, 1.5) * (1.0 - smoothstep(0.93, 1.0, y)) * smoothstep(1.0 - x - 0.15, 1.35 - x, s + 0.12);
	float front = pow(x, 5.0) * smoothstep(0.1, 0.5, y) * (1.0 - smoothstep(0.6, 1.0, y));
	ALBEDO = (tint * body * 1.5 + edge_tint * rim * 1.9 * (0.4 + s) + edge_tint * front) * pow(x, 1.2) * (1.0 - smoothstep(0.93, 1.0, x));
}
