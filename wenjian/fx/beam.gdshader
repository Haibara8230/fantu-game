shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D noise : repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float power = 0.0;
void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float n = texture(noise, vec2(UV.x * 0.5, UV.y * 0.6 + TIME * 0.35)).r;
	float core = smoothstep(0.22, 0.0, x) * 0.9 + smoothstep(1.0, 0.0, x) * 0.35 * (0.5 + n);
	ALBEDO = (tint * 1.3 + 0.25) * core * smoothstep(0.0, 0.75, UV.y) * power;
}
