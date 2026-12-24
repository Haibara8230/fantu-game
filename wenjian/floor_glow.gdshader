shader_type spatial;
render_mode blend_add, fog_disabled, unshaded, depth_draw_never, shadows_disabled;
// the formation: light lives in the carved strokes and travels round the rings
uniform sampler2D mask : filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color = vec3(0.10, 0.62, 0.80);
uniform float power = 1.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float m = texture(mask, UV).r;
	float soft = textureLod(mask, UV, 3.6).r + textureLod(mask, UV, 5.0).r;
	float sweep = pow(0.5 + 0.5 * sin(a * 2.0 - TIME * 0.7 + r * 6.0), 3.0);
	float pulse = 0.72 + 0.28 * sin(TIME * 1.3 - r * 9.0);
	float k = (0.5 + 0.95 * sweep) * pulse;
	ALBEDO = (tint * (m * 1.7 + soft * 0.34) + vec3(0.45, 0.80, 0.90) * m * sweep * 0.45) * k * power;
}
