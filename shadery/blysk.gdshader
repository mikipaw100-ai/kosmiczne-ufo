shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Błysk wylotowy: gwiazda z przodu albo język ognia z boku.

uniform bool z_boku = false;
uniform vec3 kolor : source_color = vec3(0.25, 1.0, 0.82);

void fragment() {
	vec2 u = UV * 2.0 - 1.0;
	float k;
	if (z_boku) {
		float x = UV.x;
		k = smoothstep(0.55 * sin(x * PI) * (1.0 - x * 0.5) + 0.02, 0.0, abs(u.y)) * (1.0 - x);
	} else {
		float kat = atan(u.y, u.x);
		float ramie = 0.30 + 0.62 * pow(abs(cos(kat * 2.5)), 5.0);
		k = smoothstep(ramie, 0.0, length(u));
	}
	ALBEDO = mix(kolor, vec3(1.0), k * k) * k * 3.2;
}
