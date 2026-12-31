// Mechas soltas do cabelo, recortadas pela transparência da textura.
shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;

uniform sampler2D photo : source_color, filter_linear_mipmap_anisotropic;

#include "res://character/hair.gdshaderinc"

void fragment() {
	vec4 f = texture(photo, UV);
	ALBEDO = tint_hair(f.rgb, 1.0);
	ALPHA = f.a;
	ROUGHNESS = 0.7;
	SPECULAR = 0.3;
}
