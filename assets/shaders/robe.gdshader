shader_type canvas_item;
// A disciple's portrait in the colours of their sect: the blue of the painted trimmings takes the sect's
// hue; skin, hair, the pale cloth and the grey-green ground stay as they are.
uniform float hue : hint_range(0.0, 1.0) = 0.58;
uniform float saturation = 1.0;
uniform float value = 1.0;
varying vec4 tint;

vec3 to_hsv(vec3 c) {
	vec4 k = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, k.wz), vec4(c.gb, k.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1.0e-6)), d / (q.x + 1.0e-6), q.x);
}

vec3 to_rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}

void vertex() { tint = COLOR; }

void fragment() {
	vec4 source = texture(TEXTURE, UV);
	vec3 seen = to_hsv(source.rgb);
	// The clouds embroidered on the sleeves are pale: bright cloth counts as blue sooner than dark hair.
	float pale = smoothstep(0.60, 0.75, seen.z);
	float blue = smoothstep(0.53, 0.565, seen.x) * (1.0 - smoothstep(0.68, 0.73, seen.x))
		* smoothstep(mix(0.10, 0.06, pale), mix(0.17, 0.12, pale), seen.y) * smoothstep(0.17, 0.26, seen.z);
	vec3 dyed = to_rgb(vec3(hue, min(1.0, seen.y * saturation), min(1.0, seen.z * value)));
	COLOR = vec4(mix(source.rgb, dyed, blue), source.a) * tint;
}
