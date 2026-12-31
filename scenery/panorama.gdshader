// Projeta o recorte do panorama numa cúpula de chão plano, vista de onde a foto foi tirada.
shader_type spatial;
render_mode cull_front, ambient_light_disabled, specular_disabled, fog_disabled;

uniform sampler2D photo : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 viewpoint = vec3(0.0, 1.6, 3.4);
uniform float radius = 14.0;

const float WIDTH = 90.0;  // graus cobertos pelo recorte
const float ABOVE = 40.0;
const float BELOW = 60.0;

varying vec3 world_point;

void vertex() {
	vec3 direction = normalize(VERTEX);
	vec3 point = direction * radius;
	if (point.y < -viewpoint.y) {
		point = direction * (viewpoint.y / -direction.y);
	}
	VERTEX = point + viewpoint;
	NORMAL = vec3(0.0, 1.0, 0.0);
	world_point = VERTEX;
}

void fragment() {
	vec3 direction = normalize(world_point - viewpoint);
	float side = degrees(atan(direction.x, -direction.z));
	float height = degrees(asin(direction.y));
	ALBEDO = textureLod(photo, vec2(side / WIDTH + 0.5, (ABOVE - height) / (ABOVE + BELOW)), 0.0).rgb;
}

// A foto já tem a própria luz: daqui só interessa a sombra do personagem.
void light() {
	DIFFUSE_LIGHT = vec3(mix(0.5, 1.0, ATTENUATION));
}
