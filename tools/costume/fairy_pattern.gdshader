// Desenho do vestido da fada: renda, corpete de cetim, mangas bufantes, luvas, meias e sapatilhas.
// bake_fairy.gd passa isto para character/*/fairy.png: cor e, no alfa, a altura do relevo.
// Vale para meio corpo visto de frente; o jogo espelha para o outro lado e para as costas.
shader_type canvas_item;
render_mode blend_disabled;

uniform vec3 satin;
uniform vec3 lace;
uniform vec2 shoulder;
uniform vec2 wrist;

const vec2 SIZE = vec2(0.65, 1.55);  // metros cobertos, igual a fairy.gdshader
const float SLEEVE_END = 0.34;  // fração do braço; daí para baixo é luva
const float WAIST = 1.0;
const float SLIPPER = 0.052;  // boca da sapatilha; o peito do pé fica de meia

float arm_at(vec2 p) {
	vec2 way = wrist - shoulder;
	vec2 from = p - shoulder;
	return from.x > -0.004 && p.y > wrist.y - 0.12 ? max(dot(from, way) / dot(way, way), 0.0) : -1.0;
}

// Ângulo em volta de um cilindro de raio `radius`, visto de frente.
float turn_at(float offset, float radius) {
	return acos(clamp(offset / radius, -1.0, 1.0));
}

void fragment() {
	vec2 place = vec2(UV.x, 1.0 - UV.y) * SIZE;
	float side = place.x;
	float height = place.y;
	vec3 color = satin;
	float relief = 0.0;
	float arm = arm_at(place);
	if (arm >= 0.0) {
		vec2 way = normalize(wrist - shoulder);
		vec2 from = vec2(side, height) - shoulder;
		float around = turn_at(from.x * way.y - from.y * way.x, 0.075);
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
	} else if (height > SLIPPER) {
		// Meia de malha canelada.
		color = lace;
		float ribs = turn_at(side - 0.105, 0.09) * 26.0;
		color *= 0.96 + 0.04 * sin(ribs);
		// Fita da sapatilha cruzando a canela.
		float climb = (height - SLIPPER) / 0.085;
		float angle = turn_at(side - 0.115, 0.06);
		float cross_ribbon = min(abs(sin(angle + climb * 3.0)), abs(sin(angle - climb * 3.0)));
		float tie = (1.0 - smoothstep(0.16, 0.2, cross_ribbon)) * step(height, 0.31);
		color = mix(color, satin, tie);
		relief = 0.002 * tie;
	} else {
		relief = 0.004 * smoothstep(SLIPPER - 0.012, SLIPPER, height);
	}
	COLOR = vec4(pow(color, vec3(1.0 / 2.2)), clamp(relief / 0.008 + 0.5, 0.0, 1.0));
}
