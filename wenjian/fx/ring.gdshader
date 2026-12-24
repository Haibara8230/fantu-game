shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, cull_disabled, depth_draw_never, shadows_disabled;
// a warning drawn on the ground: fills from the middle, bites when it is full. shape 0 = circle, 1 = lane
uniform sampler2D noise : repeat_enable;
uniform vec3 tint : source_color = vec3(0.95, 0.045, 0.02);
uniform float fill = 0.0;
uniform float fade = 1.0;
uniform int shape = 0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float k;
	if (shape == 0) {
		float r = length(p);
		float a = atan(p.y, p.x);
		float n = texture(noise, vec2(a * 0.32 + TIME * 0.05, r * 0.6)).r;
		float rim = smoothstep(0.90, 0.95, r) * (1.0 - smoothstep(0.96, 1.0, r));
		float runes = step(0.5, fract(a * 3.8197 + TIME * 0.25)) * smoothstep(0.78, 0.80, r) * (1.0 - smoothstep(0.84, 0.86, r));
		float inner = smoothstep(fill * 0.95 - 0.16, fill * 0.95, r) * (1.0 - smoothstep(fill * 0.95, fill * 0.95 + 0.02, r));
		k = rim * 1.2 + runes * 0.6 + inner * 1.1 + step(r, fill * 0.95) * (0.05 + 0.26 * n) + step(r, 0.95) * 0.05;
	} else {
		float edge = smoothstep(0.80, 0.92, abs(p.x)) * (1.0 - smoothstep(0.94, 1.0, abs(p.x)));
		float y = 1.0 - UV.y;
		float head = smoothstep(fill - 0.14, fill, y) * step(y, fill);
		k = edge * 0.6 * (1.0 - y * 0.5) + head * 0.8 * (1.0 - smoothstep(0.7, 1.0, abs(p.x))) + step(y, fill) * 0.12;
		k *= smoothstep(0.0, 0.12, y);
	}
	ALBEDO = tint * k * fade * 0.72;
}
