shader_type fog;
// a thin mist that lies on the ground and creeps
uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec3 tint : source_color = vec3(0.62, 0.72, 0.92);
uniform float thick = 0.30;
uniform float low = 0.0;
uniform float high = 1.1;
void fog() {
	vec2 p = WORLD_POSITION.xz;
	float n = textureLod(noise, p * 0.045 + vec2(TIME * 0.011, TIME * 0.004), 0.0).r * 0.65 + textureLod(noise, p * 0.13 - vec2(TIME * 0.017, 0.0), 0.0).r * 0.35;
	float h = 1.0 - smoothstep(low, low + high * (0.35 + 1.1 * n), WORLD_POSITION.y);
	float rim = 1.0 - smoothstep(0.72, 1.0, max(abs(UVW.x * 2.0 - 1.0), abs(UVW.z * 2.0 - 1.0)));
	DENSITY = thick * h * rim * smoothstep(0.30, 0.62, n);
	ALBEDO = tint;
}
