shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
// many small lamp flames in one mesh. COLOR.r = how bright, COLOR.g = its own beat. All lean one way.
uniform vec3 lean = vec3(0.0, 0.0, -0.35);
varying float on;
varying float beat;
void vertex() {
	on = COLOR.r;
	beat = COLOR.g * 40.0;
	vec3 o = MODEL_MATRIX[3].xyz;
	float s = length(MODEL_MATRIX[0].xyz);
	vec3 right = normalize(INV_VIEW_MATRIX[0].xyz);
	float up = VERTEX.y;
	float w = 1.0 + 0.16 * sin(TIME * 11.0 + beat) + 0.10 * sin(TIME * 23.0 + beat * 1.7);
	vec3 p = o + right * VERTEX.x * s + vec3(0.0, up * s * w, 0.0) + lean * up * s * (0.8 + 0.3 * sin(TIME * 3.0 + beat));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
void fragment() {
	vec2 q = vec2((UV.x - 0.5) * 2.0, 1.0 - UV.y);
	float wide = mix(0.62, 0.05, pow(q.y, 0.75)) * smoothstep(0.0, 0.16, q.y + 0.04);
	float body = smoothstep(wide, wide * 0.25, abs(q.x));
	float halo = exp(-dot(q - vec2(0.0, 0.32), q - vec2(0.0, 0.32)) * 7.0) * 0.16;
	vec3 c = mix(vec3(1.0, 0.36, 0.06), vec3(1.0, 0.86, 0.50), smoothstep(0.75, 0.15, q.y) * body);
	ALBEDO = (c * body * 2.6 + vec3(1.0, 0.42, 0.10) * halo) * on;
}
