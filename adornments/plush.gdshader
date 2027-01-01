// Tecido felpudo que engorda um pouco o corpo por cima da roupa.
shader_type spatial;
render_mode cull_disabled; // o capuz também aparece por dentro

uniform vec3 color : source_color = vec3(0.5, 0.3, 0.15);
uniform float thickness = 0.012;
// O desenho usa o lugar do ponto no corpo em repouso, gravado em UV2 (lado, frente) e UV.y (altura).
uniform vec3 second_color : source_color = vec3(0.0);
uniform float stripe_width = 0.0;
uniform bool has_patches = false;
uniform bool has_crumbs = false;  // casquinha frita
uniform bool has_belly = false;  // frente do tronco
uniform bool has_limbs = false;  // braços, ombros e pernas

float noise(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float smooth_noise(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = smoothstep(0.0, 1.0, fract(p));
	float result = 0.0;
	for (int i = 0; i < 8; i++) {
		vec3 corner = vec3(float(i & 1), float((i >> 1) & 1), float(i >> 2));
		vec3 share = mix(1.0 - f, f, corner);
		result += share.x * share.y * share.z * noise(cell.xy + corner.xy + (cell.z + corner.z) * 17.0);
	}
	return result;
}

void vertex() {
	VERTEX += NORMAL * thickness;
}

void fragment() {
	float fur = mix(noise(floor(UV * vec2(420.0, 160.0))), noise(floor(UV * vec2(150.0, 380.0) + 7.0)), 0.5);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	vec3 base = color;
	if (stripe_width > 0.0) {
		base = mix(color, second_color, smoothstep(-0.12, 0.12, sin(UV.y * PI / stripe_width)));
	} else if (has_patches) {
		base = mix(color, second_color, smoothstep(0.57, 0.59, smooth_noise(vec3(UV2, UV.y) * 6.5 + 3.0)));
	}
	if (has_crumbs) {
		vec3 place = vec3(UV2, UV.y);
		float crumb = smooth_noise(place * 170.0);
		base = mix(second_color, color * 1.15, smoothstep(-0.5, 0.8, crumb));
		base = mix(base, second_color, 0.45 * smoothstep(0.45, 0.8, smooth_noise(place * 9.0)));
	}
	if (has_belly) {
		vec2 from = vec2(UV2.x / 0.125, (UV.y - 1.12) / 0.27);
		float belly = (1.0 - smoothstep(0.94, 1.0, length(from))) * step(UV2.y, 0.0);
		base = mix(color, second_color, belly);
	} else if (has_limbs) {
		float arm = max(smoothstep(0.195, 0.205, abs(UV2.x)) * step(0.95, UV.y), smoothstep(1.255, 1.265, UV.y));
		base = mix(color, second_color, max(arm, 1.0 - smoothstep(0.835, 0.845, UV.y)));
	}
	ALBEDO = base * (0.86 + 0.22 * fur) + base * rim * 0.45;
	ROUGHNESS = 1.0;
	SPECULAR = 0.05;
}
