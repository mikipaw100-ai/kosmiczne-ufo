shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, skip_vertex_transform, shadows_disabled;
// Okrągły blask zwrócony do kamery: środek wybuchu i ładowanie strzału kosmitów.

instance uniform vec3 kolor : source_color = vec3(0.50, 1.0, 0.12);
instance uniform float moc = 1.0;

void vertex() {
	vec3 srodek = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	VERTEX = srodek + vec3(VERTEX.xy * length(MODEL_MATRIX[0].xyz), 0.0);
}

void fragment() {
	vec2 u = UV * 2.0 - 1.0;
	float k = max(1.0 - length(u), 0.0);
	float promienie = 0.75 + 0.25 * cos(atan(u.y, u.x) * 9.0 + 1.0);
	ALBEDO = (kolor * pow(k, 1.8) * promienie * 1.6 + vec3(1.0) * pow(k, 5.0) * 3.0) * moc;
}
