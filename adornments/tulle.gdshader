// Saia de tule: véu fino e franzido com barra de fita. UV.x dá a volta na cintura, UV.y desce até a barra.
shader_type spatial;
render_mode cull_disabled, depth_draw_always;

#include "res://adornments/fabric.gdshaderinc"

uniform vec3 color : source_color = vec3(1.0, 0.7, 0.85);
uniform float opacity = 0.6;

// Para onde cada coxa aponta (lado, frente) e quanto o véu sobe ali. Vem de skirt.gd.
uniform vec3 left_leg = vec3(0.0);
uniform vec3 right_leg = vec3(0.0);

const float WAIST = 0.15;

float lift_from(vec3 leg, vec2 side) {
	return leg.z * pow(clamp(0.5 + 0.5 * dot(leg.xy, side), 0.0, 1.0), 2.0);
}

void vertex() {
	vec2 side = normalize(VERTEX.xz);
	float lift = max(lift_from(left_leg, side), lift_from(right_leg, side));
	lift *= smoothstep(0.0, 0.25, UV.y);
	float c = cos(lift);
	float s = sin(lift);
	float out_by = length(VERTEX.xz) - WAIST;
	VERTEX = vec3(side * (WAIST + out_by * c - VERTEX.y * s), VERTEX.y * c + out_by * s).xzy;
	float slope = dot(NORMAL.xz, side);
	NORMAL.xz += side * (slope * c - NORMAL.y * s - slope);
	NORMAL.y = NORMAL.y * c + slope * s;
}

void fragment() {
	float around = UV.x * TAU;
	float gather = sin(around * 60.0 + 2.0 * sin(around * 7.0)) + 0.5 * sin(around * 131.0);
	float hem = smoothstep(0.945, 0.955, UV.y);
	NORMAL = bump(NORMAL, VERTEX, 0.0016 * gather * (1.0 - 0.5 * UV.y));
	ALBEDO = mix(color * (0.88 + 0.1 * gather), color * 0.75, hem);
	EMISSION = color * sheen(color, NORMAL, VIEW) * 0.4;
	ALPHA = clamp(opacity * (1.0 + 0.12 * gather) + hem, 0.0, 1.0);
	BACKLIGHT = color * 0.35;
	ROUGHNESS = mix(0.95, 0.4, hem);
	SPECULAR = 0.3;
}
