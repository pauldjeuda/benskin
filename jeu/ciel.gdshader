shader_type sky;
// Ciel : dégradé selon l'heure, disque du soleil, nuages, étoiles.
uniform sampler2D bruit : filter_linear_mipmap, repeat_enable;
uniform float tic = 0.0;   // changé de temps en temps pour rafraîchir les reflets
global uniform float nuit;
global uniform float nuages;
global uniform float vent;
global uniform vec4 ciel_haut : source_color;
global uniform vec4 ciel_bas : source_color;
global uniform vec4 ciel_nue : source_color;
void sky() {
	float h = clamp(EYEDIR.y, 0.0, 1.0);
	vec3 c = mix(ciel_bas.rgb, ciel_haut.rgb, 1.0 - pow(1.0 - h, 3.2));
	float s = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
	if (LIGHT0_ENABLED) {
		c += LIGHT0_COLOR * (pow(s, 6.0) * 0.16 + pow(s, 60.0) * 0.30 + smoothstep(0.9991, 0.9995, s) * 4.0) * (1.0 - nuages * 0.8) * min(LIGHT0_ENERGY, 1.0);
	}
	if (EYEDIR.y > 0.01) {
		vec2 p = EYEDIR.xz / (EYEDIR.y + 0.16);
		float n = texture(bruit, p * 0.10 + vec2(vent * 0.010, 0.0)).r * 0.65 + texture(bruit, p * 0.27 + vec2(vent * 0.017, 0.3)).r * 0.35;
		float n2 = texture(bruit, (p + LIGHT0_DIRECTION.xz * 0.35) * 0.10 + vec2(vent * 0.010, 0.0)).r;
		float seuil = mix(0.72, 0.16, nuages);
		float m = smoothstep(seuil, seuil + 0.20, n) * smoothstep(0.01, 0.14, EYEDIR.y);
		vec3 nue = ciel_nue.rgb * mix(1.0, 0.62, clamp((n2 - seuil) * 2.6, 0.0, 1.0));
		float etoile = step(0.9965, fract(sin(dot(floor(EYEDIR.xz / (abs(EYEDIR.y) + 0.4) * 330.0), vec2(12.99, 78.23))) * 43758.5)) * smoothstep(0.55, 1.0, nuit);
		c += vec3(etoile * 0.75) * (1.0 - m);
		c = mix(c, nue, m * mix(0.92, 0.985, nuages));
	}
	COLOR = c + tic * 0.0;
}
