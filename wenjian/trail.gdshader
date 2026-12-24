shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() {
	float x = clamp(UV.x, 0.0, 1.0);
	float y = clamp(UV.y, 0.0, 1.0);
	float e = pow(y, 9.0) * (1.0 - pow(y, 60.0));
	float body = pow(y, 1.8) * (0.55 + 0.45 * sin(y * 46.0 + x * 5.0) * sin(y * 17.0));
	ALBEDO = (vec3(0.20, 0.62, 0.72) * body * 0.55 + vec3(0.65, 0.95, 1.0) * e * 1.7) * pow(x, 1.4) * COLOR.a;
}
