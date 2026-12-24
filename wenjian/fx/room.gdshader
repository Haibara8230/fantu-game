shader_type spatial;
render_mode unshaded, shadows_disabled;
// a picture of a room behind an opening: it shifts against the frame as one walks past, so that it lies deep
uniform sampler2D room : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform float deep = 0.16;      // how far it shifts
uniform float inside = 0.80;    // how much of the picture is seen at once
uniform float power = 1.0;
void fragment() {
	vec3 v = vec3(dot(VIEW, TANGENT), dot(VIEW, BINORMAL), dot(VIEW, NORMAL));
	vec2 off = clamp(v.xy / max(v.z, 0.25), vec2(-1.6), vec2(1.6)) * vec2(-1.0, 1.0) * deep;
	vec2 q = (UV - 0.5) * inside + 0.5 + off * vec2(1.0, 0.45);
	vec3 c = texture(room, clamp(q, vec2(0.004), vec2(0.996))).rgb;
	// the reveal of the frame keeps the light off the edges
	vec2 e = smoothstep(vec2(0.0), vec2(0.10, 0.07), UV) * smoothstep(vec2(0.0), vec2(0.10, 0.03), 1.0 - UV);
	ALBEDO = c * c * mix(0.35, 1.25, e.x * e.y) * power;
}
