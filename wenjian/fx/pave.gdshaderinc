// What every paved ground does with its stones: each repeat of the picture has its stones coloured, worn and wetted anew.
uniform sampler2D ids : repeat_enable, filter_nearest, hint_default_black;       // r: number of the stone, g: how far from a joint, b: which of its parts lie over the edge
uniform float own = 0.0;                        // 1: there are numbers to go by
uniform float damp = 0.25;                      // how much of it still holds water
uniform float moss = 0.35;                      // how much grows in the joints
uniform vec3 mossy : source_color = vec3(0.17, 0.21, 0.08);

float pave_hash(vec2 p) { return fract(sin(dot(p, vec2(41.31, 289.17))) * 24634.6345); }

// colour of the stone and how rough it is; `water` is how much stands on it
void pave_stone(vec2 uv, vec2 at, sampler2D noise, inout vec3 c, out float rough, out float water) {
	vec3 id = texture(ids, uv).rgb;
	vec2 cell = floor(uv) + vec2(step(0.2, mod(id.b, 0.6666)) , step(0.6, id.b));
	float k = floor(id.r * 255.0 + 0.5);
	float a = pave_hash(vec2(k + 3.0, cell.x * 7.0 + cell.y * 31.0)), b = pave_hash(vec2(k + 91.0, cell.x * 13.0 + cell.y * 5.0));
	float on = own * smoothstep(0.02, 0.10, id.g);
	c *= mix(1.0, mix(0.70, 1.22, a), on);
	c *= mix(vec3(1.0), mix(vec3(1.05, 1.0, 0.93), vec3(0.93, 1.0, 1.08), b), on);
	float big = texture(noise, at * 0.043 + 0.31).r * 0.62 + texture(noise, at * 0.17).r * 0.38;
	float low = big + (0.5 - a) * 0.16 * own - id.g * 0.10 * own + 0.04;
	// it grows from the joints outward, where nobody walks
	float g = smoothstep(0.66 - 0.34 * moss, 0.80 - 0.34 * moss, 1.0 - big + (1.0 - id.g) * 0.30 * own + (texture(noise, at * 1.3).r - 0.5) * 0.35);
	c = mix(c, mossy * (0.45 + 1.1 * texture(noise, at * 3.7).r) * (0.5 + 1.3 * dot(c, vec3(0.6))), g * 0.72 * step(0.001, moss));
	water = damp * smoothstep(0.60 - 0.22 * damp, 0.70 - 0.22 * damp, low) * (1.0 - 0.8 * g);
	float moist = damp * smoothstep(0.44 - 0.2 * damp, 0.62 - 0.2 * damp, low);
	c *= mix(1.0, 0.62, max(moist * 0.8, water));
	rough = mix(mix(0.80, mix(0.42, 0.74, b), on), 0.86, g);
	rough = mix(mix(rough, 0.34, moist), 0.07, water);
}
