shader_type spatial;
render_mode blend_add, fog_disabled, unshaded, cull_back, depth_draw_always, shadows_disabled;
// a swordsman who lost here: only the light on his edges is left
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D cloth : source_color, filter_linear_mipmap;
uniform vec3 tint = vec3(1.0);
uniform vec3 ghost : source_color = vec3(0.55, 0.22, 0.95);
uniform float flash = 0.0;
uniform float gone = 0.0;
uniform float frost = 0.0;
uniform float grain = 0.0;
varying vec3 op;
void vertex() {
	op = VERTEX;
}
void fragment() {
	float n = texture(noise, vec2(op.x * 0.8 + op.z, op.y * 0.7 - TIME * 0.12)).r;
	float cut = gone * 1.3 - 0.15;
	if (gone > 0.001 && n < cut) { discard; }
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float feet = smoothstep(0.0, 0.55, op.y);
	float c = dot(texture(cloth, UV).rgb, vec3(0.4));
	ALBEDO = (ghost * (rim * 1.5 + 0.10 + c * 0.55 + n * 0.16) * mix(0.25, 1.0, feet) + vec3(0.8, 0.7, 1.0) * flash * (0.2 + rim) + vec3(0.2, 0.5, 0.7) * frost * rim) * tint;
}
