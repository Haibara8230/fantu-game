shader_type canvas_item;
// A figure of the duel: the white flash of a hit, and hair and hems that stir in the wind (motion).
// `cell` is the pose's place in its atlas (origin, size in UV); `behind` is the side its hair and
// ribbons trail to (-1 left, 1 right in the atlas); the sword side stays still.
uniform float flash_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0);
uniform vec4 cell = vec4(0.0, 0.0, 1.0, 1.0);
uniform float sway = 0.0;
uniform float behind = -1.0;
uniform float head = 0.18;
uniform float feet = 0.92;
uniform float offbeat = 0.0;
varying vec4 vertex_color;
void vertex() { vertex_color = COLOR; }
void fragment() {
	vec2 uv = UV;
	if (sway > 0.001) {
		vec2 at = (UV - cell.xy) / cell.zw;
		float tall = clamp((at.y - head) / (feet - head), 0.0, 1.0);
		// How far behind the body's middle, and how near the hem (the feet keep still).
		float back = (at.x - 0.5) * behind;
		float trail = smoothstep(0.05, 0.30, back) * smoothstep(0.02, 0.16, tall) * (1.0 - smoothstep(0.90, 0.99, tall));
		float hem = smoothstep(0.62, 0.86, tall) * (1.0 - smoothstep(0.88, 0.97, tall)) * smoothstep(-0.10, 0.06, back) * 0.45;
		float weight = max(trail, hem) * sway;
		float t = TIME * 1.9 + offbeat;
		float wave = sin(t + at.y * 7.0 - back * 9.0) + 0.45 * sin(t * 2.1 + at.y * 13.0);
		vec2 shift = vec2(0.011 * wave, 0.009 * sin(t + back * 11.0)) * weight;
		vec2 moved = clamp(at + shift, vec2(0.002), vec2(0.998));
		uv = cell.xy + moved * cell.zw;
	}
	vec4 source = texture(TEXTURE, uv);
	COLOR = vec4(mix(source.rgb, flash_color.rgb, flash_strength), source.a) * vertex_color;
}
