shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// vertex-coloured creature: flashes when struck, and burns away from the edges when it dies
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D cloth : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic;
uniform float painted = 0.0;
uniform float rune = 0.0;
uniform float coal = 0.0;                       // how strongly the orange cracks burn
uniform vec3 tint = vec3(1.0);
uniform vec3 flash_colour : source_color = vec3(0.75, 0.95, 1.0);
uniform vec3 ember : source_color = vec3(1.0, 0.16, 0.05);
uniform float flash = 0.0;
uniform float gone = 0.0;
uniform float frost = 0.0;
uniform float heat = 0.0;                       // on fire
uniform float grain = 0.3;
uniform float split = 0.0;                      // charred, with fire showing through the cracks
uniform float pelt = 0.0;                       // 1: a coat of fur over the plain colours
uniform vec3 saddle : source_color = vec3(0.10, 0.10, 0.12);
uniform vec3 belly : source_color = vec3(0.46, 0.43, 0.40);
uniform vec3 edge = vec3(0.0);                  // a thin light along the outline
uniform float stir = 0.0;                       // a body in one piece moved here: 1 on legs, less is stiffer, 2 on wings
uniform float pace = 0.0;
uniform float low = 0.0;
uniform float tall = 1.0;
varying vec3 op;
varying vec3 vc;
varying vec3 on;
void vertex() {
	op = VERTEX; vc = COLOR.rgb; on = NORMAL;
	if (stir > 1.5) {
		float w = max(abs(VERTEX.x) - 0.10 * tall, 0.0);
		VERTEX.y += w * sin(pace) * 0.75 - w * w * 0.9 / tall * (0.5 + 0.5 * cos(pace));
		VERTEX.x -= sign(VERTEX.x) * w * 0.25 * abs(sin(pace));
	} else if (stir > 0.0) {
		float h = clamp((VERTEX.y - low) / tall, 0.0, 1.0);
		float side = smoothstep(-0.05, 0.05, VERTEX.x / tall) * 2.0 - 1.0;
		float leg = max(0.42 - h, 0.0), top = smoothstep(0.40, 0.70, h);
		VERTEX.z += (side * sin(pace) * leg * 1.15 - side * sin(pace) * 0.16 * smoothstep(0.16, 0.32, abs(VERTEX.x) / tall) * top) * tall * stir;
		VERTEX.y += max(side * cos(pace), 0.0) * 0.12 * smoothstep(0.30, 0.0, h) * tall * stir + abs(sin(pace)) * 0.05 * tall * stir;
		VERTEX.x += cos(pace) * 0.05 * h * tall * stir;
		VERTEX.z += 0.06 * top * tall * stir;
	}
}
void fragment() {
	float n = texture(noise, op.xy * 0.9 + op.z * 0.7).r * 0.65 + texture(noise, op.zy * 2.7).r * 0.35;
	float cut = gone * 1.3 - 0.15;
	if (gone > 0.001 && n < cut) { discard; }
	float hair = texture(noise, vec2(op.x * 5.0 + op.y * 2.0, op.z * 1.4) * 1.5).r;
	vec3 lit = vec3(0.0);
	ALBEDO = mix(vc, texture(cloth, UV).rgb, painted) * tint * (1.0 - grain + 2.0 * grain * hair);
	if (pelt > 0.5) {
		// dark along the back, pale below, tufts that run from head to tail, a little of the old markings
		float lum = dot(vc, vec3(0.33));
		float tuft = texture(noise, vec2(op.x * 2.6 + op.y * 1.3, op.z * 0.8)).r;
		float fine = texture(noise, vec2(op.x * 9.0 + op.y * 7.0, op.z * 1.9)).r;
		float up = smoothstep(-0.55, 0.75, on.y + (tuft - 0.5) * 1.5 - (sqrt(lum) - 0.5) * 0.45);
		ALBEDO = mix(belly, saddle, up) * (0.62 + 0.76 * fine) * mix(0.85, 1.15, smoothstep(0.35, 0.65, tuft)) * tint;
	}
	if (painted > 0.5) {
		NORMAL_MAP = texture(bumps, UV).rgb;
		vec3 k = texture(cloth, UV).rgb;
		lit = k * smoothstep(0.42, 0.62, k.b - k.r) * smoothstep(0.55, 0.8, k.b) * rune;
		lit += k * smoothstep(0.22, 0.48, k.r - k.b) * smoothstep(0.42, 0.75, k.r) * coal * (0.75 + 0.25 * sin(TIME * 5.0 + op.y * 9.0));
	}
	if (split > 0.0) {
		vec2 q = vec2(op.x + op.z * 0.8, op.y) + (texture(noise, op.xy * 0.7).r - 0.5) * 0.35;
		float v = texture(noise, q * 0.34).r;
		float r = abs(v - 0.5) / max(length(vec2(texture(noise, q * 0.34 + vec2(0.006, 0.0)).r - v, texture(noise, q * 0.34 + vec2(0.0, 0.006)).r - v)) / 0.006 * 0.34, 0.12);
		float some = smoothstep(0.38, 0.56, texture(noise, op.yz * 0.27 + 0.3).r);
		lit += vec3(3.0, 0.62, 0.09) * split * some * (smoothstep(0.016, 0.004, r) + 0.12 * smoothstep(0.07, 0.0, r)) * (0.75 + 0.25 * sin(TIME * 2.2 + op.y * 5.0));
	}
	ROUGHNESS = 0.82;
	SPECULAR = 0.25;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(ALBEDO, vec3(0.45, 0.70, 0.85), frost * (0.22 + 0.6 * rim));
	EMISSION = lit + edge * rim + vec3(0.10, 0.35, 0.50) * frost * rim + vec3(1.0, 0.30, 0.05) * heat * (0.10 + 1.1 * rim) * (0.6 + 0.8 * texture(noise, op.xy * 1.3 - vec2(0.0, TIME * 0.9)).r) + flash_colour * flash * (0.10 + 0.9 * rim) + ember * (gone > 0.001 ? smoothstep(0.09, 0.0, n - cut) * 5.0 : 0.0);
}
