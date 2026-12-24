shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// a footprint: a hollow the shape of a sole, bluer than the snow round it
void fragment() {
	vec2 u = UV * 2.0 - 1.0;
	float sole = smoothstep(1.0, 0.62, length(vec2(u.x * (1.25 + 0.25 * u.y), (u.y - 0.30) * 1.55)));
	float heel = smoothstep(1.0, 0.60, length(vec2(u.x * 1.6, (u.y + 0.58) * 2.5)));
	float a = max(sole, heel);
	float lip = smoothstep(0.0, 0.5, a) * (1.0 - smoothstep(0.5, 1.0, a)) * step(u.y, 0.2);
	ALBEDO = mix(vec3(1.0), vec3(0.36, 0.48, 0.68) - lip * 0.12, a * COLOR.a);
}
