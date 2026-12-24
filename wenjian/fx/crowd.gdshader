shader_type spatial;
render_mode cull_back, diffuse_lambert_wrap;
// people who have stood for a very long time. INSTANCE_CUSTOM: x = beat, y = how far gone to dust, z = how pale
uniform sampler2D cloth : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float low = 0.0;
uniform float tall = 1.0;
varying vec3 op;
varying float gone;
varying float faint;
void vertex() {
	float h = clamp((VERTEX.y - low) / tall, 0.0, 1.0);
	float t = TIME * 0.6 + INSTANCE_CUSTOM.x * 6.28;
	op = VERTEX / tall;
	gone = INSTANCE_CUSTOM.y;
	faint = INSTANCE_CUSTOM.z;
	VERTEX.x += sin(t) * 0.007 * h * h * tall;
	// what comes loose drifts up and away
	float n = fract(sin(dot(floor(op * 60.0), vec3(12.9, 78.2, 37.7))) * 43758.5);
	float k = smoothstep(n * 0.6, n * 0.6 + 0.4, gone * 1.2 - (1.0 - h) * 0.2);
	VERTEX += vec3(0.5 * k, 0.55 * k * k, 0.25 * k) * tall * (0.4 + n);
}
void fragment() {
	float n = texture(noise, op.xy * 1.7 + op.z).r * 0.6 + texture(noise, op.zy * 5.1).r * 0.4;
	if (gone > 0.001 && n < gone * 1.25 - 0.12) { discard; }
	vec3 c = texture(cloth, UV).rgb;
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, vec3(l) * vec3(0.92, 0.97, 1.05), 0.25 + 0.5 * faint);
	ALBEDO = c * 0.92;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	EMISSION = vec3(0.70, 0.80, 0.95) * rim * 0.22 + (gone > 0.001 ? vec3(1.0, 0.86, 0.62) * smoothstep(0.10, 0.0, n - gone * 1.25 + 0.12) * 1.6 : vec3(0.0));
}
