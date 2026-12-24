shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
// one body of fire in one card that turns to the eye: tongues climb, tear off and go out
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float beat = 0.0;
uniform float quick = 1.0;
uniform float wide = 0.62;      // how broad it stands at the foot
uniform float bright = 1.0;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float s = length(MODEL_MATRIX[0].xyz);
	vec3 right = normalize(INV_VIEW_MATRIX[0].xyz);
	// leans a little to the eye, or it would look short from above
	vec3 up = normalize(vec3(0.0, 1.0, 0.0) + INV_VIEW_MATRIX[1].xyz * 0.7);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(o + (right * VERTEX.x + up * VERTEX.y) * s, 1.0);
}
void fragment() {
	vec2 q = vec2((UV.x - 0.5) * 2.0, 1.0 - UV.y);
	float t = TIME * quick + beat;
	float a = texture(noise, vec2(q.x * 0.30 + beat, q.y * 0.34 - t * 0.62)).r;
	float b = texture(noise, vec2(q.x * 0.62 - beat, q.y * 0.55 - t * 1.05)).r;
	float n = a * 0.65 + b * 0.35;
	float x = q.x + (n - 0.5) * 0.9 * q.y + 0.10 * sin(t * 3.1) * q.y;
	// the body: broad at the foot, a point at the top, eaten from above by the noise
	float w = wide * pow(max(0.0, 1.0 - q.y), 0.62) * smoothstep(-0.06, 0.16, q.y);
	float body = 1.0 - abs(x) / max(w, 0.001);
	float heat = clamp(body * 0.95 + (n - 0.52) * mix(0.7, 2.3, smoothstep(0.05, 0.45, q.y)) - q.y * 0.50 + 0.20, 0.0, 1.0);
	heat *= smoothstep(0.0, 0.05, UV.x) * smoothstep(0.0, 0.05, 1.0 - UV.x) * smoothstep(0.0, 0.08, UV.y);
	vec3 c = mix(vec3(0.75, 0.10, 0.015), vec3(1.0, 0.42, 0.06), smoothstep(0.08, 0.40, heat));
	c = mix(c, vec3(1.0, 0.82, 0.38), smoothstep(0.42, 0.85, heat));
	float k = smoothstep(0.04, 0.30, heat);
	float halo = exp(-dot(q - vec2(0.0, 0.30), q - vec2(0.0, 0.30)) * 5.0) * 0.10 * smoothstep(1.0, 0.7, length(q - vec2(0.0, 0.4)));
	ALBEDO = (c * k * mix(0.9, 1.7, heat) + vec3(1.0, 0.40, 0.10) * halo) * bright;
	ALPHA = k * 0.55;
}
