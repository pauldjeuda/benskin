shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Pluie : une boîte de gouttes qui suit la caméra ; les traits penchent avec la vitesse.
// (principe étudié dans LibreCorsa, version MIT ; réécrit pour Godot)
uniform vec3 camera;
uniform vec3 vitesse;
uniform float force = 0.0;
uniform vec3 teinte : source_color = vec3(0.75, 0.80, 0.88);
varying float voile;
const vec3 B = vec3(26.0, 15.0, 26.0);
void vertex() {
	vec3 g = VERTEX; float chute = 10.0 + 3.0 * g.x;
	vec3 p = g * B; p.y -= TIME * chute; p = mod(p - camera + B * 0.5, B) - B * 0.5 + camera;
	vec3 rel = vec3(0.8, -chute, 0.4) - vitesse; float v = length(rel); vec3 dir = rel / v;
	vec3 vue = normalize(p - camera); vec3 cote = normalize(cross(dir, vue));
	p += dir * UV.x * 0.42 * clamp(v / 14.0, 0.7, 2.2) + cote * (UV.y - 0.5) * 0.013;
	float d = length(p - camera); voile = smoothstep(0.8, 2.4, d) * (1.0 - smoothstep(8.0, 12.5, d));
	if (UV2.x > force) { p = camera - vec3(0.0, 500.0, 0.0); }
	VERTEX = p;
}
void fragment() { ALBEDO = teinte; ALPHA = voile * 0.42; }
