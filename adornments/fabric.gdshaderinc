// Relevo do tecido: `relief` é a altura em metros no ponto desenhado.
vec3 bump(vec3 normal, vec3 position, float relief) {
	vec3 along_x = dFdx(position);
	vec3 along_y = dFdy(position);
	vec3 r1 = cross(along_y, normal);
	vec3 r2 = cross(normal, along_x);
	float area = dot(along_x, r1);
	vec3 slope = sign(area) * (dFdx(relief) * r1 + dFdy(relief) * r2);
	return normalize(abs(area) * normal - slope);
}

// Brilho macio que o pano tem quando visto de lado.
vec3 sheen(vec3 color, vec3 normal, vec3 view) {
	return mix(color, vec3(1.0), 0.35) * pow(1.0 - clamp(dot(normal, view), 0.0, 1.0), 3.0) * 0.45;
}
