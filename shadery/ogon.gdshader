shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
// Ogień wokół meteorytu: z kuli robi kroplę z długim ogonem. Oś Y siatki to kierunek ogona.

uniform vec3 goracy : source_color = vec3(1.0, 0.66, 0.24);
uniform vec3 srodek : source_color = vec3(1.0, 0.36, 0.05);
uniform vec3 koniec : source_color = vec3(0.75, 0.06, 0.02);
uniform float dlugosc = 5.5;
varying float wzdluz;
varying vec2 plomyk;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float szum(vec2 p) {  // powtarza się co 8 w poziomie, więc nie ma szwu
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float x0 = mod(i.x, 8.0), x1 = mod(i.x + 1.0, 8.0);
	return mix(mix(hash(vec2(x0, i.y)), hash(vec2(x1, i.y)), f.x),
			mix(hash(vec2(x0, i.y + 1.0)), hash(vec2(x1, i.y + 1.0)), f.x), f.y);
}

void vertex() {
	float t = clamp(VERTEX.y, 0.0, 1.0);
	wzdluz = VERTEX.y;
	plomyk = vec2(atan(VERTEX.x, VERTEX.z) / TAU * 8.0, t * 3.0);
	float faluje = szum(vec2(plomyk.x, t * 4.0 - TIME * 9.0)) - 0.5;
	VERTEX.xz *= (1.0 - 0.45 * t) * (1.0 + faluje * 0.5 * t);
	VERTEX.y = VERTEX.y < 0.0 ? VERTEX.y : t * dlugosc;
	NORMAL = normalize(vec3(NORMAL.x, NORMAL.y * mix(1.0, 0.12, smoothstep(0.0, 0.25, t)), NORMAL.z));
}

void fragment() {
	float t = clamp(wzdluz, 0.0, 1.0);
	float na_wprost = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	// Z przodu tylko miękka aureola wokół skały, z tyłu pełny płomień.
	float aureola = smoothstep(0.0, 0.55, na_wprost) * (1.0 - smoothstep(0.35, 0.95, na_wprost));
	float ksztalt = mix(aureola * 0.75, pow(na_wprost, 1.3), smoothstep(-0.25, 0.35, wzdluz));
	float jezyki = 0.20 + 1.35 * szum(vec2(plomyk.x * 1.0, plomyk.y * 1.6 - TIME * 7.0));
	float gasnie = pow(1.0 - t, 1.6);
	vec3 kolor = mix(goracy, srodek, smoothstep(0.0, 0.22, t));
	kolor = mix(kolor, koniec, smoothstep(0.2, 0.85, t));
	ALBEDO = kolor * ksztalt * jezyki * gasnie * 1.7;
}
