shader_type spatial;
// Un seul matériau pour tout le décor, les véhicules et les accessoires.
// UV2.x = numéro de texture (0 = aucune) ; UV2.y = 1 : peinture teintable, 2+e : lumière.
uniform sampler2DArray surfaces : source_color, filter_linear_mipmap_anisotropic, repeat_enable;   // mur, tôle, béton, terre
uniform sampler2DArray details : source_color, filter_linear_mipmap_anisotropic, repeat_disable;   // façades, enseignes
uniform vec3 teinte : source_color = vec3(1.0);
global uniform float nuit;
global uniform float eau;
varying flat float couche;
varying flat float effet;
varying vec3 coul;
varying float haut;
varying float plat;
void vertex() {
	couche = floor(UV2.x + 0.5); effet = UV2.y; coul = COLOR.rgb;
	haut = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	plat = smoothstep(0.5, 0.95, (MODEL_MATRIX * vec4(NORMAL, 0.0)).y);
}
void fragment() {
	vec3 c = coul; vec3 e = vec3(0.0); float mouille = clamp(eau * 2.2, 0.0, 1.0);
	if (couche > 4.5) {
		vec3 t = texture(details, vec3(UV, couche - 5.0)).rgb; c *= t; ROUGHNESS = 0.62; SPECULAR = 0.4;
		if (couche > 5.5) { e = t * nuit * 0.55; }                         // enseignes éclairées
		else {                                                             // vitrines et fenêtres allumées
			vec2 k = floor(UV * 4.0); float n = k.x + k.y * 4.0;
			float vitrine = step(4.5, n) * step(n, 7.5); float fenetre = step(n, 0.5);
			e = (t * vec3(1.0, 0.74, 0.42) * vitrine * 1.5 + vec3(1.0, 0.68, 0.34) * fenetre * (0.10 + t.b * 0.7)) * nuit;
		}
	} else if (couche > 0.5) {
		c *= texture(surfaces, vec3(UV, couche - 1.0)).rgb;
		ROUGHNESS = couche > 1.5 && couche < 2.5 ? 0.55 : 0.92; SPECULAR = 0.35;
	} else {
		ROUGHNESS = UV.x; METALLIC = UV.y; SPECULAR = 0.5;
		if (effet > 2.9) { e = c * nuit * 5.0; }                            // lampadaires : la nuit seulement
		else if (effet > 1.9) { e = c * (effet - 2.0) * (1.0 + nuit * 2.5); }
		else if (effet > 0.5) { c *= teinte; }
	}
	c *= mix(1.0, 0.62, mouille * plat); ROUGHNESS = mix(ROUGHNESS, min(ROUGHNESS, 0.32), mouille * plat);
	ALBEDO = c;
	EMISSION = e + c * vec3(1.0, 0.68, 0.38) * nuit * 0.30 * exp(-max(haut, 0.0) * 0.28);
}
