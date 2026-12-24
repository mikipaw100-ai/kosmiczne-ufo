shader_type spatial;
// Kryształ: kolor z wierzchołków, świeci od środka i ma jasne krawędzie.

uniform float swiecenie = 0.75;

void fragment() {
	float brzeg = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.18;
	SPECULAR = 0.6;
	EMISSION = COLOR.rgb * swiecenie + vec3(1.0, 0.30, 0.62) * pow(brzeg, 2.5) * 0.9;
}
