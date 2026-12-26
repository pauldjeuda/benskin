class_name Hud extends CanvasLayer
# Affichage : jeu, négociation, menu, paramètres, fin de partie.
signal demarrer
signal reponse(action: String, choisis: Array)

const NOIR := Color(0.09, 0.075, 0.07, 0.86)
const JAUNE := Color(1.0, 0.78, 0.10)
const CREME := Color(1.0, 0.96, 0.88)
const BRUN := Color(0.12, 0.08, 0.05)
const SENS := {"gauche": "à gauche", "droit": "tout droit", "droite": "à droite"}
var jeu
var f_titre: Font = load("res://font/bangers-latin-400-normal.ttf")
var f_gras: Font = load("res://font/barlow-condensed-latin-800-normal.ttf")
var f_txt: Font = load("res://font/barlow-condensed-latin-600-normal.ttf")
var racine: Control
var jeu_ui: Control
var l_argent: Label
var l_dist: Label
var b_sante: ProgressBar
var gps: PanelContainer
var gps_f: Fleche
var gps_t: Label
var gps_n: Label
var carte: Carte
var fl_p := {}
var choix_ui: HBoxContainer
var fl := {}
var cartes := []
var l_msg: Label
var nego: PanelContainer
var bt_frein: Control
var bt_klaxon: Control
var bt_gaz: Control
var bt_demi: Control
var guidon: Control
var bt_g := {}
var cotes := []                          # commandes à placer selon la main
var ecran_pause: Control
var ecran: Control
var flash: ColorRect
var tw: Tween
var b_temps: ProgressBar
var pris: Array = []
var onglet := 0
var b_ess: ProgressBar
var l_heure: Label
var meteo_ic: Ciel
var bt_vue: Control
var cadran: Cadran
var visiere: ColorRect
var toast: PanelContainer
var file: Array = []

class Ciel extends Control:               # petit soleil, lune, nuage ou pluie
	var k := 0
	func _init(t := 40) -> void: custom_minimum_size = Vector2(t, t); mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER
	func mettre(q: int) -> void:
		if q != k: k = q; queue_redraw()
	func _draw() -> void:
		var o := size / 2; var r := minf(size.x, size.y) / 2; var j := Color(1, 0.80, 0.2); var g := Color(0.86, 0.89, 0.93)
		if k == 0:
			draw_circle(o, r * 0.48, j, true, -1, true)
			for i in 8: var v := Vector2.from_angle(i * PI / 4); draw_line(o + v * r * 0.64, o + v * r * 0.92, j, r * 0.13, true)
		elif k == 1: draw_circle(o, r * 0.62, Color(0.93, 0.93, 0.82), true, -1, true); draw_circle(o + Vector2(r * 0.30, -r * 0.18), r * 0.52, Color(0.10, 0.085, 0.08), true, -1, true)
		else:
			for c in [[-0.36, 0.06, 0.32], [0.05, -0.16, 0.42], [0.42, 0.08, 0.30]]: draw_circle(o + Vector2(c[0], c[1]) * r, c[2] * r, g, true, -1, true)
			draw_rect(Rect2(o + Vector2(-0.38, 0.02) * r, Vector2(0.82, 0.36) * r), g)
			if k == 3: for i in 3: draw_line(o + Vector2(-0.34 + i * 0.36, 0.52) * r, o + Vector2(-0.46 + i * 0.36, 0.90) * r, Color(0.35, 0.68, 1), r * 0.12, true)

class Cadran extends Control:             # compteur : vitesse, rapport, régime
	var v := 0; var g := 1; var t := 0.0; var f1: Font; var f2: Font
	func _init() -> void: mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var o := Vector2(size.x / 2, size.y * 0.62); var r := size.y * 0.56; draw_circle(o, r + 7, Color(0.08, 0.065, 0.06, 0.72), true, -1, true)
		draw_arc(o, r - 6, PI * 0.80, PI * 2.20, 40, Color(1, 1, 1, 0.16), 9, true); var a := PI * (0.80 + 1.40 * clampf(t, 0, 1)); draw_arc(o, r - 6, PI * 0.80, a, 40, Color(1, 0.78, 0.1) if t < 0.86 else Color(1, 0.28, 0.16), 9, true)
		var s := str(v); var z := f1.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 60); draw_string(f1, o + Vector2(-z.x / 2, 16), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 60, Color(1, 0.96, 0.88))
		z = f2.get_string_size("km/h", HORIZONTAL_ALIGNMENT_LEFT, -1, 20); draw_string(f2, o + Vector2(-z.x / 2, 38), "km/h", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, 0.7))
		if g > 0: s = str(g); z = f1.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 26); draw_string(f1, o + Vector2(-z.x / 2, -r * 0.52), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1, 0.78, 0.1))

class Fleche extends Control:             # flèche de direction dessinée
	var sens := "droit"
	var c := Color.WHITE
	func _init(s := "droit", k := Color.WHITE, t := 56) -> void: sens = s; c = k; custom_minimum_size = Vector2(t, t); mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER
	func _draw() -> void:
		var t := minf(size.x, size.y); var o := size / 2; var e := t / 56.0; var w := 8.5 * e
		var p := func(x: float, y: float) -> Vector2: return o + Vector2(x * (-1 if sens == "gauche" else 1), y) * e
		if sens == "droit":
			draw_line(p.call(0, 23), p.call(0, -8), c, w, true); draw_colored_polygon([p.call(-15, -6), p.call(15, -6), p.call(0, -25)], c)
		elif sens == "demi":
			var l := PackedVector2Array([p.call(13, 24), p.call(13, -6)])
			for i in 9: var a := -i * PI / 8; l.append(p.call(cos(a) * 13, -6 + sin(a) * 13))
			l.append(p.call(-13, 4)); draw_polyline(l, c, w, true); draw_colored_polygon([p.call(-27, 3), p.call(1, 3), p.call(-13, 22)], c)
		elif sens in ["g_gauche", "g_droite"]:
			var k := -1.0 if sens == "g_gauche" else 1.0; draw_colored_polygon([p.call(-10 * k, -20), p.call(16 * k, 0), p.call(-10 * k, 20)], c)
		else:
			draw_polyline([p.call(-13, 23), p.call(-13, -2), p.call(-9, -9), p.call(-3, -10), p.call(8, -10)], c, w, true); draw_colored_polygon([p.call(6, -25), p.call(6, 5), p.call(25, -10)], c)
	func mettre(s: String, k: Color) -> void:
		if s != sens or k != c: sens = s; c = k; queue_redraw()

class Humeur extends Control:             # visage du client : content, pressé, énervé
	var v := 1.0
	func _init(t := 58) -> void: custom_minimum_size = Vector2(t, t); mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER
	static func teinte(q: float) -> Color: return Color(0.36, 0.85, 0.42).lerp(Color(1, 0.78, 0.1), clampf((1 - q) * 2, 0, 1)) if q > 0.5 else Color(1, 0.78, 0.1).lerp(Color(1, 0.24, 0.16), clampf(1 - q * 2, 0, 1))
	func mettre(q: float) -> void:
		if absf(q - v) > 0.01: v = q; queue_redraw()
	func _draw() -> void:
		var o := size / 2; var r := minf(size.x, size.y) / 2 - 2; var k := Color(0.13, 0.08, 0.05); draw_circle(o, r, teinte(v), true, -1, true)
		for s in [-1, 1]:
			draw_circle(o + Vector2(s * r * 0.36, -r * 0.12), r * 0.12, k, true, -1, true)
			if v < 0.4: draw_line(o + Vector2(s * r * 0.16, -r * 0.30), o + Vector2(s * r * 0.56, -r * 0.50), k, r * 0.12, true)
		var y := lerpf(-0.30, 0.32, clampf(v * 1.2 - 0.1, 0, 1)); var l := PackedVector2Array()
		for i in 9: var q := i / 4.0 - 1; l.append(o + Vector2(q * r * 0.42, r * (0.42 - y * 0.5 + (1 - q * q) * y)))
		draw_polyline(l, k, r * 0.12, true)

func _style(c: Color, r := 22, mg := 18, bord := 0, cb := JAUNE) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(r); s.set_content_margin_all(mg); s.anti_aliasing = true
	if bord > 0: s.set_border_width_all(bord); s.border_color = cb
	return s
func _label(t: String, f: Font, taille: int, c := CREME, centre := false) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_override("font", f); l.add_theme_font_size_override("font_size", taille); l.add_theme_color_override("font_color", c); l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if centre: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l
func _barre(c: Color, h := 16) -> ProgressBar:
	var b := ProgressBar.new(); b.show_percentage = false; b.custom_minimum_size = Vector2(0, h); b.value = 100; b.step = 0.1; b.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_stylebox_override("background", _style(Color(1, 1, 1, 0.17), h / 2, 0)); b.add_theme_stylebox_override("fill", _style(c, h / 2, 0))
	return b
func _bouton(t: String, c: Color, ct: Color, taille := 40, h := 100) -> Button:
	var b := Button.new(); b.text = t; b.focus_mode = Control.FOCUS_NONE; b.custom_minimum_size = Vector2(0, h); b.add_theme_font_override("font", f_gras); b.add_theme_font_size_override("font_size", taille)
	for n in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]: b.add_theme_color_override(n, ct)
	b.add_theme_color_override("font_disabled_color", Color(ct, 0.45))
	b.add_theme_stylebox_override("normal", _style(c, 24, 12)); b.add_theme_stylebox_override("hover", _style(c, 24, 12)); b.add_theme_stylebox_override("pressed", _style(c.darkened(0.15), 24, 12)); b.add_theme_stylebox_override("disabled", _style(Color(c, c.a * 0.45), 24, 12))
	return b
func _panneau(p: Node, mg := 18, c := NOIR) -> PanelContainer:
	var q := PanelContainer.new(); q.add_theme_stylebox_override("panel", _style(c, 26, mg)); q.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(q)
	return q
func _boite(p: Node, vert := true, ecart := 10) -> BoxContainer:
	var b: BoxContainer = VBoxContainer.new() if vert else HBoxContainer.new(); b.add_theme_constant_override("separation", ecart); b.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(b)
	return b
func _placer(c: Control, g: float, h: float, d: float, b: float, dg: float, dh: float, dd: float, db: float) -> void:
	c.anchor_left = g; c.anchor_top = h; c.anchor_right = d; c.anchor_bottom = b; c.offset_left = dg; c.offset_top = dh; c.offset_right = dd; c.offset_bottom = db
func _large(c: Control) -> Control: c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; return c

func _ready() -> void:
	racine = Control.new(); racine.set_anchors_preset(Control.PRESET_FULL_RECT); racine.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(racine)
	flash = ColorRect.new(); flash.set_anchors_preset(Control.PRESET_FULL_RECT); flash.color = Color(0, 0, 0, 0); flash.mouse_filter = Control.MOUSE_FILTER_IGNORE; racine.add_child(flash)
	visiere = ColorRect.new(); visiere.set_anchors_preset(Control.PRESET_FULL_RECT); visiere.mouse_filter = Control.MOUSE_FILTER_IGNORE; var mv := ShaderMaterial.new(); mv.shader = load("res://visiere.gdshader"); visiere.material = mv; visiere.visible = false; racine.add_child(visiere)
	jeu_ui = Control.new(); jeu_ui.set_anchors_preset(Control.PRESET_FULL_RECT); jeu_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE; racine.add_child(jeu_ui)
	var a := _panneau(jeu_ui, 14); _placer(a, 0, 0, 0, 0, 20, 36, 236, 122); l_argent = _label("0 F", f_titre, 50, JAUNE); l_argent.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; a.add_child(l_argent)
	var s := _panneau(jeu_ui, 14); _placer(s, 1, 0, 1, 0, -236, 36, -20, 122); var vb := _boite(s, true, 1); l_dist = _label("0 m", f_gras, 24, JAUNE); l_dist.visible = false; vb.alignment = BoxContainer.ALIGNMENT_CENTER; vb.add_child(l_dist)
	for q in ["Moto", "Essence"]:
		var li := _boite(vb, false, 8); var n_ := _label(q, f_txt, 22, Color(1, 1, 1, 0.85)); n_.custom_minimum_size.x = 66; li.add_child(n_); var br := _barre(Color(0.35, 0.85, 0.4) if q == "Moto" else Color(1.0, 0.62, 0.12), 13); li.add_child(_large(br))
		if q == "Moto": b_sante = br
		else: b_ess = br
	var hc_ := _panneau(jeu_ui, 8); _placer(hc_, 0.5, 0, 0.5, 0, -116, 36, 24, 122); var bh := _boite(hc_, false, 8); bh.alignment = BoxContainer.ALIGNMENT_CENTER; meteo_ic = Ciel.new(40); bh.add_child(meteo_ic); l_heure = _label("", f_gras, 28); l_heure.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; bh.add_child(l_heure)
	bt_vue = _panneau(jeu_ui, 6); _placer(bt_vue, 0.5, 0, 0.5, 0, 32, 36, 116, 122); var lv := _label("II", f_gras, 44, JAUNE, true); lv.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; bt_vue.add_child(lv)
	cadran = Cadran.new(); cadran.f1 = f_gras; cadran.f2 = f_txt;  jeu_ui.add_child(cadran)
	gps = _panneau(jeu_ui, 12); _placer(gps, 0, 1, 1, 1, 16, -286, -16, -16); var hg := _boite(gps, false, 14)
	var gi := _boite(hg, true, 2); gi.custom_minimum_size.x = 186; gi.alignment = BoxContainer.ALIGNMENT_CENTER; gps_f = Fleche.new("droit", JAUNE, 88); gps_f.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; gi.add_child(gps_f)
	gps_t = _label("", f_gras, 44, JAUNE, true); gi.add_child(gps_t); gps_n = _label("", f_txt, 27, CREME, true); gps_n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; gi.add_child(gps_n)
	var cadre := PanelContainer.new(); cadre.add_theme_stylebox_override("panel", _style(Color(0, 0, 0, 0), 16, 0)); cadre.clip_children = CanvasItem.CLIP_CHILDREN_ONLY; cadre.add_theme_stylebox_override("panel", _style(Color.WHITE, 16, 0)); cadre.mouse_filter = Control.MOUSE_FILTER_IGNORE; hg.add_child(_large(cadre)); carte = Carte.new(); carte.jeu = jeu
	var sv := SubViewport.new(); sv.size = Vector2i(928, 492); sv.disable_3d = true; sv.size_2d_override = Vector2i(464, 246); sv.size_2d_override_stretch = true; sv.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(sv); carte.size = Vector2(464, 246); sv.add_child(carte)
	var vue := TextureRect.new(); vue.texture = sv.get_texture(); vue.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; vue.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; vue.mouse_filter = Control.MOUSE_FILTER_IGNORE; cadre.add_child(vue)
	for i in 2:
		var c := _panneau(jeu_ui, 14); _placer(c, 0.5 * i, 0, 0.5 + 0.5 * i, 0, 20 if i == 0 else 8, 134, -8 if i == 0 else -20, 238); var hc := _boite(c, false, 12); var f := Humeur.new(); hc.add_child(f); var v := _boite(hc, true, 5); _large(v)
		var l := _label("", f_gras, 28); l.clip_text = true; v.add_child(l); var b := _barre(JAUNE, 18); v.add_child(b); c.visible = false; cartes.append({c = c, f = f, l = l, b = b})
	choix_ui = _boite(jeu_ui, false, 16); _placer(choix_ui, 0.5, 0, 0.5, 0, -200, 254, 200, 374); choix_ui.alignment = BoxContainer.ALIGNMENT_CENTER
	for k in ["gauche", "droit", "droite"]: var bp := _panneau(choix_ui, 12); fl[k] = Fleche.new(k, CREME, 96); bp.add_child(fl[k]); fl_p[k] = bp
	l_msg = _label("", f_titre, 50, CREME, true); l_msg.add_theme_constant_override("outline_size", 16); l_msg.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.04, 0.9)); l_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _placer(l_msg, 0, 0, 1, 0, 30, 385, -30, 510); jeu_ui.add_child(l_msg)
	bt_gaz = _rond("GAZ", Color(0.10, 0.52, 0.24, 0.72), 46, 100); bt_frein = _rond("Frein", Color(0.75, 0.12, 0.08, 0.70), 34, 80); bt_klaxon = _rond("Klaxon", Color(0.1, 0.08, 0.07, 0.62), 27, 60)
	bt_demi = _rond("", Color(0.1, 0.08, 0.07, 0.62), 24, 60); bt_demi.get_child(0).queue_free(); bt_demi.add_child(Fleche.new("demi", JAUNE, 70))
	guidon = Control.new(); guidon.mouse_filter = Control.MOUSE_FILTER_IGNORE; jeu_ui.add_child(guidon)
	for k in ["g_gauche", "g_droite"]:
		var q := _rond("", Color(0.1, 0.08, 0.07, 0.62), 24, 40); q.get_child(0).queue_free(); q.add_child(Fleche.new(k, CREME, 96)); bt_g[k] = q
	var piste := _panneau(guidon, 6, Color(0.1, 0.08, 0.07, 0.45)); piste.set_anchors_preset(Control.PRESET_FULL_RECT); var lg := _label("‹   Glisse ici   ›", f_gras, 30, Color(1, 0.96, 0.88, 0.85), true); lg.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; piste.add_child(lg)
	#        commande   marge du bord, largeur, bas, hauteur ; côté du pouce droit = true
	cotes = [[bt_gaz, true, 18, 196, 302, 196], [bt_frein, true, 224, 146, 302, 146], [cadran, true, 34, 160, 508, 132], [bt_klaxon, false, 18, 112, 484, 112], [bt_demi, false, 142, 112, 484, 112], [guidon, false, 18, 318, 302, 164], [bt_g.g_gauche, false, 18, 154, 302, 164], [bt_g.g_droite, false, 182, 154, 302, 164]]
	jeu_ui.visible = false

func _rond(t: String, c: Color, taille := 32, rayon := 80) -> PanelContainer:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", _style(c, rayon, 6, 4, Color(1, 1, 1, 0.35))); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; jeu_ui.add_child(p); var l := _label(t, f_gras, taille, CREME, true); l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; p.add_child(l)
	return p

func zone(p: Vector2) -> String:
	if not jeu_ui.visible: return ""
	if bt_vue.get_global_rect().grow(12).has_point(p): return "pause"
	if nego: return "rien"
	if choix_ui.visible:
		for k in fl_p: if fl_p[k].get_global_rect().grow(8).has_point(p): return "va_" + k
	if bt_frein.get_global_rect().grow_individual(14, 60, 8, 12).has_point(p) and not bt_gaz.get_global_rect().has_point(p): return "frein"      # zones de toucher plus larges que le dessin
	if bt_gaz.get_global_rect().grow_individual(8, 14, 18, 12).has_point(p): return "gaz"
	if bt_klaxon.get_global_rect().grow(8).has_point(p): return "klaxon"
	if bt_demi.visible and bt_demi.get_global_rect().grow(8).has_point(p): return "demi"
	if jeu.profil.manette == 1: for k in bt_g: if bt_g[k].get_global_rect().grow_individual(8, 12, 5, 12).has_point(p): return k
	return ""

func _process(_d: float) -> void:         # sur écran large, l'interface reste en colonne
	var t := get_viewport().get_visible_rect().size; var marge := maxf(0.0, (t.x - t.y * 0.62) / 2)
	var haut := 0.0; var bas := 0.0
	if OS.has_feature("mobile"):            # encoche et barre d'accueil du téléphone
		var z := DisplayServer.get_display_safe_area(); var f := DisplayServer.window_get_size(); var e := t.y / maxf(f.y, 1); haut = maxf(0, z.position.y * e - 14); bas = clampf((f.y - z.end.y) * e - 8, 0, 70)
	racine.offset_left = marge; racine.offset_right = -marge; jeu_ui.offset_top = haut; jeu_ui.offset_bottom = -bas
	if ecran and not ecran.has_meta("charge"): ecran.offset_bottom = -bas

func _nettoyer() -> void:
	if ecran: ecran.queue_free()
	ecran = Control.new(); ecran.set_anchors_preset(Control.PRESET_FULL_RECT); ecran.mouse_filter = Control.MOUSE_FILTER_IGNORE; racine.add_child(ecran)

func _ombre(bas: bool, a := 0.88) -> TextureRect:
	var g := Gradient.new(); g.set_color(0, Color(0.05, 0.03, 0.03, 0.0 if bas else a)); g.set_color(1, Color(0.05, 0.03, 0.03, a if bas else 0.0)); var t := GradientTexture2D.new(); t.gradient = g; t.fill_from = Vector2(0, 0); t.fill_to = Vector2(0, 1); t.width = 8; t.height = 256
	var r := TextureRect.new(); r.texture = t; r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.stretch_mode = TextureRect.STRETCH_SCALE; r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

func _titre(p: Control, y: int, taille: int) -> void:
	var t := _label("Benskin\nRush", f_titre, taille, JAUNE, true); t.add_theme_constant_override("line_spacing", -34); t.add_theme_constant_override("outline_size", 26); t.add_theme_color_override("font_outline_color", Color(0.42, 0.06, 0.04)); _placer(t, 0, 0, 1, 0, 0, y, 0, y + 300); p.add_child(t)

func charge(p: float) -> void:
	if not ecran or not ecran.has_meta("charge"):
		_nettoyer(); ecran.set_meta("charge", true); var f := ColorRect.new(); f.color = Color(0.10, 0.075, 0.068); f.set_anchors_preset(Control.PRESET_FULL_RECT); ecran.add_child(f); _titre(ecran, 330, 150)
		var b := _barre(JAUNE, 16); _placer(b, 0.5, 0, 0.5, 0, -180, 720, 180, 736); ecran.add_child(b); ecran.set_meta("b", b); var l := _label("Préparation de la ville…", f_txt, 32, CREME, true); _placer(l, 0, 0, 1, 0, 0, 755, 0, 800); ecran.add_child(l)
	ecran.get_meta("b").value = p * 100

# ------------------------------------------------------------------ menu

func menu() -> void:
	jeu_ui.visible = false; jeu.apercu = 0; _nettoyer(); var o := _ombre(false, 0.72); _placer(o, 0, 0, 1, 0.42, 0, 0, 0, 0); ecran.add_child(o); var o2 := _ombre(true); _placer(o2, 0, 0.55, 1, 1, 0, 0, 0, 0); ecran.add_child(o2); _titre(ecran, 60, 146)
	var v := _boite(ecran, true, 14); v.alignment = BoxContainer.ALIGNMENT_END; _placer(v, 0, 1, 1, 1, 48, -470, -48, -48)
	if jeu.profil.record == 0:
		for q in ["Pouce droit : GAZ et Frein. Pouce gauche : direction", "Clients des deux côtés : lâche le gaz devant eux", "Client d'en face : touche la flèche de demi-tour"]: v.add_child(_label(q, f_txt, 29, CREME, true))
	else:
		var g := Carriere.grade(jeu.profil.xp); v.add_child(_label(Carriere.GRADES[g][1], f_titre, 50, JAUNE, true))
		if g < Carriere.GRADES.size() - 1:
			var a: int = Carriere.GRADES[g][0]; var z: int = Carriere.GRADES[g + 1][0]; var bx := _barre(JAUNE, 14); bx.value = 100.0 * (jeu.profil.xp - a) / (z - a); v.add_child(bx); v.add_child(_label("Prochain grade : %s" % Carriere.GRADES[g + 1][1], f_txt, 27, CREME, true))
		v.add_child(_label("%d F en poche   •   Record : %d F" % [jeu.profil.argent, jeu.profil.record], f_gras, 34, JAUNE, true))
	var b := _bouton("Démarrer", JAUNE, BRUN, 52, 116); v.add_child(b); b.pressed.connect(func(): demarrer.emit())
	var li := _boite(v, false, 12); var mi_ := _bouton("Missions", Color(1, 1, 1, 0.16), CREME, 36, 88); li.add_child(_large(mi_)); mi_.pressed.connect(missions)
	var p := _bouton("Paramètres", Color(1, 1, 1, 0.16), CREME, 36, 88); li.add_child(_large(p)); p.pressed.connect(func(): onglet = 0; parametres())

func missions() -> void:
	jeu.sons.jouer("ui_open", -8); _nettoyer(); var fond := _panneau(ecran, 24, Color(0.09, 0.075, 0.07, 0.94)); _placer(fond, 0, 0.44, 1, 1, 14, 0, -14, -14); fond.mouse_filter = Control.MOUSE_FILTER_STOP; var v := _boite(fond, true, 12)
	v.add_child(_label("Missions", f_titre, 56, JAUNE, true)); _liste_missions(v)
	var e := Control.new(); e.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(e); var b := _bouton("Retour", JAUNE, BRUN, 42, 88); v.add_child(b); b.pressed.connect(func(): jeu.sons.jouer("ui_back", -8); menu())

func _liste_missions(v: Node) -> void:
	for m in jeu.profil.missions:
		var q: Array = Carriere.POOL[m[0]]; var c := _panneau(v, 14, Color(1, 1, 1, 0.08)); var w := _boite(c, true, 6); var h := _boite(w, false, 10); var t := _label(Carriere.texte(m), f_gras, 31); t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; h.add_child(_large(t)); h.add_child(_label("+%d F" % q[3], f_titre, 34, JAUNE))
		var li := _boite(w, false, 10); var b := _barre(Color(0.36, 0.85, 0.42), 13); b.value = 100.0 * m[1] / q[1]; li.add_child(_large(b)); li.add_child(_label("%d / %d" % [int(m[1]), q[1]], f_txt, 25, Color(1, 1, 1, 0.8)))

func parametres() -> void:
	_nettoyer(); jeu.apercu = onglet + 1 if onglet < 2 else 0; var P = jeu.profil
	var fond := _panneau(ecran, 24, Color(0.09, 0.075, 0.07, 0.94)); _placer(fond, 0, 0.72 if onglet == 1 else (0.36 if onglet == 2 else 0.50), 1, 1, 14, 0, -14, -14); fond.mouse_filter = Control.MOUSE_FILTER_STOP; var v := _boite(fond, true, 13)
	var o := _boite(v, false, 10)
	for i in 3:
		var b := _bouton(["Moto", "Personnage", "Réglages"][i], JAUNE if i == onglet else Color(1, 1, 1, 0.12), BRUN if i == onglet else CREME, 32, 72); o.add_child(_large(b)); b.pressed.connect(func(): onglet = i; parametres())
	if onglet < 2:
		var moto := onglet == 0; var liste: Array = jeu.MOTOS if moto else jeu.PILOTES; var cle := "moto" if moto else "pilote"; var i: int = P[cle]; var q: Dictionary = liste[i]; var a_moi: bool = i in P[cle + "s"]
		var h := _boite(v, false, 10); var g := _bouton("‹", Color(1, 1, 1, 0.14), CREME, 60, 92); g.custom_minimum_size.x = 92; h.add_child(g); g.pressed.connect(func(): _changer(cle, -1, liste.size()))
		var t := _boite(h, true, 0); _large(t); t.alignment = BoxContainer.ALIGNMENT_CENTER; t.add_child(_label(q.nom, f_titre, 48, JAUNE, true)); t.add_child(_label(q.genre, f_txt, 27, CREME, true))
		var dr := _bouton("›", Color(1, 1, 1, 0.14), CREME, 60, 92); dr.custom_minimum_size.x = 92; h.add_child(dr); dr.pressed.connect(func(): _changer(cle, 1, liste.size()))
		if moto and a_moi:
			var coul := _boite(v, false, 10); coul.alignment = BoxContainer.ALIGNMENT_CENTER
			for k in jeu.COULEURS.size():
				var b := Button.new(); b.focus_mode = Control.FOCUS_NONE; b.custom_minimum_size = Vector2(62, 62); var choisi: bool = P.couleurs[i] == k
				for n in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(n, _style(Color(jeu.COULEURS[k]), 31, 0, 6 if choisi else 2, CREME if choisi else Color(1, 1, 1, 0.3)))
				coul.add_child(b); b.pressed.connect(func(): P.couleurs[i] = k; jeu.equiper(); jeu.sauver(); parametres())
			var gr := _boite(v, true, 8)
			for k in 3:
				var n: int = P.niveaux[i][k]; var li := _boite(gr, false, 12); var nm := _label(["Moteur", "Freins", "Suspension"][k], f_txt, 30); nm.custom_minimum_size.x = 140; nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; li.add_child(nm)
				var val: float = [(jeu.vmax() - 10) / 19.0, (jeu.force_frein() - 5) / 16.0, jeu.confort()][k]; var b := _barre(Color(0.36, 0.85, 0.42), 18); b.value = val * 100; li.add_child(_large(b))
				var bt := _bouton("Max" if n >= 3 else "+ %d F" % jeu.COUT[n], JAUNE if n < 3 else Color(1, 1, 1, 0.12), BRUN if n < 3 else CREME, 28, 58); bt.custom_minimum_size.x = 150; bt.disabled = n >= 3 or P.argent < jeu.COUT[n]; li.add_child(bt)
				bt.pressed.connect(func(): P.argent -= jeu.COUT[n]; P.niveaux[i][k] += 1; jeu.son("piece"); jeu.sauver(); parametres())
		elif not a_moi:
			var b := _bouton("Acheter : %d F" % q.prix, JAUNE, BRUN, 40, 92); b.disabled = P.argent < q.prix; v.add_child(b); b.pressed.connect(func(): P.argent -= q.prix; P[cle + "s"].append(i); jeu.son("piece"); jeu.sauver(); parametres())
			if P.argent < q.prix: v.add_child(_label("Il te manque %d F" % (q.prix - P.argent), f_txt, 30, CREME, true))
		v.add_child(_label("%d / %d   •   %d F en poche" % [i + 1, liste.size(), P.argent], f_txt, 28, Color(1, 1, 1, 0.75), true))
	else:
		var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER; v.add_child(sc); var w := _boite(sc, true, 12); _large(w); w.mouse_filter = Control.MOUSE_FILTER_PASS
		_choix(w, "Graphismes", ["Auto", "Rapide", "Beau"], "qualite"); _choix(w, "Images/s", ["Max", "30", "60"], "ips"); _choix(w, "Vue", ["Normale", "Proche", "Haute", "Pilote"], "vue")
		_choix(w, "Heure", ["Cycle", "Jour", "Soir", "Nuit"], "choix_heure"); _choix(w, "Météo", ["Variable", "Soleil", "Pluie"], "choix_meteo")
		_choix(w, "Carrefours", ["Manuel", "Assistés"], "aide"); _choix(w, "Direction", ["Glisser", "Flèches"], "manette"); _choix(w, "Pédales", ["À droite", "À gauche"], "gaucher"); _choix(w, "Vibrations", ["Non", "Oui"], "vibre")
		_reglette(w, "Volume", P.son, 0, 1, func(q): P.son = q; jeu.regler()); _reglette(w, "Sensibilité du doigt", P.sens, 0.5, 1.8, func(q): P.sens = q)
		w.add_child(_label("Personnages : Microsoft Rocketbox (MIT). Sons de ville : ListenTonyBoy, klankbeeld, OGsoundFX, brunobegot, fogma, mickyman5000, qubodup, magnuswaker (Freesound, CC0 et CC BY). Surfaces : Poly Haven (CC0). Menus : Earshot. Sélection et techniques : LibreCorsa.", f_txt, 21, Color(1, 1, 1, 0.55), true)); w.get_child(-1).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if onglet < 2: var e := Control.new(); e.size_flags_vertical = Control.SIZE_EXPAND_FILL; e.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(e)
	var r := _bouton("Valider", JAUNE, BRUN, 42, 88); v.add_child(r); r.pressed.connect(_valider)

func _choix(v: Node, nom: String, noms: Array, cle: String) -> void:
	var l := _boite(v, false, 8); var t := _label(nom, f_txt, 28); t.custom_minimum_size.x = 142; t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.add_child(t); var P = jeu.profil; var bts := []; var bool_: bool = P[cle] is bool
	for k in noms.size():
		var b := _bouton(noms[k], Color(1, 1, 1, 0.12), CREME, 25, 60); b.mouse_filter = Control.MOUSE_FILTER_PASS; l.add_child(_large(b)); bts.append(b)
		b.pressed.connect(func(): P[cle] = (k == 1) if bool_ else k; jeu.sons.jouer("ui_tick2", -8); jeu.regler(); jeu.sauver(); _teindre(bts, int(P[cle])))
	_teindre(bts, int(P[cle]))

func _teindre(bts: Array, k: int) -> void:
	for i in bts.size():
		for n in ["normal", "hover", "pressed"]: bts[i].add_theme_stylebox_override(n, _style(JAUNE if i == k else Color(1, 1, 1, 0.12), 18, 6))
		for n in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]: bts[i].add_theme_color_override(n, BRUN if i == k else CREME)

func _reglette(v: Node, nom: String, val: float, a: float, b: float, f: Callable) -> void:
	var c := _boite(v, true, 2); c.add_child(_label(nom, f_txt, 30)); var s := HSlider.new(); s.min_value = a; s.max_value = b; s.step = 0.01; s.value = val; s.custom_minimum_size.y = 54; s.focus_mode = Control.FOCUS_NONE; s.add_theme_stylebox_override("slider", _style(Color(1, 1, 1, 0.2), 8, 8)); s.add_theme_stylebox_override("grabber_area", _style(JAUNE, 8, 8)); s.add_theme_stylebox_override("grabber_area_highlight", _style(JAUNE, 8, 8))
	var im := Image.create(44, 44, false, Image.FORMAT_RGBA8)
	for y in 44: for x in 44: im.set_pixel(x, y, Color(1, 0.96, 0.88, clampf(21.5 - Vector2(x - 21.5, y - 21.5).length(), 0, 1)))
	var t := ImageTexture.create_from_image(im); s.add_theme_icon_override("grabber", t); s.add_theme_icon_override("grabber_highlight", t); c.add_child(s); s.value_changed.connect(f)

func _changer(cle: String, d: int, n: int) -> void: jeu.profil[cle] = posmod(jeu.profil[cle] + d, n); jeu.sons.jouer("ui_tick1", -6); jeu.equiper(); parametres()

func _valider() -> void:                  # ce qui n'est pas acheté n'est pas gardé
	for k in ["moto", "pilote"]: if not (jeu.profil[k] in jeu.profil[k + "s"]): jeu.profil[k] = 0
	jeu.equiper(); jeu.sauver(); menu()

# ------------------------------------------------------------------ en jeu

func jouer() -> void:
	_nettoyer(); jeu_ui.visible = true; fin_nego()
	pause(false); _placer_commandes()

func _placer_commandes() -> void:
	for q in cotes:
		var droite: bool = q[1] != jeu.profil.gaucher; var c: Control = q[0]; var a := 1.0 if droite else 0.0
		_placer(c, a, 1, a, 1, -q[2] - q[3] if droite else q[2], -q[4] - q[5], -q[2] if droite else q[2] + q[3], -q[4])
		if c.get_parent() == null: jeu_ui.add_child(c)
	if jeu.profil.gaucher: for k in [["g_gauche", 182], ["g_droite", 18]]: _placer(bt_g[k[0]], 1, 1, 1, 1, -k[1] - 154, -466, -k[1], -302)

func pause(oui: bool) -> void:
	if ecran_pause: ecran_pause.queue_free(); ecran_pause = null
	if not oui: return
	ecran_pause = ColorRect.new(); ecran_pause.color = Color(0.06, 0.04, 0.04, 0.74); ecran_pause.set_anchors_preset(Control.PRESET_FULL_RECT); racine.add_child(ecran_pause)
	var v := _boite(ecran_pause, true, 16); v.alignment = BoxContainer.ALIGNMENT_CENTER; _placer(v, 0, 0, 1, 1, 70, 0, -70, 0); v.add_child(_label("Pause", f_titre, 110, JAUNE, true))
	var a := _bouton("Reprendre", JAUNE, BRUN, 50, 120); v.add_child(a); a.pressed.connect(func(): jeu.mettre_pause(false))
	var noms := ["normale", "proche", "haute", "du pilote"]; var b := _bouton("Vue : " + noms[jeu.profil.vue], Color(1, 1, 1, 0.16), CREME, 36, 96); v.add_child(b); b.pressed.connect(func(): jeu.changer_vue(); b.text = "Vue : " + noms[jeu.profil.vue])
	var d := _bouton("Direction : " + ["glisser", "flèches"][jeu.profil.manette], Color(1, 1, 1, 0.16), CREME, 36, 96); v.add_child(d); d.pressed.connect(func(): jeu.profil.manette = 1 - jeu.profil.manette; jeu.sauver(); d.text = "Direction : " + ["glisser", "flèches"][jeu.profil.manette])
	var c := _bouton("Terminer la course", Color(1, 1, 1, 0.10), CREME, 34, 88); v.add_child(c); c.pressed.connect(func(): jeu.mettre_pause(false); jeu._fin("Course terminée"))

func maj(_d: float) -> void:
	b_ess.value = jeu.essence; b_ess.modulate = Color.WHITE if jeu.essence > 25 else Color(1.4, 0.5, 0.4); l_heure.text = jeu.meteo.texte(); meteo_ic.mettre(3 if jeu.meteo.pluie > 0.12 else (2 if jeu.meteo.couvert > 0.65 else (1 if jeu.meteo.nuit > 0.5 else 0)))
	cadran.v = int(jeu.vitesse * 3.6 + 0.4); cadran.g = jeu.sons.rapport + 1 if jeu.sons.type != "scoot" else 0; cadran.t = jeu.regime; cadran.queue_redraw(); cadran.visible = not nego
	visiere.visible = jeu.meteo.pluie > 0.35 and jeu.profil.qualite != 1; if visiere.visible: visiere.material.set_shader_parameter("force", (jeu.meteo.pluie - 0.3) * 1.3); visiere.material.set_shader_parameter("allure", clampf(jeu.vitesse / 15.0, 0, 1))
	l_argent.text = "%d F" % jeu.gain; l_dist.text = "%d m" % int(jeu.distance); b_sante.value = jeu.sante; b_sante.modulate = Color.WHITE if jeu.sante > 40 else Color(1.7, 0.45, 0.4)
	var libre: bool = not nego; var but := ""; var l: Array = jeu.clients; var dc: float = jeu.dc; var vers := ""
	for i in 2:
		var k: Dictionary = cartes[i]; k.c.visible = i < l.size() and libre
		if i < l.size():
			var q: Dictionary = l[i]; var v: float = q.patience / 100.0; k.f.mettre(v); k.b.value = q.patience; k.b.modulate = Humeur.teinte(v) / JAUNE; k.l.text = "%s • %d F" % [q.vers, q.prix]
			if q.phase == 0: but = q.sens; vers = q.vers
			elif but == "" or (but.begins_with("arrivee") and q.reste < int(but.substr(7))): but = "arrivee%d" % int(maxf(q.reste, 0)); vers = q.vers
	gps.visible = libre
	if jeu.faut_demi() and (but == "" or l.all(func(q): return q.demi)): but = "demi"
	if but == "demi": gps_f.mettre("demi", JAUNE); gps_t.text = "Demi-tour"; gps_n.text = vers
	elif but.begins_with("arrivee"): gps_f.mettre("droit", JAUNE); gps_t.text = but.substr(7) + " m"; gps_n.text = vers
	elif but != "": gps_f.mettre(but, JAUNE); gps_t.text = "%d m" % int(dc); gps_n.text = vers
	else: gps_f.mettre(jeu.sens_choisi(), CREME); gps_t.text = "%d m" % int(dc); gps_n.text = "Cherche un client"
	choix_ui.visible = libre and dc < 75 and dc > 0
	if choix_ui.visible:
		var ch: String = jeu.sens_choisi(); var juste: bool = but == ch or but == "" or but.begins_with("arrivee")
		for k in fl:
			var sel: bool = k == ch; fl[k].mettre(k, BRUN if sel else Color(1, 1, 1, 0.75)); fl_p[k].self_modulate = Color.WHITE
			var clef := "%s%s" % [sel, juste]
			if fl_p[k].get_meta("c", "") != clef: fl_p[k].set_meta("c", clef); fl_p[k].add_theme_stylebox_override("panel", _style((Color(0.36, 0.88, 0.42) if juste else Color(1, 0.5, 0.3)) if sel else NOIR, 24, 12))
	for q in [[bt_frein, jeu.frein], [bt_gaz, jeu.accel], [bt_g.g_gauche, jeu.tourne_main < 0], [bt_g.g_droite, jeu.tourne_main > 0]]: q[0].modulate = Color(1.35, 1.35, 1.35, 1.0) if q[1] else Color(1, 1, 1, 0.86)
	for q in [bt_frein, bt_gaz, bt_klaxon]: q.visible = libre
	guidon.visible = libre and jeu.profil.manette == 0; for k in bt_g: bt_g[k].visible = libre and jeu.profil.manette == 1
	bt_demi.visible = libre and (jeu.peut_demi() or jeu.demi_voulu > 0); bt_demi.modulate = Color(1.5, 1.4, 0.6).lerp(Color.WHITE, 0.5 + 0.5 * sin(jeu.temps * 7)) if jeu.faut_demi() else Color(1, 1, 1, 0.86)

func negocier(l: Array, libres: int, bloque: String) -> void:
	fin_nego(); pris = []; nego = _panneau(jeu_ui, 22, Color(0.09, 0.075, 0.07, 0.93)); nego.mouse_filter = Control.MOUSE_FILTER_STOP; var ht := 300 + l.size() * 98; _placer(nego, 0, 1, 1, 1, 16, -ht, -16, -16)
	var v := _boite(nego, true, 10); v.add_child(_label("Qui prends-tu ?" if l.size() > 1 else "« Tu me déposes ? »", f_gras, 38, CREME, true)); b_temps = _barre(Color(1, 0.45, 0.2), 12); v.add_child(b_temps)
	var bts := []; var bas := _boite(null_ok(v), false, 10); var oui := _bouton("Choisis un client", JAUNE, BRUN, 34, 92); var plus := _bouton("+100 F", Color(1, 1, 1, 0.16), CREME, 34, 92); plus.custom_minimum_size.x = 160
	var maj_ := func() -> void:
		var total := 0; var sens := bloque
		for q in pris: total += q.prix; sens = jeu.clef(q)
		for b in bts:
			var q: Dictionary = b.get_meta("q"); var ok: bool = q in pris or (pris.size() < libres and (sens == "" or jeu.clef(q) == sens)); var sel: bool = q in pris
			b.disabled = not ok; b.modulate.a = 1.0 if ok else 0.42; var st := _style(Color(1, 0.78, 0.1, 0.24) if sel else Color(1, 1, 1, 0.10), 20, 10, 4 if sel else 0)
			for n in ["normal", "hover", "pressed", "disabled"]: b.add_theme_stylebox_override(n, st)
		oui.disabled = pris.is_empty(); plus.disabled = pris.is_empty(); oui.text = "Choisis un client" if pris.is_empty() else ("Bâcher les 2 : %d F" % total if pris.size() == 2 else ("Bâcher : %d F" % total if libres == 1 else "Partir : %d F" % total))
	for i in l.size():
		var q: Dictionary = l[i]; var b := Button.new(); b.focus_mode = Control.FOCUS_NONE; b.custom_minimum_size.y = 88; b.set_meta("q", q); v.add_child(b); v.move_child(b, 2 + i); bts.append(b)
		var h := _boite(b, false, 14); h.set_anchors_preset(Control.PRESET_FULL_RECT); h.offset_left = 18; h.offset_right = -18; h.add_child(Fleche.new("demi" if q.demi else q.sens, JAUNE, 54)); var t := _boite(h, true, -4); _large(t); t.alignment = BoxContainer.ALIGNMENT_CENTER; t.add_child(_label(q.vers, f_gras, 36)); t.add_child(_label("%s, puis %d m" % [SENS[q.sens].capitalize() if false else ("Demi-tour, puis " + SENS[q.sens]) if q.demi else SENS[q.sens].left(1).to_upper() + SENS[q.sens].substr(1), int(q.dist)], f_txt, 25, Color(1, 1, 1, 0.75)))
		var p := _label("%d F" % q.prix, f_titre, 44, JAUNE); p.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; h.add_child(p)
		b.pressed.connect(func(): (pris.erase(q) if q in pris else pris.append(q)); jeu.son("clic"); maj_.call())
	bas.add_child(_large(oui)); bas.add_child(plus); oui.pressed.connect(func(): reponse.emit("partir", pris.duplicate())); plus.pressed.connect(func(): reponse.emit("plus", pris.duplicate()))
	var non := _bouton("Refuser et repartir", Color(1, 1, 1, 0.07), CREME, 28, 62); v.add_child(non); non.pressed.connect(func(): reponse.emit("partir_vide", []))
	if l.size() == 1 and (bloque == "" or jeu.clef(l[0]) == bloque): pris.append(l[0])
	maj_.call()

func pomper() -> void:                      # vendeur de carburant
	fin_nego(); nego = _panneau(jeu_ui, 22, Color(0.09, 0.075, 0.07, 0.93)); nego.mouse_filter = Control.MOUSE_FILTER_STOP; _placer(nego, 0, 1, 1, 1, 16, -470, -16, -16); var v := _boite(nego, true, 12); var pot: int = jeu.gain + jeu.profil.argent
	v.add_child(_label("Carburant", f_titre, 48, JAUNE, true)); var b0 := _barre(Color(1.0, 0.62, 0.12), 18); b0.value = jeu.essence; v.add_child(b0); v.add_child(_label("Tu as %d F" % pot, f_txt, 28, CREME, true))
	var a: int = jeu.prix_plein(1.0); var b := _bouton("Le plein : %d F" % a, JAUNE, BRUN, 40, 92); b.disabled = pot < a; v.add_child(b); b.pressed.connect(func(): reponse.emit("plein", []))
	var c: int = jeu.prix_plein(0.5); var q := _bouton("Une bouteille : %d F" % c, Color(1, 1, 1, 0.16), CREME, 36, 84); q.disabled = pot < c; v.add_child(q); q.pressed.connect(func(): reponse.emit("moitie", []))
	var n := _bouton("Repartir", Color(1, 1, 1, 0.07), CREME, 28, 62); v.add_child(n); n.pressed.connect(func(): reponse.emit("non", []))

func mission(t: String, f: int) -> void: file.append([t, f]); if file.size() == 1: _toast()

func _toast() -> void:
	if file.is_empty(): return
	toast = _panneau(racine, 16, Color(0.10, 0.36, 0.18, 0.95)); _placer(toast, 0, 0, 1, 0, 40, -120, -40, -10); var v := _boite(toast, true, 0); v.add_child(_label("Mission réussie !  +%d F" % file[0][1], f_titre, 40, JAUNE, true)); v.add_child(_label(file[0][0], f_txt, 28, CREME, true))
	var t := create_tween(); t.tween_property(toast, "position:y", 36.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); t.tween_interval(2.0); t.tween_property(toast, "modulate:a", 0.0, 0.3); t.tween_callback(func(): toast.queue_free(); file.pop_front(); _toast())

func null_ok(n: Node) -> Node: return n
func minuteur(t: float) -> void: if b_temps: b_temps.value = t * 100
func fin_nego() -> void:
	if nego: nego.queue_free()
	nego = null; b_temps = null

func message(t: String, c: Color, duree := 1.4) -> void:
	l_msg.text = t; l_msg.add_theme_color_override("font_color", c); l_msg.modulate.a = 1
	if tw: tw.kill()
	tw = create_tween(); tw.tween_interval(duree); tw.tween_property(l_msg, "modulate:a", 0.0, 0.4)

func eclair(c: Color) -> void: flash.color = c; create_tween().tween_property(flash, "color:a", 0.0, 0.45)

func fin(record: bool, cause: String) -> void:
	jeu_ui.visible = false; visiere.visible = false; _nettoyer(); var f := ColorRect.new(); f.color = Color(0.06, 0.04, 0.04, 0.72); f.set_anchors_preset(Control.PRESET_FULL_RECT); f.mouse_filter = Control.MOUSE_FILTER_IGNORE; ecran.add_child(f)
	var v := _boite(ecran, true, 13); v.alignment = BoxContainer.ALIGNMENT_CENTER; _placer(v, 0, 0, 1, 1, 48, 30, -48, -30); var c: int = jeu.courses
	v.add_child(_label(cause, f_titre, 72, CREME, true)); v.add_child(_label("%d F" % jeu.gain, f_titre, 126, JAUNE, true))
	var note := clampi(int(c >= 1) + int(c >= 3) + int(jeu.contents >= 3) + int(jeu.meilleure_serie >= 4) + int(jeu.gain >= 4000), 0, 5); var et := Etoiles.new(note); v.add_child(et)
	v.add_child(_label("Nouveau record !" if record else "Record : %d F" % jeu.profil.record, f_gras, 36, JAUNE if record else CREME, true))
	var p0 := _panneau(v, 18, Color(1, 1, 1, 0.09)); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 20); g.add_theme_constant_override("v_separation", 3); p0.add_child(g)
	for q in [["Clients déposés", "%d" % c], ["Dont de bonne humeur", "%d" % jeu.contents], ["Meilleure série", "%d" % jeu.meilleure_serie], ["Distance", "%d m" % int(jeu.distance)], ["Vitesse maximale", "%d km/h" % int(jeu.v_top * 3.6)], ["Durée", "%d min %02d" % [int(jeu.duree) / 60, int(jeu.duree) % 60]], ["Missions", "+%d F" % jeu.gagne_missions]]:
		g.add_child(_large(_label(q[0], f_txt, 29, Color(1, 1, 1, 0.8)))); var l := _label(q[1], f_gras, 31); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; g.add_child(l)
	var gr := Carriere.grade(jeu.profil.xp); v.add_child(_label(Carriere.GRADES[gr][1], f_titre, 42, JAUNE, true)); var bx := _barre(JAUNE, 13)
	if gr < Carriere.GRADES.size() - 1: bx.value = 100.0 * (jeu.profil.xp - Carriere.GRADES[gr][0]) / (Carriere.GRADES[gr + 1][0] - Carriere.GRADES[gr][0])
	v.add_child(bx); var b := _bouton("Rejouer", JAUNE, BRUN, 50, 108); v.add_child(b); b.pressed.connect(func(): demarrer.emit()); var p := _bouton("Menu et améliorations", Color(1, 1, 1, 0.16), CREME, 34, 82); v.add_child(p); p.pressed.connect(func(): jeu.retour_menu())

class Etoiles extends Control:
	var n := 0
	func _init(q: int) -> void: n = q; custom_minimum_size = Vector2(0, 62); mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		for i in 5:
			var o := Vector2(size.x / 2 + (i - 2) * 72, 33); var l := PackedVector2Array()
			for k in 10: l.append(o + Vector2.from_angle(-PI / 2 + k * PI / 5) * (31.0 if k % 2 == 0 else 13.5))
			draw_colored_polygon(l, Color(1, 0.78, 0.1) if i < n else Color(1, 1, 1, 0.18))
