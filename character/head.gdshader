// Rosto e cabelo do personagem: tinge o cabelo e pinta a maquiagem sem perder os detalhes da foto.
shader_type spatial;

uniform sampler2D photo : source_color, filter_linear_mipmap_anisotropic; // alfa = onde é cabelo (nunca 0: o WebP apagaria a cor)
uniform sampler2D normal_texture : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D makeup : source_color, filter_linear_mipmap, hint_default_transparent;
uniform bool neck_only = false; // forro que fecha a gola quando o pescoço é curto
uniform float nape = 0.50; // até onde o forro sobe atrás
uniform bool hide_ponytail = false; // esconde o rabo de cavalo, que não cabe num capuz

#include "res://character/hair.gdshaderinc"

void vertex() {
	if (neck_only) {
		VERTEX -= NORMAL * 0.004;
	}
}

void fragment() {
	// Nas pontas da textura fica a nuca, onde o forro precisa subir mais.
	if (neck_only && UV.y < mix(nape, 0.56, smoothstep(0.08, 0.25, min(UV.x, 1.0 - UV.x)))) {
		discard;
	}
	if (hide_ponytail && UV.x > 0.48 && UV.y > 1.15 - 0.58 * UV.x) {
		discard;
	}
	// Acima da nuca a textura já é cabelo: o forro repete a cor da pele logo abaixo.
	vec4 f = texture(photo, neck_only ? vec2(UV.x, max(UV.y, 0.56)) : UV);
	vec3 color = tint_hair(f.rgb, smoothstep(0.05, 0.95, f.a));
	vec4 m = texture(makeup, UV);
	color = mix(color, m.rgb * clamp(brightness_of(f.rgb) * 2.6, 0.45, 1.25), m.a);
	ALBEDO = color;
	NORMAL_MAP = texture(normal_texture, UV).rgb;
	ROUGHNESS = 0.65;
	SPECULAR = 0.35;
}
