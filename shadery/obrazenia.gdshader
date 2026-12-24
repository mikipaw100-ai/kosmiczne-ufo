shader_type canvas_item;
// Czerwone brzegi ekranu po trafieniu i przy słabej osłonie.

uniform float moc : hint_range(0.0, 1.0) = 0.0;
uniform vec4 kolor : source_color = vec4(0.95, 0.12, 0.16, 1.0);

void fragment() {
	vec2 u = UV * 2.0 - 1.0;
	COLOR = vec4(kolor.rgb, smoothstep(0.55, 1.45, length(u * vec2(0.95, 1.0))) * moc * 0.75);
}
