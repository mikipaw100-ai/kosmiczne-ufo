shader_type spatial;
// Kosmici i ich pojazdy: kolor z wierzchołków, jasna obwódka (żeby fiolet nie ginął na czarnym niebie)
// i biały błysk po trafieniu.

uniform float chropowatosc = 0.55;
uniform float rozjasnienie = 1.35;
uniform vec3 swiecenie : source_color = vec3(0.0);
uniform float moc_swiecenia = 0.0;
uniform vec3 obwodka : source_color = vec3(0.62, 0.42, 1.0);
uniform float moc_obwodki = 0.55;
instance uniform float blask : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float brzeg = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = COLOR.rgb * rozjasnienie;
	ROUGHNESS = chropowatosc;
	SPECULAR = 0.4;
	EMISSION = swiecenie * moc_swiecenia + obwodka * pow(brzeg, 3.0) * moc_obwodki
			+ vec3(0.85, 1.0, 0.95) * blask * blask * (0.35 + brzeg) * 1.6;
}
