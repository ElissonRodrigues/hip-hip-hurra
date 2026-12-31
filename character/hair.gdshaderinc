// Tinta do cabelo, igual na cabeça e nas mechas soltas.
uniform vec3 hair_color : source_color = vec3(1.0);
uniform float tint = 0.0;
uniform float average_brightness = 0.2; // do cabelo original

float brightness_of(vec3 color) {
	return dot(color, vec3(0.30, 0.59, 0.11));
}

vec3 tint_hair(vec3 color, float amount) {
	return mix(color, hair_color * clamp(brightness_of(color) / average_brightness, 0.25, 2.2), tint * amount);
}
