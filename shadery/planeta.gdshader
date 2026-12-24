shader_type spatial;
render_mode unshaded, skip_vertex_transform, shadows_disabled;
// Planeta w tle: kolor z wierzchołków, własne światło słońca i cień pierścienia. Kula ma promień 1.

/// Kierunek do słońca w świecie; ustawia go planeta.gd.
uniform vec3 slonce = vec3(-0.55, 0.6, 0.58);
uniform vec3 kolor_slonca : source_color = vec3(1.0, 0.96, 0.90);
uniform float jasnosc = 1.0;
/// Wewnętrzny i zewnętrzny promień pierścienia rzucającego cień na planetę (0 = brak).
uniform vec2 pierscien = vec2(0.0);
uniform bool to_pierscien = false;
varying vec3 miejsce;
varying vec3 normalna;
varying flat vec3 do_slonca;

// Szeroki kąt kamery rozciąga kule przy brzegu ekranu w jajka. Ta funkcja rysuje planetę
// zawsze tak, jak wyglądałaby na środku ekranu, więc pozostaje okrągła.
vec3 bez_rozciagania(vec3 punkt, vec3 srodek) {
	float odl = length(srodek);
	vec3 os = srodek / odl;
	if (os.z > -0.09) return vec3(0.0, 0.0, 1.0);  // planeta z boku albo za plecami
	vec3 bok = normalize(cross(os, vec3(0.0, 1.0, 0.0)));
	vec3 gora = cross(bok, os);
	vec3 w = punkt - srodek;
	float glebia = odl + dot(w, os);
	vec2 na_ekranie = srodek.xy / -srodek.z + vec2(dot(w, bok), dot(w, gora)) / glebia;
	return vec3(na_ekranie * glebia, -glebia);
}

void vertex() {
	miejsce = VERTEX;
	normalna = NORMAL;
	do_slonca = normalize(slonce * mat3(MODEL_MATRIX));
	VERTEX = bez_rozciagania((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, MODELVIEW_MATRIX[3].xyz);
}

void fragment() {
	vec3 n = normalize(normalna);
	float swiatlo;
	if (to_pierscien) {
		float wzdluz = dot(miejsce, do_slonca);
		float obok = length(miejsce - do_slonca * wzdluz);
		swiatlo = 0.62 + 0.38 * abs(dot(n, do_slonca));
		swiatlo *= wzdluz < 0.0 ? smoothstep(0.93, 1.0, obok) : 1.0;
	} else {
		swiatlo = smoothstep(-0.10, 0.85, dot(n, do_slonca));
		float t = -miejsce.y / do_slonca.y;
		if (pierscien.y > 0.0 && t > 0.0) {
			float r = length(miejsce.xz + do_slonca.xz * t);
			swiatlo *= 1.0 - 0.65 * smoothstep(pierscien.x, pierscien.x + 0.06, r) * (1.0 - smoothstep(pierscien.y - 0.06, pierscien.y, r));
		}
	}
	ALBEDO = COLOR.rgb * (kolor_slonca * swiatlo * jasnosc + vec3(0.012, 0.013, 0.022));
}
