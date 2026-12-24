shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
// Bańka osłony wokół statku: widać ją tylko po trafieniu i po odrodzeniu.

uniform float moc = 0.0;
/// Skąd przyszło trafienie, względem środka osłony.
uniform vec3 skad = vec3(0.0, 0.0, -1.0);
uniform float cala = 0.0;
uniform vec3 kolor : source_color = vec3(0.16, 0.95, 0.80);
varying vec3 kierunek;

void vertex() {
	kierunek = normalize(VERTEX);
}

float plaster(vec2 p) {  // odległość od krawędzi sześciokąta
	const vec2 s = vec2(1.0, 1.7320508);
	vec4 c = floor(vec4(p, p - vec2(0.5, 1.0)) / s.xyxy) + 0.5;
	vec4 h = vec4(p - c.xy * s, p - (c.zw + 0.5) * s);
	vec2 q = abs(dot(h.xy, h.xy) < dot(h.zw, h.zw) ? h.xy : h.zw);
	return 0.5 - max(dot(q, s * 0.5), q.x);
}

void fragment() {
	float brzeg = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec2 siatka = vec2(atan(kierunek.x, kierunek.z) * 3.0, kierunek.y * 5.0);
	float linie = smoothstep(0.09, 0.0, plaster(siatka));
	float blisko = mix(smoothstep(0.15, 0.95, dot(kierunek, normalize(skad))), 1.0, cala);
	ALBEDO = kolor * (pow(brzeg, 2.5) * 0.7 + linie * 0.45 * (0.3 + blisko) + blisko * 0.18) * moc * mix(0.35, 1.0, blisko);
}
