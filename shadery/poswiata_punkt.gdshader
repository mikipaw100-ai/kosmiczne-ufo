shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, skip_vertex_transform, shadows_disabled;
// Miękka poświata zawsze zwrócona do kamery.
// INSTANCE_CUSTOM: x = średnica (m), y = jasność.

uniform vec3 kolor : source_color = vec3(1.0, 0.22, 0.56);
varying float jasnosc;

void vertex() {
	vec3 srodek = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	VERTEX = srodek + vec3(VERTEX.xy * INSTANCE_CUSTOM.x, 0.0);
	jasnosc = INSTANCE_CUSTOM.y;
}

void fragment() {
	float k = max(1.0 - length(UV - 0.5) * 2.0, 0.0);
	ALBEDO = kolor * (pow(k, 2.6) * 0.55) * jasnosc;
}
