shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, skip_vertex_transform, shadows_disabled;
// Drobinki zawinięte w pudełku wokół kamery; przy prędkości rozciągają się w smugi.

uniform vec3 predkosc;
uniform float pudelko = 170.0;
uniform vec3 kolor : source_color = vec3(0.75, 0.88, 1.0);
varying float moc;

void vertex() {
	vec3 wzgl = mod(INSTANCE_CUSTOM.xyz - CAMERA_POSITION_WORLD, pudelko) - 0.5 * pudelko;
	vec3 c = (VIEW_MATRIX * vec4(wzgl, 0.0)).xyz;
	vec3 v = (VIEW_MATRIX * vec4(predkosc, 0.0)).xyz;
	float szybkosc = length(v);
	vec3 wzdluz = szybkosc > 0.5 ? v / szybkosc : vec3(0.0, 1.0, 0.0);
	vec3 bok = cross(wzdluz, normalize(c));
	bok = length(bok) > 0.001 ? normalize(bok) : vec3(1.0, 0.0, 0.0);
	float r = INSTANCE_CUSTOM.w * (1.0 + length(c) * 0.035);
	VERTEX = c + wzdluz * VERTEX.y * (r * 2.0 + szybkosc * 0.022) + bok * VERTEX.x * r * 2.0;
	float odl = length(c);
	moc = smoothstep(2.0, 9.0, odl) * (1.0 - smoothstep(0.32 * pudelko, 0.5 * pudelko, odl));
}

void fragment() {
	vec2 u = UV * 2.0 - 1.0;
	float k = max(1.0 - dot(u, u), 0.0);
	ALBEDO = kolor * k * moc * 0.75;
}
