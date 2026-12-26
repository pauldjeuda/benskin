class_name Materiaux
# Très peu de matériaux différents : c'est ce qui rend le jeu fluide sur téléphone.
static var _m := {}
static var _t := {}

static func _tableau(noms: Array, taille: int) -> Texture2DArray:
	var k: String = noms[0]
	if not _t.has(k):
		var ims: Array[Image] = []
		for n in noms:
			var im: Image = load("res://tex/%s.jpg" % n).get_image()
			if im.is_compressed(): im.decompress()
			im.clear_mipmaps(); im.convert(Image.FORMAT_RGB8)
			if im.get_width() != taille: im.resize(taille, taille, Image.INTERPOLATE_BILINEAR)
			im.generate_mipmaps(); ims.append(im)
		var t := Texture2DArray.new(); t.create_from_images(ims); _t[k] = t
	return _t[k]

static func uni(teinte := Color.WHITE) -> ShaderMaterial:
	var k := "uni" + teinte.to_html()
	if not _m.has(k):
		var m := ShaderMaterial.new(); m.shader = load("res://uni.gdshader")
		m.set_shader_parameter("surfaces", _tableau(["mur", "tole", "beton", "terre"], 1024)); m.set_shader_parameter("details", _tableau(["facade", "enseignes"], 2048)); m.set_shader_parameter("teinte", teinte); _m[k] = m
	return _m[k]

static func trou(forme: int) -> ShaderMaterial:
	var k := "trou%d" % forme
	if not _m.has(k):
		var m := ShaderMaterial.new(); m.shader = load("res://trou.gdshader")
		m.set_shader_parameter("couleur", load("res://tex/trou.png")); m.set_shader_parameter("relief", load("res://tex/trou_h.png")); m.set_shader_parameter("forme", float(forme)); _m[k] = m
	return _m[k]

static func perso(n: String) -> StandardMaterial3D:   # peau et vêtements : une photo par personnage
	var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.roughness = 0.82; m.metallic_specular = 0.28
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if n.ends_with("_c"):
		m.albedo_texture = load("res://tex/%s.png" % n); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = 0.4; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	else: m.albedo_texture = load("res://tex/%s.jpg" % n)
	return m

static func prendre(n: String) -> Material:
	if n == "uni": return uni()
	if not _m.has(n) and n.length() < 5 and n[1].is_valid_int(): _m[n] = perso(n)
	if not _m.has(n) and n in ["route", "croix"]:
		var r := ShaderMaterial.new(); r.shader = load("res://route.gdshader"); r.set_shader_parameter("dessin", load("res://tex/%s.jpg" % n)); r.set_shader_parameter("relief", load("res://tex/asphalte.png")); r.set_shader_parameter("bruit", load("res://tex/nuages.png")); r.set_shader_parameter("lampes", 1.0 if n == "route" else 0.0)
		r.set_shader_parameter("metres", Vector2(11, 20) if n == "route" else Vector2(20, 20)); _m[n] = r
	if not _m.has(n):
		var m := StandardMaterial3D.new(); m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if n in ["palme", "feuilles"]:
			m.vertex_color_use_as_albedo = true; m.albedo_texture = load("res://tex/%s.png" % n); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.alpha_scissor_threshold = 0.45; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.roughness = 0.75
		else:
			m.albedo_texture = load("res://tex/%s.jpg" % n); m.roughness = 0.86; m.metallic_specular = 0.4
		_m[n] = m
	return _m[n]

static func appliquer(racine: Node, teinte := Color.WHITE) -> void:
	for mi: MeshInstance3D in racine.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var n := src.resource_name if src else "uni"
			mi.set_surface_override_material(i, uni(teinte) if n == "uni" else prendre(n))

static func oublier(prefixe: String, sauf: Array) -> void:   # libère les textures des personnages non affichés
	for k in _m.keys():
		if k.begins_with(prefixe) and k.length() < 5 and not (k.left(2) in sauf): _m.erase(k)

static func lueur() -> StandardMaterial3D:   # lumière additive : phares, feux, lampadaires
	if not _m.has("lueur"):
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.vertex_color_use_as_albedo = true; m.disable_fog = true; m.no_depth_test = false
		var g := Gradient.new(); g.set_color(0, Color.WHITE); g.set_color(1, Color(1, 1, 1, 0)); g.add_point(0.25, Color(1, 1, 1, 0.42)); var t := GradientTexture2D.new(); t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(1, 0.5); t.width = 64; t.height = 64
		m.albedo_texture = t; _m["lueur"] = m
	return _m["lueur"]

static func _carre(st: SurfaceTool, c: Vector3, a: Vector3, b: Vector3, k: Color) -> void:
	for q in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]: st.set_color(k); st.set_uv(Vector2(q[0] * 0.5 + 0.5, q[1] * 0.5 + 0.5)); st.add_vertex(c + a * q[0] + b * q[1])

static func phares(long: float, larg: float, moto := false) -> ArrayMesh:
	var k := "ph%.1f%.1f" % [long, larg]
	if not _m.has(k):
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var x := 0.0 if moto else larg * 0.33; var z := -long * 0.5 - 0.06; var h := 0.88 if moto else 0.68
		_carre(st, Vector3(0, 0.05, z - 4.6), Vector3(1.9, 0, 0), Vector3(0, 0, 4.6), Color(1.0, 0.86, 0.60, 0.42))
		for s in ([0] if moto else [-1, 1]): _carre(st, Vector3(s * x, h, z), Vector3(0.34, 0, 0), Vector3(0, 0.34, 0), Color(1, 0.93, 0.76, 0.95))
		_m[k] = st.commit(); _m[k].surface_set_material(0, lueur())
	return _m[k]

static func stops(long: float, larg: float, moto := false) -> ArrayMesh:
	var k := "st%.1f%.1f" % [long, larg]
	if not _m.has(k):
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var z := long * 0.5 + 0.05
		for s in ([0] if moto else [-1, 1]): _carre(st, Vector3(s * larg * 0.34, 0.76, z), Vector3(0.32, 0, 0), Vector3(0, 0.26, 0), Color(1, 0.08, 0.03, 0.95))
		_carre(st, Vector3(0, 0.05, z + 0.9), Vector3(1.0, 0, 0), Vector3(0, 0, 1.0), Color(1, 0.06, 0.02, 0.20))
		_m[k] = st.commit(); _m[k].surface_set_material(0, lueur())
	return _m[k]
