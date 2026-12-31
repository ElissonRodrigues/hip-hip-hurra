shader_type spatial;
render_mode specular_disabled;
// Asfalto, linhas, zebras e brita da pista. UV em metros: x para o lado, y ao longo da volta.
// COLOR.r diz o quanto o trecho é curva: zebra e brita só aparecem ali.

uniform float line = 12.0;  // largada e chegada
uniform float half_width = 4.2;
uniform bool only_grass = false;

varying vec2 place;

void vertex() {
	place = only_grass ? VERTEX.xz : UV;
}

// 1 na metade de cada período; longe da câmera vira cinza em vez de cintilar.
float stripes(float position, float period) {
	float blur = fwidth(position) / period;
	float wave = abs(fract(position / period) - 0.5) * 2.0;
	return mix(smoothstep(0.5 - blur, 0.5 + blur, wave), 0.5, clamp(blur * 2.0 - 0.5, 0.0, 1.0));
}

// Faixa pintada de largura `size` em torno de `position` = 0.
float painted(float position, float size) {
	float soft = fwidth(position);
	return 1.0 - smoothstep(size * 0.5, size * 0.5 + soft, abs(position));
}

void fragment() {
	vec3 color = mix(vec3(0.10, 0.28, 0.07), vec3(0.14, 0.35, 0.09), stripes(place.y, 12.0));
	if (!only_grass) {
		float side = abs(place.x);
		float soft = fwidth(place.x);
		float corner = smoothstep(0.35, 0.6, COLOR.r);
		vec3 gravel = mix(color, vec3(0.55, 0.45, 0.28), corner);
		vec3 curb = mix(vec3(0.75, 0.04, 0.04), vec3(0.85), stripes(place.y, 2.4));
		// Trilho escuro de borracha no meio, como em pista usada.
		vec3 road = mix(vec3(0.06, 0.063, 0.072), vec3(0.1, 0.105, 0.115), smoothstep(0.5, 3.0, side));
		road = mix(road, vec3(0.8), painted(side - half_width + 0.2, 0.14));
		// Vagas do grid: um colchete na frente de cada posição.
		float ahead = line - place.y;
		if (ahead > 0.0 && ahead < 26.0) {
			float row = fract((ahead + (place.x > 0.0 ? 0.0 : 3.0)) / 6.0) * 6.0 - 3.0;
			float box = painted(row, 0.14) * step(abs(side - 1.8), 1.0);
			road = mix(road, vec3(0.8), box);
		}
		vec2 square = step(0.5, fract(vec2(place.x, place.y - line)));
		float checker = square.x == square.y ? 0.85 : 0.02;
		road = mix(road, vec3(checker), step(abs(place.y - line), 1.0));
		vec3 border = mix(gravel, curb, corner);
		color = mix(road, border, smoothstep(half_width - soft, half_width, side));
		color = mix(color, gravel, smoothstep(half_width + 0.7, half_width + 0.7 + soft, side));
	}
	ALBEDO = color;
	ROUGHNESS = 1.0;
}
