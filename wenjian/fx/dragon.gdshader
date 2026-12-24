shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, cull_disabled, depth_draw_never, shadows_disabled;
// the dragon's body: UV.x runs along it in metres, UV.y across. COLOR.a thins it toward the tail
uniform float power = 1.0;
void fragment() {
	float w = abs(UV.y * 2.0 - 1.0);
	vec2 p = vec2(UV.x * 5.5, UV.y * 4.0);
	p.x += 0.5 * mod(floor(p.y), 2.0);
	vec2 f = vec2(fract(p.x), fract(p.y) - 0.5);
	float scale_ = smoothstep(0.10, 0.0, abs(length(vec2(f.x, f.y * 1.1)) - 0.52));
	float round_ = sqrt(max(0.0, 1.0 - w * w));
	float rim = smoothstep(0.70, 0.95, w) * (1.0 - smoothstep(0.95, 1.0, w));
	float spine = smoothstep(0.10, 0.0, abs(UV.y - 0.5)) * (0.5 + 0.5 * step(0.35, fract(UV.x * 3.0)));
	ALBEDO = (vec3(0.03, 0.30, 0.34) * round_ * 0.9 + vec3(0.10, 0.75, 0.70) * scale_ * round_ * 0.8 + vec3(0.65, 1.2, 1.1) * rim + vec3(0.8, 1.2, 0.9) * spine * 0.7) * COLOR.a * power;
}
