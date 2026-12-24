shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, cull_disabled, depth_draw_never, shadows_disabled;
// a flat beam of light, UV.y running from its source to its end
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 tint = vec3(0.13, 0.32, 0.66);
uniform vec3 core = vec3(0.55, 0.80, 1.0);
uniform float power = 0.0;
void fragment() {
	float open = mix(0.30, 1.0, smoothstep(0.0, 0.35, UV.y));
	float x = abs(UV.x - 0.5) * 2.0 / open;
	float n = texture(noise, vec2(UV.x * 0.7, UV.y * 1.2 - TIME * 1.9)).r;
	float m = texture(noise, vec2(UV.x * 1.9 + 0.4, UV.y * 0.5 - TIME * 1.1)).r;
	float body = smoothstep(1.0, 0.35, x) * (0.35 + 0.75 * n * m * 2.0);
	float mid = smoothstep(0.34, 0.0, x) * (0.65 + 0.5 * n);
	ALBEDO = (tint * body + core * mid * 0.55) * (1.0 - smoothstep(0.72, 1.0, UV.y + (n - 0.5) * 0.12)) * power;
}
