shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Rozchodząca się fala uderzeniowa.

instance uniform vec3 kolor : source_color = vec3(0.50, 1.0, 0.12);
instance uniform float moc = 1.0;

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float k = smoothstep(0.62, 0.93, r) * smoothstep(1.0, 0.95, r);
	ALBEDO = kolor * k * moc * 1.8;
}
