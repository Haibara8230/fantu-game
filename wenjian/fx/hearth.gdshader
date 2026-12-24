shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// what one sees through a small hole in a furnace: deep, bright low down, never the same twice
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
void fragment() {
	vec2 p = UV * vec2(0.55, 0.42);
	float a = texture(noise, p + vec2(0.02 * sin(TIME), TIME * 0.23)).r;
	float b = texture(noise, p * 2.3 + vec2(a * 0.12, TIME * 0.41)).r;
	float f = a * 0.6 + b * 0.4 + (UV.y - 0.55) * 0.55;
	vec2 e = abs(UV - 0.5) * 2.0;
	float dark = smoothstep(1.02, 0.45, max(e.x, e.y * 0.92));
	vec3 c = mix(vec3(0.30, 0.030, 0.008), vec3(2.2, 0.60, 0.10), smoothstep(0.32, 0.55, f));
	c = mix(c, vec3(4.2, 2.6, 1.0), smoothstep(0.56, 0.78, f));
	ALBEDO = c * mix(0.18, 1.0, dark);
}
