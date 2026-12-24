shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, cull_disabled, depth_draw_never, shadows_disabled;
// a whirl on the ground (turn above zero draws inward), or a quiet ring of light (turn = 0)
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 tint = vec3(0.35, 0.12, 0.60);
uniform vec3 edge = vec3(1.1, 0.8, 0.35);
uniform float turn = 1.0;
uniform float power = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) / 6.28318;
	float w = a + turn * (0.55 * log(max(r, 0.03)) + TIME * 0.55) + (1.0 - turn) * TIME * 0.03;
	float n = texture(noise, vec2(w * 3.0, r * 0.55 + TIME * (0.65 * turn + 0.05))).r;
	float m = texture(noise, vec2(w * 6.0 + 0.3, r * 1.3 + TIME * (1.1 * turn + 0.09))).r;
	float arms = smoothstep(0.50, 0.85, n * 0.65 + m * 0.45);
	float rim = 1.0 - smoothstep(0.80, 1.0, r);
	float body = mix(0.10 + 0.30 * m, arms * (0.35 + 0.65 * (1.0 - r)), turn) * rim;
	float lip = smoothstep(0.035, 0.0, abs(r - 0.93 - (n - 0.5) * 0.03)) * (0.45 + 0.7 * m);
	float eye = smoothstep(0.30, 0.0, r) * turn;
	ALBEDO = (tint * (body * 1.5 + eye) + edge * (lip * mix(1.0, 0.35, turn) + arms * arms * rim * 0.25 * turn)) * power;
}
