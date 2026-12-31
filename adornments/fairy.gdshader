// Vestido da fada sobre o macacão: renda, corpete de cetim, mangas bufantes, luvas, meias e sapatilhas.
shader_type spatial;
render_mode cull_disabled;

#include "res://adornments/fabric.gdshaderinc"

uniform vec3 satin : source_color = vec3(0.8, 0.2, 0.45);
uniform vec3 lace : source_color = vec3(0.95, 0.86, 0.88);
// Lugar do ombro e do pulso no corpo em repouso (lado, altura).
uniform vec2 shoulder = vec2(0.17, 1.38);
uniform vec2 wrist = vec2(0.52, 1.06);

const float SLEEVE_END = 0.34;  // fração do braço; daí para baixo é luva
const float WAIST = 1.0;

varying vec3 place;  // lado, frente, altura no corpo em repouso

// 0 no ombro, 1 no pulso; negativo fora do braço.
float arm_at(vec3 p) {
	vec2 way = wrist - shoulder;
	vec2 from = vec2(abs(p.x), p.z) - shoulder;
	return from.x > -0.004 && p.z > wrist.y - 0.12 ? max(dot(from, way) / dot(way, way), 0.0) : -1.0;
}

void vertex() {
	place = vec3(UV2, UV.y);
	float puff = sin(clamp(arm_at(place) / SLEEVE_END, 0.0, 1.0) * PI);
	// As pernas vêm largas da calça: afina para parecer meia.
	float slim = smoothstep(0.05, 0.14, place.z) * (1.0 - smoothstep(0.75, 0.9, place.z));
	VERTEX += NORMAL * (0.042 * puff - 0.017 * slim);
}

void fragment() {
	float side = abs(place.x);
	float height = place.z;
	vec3 color = satin;
	float relief = 0.0;
	float shine = 0.42;
	float arm = arm_at(place);
	if (arm >= 0.0) {
		vec2 way = normalize(wrist - shoulder);
		vec2 from = vec2(side, height) - shoulder;
		float around = atan(from.x * way.y - from.y * way.x, place.y - 0.04);
		if (arm < SLEEVE_END) {
			float t = arm / SLEEVE_END;
			float gather = sin(around * 16.0 + 1.5 * sin(t * 4.0)) * (0.3 + abs(t - 0.5));
			relief = 0.0025 * gather * (1.0 - smoothstep(0.75, 0.88, t));
			color = mix(satin * (1.0 + 0.22 * gather), lace, smoothstep(0.88, 0.9, t));
		} else {
			float wrinkle = sin(arm * 55.0 + 2.0 * sin(around * 2.0));
			relief = 0.0008 * wrinkle * smoothstep(0.02, 0.1, arm - SLEEVE_END);
			color = lace * (0.97 + 0.03 * wrinkle);
		}
	} else if (height > WAIST - 0.06) {
		// Decote em coração: renda em cima, cetim embaixo.
		float neckline = 1.265 + 0.035 * abs(sin(clamp(side / 0.13, 0.0, 1.0) * PI));
		float below = neckline - height;
		if (below < 0.0) {
			color = lace;
			shine = 0.9;
			vec2 flower = vec2(place.x, height) * 42.0;
			flower.x += 0.5 * floor(flower.y);
			vec2 petal = fract(flower) - 0.5;
			float bloom = 0.32 + 0.08 * cos(atan(petal.y, petal.x) * 5.0);
			float petals = 1.0 - smoothstep(bloom - 0.1, bloom, length(petal));
			relief = 0.0008 * petals;
			color *= mix(vec3(0.94, 0.78, 0.84), vec3(1.0), petals);
		} else {
			// Costuras do corpete e pregas que descem para a cintura.
			float seams = abs(fract(side / 0.052 + 0.5 * (height - 1.1)) - 0.5);
			relief = -0.0022 * smoothstep(0.42, 0.5, seams);
			color = satin * (1.0 - 0.25 * smoothstep(0.4, 0.5, seams));
			relief += 0.004 * (1.0 - smoothstep(0.004, 0.016, below));
			color = mix(lace, color, smoothstep(0.012, 0.016, below));
			// Trançado de fita na frente e nas costas.
			if (side < 0.034 && below > 0.03) {
				float turn = fract(height / 0.036) * 2.0 - 1.0;
				float ribbon = min(abs(turn * 0.03 - place.x), abs(turn * 0.03 + place.x));
				float tie = 1.0 - smoothstep(0.004, 0.006, ribbon);
				color = mix(satin * 0.6, lace, tie);
				relief = 0.002 * tie;
			}
			// Faixa da cintura, por cima de tudo.
			float sash = 1.0 - smoothstep(WAIST + 0.053, WAIST + 0.056, height);
			color = mix(color, satin * 0.8, sash);
			relief = mix(relief, 0.004 + 0.0008 * sin(height * 420.0), sash);
		}
	} else if (height > 0.13) {
		// Meia de malha canelada.
		color = lace;
		shine = 0.8;
		float ribs = atan(side - 0.105, place.y) * 26.0;
		color *= 0.96 + 0.04 * sin(ribs);
		// Fita da sapatilha cruzando a canela.
		float climb = (height - 0.13) / 0.085;
		float angle = atan(side - 0.115, place.y + 0.03);
		float cross_ribbon = min(abs(sin(angle + climb * 3.0)), abs(sin(angle - climb * 3.0)));
		float tie = (1.0 - smoothstep(0.16, 0.2, cross_ribbon)) * step(height, 0.33);
		color = mix(color, satin, tie);
		relief = 0.002 * tie;
	} else {
		relief = 0.004 * smoothstep(0.1, 0.13, height);
	}
	float threads = weave(vec2(place.x + place.y, height), 420.0);
	NORMAL = bump(NORMAL, VERTEX, relief + 0.00015 * threads);
	ALBEDO = color * (1.0 + 0.1 * threads);
	EMISSION = color * sheen(color, NORMAL, VIEW) * 0.5;
	ROUGHNESS = shine;
	SPECULAR = 0.5;
}
