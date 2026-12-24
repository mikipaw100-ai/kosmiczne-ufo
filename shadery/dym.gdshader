shader_type spatial;
render_mode unshaded, shadows_disabled;
// Kłąb wybuchu jak z plasteliny. COLOR.a = życie 1..0: kłąb najpierw świeci, potem rozpada się na dziury.
// INSTANCE_CUSTOM: x = losowa liczba, żeby każdy kłąb był inny, yzw = kolor ognia.

varying vec3 miejsce;
varying vec4 barwa;
varying vec3 ogien;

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

void vertex() {
	miejsce = VERTEX * 1.5 + INSTANCE_CUSTOM.x;
	barwa = COLOR;
	ogien = INSTANCE_CUSTOM.yzw;
	VERTEX *= 0.78 + 0.44 * szum(miejsce);
}

void fragment() {
	float z = szum(miejsce * 1.1) * 0.75 + szum(miejsce * 2.3) * 0.25;
	float prog = barwa.a * 1.25;
	if (z > prog) discard;
	float przod = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float gora = 0.55 + 0.45 * clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, -0.6, 1.0);
	// Stygnie nierówno: najpierw biały żar, potem ogień z ciemnymi plamami, na końcu sam dym.
	float cieplo = barwa.a + (z - 0.5) * 0.7;
	float plomien = smoothstep(0.50, 0.62, cieplo);
	float zar = smoothstep(0.86, 1.10, cieplo);
	float krawedz = smoothstep(0.09, 0.0, prog - z);
	vec3 kolor = mix(barwa.rgb * gora, ogien * (0.55 + 0.75 * cieplo), plomien) * (0.55 + 0.6 * przod);
	ALBEDO = kolor + vec3(0.75, 0.8, 0.6) * zar * przod + ogien * krawedz * 0.9;
}
