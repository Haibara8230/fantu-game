shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, cull_disabled, depth_draw_never, shadows_disabled;
// a blade made of light, drawn on a long quad. UV.y 0 = point, 1 = end of the tail
uniform vec3 tint : source_color = vec3(0.16, 0.72, 0.90);
uniform float tail = 1.0;
uniform float power = 1.0;
void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float y = UV.y;
	float blade_w = 0.20 * smoothstep(0.0, 0.10, y) * step(y, 0.42);
	float guard = step(abs(y - 0.435), 0.012) * step(x, 0.62);
	float grip = step(x, 0.10) * step(0.44, y) * step(y, 0.53);
	float core = (1.0 - smoothstep(blade_w * 0.55, blade_w + 0.02, x)) * step(0.001, blade_w);
	float halo = exp(-x * 5.0) * (1.0 - x) * smoothstep(0.0, 0.05, y) * (1.0 - smoothstep(0.35, 0.60, y)) * 0.8;
	float streak = exp(-x * 9.0) * (1.0 - x) * smoothstep(0.30, 0.5, y) * (1.0 - y) * 1.6 * tail;
	ALBEDO = (vec3(0.75, 1.0, 1.0) * (core * 1.5 + guard + grip * 0.7) + tint * (halo + streak)) * power;
}
