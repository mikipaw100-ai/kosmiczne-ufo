shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 srodek : source_color = vec3(0.80, 1.0, 0.96);
uniform vec3 brzeg : source_color = vec3(0.10, 0.85, 0.68);
uniform float moc = 1.0;
varying float wzdluz;

void vertex() {
	wzdluz = VERTEX.y + 0.5;
	VERTEX.y += 0.5;
	float faluje = sin(TIME * 38.0 - wzdluz * 11.0) * 0.07 * wzdluz;
	VERTEX.xz *= 1.0 + faluje;
}

void fragment() {
	float na_wprost = abs(dot(normalize(NORMAL), VIEW));
	float zanik = pow(1.0 - clamp(wzdluz, 0.0, 1.0), 1.5);
	ALBEDO = mix(brzeg, srodek, pow(na_wprost, 2.0) * zanik) * na_wprost * zanik * moc;
}
