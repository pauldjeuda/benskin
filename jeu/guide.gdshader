shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Flèches au sol qui montrent la trajectoire dans le carrefour.
uniform vec3 couleur : source_color = vec3(1.0, 0.78, 0.1);
void fragment() {
	float y = fract(UV.y / 1.7 - TIME * 1.6 + abs(UV.x - 0.5) * 0.9);
	float chevron = smoothstep(0.0, 0.06, y) * (1.0 - smoothstep(0.42, 0.48, y));
	float bord = 1.0 - smoothstep(0.40, 0.5, abs(UV.x - 0.5));
	ALBEDO = couleur; ALPHA = bord * (0.16 + 0.74 * chevron) * COLOR.a;
}
