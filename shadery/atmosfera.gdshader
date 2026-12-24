shader_type spatial;
render_mode unshaded, skip_vertex_transform, blend_add, depth_draw_never, shadows_disabled;
// Świecąca otoczka wokół planety o promieniu 1, najjaśniejsza na jej brzegu od strony słońca.

uniform vec3 slonce = vec3(-0.55, 0.6, 0.58);
uniform vec3 kolor : source_color = vec3(0.35, 0.65, 1.0);
uniform float moc = 1.0;
/// Jak daleko od planety sięga poświata, w jej promieniach.
uniform float grubosc = 0.045;
varying vec3 miejsce;
varying flat vec3 oko;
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
	oko = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	do_slonca = normalize(slonce * mat3(MODEL_MATRIX));
	VERTEX = bez_rozciagania((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, MODELVIEW_MATRIX[3].xyz);
}

void fragment() {
	vec3 d = normalize(miejsce - oko);
	vec3 najblizej = oko - d * dot(oko, d);
	float b = length(najblizej);
	float ile = b > 1.0 ? exp(-(b - 1.0) / grubosc) : exp(-(1.0 - sqrt(max(b * b, 0.0))) / (grubosc * 2.2));
	// Na tarczy planety liczy się punkt powierzchni, poza nią punkt nad krawędzią.
	vec3 n = normalize(najblizej - d * sqrt(max(1.0 - b * b, 0.0)));
	ALBEDO = kolor * moc * ile * smoothstep(-0.25, 0.65, dot(n, do_slonca)) * (1.0 - smoothstep(1.16, 1.24, b));
}
