shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, skip_vertex_transform, shadows_disabled;
// Świetlna kapsuła od czoła pocisku do końca smugi, zawsze zwrócona do kamery.
// INSTANCE_CUSTOM: x = długość smugi (m), y = jasność.

uniform float promien = 0.62;
uniform vec3 kolor : source_color = vec3(0.12, 0.95, 0.75);
uniform vec3 rdzen : source_color = vec3(0.906, 1.0, 0.977);
varying vec2 miejsce;
varying float dlugosc;
varying float jasnosc;

void vertex() {
	vec3 czolo = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	vec3 przod = mat3(VIEW_MATRIX) * normalize(MODEL_MATRIX[2].xyz);
	vec3 tyl = czolo - przod * INSTANCE_CUSTOM.x;
	vec3 bok = normalize(cross(przod, czolo) + vec3(1e-5));
	vec3 wzdluz = normalize(cross(bok, czolo));
	wzdluz *= sign(dot(wzdluz, przod) + 1e-6);
	bool na_czole = VERTEX.y > 0.0;
	dlugosc = max(dot(czolo - tyl, wzdluz), 0.0);
	miejsce = vec2(sign(VERTEX.x) * promien, na_czole ? dlugosc + promien : -promien);
	VERTEX = (na_czole ? czolo : tyl) + bok * miejsce.x + wzdluz * (na_czole ? promien : -promien);
	jasnosc = INSTANCE_CUSTOM.y;
}

void fragment() {
	float po = clamp(miejsce.y, 0.0, dlugosc);
	float d = length(vec2(miejsce.x, miejsce.y - po)) / promien;
	float k = max(1.0 - d, 0.0);
	// Świeżo wystrzelony pocisk ma krótką smugę i świeci cały, bez ostrego cięcia.
	float ku_czolu = 1.0 - (dlugosc - po) / max(dlugosc, promien * 2.0);
	float zar = pow(k, 2.2) * mix(0.06, 1.0, ku_czolu * ku_czolu);
	ALBEDO = (kolor * zar * 1.9 + rdzen * pow(k, 9.0) * ku_czolu * 2.4) * jasnosc;
}
