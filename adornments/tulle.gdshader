// Saia de tule: véu fino e franzido com barra de fita. UV.x dá a volta na cintura, UV.y desce até a barra.
shader_type spatial;
render_mode cull_disabled, depth_draw_always;

#include "res://adornments/fabric.gdshaderinc"

uniform vec3 color : source_color = vec3(1.0, 0.7, 0.85);
uniform float opacity = 0.6;

void fragment() {
	float around = UV.x * TAU;
	float gather = sin(around * 60.0 + 2.0 * sin(around * 7.0)) + 0.5 * sin(around * 131.0);
	float hem = smoothstep(0.945, 0.955, UV.y);
	vec2 net = abs(fract(vec2(UV.x * 520.0 + UV.y * 60.0, UV.x * 520.0 - UV.y * 60.0)) - 0.5);
	float near = 1.0 - smoothstep(0.2, 0.7, fwidth(UV.x * 520.0));
	float threads = mix(0.6, smoothstep(0.3, 0.42, max(net.x, net.y)), near);
	NORMAL = bump(NORMAL, VERTEX, 0.0016 * gather * (1.0 - 0.5 * UV.y));
	ALBEDO = mix(color * (0.88 + 0.1 * gather), color * 0.75, hem);
	EMISSION = color * sheen(color, NORMAL, VIEW) * 0.4;
	ALPHA = clamp(opacity * (0.7 + 0.5 * threads + 0.12 * gather) + hem, 0.0, 1.0);
	BACKLIGHT = color * 0.35;
	ROUGHNESS = mix(0.95, 0.4, hem);
	SPECULAR = 0.3;
}
