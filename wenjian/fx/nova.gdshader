shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, cull_disabled, depth_draw_never, shadows_disabled;
// a ring of sword light running outward over the ground
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 tint = vec3(0.10, 0.55, 0.75);
uniform vec3 edge = vec3(0.7, 1.0, 1.1);
uniform float grow = 0.0;                       // 0..1, where the front is
uniform float fade = 1.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float n = texture(noise, vec2(a * 0.955 , r * 0.8 - TIME * 0.9)).r;
	float m = texture(noise, vec2(a * 2.546, r * 2.0 - TIME * 1.7)).r;
	float front = grow * 0.94 + (n - 0.5) * 0.05;
	float back = max(0.0, front - 0.10 - 0.42 * grow);
	float body = smoothstep(back, front, r) * (1.0 - smoothstep(front, front + 0.015, r));
	float lip = smoothstep(front - 0.05, front - 0.01, r) * (1.0 - smoothstep(front, front + 0.02, r));
	ALBEDO = (tint * body * body * (0.35 + 1.5 * m * m) * 1.25 + edge * lip * (0.35 + 0.85 * m)) * fade;
}
