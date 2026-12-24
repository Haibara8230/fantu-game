shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, cull_back, depth_draw_never, shadows_disabled;
uniform sampler2D noise : repeat_enable;
uniform vec3 tint : source_color = vec3(1.0, 0.07, 0.04);
uniform vec3 heart : source_color = vec3(1.0, 0.72, 0.45);
uniform float cold = 0.0;
void fragment() {
	float f = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float n = texture(noise, UV * vec2(2.0, 1.0) + vec2(TIME * 0.9, TIME * 0.35)).r;
	ALBEDO = mix(tint, vec3(0.10, 0.42, 0.85), cold) * (pow(1.0 - f, 1.4) * 1.3 + n * 1.0) + mix(heart, vec3(0.75, 0.92, 1.0), cold) * pow(f, 4.0) * 1.6 * (0.6 + n);
}
