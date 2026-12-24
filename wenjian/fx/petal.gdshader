shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, cull_disabled, depth_draw_never, shadows_disabled;
// one petal of the fire lotus: COLOR.r runs 0 at the root to 1 at the tip, COLOR.g is the distance from the middle line
uniform float power = 1.0;
uniform vec3 root = vec3(1.6, 0.75, 0.18);
uniform vec3 tip = vec3(1.0, 0.13, 0.03);
uniform vec3 rim = vec3(1.8, 0.80, 0.30);
void fragment() {
	float u = COLOR.r, w = COLOR.g;
	float side = smoothstep(0.62, 0.98, w);
	vec3 c = mix(root, tip, u);
	ALBEDO = (c * (0.20 + 0.35 * (1.0 - w)) + rim * side * (0.35 + 0.65 * u)) * power * (FRONT_FACING ? 1.0 : 0.6);
}
