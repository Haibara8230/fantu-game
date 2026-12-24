shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// vertex-coloured creature: flashes when struck, and burns away from the edges when it dies
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 tint = vec3(1.0);
uniform vec3 flash_colour : source_color = vec3(0.75, 0.95, 1.0);
uniform vec3 ember : source_color = vec3(1.0, 0.16, 0.05);
uniform float flash = 0.0;
uniform float gone = 0.0;
uniform float frost = 0.0;
uniform float grain = 0.3;
varying vec3 op;
varying vec3 vc;
void vertex() { op = VERTEX; vc = COLOR.rgb; }
void fragment() {
	float n = texture(noise, op.xy * 0.9 + op.z * 0.7).r * 0.65 + texture(noise, op.zy * 2.7).r * 0.35;
	float cut = gone * 1.3 - 0.15;
	if (gone > 0.001 && n < cut) { discard; }
	float hair = texture(noise, vec2(op.x * 5.0 + op.y * 2.0, op.z * 1.4) * 1.5).r;
	ALBEDO = vc * tint * (1.0 - grain + 2.0 * grain * hair);
	ROUGHNESS = 0.82;
	SPECULAR = 0.25;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(ALBEDO, vec3(0.45, 0.70, 0.85), frost * (0.35 + 0.6 * rim));
	EMISSION = vec3(0.10, 0.35, 0.50) * frost * rim + flash_colour * flash * (0.10 + 0.9 * rim) + ember * (gone > 0.001 ? smoothstep(0.09, 0.0, n - cut) * 5.0 : 0.0);
}
