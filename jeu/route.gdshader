shader_type spatial;
// Chaussée : dessin + relief scanné (Poly Haven, CC0), flaques, lampadaires la nuit.
uniform sampler2D dessin : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : filter_linear_mipmap_anisotropic, repeat_enable;   // RV : normale, B : hauteur
uniform sampler2D bruit : filter_linear_mipmap, repeat_enable;
uniform vec2 metres = vec2(11.0, 20.0);
uniform float lampes = 1.0;
global uniform float nuit;
global uniform float eau;
global uniform float pluie;
void fragment() {
	vec2 q = UV * metres;
	vec3 r = texture(relief, q / 1.45).rgb;
	float gros = texture(relief, q / 5.3 + 0.37).b;
	vec3 c = texture(dessin, UV).rgb * (0.50 + r.b * 0.66 + gros * 0.34);
	float creux = texture(bruit, q / 13.0).r * 0.7 + texture(bruit, q / 3.7).r * 0.3;
	float mouille = clamp(eau * 2.2, 0.0, 1.0);
	float flaque = smoothstep(0.0, 0.20, eau * 0.44 - (creux - 0.10)) * step(0.04, eau);
	c *= mix(1.0, 0.56, mouille); c = mix(c, c * 0.55 + vec3(0.012, 0.010, 0.008), flaque);
	vec2 n = (r.rg - 0.5) * 2.0 * (1.0 - mouille * 0.55) * (1.0 - flaque);
	vec2 o = (vec2(texture(bruit, q * 0.55 + vec2(TIME * 0.9, -TIME * 0.6)).r, texture(bruit, q * 0.62 + vec2(-TIME * 0.7, TIME * 0.8) + 0.4).r) - 0.5) * 0.10 * (0.25 + pluie) * flaque;
	NORMAL = normalize(NORMAL + TANGENT * (n.x * 0.8 + o.x) - BINORMAL * (n.y * 0.8 + o.y));
	ALBEDO = c;
	ROUGHNESS = mix(mix(0.95 - r.b * 0.16, 0.34, mouille), 0.07, flaque);
	SPECULAR = mix(0.35, 0.62, max(mouille * 0.6, flaque)) * mix(1.0, 0.38, nuit);
	float a = min(UV.y, 1.0 - UV.y) * metres.y; float x = q.x - metres.x * 0.5;
	float l = (exp(-(x - 4.4) * (x - 4.4) * 0.11) + exp(-(x + 4.4) * (x + 4.4) * 0.11)) * exp(-a * a * 0.045) * lampes + 0.16 * (1.0 - lampes);
	EMISSION = c * vec3(1.0, 0.66, 0.34) * l * nuit * (2.6 + 2.6 * flaque);
}
