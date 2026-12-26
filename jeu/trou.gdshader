shader_type spatial;
render_mode blend_mix, depth_draw_never;
// Nid-de-poule : la profondeur est calculée par lancer de rayon dans une carte de hauteur.
uniform sampler2D couleur : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D relief : filter_linear, repeat_disable;
uniform float forme = 0.0;
uniform float profondeur = 0.13;
uniform float eau = 0.66;
vec2 dans(vec2 p) { return vec2((clamp(p.x, 0.004, 0.996) + forme) * 0.5, clamp(p.y, 0.004, 0.996)); }
void fragment() {
	float lod = max(0.0, log2(length(fwidth(UV)) * 420.0));
	vec3 v = vec3(dot(VIEW, TANGENT), -dot(VIEW, BINORMAL), dot(VIEW, NORMAL));
	vec2 pas = -v.xy / max(v.z, 0.22) * profondeur / 18.0;
	vec2 p = UV; float h = 0.0; float avant = -1.0; float ecart = -1.0; float carte = textureLod(relief, dans(p), 0.0).r;
	for (int i = 0; i < 18; i++) {
		if (h >= carte) { break; }
		p += pas; h += 1.0 / 18.0; avant = ecart; ecart = h - textureLod(relief, dans(p), 0.0).r;
		carte = textureLod(relief, dans(p), 0.0).r;
	}
	if (ecart > 0.0) { p -= pas * ecart / max(ecart - min(avant, 0.0), 0.001); }   // affine le point touché
	vec4 c = textureLod(couleur, dans(p), lod);
	vec3 r = textureLod(relief, dans(p), 0.0).rgb;
	vec2 pente = (r.gb - 0.502) * 2.0;
	float mouille = smoothstep(eau - 0.10, eau, r.r);
	float plein = smoothstep(eau, eau + 0.03, r.r);
	vec3 alb = c.rgb * (1.0 - 0.55 * r.r) * (1.0 - 0.45 * mouille);
	vec2 onde = vec2(sin(UV.x * 40.0 + TIME * 1.7), cos(UV.y * 36.0 + TIME * 1.3)) * 0.012;
	vec2 n = mix(-pente * 0.9, onde, plein);
	ALBEDO = mix(alb, vec3(0.12, 0.085, 0.06), plein);
	ROUGHNESS = mix(mix(0.95, 0.35, mouille), 0.04, plein);
	SPECULAR = mix(0.3, 0.9, plein);
	NORMAL = normalize(NORMAL + TANGENT * n.x - BINORMAL * n.y);
	ALPHA = max(textureLod(couleur, dans(UV), lod).a, 0.0);
}
