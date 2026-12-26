class_name Meteo extends Node3D
# Heure du jour, nuages, pluie, eau sur la route. 1 h de jeu = 12 s de conduite.
#        heure  ciel haut            horizon              soleil               force  ambiance             nuit
const H := [
	[0.0, Color(0.016, 0.028, 0.080), Color(0.075, 0.090, 0.180), Color(0.45, 0.56, 0.90), 0.20, Color(0.36, 0.42, 0.62), 1.0],
	[5.3, Color(0.016, 0.028, 0.080), Color(0.080, 0.092, 0.180), Color(0.45, 0.56, 0.90), 0.20, Color(0.36, 0.42, 0.62), 1.0],
	[6.3, Color(0.17, 0.24, 0.46), Color(0.98, 0.58, 0.38), Color(1.0, 0.62, 0.38), 0.85, Color(0.52, 0.48, 0.56), 0.35],
	[7.6, Color(0.15, 0.35, 0.68), Color(0.70, 0.66, 0.60), Color(1.0, 0.84, 0.64), 1.05, Color(0.50, 0.55, 0.66), 0.0],
	[12.0, Color(0.09, 0.29, 0.66), Color(0.45, 0.62, 0.79), Color(1.0, 0.94, 0.82), 1.12, Color(0.48, 0.57, 0.72), 0.0],
	[16.5, Color(0.12, 0.31, 0.63), Color(0.68, 0.64, 0.56), Color(1.0, 0.84, 0.62), 1.08, Color(0.50, 0.54, 0.64), 0.0],
	[17.9, Color(0.19, 0.22, 0.46), Color(1.0, 0.52, 0.28), Color(1.0, 0.55, 0.28), 1.05, Color(0.60, 0.50, 0.56), 0.30],
	[18.8, Color(0.05, 0.06, 0.17), Color(0.46, 0.24, 0.28), Color(0.62, 0.46, 0.60), 0.28, Color(0.40, 0.40, 0.58), 0.90],
	[19.5, Color(0.016, 0.028, 0.080), Color(0.080, 0.092, 0.180), Color(0.45, 0.56, 0.90), 0.20, Color(0.36, 0.42, 0.62), 1.0],
	[24.0, Color(0.016, 0.028, 0.080), Color(0.075, 0.090, 0.180), Color(0.45, 0.56, 0.90), 0.20, Color(0.36, 0.42, 0.62), 1.0]]

var heure := 15.5
var nuit := 0.0
var couvert := 0.25
var pluie := 0.0
var eau := 0.0
var but_couvert := 0.25
var but_pluie := 0.0
var t_suite := 50.0
var eclair := 0.0
var t_tonnerre := -1.0
var t_foudre := 12.0
var vent := 0.0
var fige := false            # menu : belle lumière fixe
var soleil: DirectionalLight3D
var env: Environment
var mat_ciel: ShaderMaterial
var mat_pluie: ShaderMaterial
var gouttes: MeshInstance3D
var _tic := 0.0
var _rend := 0.0
signal tonne

func _init() -> void:
	env = Environment.new(); mat_ciel = ShaderMaterial.new(); mat_ciel.shader = load("res://ciel.gdshader"); mat_ciel.set_shader_parameter("bruit", load("res://tex/nuages.png"))
	env.sky = Sky.new(); env.sky.sky_material = mat_ciel; env.sky.radiance_size = Sky.RADIANCE_SIZE_64; env.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL; env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.tonemap_white = 6.0; env.adjustment_enabled = true; env.adjustment_saturation = 1.16; env.adjustment_contrast = 1.03; env.fog_enabled = true; env.fog_sky_affect = 0.0
	env.glow_intensity = 0.30; env.glow_bloom = 0.0; env.glow_hdr_threshold = 1.25; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	soleil = DirectionalLight3D.new(); soleil.shadow_enabled = true; soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; soleil.shadow_blur = 1.1; soleil.shadow_opacity = 0.9; add_child(soleil)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var r := RandomNumberGenerator.new(); r.seed = 3
	for i in 1500:
		var g := Vector3(r.randf(), r.randf(), r.randf()); var k := r.randf()
		for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]: st.set_uv(Vector2(q[0], q[1])); st.set_uv2(Vector2(k, 0)); st.add_vertex(g)
	mat_pluie = ShaderMaterial.new(); mat_pluie.shader = load("res://pluie.gdshader"); gouttes = MeshInstance3D.new(); gouttes.mesh = st.commit(); gouttes.material_override = mat_pluie
	gouttes.custom_aabb = AABB(Vector3(-1e5, -1e5, -1e5), Vector3(2e5, 2e5, 2e5)); gouttes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; gouttes.visible = false; add_child(gouttes)

func commencer(h: float, choix_h: int, choix_m: int) -> void:
	heure = [h, 15.0, 17.8, 21.5][choix_h]; fige = false; t_suite = randf_range(35, 60)
	but_couvert = randf_range(0.10, 0.45); but_pluie = 0.0; pluie = 0.0; eau = 0.0; couvert = but_couvert
	if choix_m == 2: but_couvert = 1.0; couvert = 1.0; but_pluie = 0.8; pluie = 0.8; eau = 0.6
	_tic = 99

func menu() -> void: fige = true; pluie = 0; but_pluie = 0; eau = 0; couvert = 0.3; _tic = 99

func adherence() -> float: return 1.0 - 0.34 * clampf(eau * 1.3, 0, 1)

func avancer(d: float, choix_h: int, choix_m: int, cam: Camera3D, v_cam: Vector3) -> void:
	vent += d
	if not fige:
		if choix_h == 0: heure = fmod(heure + d / 12.0, 24.0)
		t_suite -= d
		if t_suite < 0 and choix_m == 0:
			t_suite = randf_range(45, 85); var r := randf()
			if pluie > 0.1: but_pluie = 0.0 if r < 0.65 else randf_range(0.3, 1.0); but_couvert = randf_range(0.3, 0.8) if but_pluie == 0 else 1.0
			elif couvert > 0.7 and r < 0.55: but_pluie = randf_range(0.35, 1.0); but_couvert = 1.0
			elif r < 0.45: but_couvert = 0.85
			else: but_couvert = randf_range(0.08, 0.5)
		if choix_m == 1: but_pluie = 0; but_couvert = minf(but_couvert, 0.35)
		if choix_m == 2: but_pluie = 0.75 + 0.2 * sin(vent * 0.05); but_couvert = 1
		couvert = move_toward(couvert, but_couvert, d * 0.07); pluie = move_toward(pluie, but_pluie, d * 0.06)
		eau = clampf(eau + d * (pluie * 0.040 - (0.006 + 0.012 * (1.0 - couvert))), 0.0, 0.25 + 0.75 * maxf(pluie, eau))
		if pluie > 0.7:
			t_foudre -= d
			if t_foudre < 0: t_foudre = randf_range(12, 30); eclair = 1.0; t_tonnerre = randf_range(0.7, 2.0)
	if t_tonnerre > 0:
		t_tonnerre -= d
		if t_tonnerre <= 0: tonne.emit()
	eclair = maxf(0, eclair - d * 3.5)
	var h := 8.4 if fige else heure; var i := 0
	while i < H.size() - 2 and H[i + 1][0] <= h: i += 1
	var a: Array = H[i]; var b: Array = H[i + 1]; var f: float = (h - a[0]) / (b[0] - a[0]); var L := func(k: int): return a[k].lerp(b[k], f) if a[k] is Color else lerpf(a[k], b[k], f)
	nuit = L.call(6); var clair := 1.0 - nuit * 0.86; var gris := smoothstep(0.55, 1.0, couvert)
	var haut: Color = L.call(1).lerp(Color(0.36, 0.40, 0.45) * clair, gris * 0.88); var bas: Color = L.call(2).lerp(Color(0.56, 0.59, 0.62) * clair, gris * 0.85); var amb: Color = L.call(5).lerp(Color(0.92, 0.96, 1.02) * lerpf(clair, 1.0, 0.25), gris * 0.6)
	if eclair > 0: var z := eclair * (0.6 + 0.4 * sin(vent * 70)); haut = haut.lerp(Color(0.8, 0.85, 1), z * 0.7); bas = bas.lerp(Color(0.8, 0.85, 1), z * 0.6); amb = amb.lerp(Color(1, 1, 1.1), z * 0.8)
	var nue: Color = (Color(1.0, 0.97, 0.93) * clair).lerp(L.call(2), 0.35 + 0.3 * nuit).lerp(Color(0.66, 0.69, 0.73) * clair, gris * 0.8)
	soleil.light_color = L.call(3); soleil.light_energy = L.call(4) * (1.0 - 0.86 * gris); soleil.shadow_opacity = 0.9 - 0.5 * gris
	var jour := clampf((h - 6.0) / 12.0, 0, 1); soleil.rotation_degrees = Vector3(-38, 212, 0) if fige else (Vector3(-48, 30, 0) if nuit > 0.88 else Vector3(-(10.0 + 52.0 * sin(jour * PI)), lerpf(75, 18, jour), 0))
	env.ambient_light_color = amb; env.ambient_light_energy = 0.84 + 0.16 * nuit + 0.22 * gris; env.fog_light_color = bas.lerp(haut, 0.12); env.fog_density = 0.0021 + 0.0075 * pluie + 0.0018 * gris
	var G := RenderingServer
	G.global_shader_parameter_set("nuit", nuit); G.global_shader_parameter_set("eau", eau); G.global_shader_parameter_set("pluie", pluie); G.global_shader_parameter_set("nuages", couvert); G.global_shader_parameter_set("vent", vent)
	G.global_shader_parameter_set("ciel_haut", haut); G.global_shader_parameter_set("ciel_bas", bas); G.global_shader_parameter_set("ciel_nue", nue)
	_tic += d
	if _tic > 5.0: _tic = 0.0; mat_ciel.set_shader_parameter("tic", vent)
	gouttes.visible = pluie > 0.02
	if gouttes.visible: mat_pluie.set_shader_parameter("camera", cam.global_position); mat_pluie.set_shader_parameter("vitesse", v_cam); mat_pluie.set_shader_parameter("force", pluie); mat_pluie.set_shader_parameter("teinte", Color(0.72, 0.77, 0.85) * (0.35 + 0.65 * clair))

func texte() -> String:
	var m := int(heure * 60) % 1440
	return "%d h %02d" % [m / 60, m % 60]
