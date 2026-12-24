shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 kolor : source_color = vec3(0.10, 0.85, 0.68);

void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float miekko = pow(max(1.0 - x, 0.0), 1.6);
	float blisko = smoothstep(2.5, 9.0, -VERTEX.z);  // nie zasłania ekranu tuż przed kamerą
	ALBEDO = kolor * miekko * COLOR.a * blisko * 0.55;
}
