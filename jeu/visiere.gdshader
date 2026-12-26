shader_type canvas_item;
// Gouttes qui glissent sur l'écran quand il pleut fort.
uniform float force = 0.0;
uniform float allure = 0.0;
float h(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void fragment() {
	vec2 uv = UV; vec2 c = uv - 0.5; float d = length(c);
	vec2 q = (uv - c / max(d, 0.001) * TIME * 0.10 * allure + vec2(0.0, -TIME * 0.05)) * vec2(15.0, 30.0);
	vec2 i = floor(q); vec2 f = fract(q) - 0.5; float k = h(i);
	vec2 o = f - vec2(k - 0.5, fract(k * 17.3) - 0.5) * 0.5; float g = smoothstep(0.20, 0.05, length(o * vec2(1.0, 0.8)));
	float vu = g * step(1.0 - force * 0.30, fract(k * 7.7)) * smoothstep(0.12, 0.5, d);
	COLOR = vec4(mix(vec3(0.35, 0.40, 0.46), vec3(1.0), smoothstep(0.0, 0.14, -o.y)), vu * 0.30);
}
