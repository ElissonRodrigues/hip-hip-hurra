// Tecido felpudo que engorda um pouco o corpo por cima da roupa.
shader_type spatial;
render_mode cull_disabled; // o capuz também aparece por dentro

uniform vec3 color : source_color = vec3(0.5, 0.3, 0.15);
uniform float thickness = 0.012;

float noise(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	VERTEX += NORMAL * thickness;
}

void fragment() {
	float fur = mix(noise(floor(UV * vec2(420.0, 160.0))), noise(floor(UV * vec2(150.0, 380.0) + 7.0)), 0.5);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = color * (0.86 + 0.22 * fur) + color * rim * 0.45;
	ROUGHNESS = 1.0;
	SPECULAR = 0.05;
}
