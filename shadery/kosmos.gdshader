shader_type sky;
// Czarny kosmos z gwiazdami i ledwo widoczną mgławicą. Nie używa czasu, więc odbicia liczą się tylko raz.
// Planety to osobne modele, patrz sceny/planety.tscn.

// 0 = szare niebo, 1 = pełne kolory.
uniform float nasycenie : hint_range(0.0, 1.0) = 0.6;
// 0 = całkiem czarne tło, 1 = wyraźna mgławica.
uniform float mglawica : hint_range(0.0, 1.0) = 0.10;
uniform vec3 tlo : source_color = vec3(0.018, 0.018, 0.030);
uniform vec3 mglawica_a : source_color = vec3(0.24, 0.12, 0.42);
uniform vec3 mglawica_b : source_color = vec3(0.05, 0.30, 0.38);

vec3 hash3(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

float szum(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash3(i).x, hash3(i + vec3(1, 0, 0)).x, f.x), mix(hash3(i + vec3(0, 1, 0)).x, hash3(i + vec3(1, 1, 0)).x, f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)).x, hash3(i + vec3(1, 0, 1)).x, f.x), mix(hash3(i + vec3(0, 1, 1)).x, hash3(i + vec3(1, 1, 1)).x, f.x), f.y), f.z);
}

float chmura(vec3 p) {
	return szum(p) * 0.55 + szum(p * 2.1 + 7.0) * 0.28 + szum(p * 4.3 + 3.0) * 0.17;
}

vec3 gwiazdy(vec3 d, float gestosc, float szansa, float wielkosc) {
	vec3 p = d * gestosc;
	vec3 los = hash3(floor(p));
	if (los.x > szansa) return vec3(0.0);
	float odl = length(fract(p) - 0.5 - (los.yzx - 0.5) * 0.5);
	float jasnosc = smoothstep(wielkosc, 0.0, odl);
	return mix(vec3(0.70, 0.85, 1.0), vec3(1.0, 0.86, 0.70), los.z) * jasnosc * jasnosc * (0.5 + 2.5 * los.y * los.y);
}

void sky() {
	vec3 d = EYEDIR;
	float a = chmura(d * 2.2 + 4.0), b = chmura(d * 3.1 + 21.0);
	vec3 kolor = tlo;
	kolor += mglawica_a * smoothstep(0.38, 0.85, a) * mglawica;
	kolor += mglawica_b * smoothstep(0.42, 0.88, b) * mglawica;
	kolor += gwiazdy(d, 55.0, 0.10, 0.16) + gwiazdy(d, 120.0, 0.13, 0.20) * 0.55 + gwiazdy(d, 22.0, 0.035, 0.085) * 1.6;
	COLOR = mix(vec3(dot(kolor, vec3(0.2126, 0.7152, 0.0722))), kolor, nasycenie);
}
