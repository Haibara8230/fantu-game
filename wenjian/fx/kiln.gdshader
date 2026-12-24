shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// an old kiln's bricks: every one fired differently, soot from the bottom up, fire still behind the joints
#include "res://fx/pave.gdshaderinc"
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D grit : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grit_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec2 brick = vec2(0.62, 0.235);
uniform vec2 hole = vec2(0.0, 0.45);            // where the child looks out: along the wall and up
uniform float tall = 3.3;
varying vec2 at;                                // metres along the wall and up it; COLOR.r = 1 on the outside
void vertex() { at = UV; }
void fragment() {
	vec2 warp = (texture(noise, at * 0.31).rg - 0.5) * 0.07;
	vec2 q = (at + warp) / brick;
	float row = floor(q.y);
	q.x += 0.5 * mod(row, 2.0) + 0.18 * pave_hash(vec2(row, 4.0));
	vec2 cell = vec2(floor(q.x), row), f = fract(q);
	float a = pave_hash(cell + 3.7), b = pave_hash(cell + 61.3);
	vec2 e = min(f, 1.0 - f) * brick;
	float edge = min(e.x, e.y) + (texture(noise, at * 1.9).r - 0.5) * 0.030;
	float joint = 1.0 - smoothstep(0.010, 0.034, edge);
	bool lost = a > 0.955;                      // fallen out
	vec3 g = texture(grit, at * 0.52 + vec2(a, b)).rgb;
	vec3 c = mix(vec3(0.36, 0.155, 0.095), vec3(0.20, 0.13, 0.115), b) * mix(0.62, 1.35, a) * (0.45 + 1.5 * g.g);
	c = mix(c, vec3(0.10, 0.085, 0.08) * (0.5 + g.g), joint * 0.85);
	float big = texture(noise, at * vec2(0.09, 0.045)).r;
	float soot = clamp(smoothstep(1.7, -0.2, at.y + (big - 0.5) * 2.2) + smoothstep(0.85, 1.05, at.y / tall + (big - 0.5) * 0.4) * 0.8, 0.0, 1.0);
	c *= mix(1.0, 0.24, soot);
	if (lost) { c *= 0.10; }
	// bricks press their own round shape on the light
	vec3 n = texture(grit_n, at * 0.52 + vec2(a, b)).rgb;
	vec2 tilt = (vec2(a, b) - 0.5) * 0.22 + (step(f.x, 0.5) * 2.0 - 1.0) * vec2(-1.0, 0.0) * smoothstep(0.045, 0.0, e.x) * 0.5 + (step(f.y, 0.5) * 2.0 - 1.0) * vec2(0.0, -1.0) * smoothstep(0.045, 0.0, e.y) * 0.5;
	n.xy = clamp(n.xy + tilt, 0.0, 1.0);
	float h = length((at - hole) * vec2(1.0, 1.15));
	float near = smoothstep(2.6, 0.4, h);
	float vein = texture(noise, at * 0.16 + vec2(0.0, TIME * 0.006)).r;
	float fire = joint * (0.05 + pow(texture(noise, at * 0.55 + 0.3).r, 2.0) * 2.2) * (smoothstep(0.60, 0.80, vein) * 0.9 + near * 0.85) * (0.75 + 0.25 * sin(TIME * 1.1 + vein * 20.0));
	fire += lost ? 0.30 * smoothstep(0.02, 0.10, edge) * (0.6 + 0.4 * sin(TIME * 0.9 + b * 40.0)) : 0.0;
	if (COLOR.r < 0.5) { c *= 0.8; fire = fire * 0.4 + smoothstep(3.6, 0.2, at.y) * (0.10 + 0.22 * g.g + 0.16 * joint) * smoothstep(0.25, 0.7, vein); }
	ALBEDO = c;
	EMISSION = vec3(1.0, 0.27, 0.045) * fire * 2.1;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = 1.5;
	ROUGHNESS = 0.92;
	SPECULAR = 0.25;
	AO = 1.0 - 0.6 * joint;
	AO_LIGHT_AFFECT = 0.6;
}
