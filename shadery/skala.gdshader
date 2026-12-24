shader_type spatial;
// Asteroidy i meteoryty: kolor z wierzchołków. Pomarańczowe pęknięcia świecą i pulsują,
// a czoło meteorytu rozgrzewa się od lotu.

instance uniform float blask : hint_range(0.0, 1.0) = 0.0;
instance uniform float zar : hint_range(0.0, 1.0) = 0.0;
/// Kierunek lotu w świecie.
instance uniform vec3 lot = vec3(0.0, 0.0, -1.0);
varying vec3 kierunek;

void vertex() {
	kierunek = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	float pekniecie = smoothstep(0.12, 0.45, COLOR.r - COLOR.b);
	float brzeg = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float czolo = smoothstep(0.15, 1.0, dot(normalize(kierunek), lot)) * zar;
	ALBEDO = COLOR.rgb * 1.15;
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
	EMISSION = COLOR.rgb * pekniecie * (1.9 + 0.5 * sin(TIME * 7.0 + kierunek.x * 3.0))
			+ vec3(1.0, 0.26, 0.03) * czolo * 0.9
			+ vec3(0.50, 0.55, 0.80) * pow(brzeg, 3.5) * 0.28
			+ vec3(1.0, 0.85, 0.65) * blask * blask * (0.25 + brzeg);
}
