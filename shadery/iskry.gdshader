shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, skip_vertex_transform, shadows_disabled;
// Błysk zwrócony do kamery. INSTANCE_CUSTOM: x = wielkość (m), y = wiek 0..1, z = obrót.

varying float wiek;

void vertex() {
	wiek = INSTANCE_CUSTOM.y;
	float r = INSTANCE_CUSTOM.x * (0.5 + 0.7 * sqrt(wiek));
	float s = sin(INSTANCE_CUSTOM.z), c = cos(INSTANCE_CUSTOM.z);
	vec3 srodek = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	VERTEX = srodek + vec3(mat2(vec2(c, s), vec2(-s, c)) * VERTEX.xy * 2.0 * r, 0.0);
}

void fragment() {
	vec2 u = UV * 2.0 - 1.0;
	float ramie = 0.24 + 0.72 * pow(abs(cos(atan(u.y, u.x) * 2.0)), 7.0);
	float k = smoothstep(ramie, 0.0, length(u)) * (1.0 - wiek);
	ALBEDO = mix(COLOR.rgb, vec3(1.0), k * k) * k * 2.6;
}
