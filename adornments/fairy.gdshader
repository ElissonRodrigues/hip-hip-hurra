// Vestido da fada sobre o macacão. O desenho do pano vem pronto em character/*/fairy.png, feito por
// tools/costume/bake_fairy.gd: calculado aqui, pesava demais no celular.
shader_type spatial;
render_mode cull_disabled;

#include "res://adornments/fabric.gdshaderinc"

uniform sampler2D cloth : source_color, filter_linear_mipmap, repeat_disable;  // alfa = relevo
// Lugar do ombro e do pulso no corpo em repouso (lado, altura).
uniform vec2 shoulder = vec2(0.17, 1.38);
uniform vec2 wrist = vec2(0.52, 1.06);

const vec2 SIZE = vec2(0.65, 1.55);  // metros cobertos por `cloth`
const float SLEEVE_END = 0.34;  // fração do braço

varying vec2 place;  // lado e altura no corpo em repouso

// 0 no ombro, 1 no pulso; negativo fora do braço.
float arm_at(vec2 p) {
	vec2 way = wrist - shoulder;
	vec2 from = vec2(abs(p.x), p.y) - shoulder;
	return from.x > -0.004 && p.y > wrist.y - 0.12 ? max(dot(from, way) / dot(way, way), 0.0) : -1.0;
}

void vertex() {
	place = vec2(UV2.x, UV.y);
	float puff = sin(clamp(arm_at(place) / SLEEVE_END, 0.0, 1.0) * PI);
	// As pernas vêm largas da calça: afina para parecer meia.
	float slim = smoothstep(0.22, 0.34, place.y) * (1.0 - smoothstep(0.75, 0.9, place.y));
	VERTEX += NORMAL * (0.042 * puff - 0.017 * slim);
}

void fragment() {
	vec4 pattern = texture(cloth, vec2(abs(place.x), SIZE.y - place.y) / SIZE);
	NORMAL = bump(NORMAL, VERTEX, (pattern.a - 0.5) * 0.008);
	ALBEDO = pattern.rgb;
	EMISSION = pattern.rgb * sheen(pattern.rgb, NORMAL, VIEW) * 0.5;
	ROUGHNESS = mix(0.42, 0.85, smoothstep(0.3, 0.6, pattern.g));  // cetim brilha, renda não
}
