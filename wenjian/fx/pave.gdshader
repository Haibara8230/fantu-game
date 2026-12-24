shader_type spatial;
render_mode cull_back, diffuse_burley;
// a paved street on a flat plane
#include "res://fx/pave.gdshaderinc"
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D pave : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pave_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 tint = vec3(1.0);
uniform float tile = 4.0;
varying vec3 wp;
void vertex() { wp = VERTEX; UV = VERTEX.xz / tile; TANGENT = vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, 0.0, -1.0); }
void fragment() {
	vec3 c = texture(pave, UV).rgb;
	float r, w;
	pave_stone(UV, wp.xz, noise, c, r, w);
	vec3 o = texture(orm, UV).rgb;
	ALBEDO = c * tint;
	AO = o.r;
	AO_LIGHT_AFFECT = 0.5;
	ROUGHNESS = r * mix(1.0, 0.85 + 0.3 * o.g, 1.0 - w);
	SPECULAR = 0.55;
	NORMAL_MAP = mix(texture(pave_n, UV).rgb, vec3(0.5, 0.5, 1.0), w * 0.9);
	NORMAL_MAP_DEPTH = 1.1;
}
