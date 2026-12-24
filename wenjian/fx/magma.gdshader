shader_type spatial;
render_mode unshaded, shadows_disabled;
// slow fire under a crust of ash, at the bottom of the pit
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float heat = 1.0;
void fragment() {
	vec2 p = UV * 1.1;
	float a = texture(noise, p + TIME * vec2(0.010, 0.006)).r;
	float b = texture(noise, p * 2.7 - TIME * vec2(0.012, -0.009) + a * 0.15).r;
	float vein = 1.0 - smoothstep(0.0, 0.16, abs(a * 0.6 + b * 0.4 - 0.5));
	float pulse = 0.8 + 0.2 * sin(TIME * 1.3);
	vec3 hot = mix(vec3(1.4, 0.18, 0.02), vec3(3.4, 1.5, 0.35), vein * vein);
	ALBEDO = vec3(0.016, 0.013, 0.013) + hot * (vein * 0.9 + 0.22 * b) * heat * pulse;
}
