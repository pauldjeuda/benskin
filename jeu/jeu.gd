extends Node3D
# BENSKIN RUSH - version 2 : conduite continue, vraie route, clients qui négocient.

enum { CHARGE, MENU, ROULE, APPROCHE, NEGOCIE, FIN, DEMI }

const QUARTIERS := ["Akwa", "Bonanjo", "Deïdo", "Bali", "New-Bell", "Bépanda", "Ndokoti", "Bonamoussadi", "Makepe", "Bonabéri", "Logpom", "Bonapriso"]
# vmax en m/s, acc, frein, agilite, confort (0 = dur, 1 = moelleux)
const MOTOS := [
	{nom = "Benskin 125", genre = "La classique du quartier", vmax = 15.5, acc = 3.6, frein = 9.0, agil = 5.6, confort = 0.35, sport = false, prix = 0},
	{nom = "Scooter City", genre = "Souple et confortable", vmax = 15.0, acc = 4.0, frein = 9.5, agil = 6.0, confort = 0.60, sport = false, prix = 0},
	{nom = "Trail 250", genre = "Avale les nids-de-poule", vmax = 17.0, acc = 4.4, frein = 10.0, agil = 5.8, confort = 0.85, sport = false, prix = 0},
	{nom = "Roadster 400", genre = "Nerveuse, freine fort", vmax = 19.0, acc = 5.6, frein = 12.0, agil = 6.6, confort = 0.45, sport = false, prix = 0},
	{nom = "Sport 600", genre = "Carénée, taillée pour la vitesse", vmax = 21.5, acc = 6.8, frein = 13.0, agil = 7.0, confort = 0.25, sport = true, prix = 0},
	{nom = "Superbike 1000", genre = "La reine de la route", vmax = 24.5, acc = 8.4, frein = 14.5, agil = 7.4, confort = 0.30, sport = true, prix = 12000}]
const PILOTES := [
	{nom = "Junior", genre = "Gilet orange, toujours à l'heure", prix = 0}, {nom = "Mireille", genre = "La plus rapide de Deïdo", prix = 0}, {nom = "Tonton Paul", genre = "Trente ans de métier", prix = 0},
	{nom = "Kevin", genre = "Le livreur pressé", prix = 0}, {nom = "Bella", genre = "Veste noire et sang-froid", prix = 0}, {nom = "Champion", genre = "Tenue de circuit", prix = 6000}]
const COULEURS := ["#c8140f", "#1238c8", "#f0a800", "#1fa39a", "#eeeeea", "#17181b", "#1f8a3a", "#d1541a"]
const COUT := [1000, 2500, 5000]

var etat := CHARGE
var profil := {argent = 0, record = 0, moto = 0, pilote = 0, couleurs = [0, 3, 4, 1, 1, 5], motos = [0, 1, 2, 3, 4], pilotes = [0, 1, 2, 3, 4], niveaux = [[0, 0, 0], [0, 0, 0], [0, 0, 0], [0, 0, 0], [0, 0, 0], [0, 0, 0]], son = 0.8, sens = 1.0, vibre = true, qualite = 0, aide = true, xp = 0, missions = [], heure = 15.5, choix_heure = 0, choix_meteo = 0, vue = 0, ips = 0, gaucher = false, manette = 0}

var route: Route
var trafic: Trafic
var m: Route.Troncon
var u := 0.0
var x := 0.0
var vx := 0.0
var but_x := 0.0
var vitesse := 0.0
var distance := 0.0
var gain := 0
var courses := 0
var sante := 100.0
var invul := 0.0
var frein := false
var accel := false                       # doigt sur Gaz : rien n'avance tout seul
var tourne_main := 0.0                   # flèches du guidon
var pause := false
var demi := {}                           # demi-tour en cours : départ, rayon, angle
var demi_voulu := 0.0
var lacet := 0.0
var t_demi := -9.0
var tremble := 0.0
var choc := 0.0
var temps := 0.0
var clients: Array[Dictionary] = []      # à bord : qui, vers, sens, prix, patience, reste, phase
var arret: Route.Troncon                 # groupe avec qui on parle
var t_nego := 0.0
var dernier_groupe := 0.0
var roulis := 0.0
var acc_lat := 0.0
var zf := 0.0
var zr := 0.0
var vf := 0.0
var vr := 0.0
var trou_vu := {}
var x_cam := 0.0
var voulu := "droit"                     # direction choisie au prochain carrefour
var croix: Route.Troncon                 # prochain carrefour
var dc := 999.0                          # distance jusqu'à lui
var x_guide := 0.0
var t_bloc := 0.0
var dernier_carrefour: Route.Troncon
var ruban: MeshInstance3D
var rub := ImmediateMesh.new()
var robot := false
var stat := {chocs = 0, trous = 0, clients = 0, bache = 0, fache = 0, attente = 0.0, virages = 0, chocs_croix = 0, touche = 0, demis = 0, chocs_demi = 0, gauche = 0}

var ancre: Node3D
var pivot: Node3D
var corps_moto: Node3D
var n_moto: Node3D
var n_pilote: Node3D
var roues := []
var direction: Node3D
var dir_base := Vector3.ZERO
var places := [null, null]
var cam: Camera3D
var sol: MeshInstance3D
var meteo: Meteo
var carriere: Carriere
var soleil: DirectionalLight3D
var sons: Sons
var phare: SpotLight3D
var feux_moto: Array[MeshInstance3D] = []
var embruns: CPUParticles3D
var essence := 100.0
var station: Route.Troncon
var derniere_station := 0.0
var regime := 0.0
var derape := 0.0
var gaz := 0.0
var tangage := 0.0
var serie := 0
var meilleure_serie := 0
var sans_choc := 0.0
var metres := 0.0
var v_top := 0.0
var contents := 0
var duree := 0.0
var gagne_missions := 0
var passants: Array[Dictionary] = []
var v_cam := Vector3.ZERO
var p_cam := Vector3.ZERO
var nuit_avant := -1
var poussiere: CPUParticles3D
var eclats: CPUParticles3D
var hud: Hud
var apercu := 0                          # 0 menu, 1 moto, 2 personnage
var _doigts := {}
var _ips := 60.0
var _t_ips := 0.0
var _marge := 0
var _echelle := 1.0

func _ready() -> void:
	randomize(); _charger()
	route = Route.new(); add_child(route); trafic = Trafic.new(); trafic.route = route; add_child(trafic); route.nouveau = _peupler
	_monde(); _creer_moto(); sons = Sons.new(); sons.jeu = self; add_child(sons); Carriere.completer(profil)
	hud = Hud.new(); hud.jeu = self; add_child(hud)
	hud.demarrer.connect(nouvelle_partie); hud.reponse.connect(_reponse)
	get_window().size_changed.connect(regler); regler(); hud.charge(0)

# ------------------------------------------------------------------ profil

func _charger() -> void:
	var c := ConfigFile.new()
	if c.load("user://profil.cfg") == OK:
		for k in profil: profil[k] = c.get_value("profil", k, profil[k])

func sauver() -> void:
	var c := ConfigFile.new()
	for k in profil: c.set_value("profil", k, profil[k])
	c.save("user://profil.cfg")

func moto() -> Dictionary: return MOTOS[profil.moto]
func niveau(i: int) -> int: return profil.niveaux[profil.moto][i]
func vmax() -> float: return moto().vmax * (1.0 + 0.05 * niveau(0)) * (0.93 if clients.size() > 1 else 1.0)
func force_frein() -> float: return moto().frein * (1.0 + 0.14 * niveau(1)) * (meteo.adherence() if meteo else 1.0)
func confort() -> float: return minf(0.95, moto().confort + 0.12 * niveau(2))

func regler() -> void:
	var h := maxf(get_window().size.y, 1)
	_echelle = clampf([2400.0, 1400.0, 4000.0][profil.qualite] / h, 0.5, 1.0); get_viewport().scaling_3d_scale = _echelle; _t_ips = -4.0; _ips = 60
	soleil.directional_shadow_max_distance = [34.0, 20.0, 46.0][profil.qualite]; soleil.shadow_enabled = profil.qualite != 1
	get_viewport().msaa_3d = [Viewport.MSAA_2X, Viewport.MSAA_DISABLED, Viewport.MSAA_4X][profil.qualite]
	meteo.env.glow_enabled = profil.qualite == 2 or (profil.qualite == 0 and _ips > 50); Engine.max_fps = [0, 30, 60][profil.ips]
	get_viewport().mesh_lod_threshold = [2.0, 6.0, 1.0][profil.qualite]
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(profil.son, 0.0001)))

# Mode Auto : si le téléphone peine, on retire d'abord ce qui se voit le moins ; l'image ne descend jamais sous 80 %.
func _surveiller(d: float) -> void:
	_ips = lerpf(_ips, 1.0 / maxf(d, 0.004), 0.03); _t_ips += d
	if profil.qualite == 0 and _t_ips > 2.5:
		_t_ips = 0
		if _ips >= 45:
			# marge retrouvée : on remonte la qualité d'un cran
			_marge += 1
			if _marge >= 4 and _ips > 56:
				_marge = 0
				if _echelle < 0.99 and _echelle < 2400.0 / maxf(get_window().size.y, 1): _echelle = minf(1.0, _echelle + 0.1); get_viewport().scaling_3d_scale = _echelle
				elif not soleil.shadow_enabled: soleil.shadow_enabled = true
				elif soleil.directional_shadow_max_distance < 30: soleil.directional_shadow_max_distance = 34; get_viewport().mesh_lod_threshold = 2.0
			return
		_marge = -6
		if meteo.env.glow_enabled: meteo.env.glow_enabled = false; return
		if get_viewport().msaa_3d != Viewport.MSAA_DISABLED: get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		elif soleil.directional_shadow_max_distance > 24: soleil.directional_shadow_max_distance = 20; get_viewport().mesh_lod_threshold = 5.0
		elif _echelle > 0.8: _echelle = maxf(0.8, _echelle - 0.1); get_viewport().scaling_3d_scale = _echelle
		elif soleil.shadow_enabled: soleil.shadow_enabled = false

# ------------------------------------------------------------------ monde

func _monde() -> void:
	meteo = Meteo.new(); add_child(meteo); soleil = meteo.soleil; meteo.tonne.connect(func(): sons.jouer("tonnerre", -5, randf_range(0.85, 1.1)))
	cam = Camera3D.new(); cam.fov = 64; cam.far = 230; cam.near = 0.15; add_child(cam)
	sol = MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(600, 600); var mt := StandardMaterial3D.new(); mt.albedo_texture = load("res://tex/terre.jpg"); mt.uv1_scale = Vector3(100, 100, 1); mt.roughness = 1.0
	ruban = MeshInstance3D.new(); ruban.mesh = rub; var mr := ShaderMaterial.new(); mr.shader = load("res://guide.gdshader"); ruban.material_override = mr; ruban.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(ruban)
	p.material = mt; sol.mesh = p; sol.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(sol)

func _creer_moto() -> void:
	ancre = Node3D.new(); add_child(ancre); pivot = Node3D.new(); ancre.add_child(pivot); corps_moto = Node3D.new(); pivot.add_child(corps_moto)
	equiper()
	poussiere = _particules(24, 0.7, Color(0.72, 0.52, 0.38, 0.16), 0.55); ancre.add_child(poussiere); poussiere.position = Vector3(0, 0.08, 0.7)
	eclats = _particules(30, 0.55, Color(0.34, 0.25, 0.19, 0.9), 0.10); ancre.add_child(eclats); eclats.position = Vector3(0, 0.1, -0.3); eclats.one_shot = true; eclats.explosiveness = 0.95; eclats.emitting = false
	embruns = _particules(40, 0.6, Color(0.78, 0.82, 0.88, 0.20), 0.34); ancre.add_child(embruns); embruns.position = Vector3(0, 0.1, 0.65); embruns.direction = Vector3(0, 0.6, 1); embruns.gravity = Vector3(0, -3, 0); embruns.emitting = false
	phare = SpotLight3D.new(); phare.spot_range = 34; phare.spot_angle = 30; phare.spot_attenuation = 0.8; phare.light_color = Color(1, 0.92, 0.76); phare.light_energy = 7.0; phare.position = Vector3(0, 0.95, -0.75); phare.rotation_degrees.x = -7; phare.visible = false; corps_moto.add_child(phare)
	for q in [Materiaux.phares(2.0, 0.7, true), Materiaux.stops(2.0, 0.7, true)]: var f := MeshInstance3D.new(); f.mesh = q; f.visible = false; f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; corps_moto.add_child(f); feux_moto.append(f)
	eclats.gravity = Vector3(0, -9, 0); eclats.direction = Vector3(0, 1, 0.4); eclats.spread = 55; eclats.initial_velocity_min = 2; eclats.initial_velocity_max = 5

func _particules(nb: int, vie: float, c: Color, t: float) -> CPUParticles3D:
	var p := CPUParticles3D.new(); p.amount = nb; p.lifetime = vie; p.local_coords = false; var q := QuadMesh.new(); q.size = Vector2(t, t)
	var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; mt.vertex_color_use_as_albedo = true
	var g := Gradient.new(); g.set_color(0, Color.WHITE); g.set_color(1, Color(1, 1, 1, 0)); var gt := GradientTexture2D.new(); gt.gradient = g; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1, 0.5); gt.width = 32; gt.height = 32
	mt.albedo_texture = gt; q.material = mt; p.mesh = q; p.direction = Vector3(0, 0.35, 1); p.spread = 22; p.initial_velocity_min = 2; p.initial_velocity_max = 5; p.gravity = Vector3(0, 0.5, 0); p.scale_amount_min = 0.5; p.scale_amount_max = 1.5
	var r := Gradient.new(); r.set_color(0, c); r.set_color(1, Color(c, 0)); p.color_ramp = r
	return p

func equiper() -> void:                   # monte la moto et le pilote choisis
	if n_moto: n_moto.queue_free()
	if n_pilote: n_pilote.queue_free()
	Materiaux.oublier("p", ["p%d" % profil.pilote, "p0", "p3"])
	n_moto = route.scene("moto%d" % profil.moto); Materiaux.appliquer(n_moto, Color(COULEURS[profil.couleurs[profil.moto]])); corps_moto.add_child(n_moto)
	n_pilote = route.scene("pilote%d%s" % [profil.pilote, "s" if moto().sport else ""]); Materiaux.appliquer(n_pilote); corps_moto.add_child(n_pilote)
	roues = [n_moto.find_child("roue_av", true, false), n_moto.find_child("roue_ar", true, false)]; direction = n_moto.find_child("direction", true, false)
	for r in roues: r.set_meta("y", r.position.y)

func son(n: String) -> void:
	match n:
		"clic": sons.jouer("ui_tick%d" % randi_range(1, 3), -7)
		"piece": sons.jouer("ui_confirm", -4)
		"trou": sons.jouer("trou", -3, randf_range(0.9, 1.1)); if meteo.eau > 0.2: sons.jouer("eclab", -6)
		"klaxon": sons.jouer("klaxon", -5, 1.18)
		_: sons.jouer(n)

func vibrer(ms: int) -> void:
	if profil.vibre: Input.vibrate_handheld(ms)

# ------------------------------------------------------------------ peuplement

func _peupler(t: Route.Troncon, reste: int) -> void:
	trafic.difficulte = clampf(distance / 2500.0, 0, 1)
	if t.s0 < 40: return
	# clients : jamais juste au bord d'un carrefour
	if reste >= 2 or (reste == -1 and t.s0 > 0 and t.avant != null and t.avant.type != "croix"):
		if t.s0 - dernier_groupe >= (40.0 if clients.is_empty() else 50.0) and randf() < 0.85: _groupe(t); dernier_groupe = t.s0
	if reste >= 2 and not t.arret and t.s0 - derniere_station > 420 and randf() < 0.7: _station(t); derniere_station = t.s0
	for c in [1, -1]:
		if randf() < (0.75 if meteo.pluie < 0.3 else 0.3) * (1.0 - 0.45 * meteo.nuit): _passant(t, c)
	# nids-de-poule : surtout entre les voies et au bord, là où passe la moto
	var nb := (1 if randf() < 0.55 + 0.25 * trafic.difficulte else 0) + (1 if randf() < 0.25 else 0)
	var us := [randf_range(3, 8), randf_range(12, 17)]
	for i in nb:
		var px: float = [1.35, 1.35, 4.1, -1.35, -4.1].pick_random()
		if not t.bouchon and reste != 0 and randf() < 0.30: px = [0.0, 2.7].pick_random()
		var bord: int = t.arret.cote if t.arret else (1 if t.station else 0)
		if bord != 0 and px * bord > 2: px = 1.35 * bord
		_trou(t, us[i], px + randf_range(-0.08, 0.08), randf_range(0.52, 0.66))
	trafic.peupler(t, reste == -1 and t.chemin != trafic.joueur.chemin)

func _station(t: Route.Troncon) -> void:
	var n := route.scene("zoua"); Materiaux.appliquer(n); route.add_child(n); t.noeuds.append(n); n.global_transform = t.pos(12.0, 6.15)
	t.station = {n = n, fini = false, u = 12.0, cote = 1}

func _passant(t: Route.Troncon, cote: int) -> void:
	if passants.size() > 14: return
	var n := route.scene("marche%d" % (randi() % 5)); Materiaux.appliquer(n); route.add_child(n); t.noeuds.append(n)
	passants.append({n = n, mi = n.find_children("*", "MeshInstance3D", true, false), t = t, u = randf_range(1, 19), x = cote * randf_range(5.55, 5.95), sens = [1, -1].pick_random(), v = randf_range(1.0, 1.5), ph = randf() * 6})

func _marcher(d: float) -> void:
	for i in range(passants.size() - 1, -1, -1):
		var p := passants[i]
		if not is_instance_valid(p.n) or p.n.is_queued_for_deletion(): passants.remove_at(i); continue
		var v: float = p.v * (1.5 if meteo.pluie > 0.4 else 1.0); p.u += v * p.sens * d; p.ph += v * d * 4.4
		if p.u > 19.5 or p.u < 0.5: p.sens = -p.sens; p.u = clampf(p.u, 0.5, 19.5)
		var g: Transform3D = p.t.pos(p.u, p.x); if p.sens < 0: g.basis = g.basis.rotated(Vector3.UP, PI)
		g.origin.y = absf(cos(p.ph)) * 0.035; p.n.global_transform = g
		for m_ in p.mi: if m_.get_blend_shape_count() > 0: m_.set_blend_shape_value(0, 0.5 + 0.5 * sin(p.ph))

func _trou(t: Route.Troncon, uu: float, px: float, r: float) -> void:
	var n := Node3D.new(); route.add_child(n); t.noeuds.append(n); n.global_transform = t.pos(uu, px)
	var ru := r * randf_range(1.05, 1.45); var mi := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(r, ru) * 3.1; p.material = Materiaux.trou(randi() % 2)
	mi.mesh = p; mi.position.y = 0.02; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(mi)
	var g := route.scene("gravats"); Materiaux.appliquer(g); g.scale = Vector3(r, 1, ru) * Vector3(1.15, 1, 1.15); g.position.y = 0.012; g.rotation.y = PI * (randi() % 2); n.add_child(g)
	t.trous.append({u = uu, x = px, r = r, ru = ru})

func _groupe(t: Route.Troncon) -> void:
	var cote: int = [1, -1].pick_random(); var h := randf(); var nb := 1 if h < 0.25 else (2 if h < 0.60 else (3 if h < 0.85 else 4))
	var l := []; var sens0: String = ["gauche", "droit", "droite"].pick_random(); var qui := range(5); qui.shuffle(); var vers := QUARTIERS.duplicate(); vers.shuffle()
	for i in nb:
		var sens: String = sens0 if i == 0 or randf() < 0.5 else ["gauche", "droit", "droite"].pick_random()
		var dist := randf_range(90, 220); var prix := int((1.0 + 0.3 * meteo.pluie + 0.2 * meteo.nuit) * (250 + dist * 1.3 + randf_range(-60, 90)) / 50) * 50
		var n := route.scene("pieton%d" % qui[i]); Materiaux.appliquer(n); route.add_child(n); t.noeuds.append(n)
		n.global_transform = t.pos(11.0 + i * 1.15 * cote, (5.15 + 0.25 * (i % 2)) * cote); n.rotate_y(PI * 0.78 + randf_range(-0.2, 0.2) + (PI if cote < 0 else 0.0))
		l.append({qui = qui[i], n = n, bras = n.find_children("*", "MeshInstance3D", true, false), vers = vers[i], sens = sens, prix = prix, dist = dist, reste = dist, phase = 0, demi = false, patience = 100.0, ph = randf() * 6})
	t.arret = {l = l, fini = false, u = 10.6 if cote > 0 else 11.4, cote = cote}

# ------------------------------------------------------------------ partie

func nouvelle_partie() -> void:
	passants.clear(); essence = 100; derniere_station = 0; serie = 0; meilleure_serie = 0; sans_choc = 0; metres = 0; v_top = 0; contents = 0; duree = 0; gagne_missions = 0; station = null; meteo.commencer(profil.heure, profil.choix_heure, profil.choix_meteo)
	trafic.vider(); clients.clear(); _placer_clients(); dernier_groupe = 0; distance = 0; arret = null
	trafic.joueur = {s = 0.0, x = 0.0, vise = 99.0, pos = Vector3.ZERO, v = 0.0, chemin = 0, actif = true}
	route.demarrer(); m = route.liste[0]; u = 30.0; x = 1.3; but_x = 1.3; vx = 0; x_cam = x; roulis = 0; acc_lat = 0
	while u > m.long: u -= m.long; m = m.suite
	vitesse = 0; accel = false; pause = false; demi = {}; demi_voulu = 0; lacet = 0; tourne_main = 0; gain = 0; courses = 0; sante = 100; invul = 1.0; frein = false; tremble = 0; choc = 0; trou_vu.clear(); _doigts.clear(); croix = null; voulu = "droit"; dernier_carrefour = null; dc = 999
	stat = {chocs = 0, trous = 0, clients = 0, bache = 0, fache = 0, attente = 0.0, virages = 0, chocs_croix = 0, touche = 0, demis = 0, chocs_demi = 0, gauche = 0}
	etat = ROULE; hud.jouer(); hud.message("Appuie sur GAZ pour partir", Color(1, 0.85, 0.3), 2.4); sons.demarrer(profil.moto); sons.jouer("ui_start", -5); _camera(1.0); p_cam = cam.global_position

func retour_menu() -> void:
	etat = MENU; trafic.vider(); trafic.joueur.actif = false; clients.clear(); _placer_clients(); route.demarrer(); m = route.liste[0]; u = 40.0
	while u > m.long: u -= m.long; m = m.suite
	meteo.menu(); passants.clear()
	x = 1.2; vitesse = 0; vx = 0; roulis = 0; tremble = 0; pivot.visible = true; sons.taire(); hud.menu()

func s() -> float: return m.s0 + u

func _ambiance(d: float) -> void:
	v_cam = v_cam.lerp((cam.global_position - p_cam) / maxf(d, 0.004), 0.2) if cam.global_position.distance_to(p_cam) < 5 else Vector3.ZERO; p_cam = cam.global_position
	meteo.avancer(d if etat != MENU else d * 0.4, profil.choix_heure, profil.choix_meteo, cam, v_cam); trafic.nuit = meteo.nuit; trafic.pluie = meteo.pluie
	var n := 1 if meteo.nuit > 0.25 else 0
	if n != nuit_avant: nuit_avant = n; route.de_nuit = n == 1; get_tree().set_group("nuit", "visible", n == 1)
	var allume := n == 1 or meteo.pluie > 0.35; phare.visible = allume; phare.light_energy = 7.0 * maxf(meteo.nuit, 0.25); feux_moto[0].visible = allume; feux_moto[1].visible = allume or (etat == ROULE and frein and vitesse > 0.5)
	embruns.emitting = etat == ROULE and meteo.eau > 0.12 and vitesse > 5; _marcher(d)

func _note(cle: String, v: float, mode := "+") -> void:       # avance les missions, annonce celles qui sont réussies
	for q in Carriere.note(profil, cle, v, mode):
		gagne_missions += q[1]; hud.mission(q[0], q[1]); sons.jouer("ui_holdDone", -3)

func _rythme(d: float) -> void:                                 # essence, distance, records de la partie
	duree += d; v_top = maxf(v_top, vitesse); metres += vitesse * d; sans_choc += vitesse * d
	if metres >= 25: _note("metres", metres); _note("propre", sans_choc, "="); metres = 0
	var avant := essence; essence = maxf(0, essence - vitesse * d * 0.034 * (1.15 if clients.size() > 1 else 1.0))
	if avant > 25 and essence <= 25: hud.message("Bientôt à sec : cherche un vendeur", Color(1, 0.75, 0.3), 2.2); sons.jouer("ui_notify", -4)
	if essence <= 0 and vitesse < 0.4 and etat == ROULE: _fin("Panne sèche !")

func _process(d: float) -> void:
	var brut := d; d = minf(d, 0.05); temps += d
	if etat == CHARGE:
		var fin := false; var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 25 and not fin: fin = route.prechauffer()
		hud.charge(route._cache.size() / 59.0)
		if fin: retour_menu(); robot = "--robot" in OS.get_cmdline_user_args()
		return
	if pause: return
	_surveiller(brut); route.feux(d); _ambiance(d)
	if etat != MENU: route.construire(s())
	if etat == MENU:
		trafic.avancer(d); _poser_moto(d); _camera_menu(d); return
	if etat == FIN:
		vitesse = move_toward(vitesse, 0, 12 * d); _rouler(d); trafic.avancer(d); _poser_moto(d); _camera(d); return
	if robot: _pilote_auto()
	if etat == DEMI: _tourner_demi(d)
	else: _carrefour(); _attendre_demi(d); _conduire(d); _rouler(d)
	trafic.joueur.s = s(); trafic.joueur.x = x; trafic.joueur.v = vitesse; trafic.joueur.demi = etat == DEMI or demi_voulu > 0; trafic.joueur.chemin = m.chemin; trafic.joueur.pos = ancre.global_position; trafic.joueur.vise = x_guide if guide() else 99.0; trafic.avancer(d); _dessiner_guide()
	_gerer_trous(d); _collisions(); _gerer_clients(d); _poser_moto(d); _camera(d)
	regime = sons.avancer(d, vitesse, vmax(), gaz, derape); sons.circulation(d, cam.global_position, v_cam); _rythme(d)
	hud.maj(d)

# ------------------------------------------------------------------ demi-tour

func faut_demi() -> bool:                 # un client à bord va dans l'autre sens
	for q in clients: if q.demi: return true
	return false

func peut_demi() -> bool: return etat == ROULE and m.type == "rue" and dc > 14 and demi_voulu <= 0 and (m.avant == null or m.avant.type == "rue" or u > 8)

func demander_demi() -> void:
	if not peut_demi(): return
	demi_voulu = 4.0; son("clic"); vibrer(40); hud.message("Demi-tour !", Color(1, 0.86, 0.2), 0.8)

func _attendre_demi(d: float) -> void:    # on ralentit, les autres s'arrêtent, puis on tourne
	if demi_voulu <= 0: return
	demi_voulu -= d
	if dc < 9 or m.type != "rue": demi_voulu = 0; return
	if (vitesse < 5.5 and trafic.degage(s(), m.chemin, 5.5)) or demi_voulu <= 0.05: _demi_tour()

func _demi_tour() -> void:
	demi_voulu = 0; stat.demis += 1; var r := route.retourner(m, s()); u = m.long - u; x = -x; vx = 0; trafic.retourner(r); trafic.partis(r.partis)
	for p in passants: if p.t in r.tournes: p.u = p.t.long - p.u; p.x = -p.x; p.sens = -p.sens
	for t in route.liste: if t.pret and t.type == "rue" and t.chemin == m.chemin and t.s0 > s() + 32: trafic.peupler(t, false)
	trou_vu.clear(); dernier_carrefour = null; croix = null; arret = null; station = null; dernier_groupe = s(); derniere_station = minf(derniere_station, s() - 150.0)
	croix = route.croix_devant(s()); dc = croix.s0 - s() if croix else 999.0
	var a_gauche := x < 0.9; var fin := maxf(2.4, x + 3.0) if a_gauche else x - 2.6; fin = clampf(fin, -2.0, 4.2)
	demi = {x0 = x, u0 = u, r = maxf(absf(fin - x) * 0.5, 1.2), d = 1.0 if a_gauche else -1.0, a = 0.0}; etat = DEMI; lacet = PI; x_cam = x; tourne_main = 0
	for q in clients: q.demi = not q.demi
	voulu = _sens_client()
	if not faut_demi() and clients.size() > 0: hud.message("C'est le bon sens !", Color(0.6, 1, 0.65), 1.0)

func _tourner_demi(d: float) -> void:
	vitesse = move_toward(vitesse, 4.6, 7.0 * d); demi.a = minf(PI, demi.a + vitesse / (demi.r + 0.35) * d); var a: float = demi.a
	x = clampf(demi.x0 + demi.d * demi.r * (1 - cos(a)), -4.5, 4.8); _reculer_a(demi.u0 - demi.r * sin(a)); lacet = PI + demi.d * a; acc_lat = 0
	if a >= PI:
		etat = ROULE; demi = {}; lacet = 0; t_demi = temps; but_x = maxf(x, 2.4); vx = 0; invul = maxf(invul, 1.2); vitesse = 4.0

func _reculer_a(v: float) -> void:        # position dans le tronçon, qui peut déborder sur le précédent
	while v < 0 and m.avant and m.avant.type == "rue": m = m.avant; v += m.long; demi.u0 += m.long
	while v > m.long and m.suite and m.suite.type == "rue": v -= m.long; demi.u0 -= m.long; m = m.suite
	u = clampf(v, 0.0, m.long)

# ------------------------------------------------------------------ carrefours assistés
# On choisit la direction (elle est déjà réglée sur celle du client) ; la moto se place, cède et tourne seule.

func sens_choisi() -> String:
	if profil.aide: return voulu
	return "gauche" if x < -0.7 else ("droite" if x > 1.95 else "droit")

func dans_virage() -> bool: return m.type == "tourne" and m.angle != 0
func guide() -> bool: return profil.aide and etat == ROULE and (dans_virage() or (dc < 32 and voulu != "droit"))
func peut_choisir() -> bool: return profil.aide and etat == ROULE and dc < 75 and dc > 5

func choisir_sens(k: String) -> void:
	if peut_choisir() and voulu != k: voulu = k; son("clic"); vibrer(25)

func _sens_client() -> String:
	for q in clients: if q.phase == 0 and not q.demi: return q.sens
	return "droit"

func _carrefour() -> void:
	var c := route.croix_devant(s())
	if c != croix: croix = c; voulu = _sens_client()
	dc = croix.s0 - s() if croix else 999.0
	if profil.aide and croix and dc < 52 and croix.priorite != voulu: croix.priorite = voulu
	if dernier_carrefour and dernier_carrefour.priorite != "" and s() > dernier_carrefour.s0 + 34: dernier_carrefour.priorite = ""
	if guide() and not dans_virage():        # se placer : voie du milieu pour la gauche, bord droit pour la droite
		if voulu == "gauche": x_guide = 0.0
		else: x_guide = 3.0 if _couloir(3.0) else 4.15

func _couloir(px: float) -> bool:           # aucun véhicule à côté ou juste devant sur cette ligne
	for a in trafic.autos:
		if a.c == null and a.sens > 0 and a.m.chemin == m.chemin and absf(a.x - px) < a.larg * 0.5 + 0.40:
			var g := a.s() - s()
			if g > -a.long * 0.5 - 1.6 and g < a.long * 0.5 + 9.0: return false
	return true

func _point(ds: float, px: float) -> Transform3D:   # position future, en suivant la direction choisie
	var t := m; var v := u + ds
	while v > t.long:
		v -= t.long; var n := t.suite
		if n == null: return t.pos(t.long, px)
		if n.type == "croix" and voulu != "droit":
			var a := PI / 2 * (1 if voulu == "gauche" else -1)
			if v <= 15.708: return n.t * Route.courbe(a, 15.708, v, px)
			v -= 15.708; n = n.bras[voulu]
		t = n
	return t.pos(v, px)

func _place_devant(porte: float) -> float:   # distance libre sur la trajectoire guidée
	var pres := []
	if t_bloc > 2.5: return 99.0            # personne ne cède : on s'engage doucement
	for a in trafic.autos:
		if a.c == null and a.sens > 0 and a.m.chemin == m.chemin and a.s() < s() - 0.2: continue
		if a.n.global_position.distance_squared_to(ancre.global_position) < 700: pres.append([a, a.n.global_transform.affine_inverse()])
	var ds := 0.8
	while ds < porte:
		var px := lerpf(x, x_guide, smoothstep(0.0, 1.0, ds / maxf(minf(dc, 14.0), 4.0))) if not dans_virage() else x
		var p := _point(ds, px).origin
		for q in pres:
			var l: Vector3 = q[1] * p
			if absf(l.x) < q[0].larg * 0.5 + 0.42 and absf(l.z) < q[0].long * 0.5 + 0.35: return ds - 1.1
		ds += 0.9
	return 99.0

func _dessiner_guide() -> void:
	rub.clear_surfaces()
	if not profil.aide or etat != ROULE or not (dans_virage() or (dc < 58 and voulu != "droit")): return
	var fin := (m.long - u + 12.0) if dans_virage() else dc + 15.7 + 12.0
	rub.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var ds := 1.6; var cible := x_guide if guide() else (0.0 if voulu == "gauche" else 3.0)
	while ds < fin:
		var px := lerpf(x, cible, smoothstep(0.0, 1.0, (ds - 1.0) / maxf(minf(dc - 2.0, 30.0), 6.0))) if not dans_virage() else x
		var t := _point(ds, px); var a := minf(1.0, (ds - 1.6) / 3.0) * minf(1.0, (fin - ds) / 5.0)
		for c in [-1, 1]:
			rub.surface_set_color(Color(1, 1, 1, a)); rub.surface_set_uv(Vector2(0.5 + 0.5 * c, s() + ds)); rub.surface_add_vertex(t * Vector3(c * 0.55, 0.045, 0))
		ds += 0.8
	rub.surface_end()

func _conduire(d: float) -> void:
	var avant_v := vitesse; var adh := meteo.adherence()
	invul = maxf(0, invul - d); t_bloc = t_bloc + d if vitesse < 0.6 and guide() and accel else maxf(0.0, t_bloc - d * 2.0)
	var cible := vmax(); var ralentir := force_frein(); var lache := false; but_x += tourne_main * (3.2 + vitesse * 0.22) * d * profil.sens
	var k := m.angle / m.long
	if absf(k) > 0.001: cible = minf(cible, sqrt(7.5 * adh / absf(k)))
	if m.type == "tourne" and m.angle != 0: cible = minf(cible, 8.2)
	var c := croix
	if c and sens_choisi() != "droit": cible = minf(cible, 3.0) if t_bloc > 2.5 else minf(cible, sqrt(67.0 + 2 * 7.0 * maxf(0, c.s0 - s())))
	if essence <= 0: cible = 0.0; ralentir = 2.2
	elif demi_voulu > 0: cible = minf(cible, 3.6); ralentir = 9.0
	elif frein: cible = 0.0
	elif not accel: lache = cible > 0; cible = 0.0      # gaz coupés : la moto ralentit doucement jusqu'à l'arrêt
	if etat == APPROCHE:
		var reste := maxf((station.s0 + station.station.u if station else arret.s0 + arret.arret.u) - s(), 0.0); var bord: int = station.station.cote if station else arret.arret.cote; lache = false; cible = minf(5.0, sqrt(2 * 7.0 * reste) + 0.25); ralentir = 22; but_x = lerpf(but_x, 4.15 * bord, 1 - exp(-5 * d))
		if reste < 0.12: _ouvrir_nego()
	elif etat == NEGOCIE:
		lache = false; cible = 0; ralentir = 25; t_nego -= d; hud.minuteur(t_nego / 9.0)
		if t_nego <= 0 and not station: _reponse("partir_vide")
	if guide() or (profil.aide and dernier_carrefour and s() < dernier_carrefour.s0 + 30):
		var libre := _place_devant(minf(16.0, 5.0 + vitesse * 1.1))
		if libre < 50:
			var lim := sqrt(maxf(0.0, 2 * 6.5 * (libre - 0.6)))
			if lim < cible or (lache and lim < vitesse): cible = lim; ralentir = maxf(ralentir, 16); lache = false
	if lache and cible < vitesse: ralentir = 1.5 + vitesse * 0.09      # frein moteur
	vitesse = move_toward(vitesse, cible, (ralentir if cible < vitesse else moto().acc * (1.0 + 0.1 * niveau(0)) * (1.3 - vitesse / 40.0)) * d)
	# direction : ressort amorti, limité par l'adhérence et la vitesse -> trajectoire arrondie
	if etat == ROULE: but_x += k * vitesse * vitesse * 0.075 * d      # la force du virage pousse vers l'extérieur
	var serre: bool = not profil.aide and ((m.type == "tourne" and m.angle != 0) or (c != null and c.s0 - s() < 9 and sens_choisi() != "droit"))   # dans l'angle, on reste sur la chaussée
	if guide() and not dans_virage():
		if _couloir(x_guide) or t_bloc > 2.5: but_x = lerpf(but_x, x_guide, 1 - exp(-4.0 * d))
		else: cible = minf(cible, 5.0); vitesse = move_toward(vitesse, cible, 6 * d)
	elif dans_virage() and profil.aide: but_x = lerpf(but_x, x_guide if absf(x_guide) < 3.5 else 3.6, 1 - exp(-2.0 * d))
	if profil.aide and etat == ROULE: _anti_frottement()
	but_x = clampf(but_x, -2.9 if serre else -4.45, 2.9 if serre else 4.75)
	var w: float = moto().agil * lerpf(0.80, 1.0, (adh - 0.66) / 0.34) * lerpf(0.75, 1.0, clampf(vitesse / 10.0, 0, 1)); var pas := d / 3.0
	for i in 3:
		var a := clampf(w * w * (but_x - x) - 2 * w * 0.92 * vx, -26, 26); var lim := 0.25 + vitesse * 0.52
		vx = clampf(vx + a * pas, -lim, lim); x += vx * pas; acc_lat = lerpf(acc_lat, a, 1 - exp(-14 * pas))
	# ressenti : charge du moteur et glisse du pneu arrière au freinage fort ou sur route mouillée
	var acc := (vitesse - avant_v) / maxf(d, 0.001); gaz = lerpf(gaz, clampf(0.35 + acc * 0.25 + (0.2 if cible > vitesse else -0.35), 0.0, 1.0), 1 - exp(-10 * d))
	var g := clampf((-acc / (9.5 * adh) - 0.72) * 2.2, 0, 1) if vitesse > 3 else 0.0; g = maxf(g, clampf((absf(acc_lat) / (26.0 * adh) - 0.85) * 2.0, 0, 0.8) if vitesse > 8 else 0.0); derape = lerpf(derape, g, 1 - exp(-12 * d)); tangage = lerpf(tangage, clampf(acc * 0.0075, -0.075, 0.055), 1 - exp(-7 * d))
	if x < -4.5 or x > 4.8: x = clampf(x, -4.5, 4.8); vx = 0

func _anti_frottement() -> void:         # à côté d'un véhicule, la moto refuse de se rabattre dessus
	for a in trafic.autos:
		if a.c or a.m.chemin != m.chemin: continue
		var g := a.s() - s(); var marge := a.long * 0.5 + 1.0 + maxf(0.0, vitesse - a.v * a.sens) * 0.12
		if g > marge or g < -a.long * 0.5 - 0.9: continue
		var l := a.larg * 0.5 + 0.38; var e := x - a.x
		if e >= l - 0.12: but_x = maxf(but_x, a.x + l)
		elif e <= -(l - 0.12): but_x = minf(but_x, a.x - l)

func _rouler(d: float) -> void:
	u += vitesse * d; distance += vitesse * d
	while u > m.long:
		var n := m.suite
		if n == null: route.avancer(m); n = m.suite
		if n == null: u = m.long; vitesse = 0; return
		u -= m.long
		if n.type == "croix":
			var sens := sens_choisi(); var v := route.choisir(n, sens); trafic.joueur.chemin = v.chemin; trafic.tourner(n, sens); dernier_carrefour = n; _au_carrefour(n, sens); n = v; stat.virages += 1 if sens != "droit" else 0
			if sens != "droit": _note("virage", 1)
			
		m = n; route.avancer(m); trafic.partis(route.nettoyer(s()))

func _au_carrefour(c: Route.Troncon, sens: String) -> void:
	if c.rouge and gain > 0 and randf() < 0.35: var a := mini(200, gain); gain -= a; hud.message("Feu grillé ! Police : -%d F" % a, Color(1, 0.5, 0.4))
	var rate := false; var nouveau: String = ["gauche", "droit", "droite"].pick_random()
	for q in clients:
		if q.phase == 1 and q.demi: q.phase = 0; q.reste = maxf(q.reste, 90)
		if q.phase == 0:
			if q.sens == sens and not q.demi: q.phase = 1
			else: rate = true; q.patience = maxf(0, q.patience - 22); q.sens = nouveau; q.demi = false; q.dist = q.reste
	if rate: hud.message("Tu t'es trompé de route !", Color(1, 0.55, 0.4))

# ------------------------------------------------------------------ trous et suspension

func _sol_a(dz: float) -> float:          # hauteur du sol sous une roue
	var h := (sin(s() * 2.1 + dz) + sin(s() * 5.3 + dz * 2)) * 0.0022
	for t in [m, m.suite, m.avant]:
		if t == null: continue
		for q in t.trous:
			var a: float = (t.s0 + q.u - (s() + dz)) / q.ru; var b: float = (q.x - x) / (q.r + 0.10); var e := a * a + b * b
			if e < 1.0: h -= 0.13 * sqrt(1.0 - e) * (1.0 - 0.35 * confort())
	return h

func _gerer_trous(d: float) -> void:
	var gf := _sol_a(0.66); var gr := _sol_a(-0.62)
	for i in 4:
		var p := d / 4
		vf += ((gf - zf) * 1500 - vf * 30) * p; vr += ((gr - zr) * 1500 - vr * 30) * p; zf += vf * p; zr += vr * p
	zf = clampf(zf, -0.16, 0.14); zr = clampf(zr, -0.16, 0.14)
	tremble = maxf(0, tremble - d * 1.5); choc = maxf(0, choc - d * 2.4)
	for t in [m, m.suite]:
		if t == null: continue
		for q in t.trous:
			if trou_vu.has(q) : continue
			var e: float = t.s0 + q.u - (s() + 0.66)
			if absf(e) < q.ru * 0.8 and absf(q.x - x) < q.r + 0.10:
				trou_vu[q] = true; stat.trous += 1; var f := clampf(vitesse / 15.0, 0.12, 1.25) * (1.15 - 0.65 * confort())
				tremble = clampf(0.45 + f, 0, 1.4); choc = maxf(choc, f * 0.8); vx += [-1.0, 1.0].pick_random() * f * 2.4; vitesse *= 1.0 - 0.16 * f
				vf += f * 1.1; son("trou"); vibrer(int(60 + 120 * f)); eclats.restart(); eclats.emitting = true; _perdre(8.0 * f)
				for c in clients: c.patience = maxf(0, c.patience - 17 * f)
				if clients.size() > 0 and f > 0.4: hud.message(["Aïe, mon dos !", "Doucement, chauffeur !", "Tu veux me tuer ?", "Y'a un trou là !"].pick_random(), Color(1, 0.65, 0.45))
				if etat == FIN: return

# ------------------------------------------------------------------ chocs

func _collisions() -> void:
	if etat in [NEGOCIE, DEMI]: return
	var moi := m.pos(u, x)
	for a in trafic.autos:
		var p := a.n.global_transform.affine_inverse() * moi.origin
		var l := a.long * 0.5 + (0.5 if a.c else 0.72); var w := a.larg * 0.5 + (0.5 if a.c else 0.27)
		if absf(p.z) < l and absf(p.x) < w:
			if profil.aide and dans_virage():      # virage assisté : le véhicule se dégage tout seul
				stat.touche += 1; a.v = maxf(a.v, 5.0) if p.z > 0 else minf(a.v, 1.0); continue
			if invul > 0: continue
			var rel := vitesse + (a.v if a.sens < 0 else -a.v) if not a.c else maxf(vitesse, 7.0)
			stat.chocs += 1; stat.chocs_demi += 1 if temps - t_demi < 4 else 0
			if dans_virage() or (dernier_carrefour and s() < dernier_carrefour.s0 + 32) or dc < 20: stat.chocs_croix += 1
			var fort := clampf(absf(rel) / 16.0, 0.15, 1.15); sons.choc(fort); sans_choc = 0; serie = 0; sons.klaxonne(a.n.global_position, a.modele.length() + int(a.u)); choc = maxf(choc, 0.5 + fort * 0.6); tremble = 1.0; vibrer(int(120 + 200 * fort))
			if a.c == null and a.sens > 0 and absf(p.z) < a.long * 0.5 - 0.1:      # frottement de côté : on est repoussé
				var cote := signf(p.x); vx = cote * 3.0; but_x = clampf(x + cote * 0.7, -4.4, 4.7); vitesse *= 0.72; _perdre(7 + 9 * fort); invul = 0.7
			else:
				vitesse = minf(vitesse * 0.25, maxf(a.v * 0.4, 0.5)); if a.c == null: a.pause = maxf(a.pause, 0.3) if a.sens < 0 else 0.0; a.v = maxf(a.v, 9.0) if a.sens > 0 and a.c == null else a.v
				_perdre(16 + 26 * fort); invul = 1.8
			hud.eclair(Color(0.9, 0.1, 0.05, 0.38))
			for c in clients: c.patience = maxf(0, c.patience - 22 * minf(fort, 1.2))
			if etat == FIN: return
		elif not a.frole and absf(p.z) < 1.0 and absf(p.x) < w + 0.42 and vitesse > 6 and invul <= 0:
			a.frole = true; gain += 10; _note("frole", 1); son("passe"); hud.message("Ça passe ! +10 F", Color(0.6, 1, 0.65), 0.6)

func _perdre(v: float) -> void:
	sante -= v
	if sante <= 0: _fin("Moto en panne !")

# ------------------------------------------------------------------ clients

func _gerer_clients(d: float) -> void:
	for t in route.liste:
		if t.arret:
			for q in t.arret.l:
				if not t.arret.fini and q.n.visible: for b in q.bras: if b.get_blend_shape_count() > 0: b.set_blend_shape_value(0, 0.5 + 0.5 * sin(temps * 7 + q.ph))
	# s'arrêter : se mettre au bord, du côté des clients, et lâcher les gaz à leur hauteur
	if etat == ROULE and not accel and demi_voulu <= 0 and vitesse < 11.0:
		for t in [m, m.suite, m.suite.suite if m.suite else null, m.avant]:
			if t == null or not (t in route.liste): continue
			for q in [t.station if essence < 88 else {}, t.arret if clients.size() < 2 else {}]:
				if q.is_empty() or q.fini or x * q.cote < (1.7 if q.cote > 0 else 2.0): continue
				var e: float = t.s0 + q.u - s()
				if e > (-3.5 if vitesse < 2.5 else 0.3) and e < 6.0 + vitesse * 1.1 and e > vitesse * vitesse / 40.0 - 3.6 and (q.cote < 0 or _voie_libre(e)):
					if q.has("l"): arret = t; station = null
					else: station = t; arret = null
					etat = APPROCHE; return
	for i in range(clients.size() - 1, -1, -1):
		var q := clients[i]; var lent := vitesse < 4.0 and etat == ROULE
		if etat == ROULE: q.patience = maxf(0, q.patience - d * ((3.6 if lent else 0.78) * (1.15 if clients.size() > 1 else 1.0)))
		if lent: stat.attente += d / clients.size()
		if q.phase == 1: q.reste += vitesse * d * (1.0 if q.demi else -1.0)
		if q.patience <= 0:
			stat.fache += 1; hud.message("« Trop c'est trop, je descends ! »", Color(1, 0.4, 0.35)); vitesse = minf(vitesse, 3.0); _descendre(i)
		elif q.phase == 1 and q.reste <= 0 and not q.demi:
			var bonus := int(q.prix * q.patience / 100.0 * 0.6 / 25) * 25; var content: bool = q.patience > 55
			serie = serie + 1 if content else 0; meilleure_serie = maxi(meilleure_serie, serie); bonus += 25 * mini(serie - 1, 8) if serie > 1 else 0
			gain += q.prix + bonus; courses += 1; sante = minf(100, sante + 10); contents += 1 if content else 0; profil.xp += 14 + int(q.patience / 8.0)
			_note("client", 1); _note("serie", serie, "="); _note("gain", gain, "=")
			if content: _note("content", 1)
			if meteo.pluie > 0.2: _note("pluie", 1)
			if meteo.nuit > 0.5: _note("nuit", 1)
			hud.message("%s !  +%d F" % [q.vers, q.prix + bonus], Color(1, 0.86, 0.2)); hud.eclair(Color(1, 0.85, 0.2, 0.2)); son("piece"); vitesse = minf(vitesse, 7.0); _descendre(i)

func _descendre(i: int) -> void:
	clients.remove_at(i); _placer_clients()

func _placer_clients() -> void:
	for i in 2:
		if places[i]: places[i].queue_free(); places[i] = null
		if i < clients.size():
			var n := route.scene("passager%d" % clients[i].qui); Materiaux.appliquer(n); corps_moto.add_child(n); places[i] = n
			n.position = Vector3(0, 0.05 if moto().sport else 0.0, 0.02 if clients.size() == 1 else -0.03) if i == 0 else Vector3(0.0, 0.05 if not moto().sport else 0.09, 0.28)

func _voie_libre(e: float) -> bool:
	for a in trafic.autos:
		if a.c == null and a.sens > 0 and a.m.chemin == m.chemin and a.x > 1.2:
			var g := a.s() - s()
			if g > -a.long * 0.5 - 1.0 and g < minf(e, 14.0) + 1.0 and x < 3.9: return false
	return true

func _ouvrir_nego() -> void:
	etat = NEGOCIE; frein = false; t_nego = 9.0; vitesse = 0; var bloque := ""; sons.jouer("ui_open", -8)
	if station: hud.pomper(); return
	stat.gauche += 1 if arret.arret.cote < 0 else 0
	for q in arret.arret.l: q.demi = arret.arret.cote < 0      # ceux d'en face vont dans l'autre sens
	if clients.size() == 1 and clients[0].phase == 0: bloque = clef(clients[0])
	hud.negocier(arret.arret.l, 2 - clients.size(), bloque)

# action : "partir" (prix proposé), "plus" (+100 F chacun), "partir_vide"
func _faire_plein(part: float) -> void:
	var prix := prix_plein(part); if gain + profil.argent < prix: return
	var de_partie := mini(gain, prix); gain -= de_partie; profil.argent -= prix - de_partie; essence = minf(100, essence + part * 100); sons.jouer("plein", -5); hud.message("Plein fait : -%d F" % prix, Color(1, 0.86, 0.2)); _repartir_station()

func prix_plein(part: float) -> int: return int(ceil(minf(part * 100, 100 - essence) * 6.0 / 50)) * 50

func _repartir_station() -> void:
	station.station.fini = true; station = null; etat = ROULE; vitesse = 0; but_x = x; hud.fin_nego()

func clef(q: Dictionary) -> String: return q.sens + ("|demi" if q.demi else "")

func _reponse(action: String, choisis: Array = []) -> void:
	if etat != NEGOCIE: return
	if station:
		if action == "plein": _faire_plein(1.0)
		elif action == "moitie": _faire_plein(0.5)
		else: _repartir_station()
		return
	son("clic"); var l: Array = arret.arret.l; var pris := 0; var refus := 0
	for q in choisis:
		if action == "plus":
			if randf() > 0.55: refus += 1; q.n.visible = false; l.erase(q); continue
			q.prix += 100
		q.n.visible = false; l.erase(q); clients.append(q); pris += 1; stat.clients += 1
	if clients.size() > 1 and pris > 0: stat.bache += 1; _note("bache", 1)
	if pris > 0 and clients[-1].phase == 0 and not clients[-1].demi: voulu = clients[-1].sens
	arret.arret.fini = true; _placer_clients(); etat = ROULE; vitesse = 0; but_x = x; hud.fin_nego()
	if pris > 0 and faut_demi(): hud.message("Ils vont dans l'autre sens : touche DEMI-TOUR", Color(1, 0.86, 0.2), 2.6)
	elif pris == 2: hud.message("On bâche, serrez-vous !", Color(1, 0.86, 0.2))
	elif refus > 0: hud.message("« Non, trop cher ! »", Color(1, 0.55, 0.4))
	elif pris == 1: hud.message("Monte, on y va !", Color(1, 0.86, 0.2))

func _fin(cause: String) -> void:
	etat = FIN; sons.taire(); sons.jouer("ui_close", -4); profil.heure = meteo.heure if profil.choix_heure == 0 else profil.heure; pivot.visible = true; var record: bool = gain > profil.record
	if record: profil.record = gain
	profil.argent += gain; sauver(); hud.fin(record, cause)

# ------------------------------------------------------------------ rendu de la moto et caméra

func _sur_route(ds: float, px: float) -> Transform3D:
	var t := m; var v := u + ds
	while v < 0 and t.avant: t = t.avant; v += t.long
	while v > t.long and t.suite: v -= t.long; t = t.suite
	return t.pos(v, px)

func _poser_moto(d: float) -> void:
	var b := m.pos(u, x); ancre.global_transform = Transform3D(b.basis * Basis(Vector3.UP, lacet), b.origin + Vector3(0, 0.012, 0))
	sol.position = Vector3(snappedf(b.origin.x, 6.0), -0.05, snappedf(b.origin.z, 6.0))
	var k := m.angle / m.long
	# inclinaison : celle qu'il faut pour tourner (vitesse² / rayon) + le coup de guidon
	var cible := atan((k * vitesse * vitesse - acc_lat * 0.42) / 9.81) - vx * 0.030
	if etat == DEMI: cible = 0.30 * demi.d * sin(demi.a)
	roulis = lerpf(roulis, clampf(cible, -0.72, 0.72), 1 - exp(-9 * d))
	var sec := sin(temps * 41) * tremble
	pivot.rotation = Vector3(0, 0, roulis + sec * 0.035)
	corps_moto.position.y = (zf + zr) * 0.5; corps_moto.rotation.x = atan((zf - zr) / 1.28) * 1.25 + tangage
	corps_moto.rotation.y = lerp_angle(corps_moto.rotation.y, -atan(vx / maxf(vitesse, 4.0)) * 0.9 + sin(temps * 13) * derape * 0.10, 1 - exp(-12 * d))
	direction.rotation.y = lerpf(direction.rotation.y, clampf(-vx * 0.05 / maxf(vitesse * 0.12, 0.6) + k * 1.6 + (0.45 * demi.d if etat == DEMI else 0.0), -0.45, 0.45), 1 - exp(-10 * d)) + sin(temps * 52) * tremble * 0.035
	for r in roues: r.rotation.x -= vitesse / 0.31 * d
	roues[0].position.x = 0.0
	poussiere.emitting = etat == ROULE and vitesse > 6 and meteo.eau < 0.1
	pivot.visible = invul <= 0 or etat != ROULE or distance < 25 or int(temps * 14) % 2 == 0

func _camera(d: float) -> void:
	x_cam = lerpf(x_cam, x, 1 - exp(-7.5 * d)); var vue: int = profil.vue; var h: float = [2.45, 1.95, 3.5, 0.0][vue]; var recul: float = [4.7, 3.6, 6.4, 0.0][vue] + vitesse * 0.035
	var dedans := vue == 3 and etat != NEGOCIE and etat != FIN      # en vue du pilote : personne devant l'œil
	n_pilote.visible = not dedans
	for p_ in places:
		if p_: p_.visible = not dedans
	if clients.size() > 1: recul += 0.5
	var arr := _sur_route(-recul, x_cam * 0.90); var dev := _sur_route(7.5 + vitesse * 0.25, x_cam * 0.72)
	var pos := arr.origin + Vector3(0, h, 0); var vise := dev.origin + Vector3(0, -0.45, 0)
	if vue == 3 and etat != NEGOCIE and etat != FIN:      # vue du pilote : la caméra est fixée au guidon
		var o := corps_moto.global_transform; pos = o * Vector3(0, 1.34 if moto().sport else 1.50, 0.50 if moto().sport else 0.60); var loin := _sur_route(9.0 + vitesse * 0.4, x + vx * 0.25).origin + Vector3(0, -0.95, 0)
		var b := Transform3D(Basis(), pos).looking_at(loin).basis.rotated((loin - pos).normalized(), -roulis * 0.55); cam.position = pos + Vector3(0, sin(temps * 73) * (choc * 0.05 + tremble * 0.014), 0); cam.quaternion = cam.quaternion.slerp(b.get_rotation_quaternion(), 1.0 if d >= 1.0 else 1 - exp(-13 * d)); cam.fov = lerpf(cam.fov, 74.0 + vitesse * 0.4, 1 - exp(-3 * d)); return
	if etat == NEGOCIE: var c_ := signf(x); pos = (m.pos(u, x) * Transform3D(Basis(), Vector3(-1.9 * c_, 1.95, 3.3))).origin; vise = (m.pos(u, x) * Transform3D(Basis(), Vector3(1.0 * c_, 0.45, -1.0))).origin
	elif etat == DEMI: pos = ancre.global_transform * Vector3(0, h, recul * 0.95); vise = ancre.global_transform * Vector3(0, 0.3, -8.0)
	else:                                  # la moto reste toujours dans le cadre, même en virage serré
		var vers := ancre.global_position + ancre.global_basis * Vector3(0, 0, -1.2) - pos; var loin := vise - pos
		var ecart := Vector2(vers.x, vers.z).angle_to(Vector2(loin.x, loin.z)); var maxi := 0.13
		if absf(ecart) > maxi: loin = loin.rotated(Vector3.UP, (absf(ecart) - maxi) * signf(ecart)); vise = pos + loin
	var s_ := choc * 0.11 + tremble * 0.030; pos += Vector3(sin(temps * 61), sin(temps * 73 + 1), sin(temps * 67 + 2)) * s_ + Vector3(0, (zf + zr) * 0.30, 0)
	var q := Transform3D(Basis(), pos).looking_at(vise).basis.rotated((vise - pos).normalized(), -roulis * 0.22).get_rotation_quaternion()
	if d >= 1.0: cam.position = pos; cam.quaternion = q
	var f := 1 - exp(-(5.0 if etat in [NEGOCIE, APPROCHE] else (4.5 if etat == DEMI else lerpf(5.0, 16.0, clampf((temps - t_demi) / 1.2, 0, 1)))) * d); cam.position = cam.position.lerp(pos, f); cam.quaternion = cam.quaternion.slerp(q, 1 - exp(-9 * d))
	cam.fov = lerpf(cam.fov, 62.0 + vitesse * 0.5, 1 - exp(-3 * d))
	for a in trafic.autos:                 # un véhicule collé à la caméra ne bouche pas la vue
		var p := a.n.global_transform.affine_inverse() * cam.position
		a.n.visible = not (absf(p.x) < a.larg * 0.5 + 0.7 and absf(p.z) < a.long * 0.5 + 0.9)

func _camera_menu(d: float) -> void:
	var a := 0.70 + sin(temps * 0.25) * 0.30; var r := 4.6; var haut := 1.5; var vise := Vector3(0, 0.80, 0)
	if apercu == 1: a = temps * 0.45; r = 5.0; haut = 1.4; vise = Vector3(0, 0.02, 0)
	elif apercu == 2: a = 0.45 + sin(temps * 0.5) * 0.55; r = 3.3; haut = 1.75; vise = Vector3(0, 0.80, 0)
	var t := ancre.global_transform; var pos := t * Vector3(sin(a) * -r, haut, -cos(a) * r); cam.fov = 50
	var but := Transform3D(Basis(), pos).looking_at(t * vise); var f := 1 - exp(-6 * d)
	cam.position = cam.position.lerp(but.origin, f) if cam.position.distance_to(but.origin) < 12 else but.origin; cam.quaternion = cam.quaternion.slerp(but.basis.get_rotation_quaternion(), f)

# ------------------------------------------------------------------ commandes : un doigt dirige, les boutons freinent et klaxonnent

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			var z := hud.zone(e.position); _doigts[e.index] = {z = z, x = e.position.x, t = temps}
			if z == "pause": mettre_pause(true)
			if etat == APPROCHE and z == "gaz": etat = ROULE
			if z.begins_with("va_"): choisir_sens(z.substr(3))
			if z == "klaxon" and etat == ROULE: _klaxon()
			if z == "demi": demander_demi()
			if z in ["gaz", "frein", "g_gauche", "g_droite"]: vibrer(12)
		else: _doigts.erase(e.index)
	elif e is InputEventScreenDrag and _doigts.has(e.index):
		var g: Dictionary = _doigts[e.index]
		if g.z in ["gaz", "frein"]:          # le pouce glisse d'une pédale à l'autre sans se lever
			var z := hud.zone(e.position); if z in ["gaz", "frein"]: g.z = z
		elif g.z in ["g_gauche", "g_droite"]:
			var z := hud.zone(e.position); if z in ["g_gauche", "g_droite"]: g.z = z
		elif g.z == "" and etat == ROULE and not guide(): but_x += e.relative.x * 0.0150 * profil.sens
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_SPACE and etat == ROULE: _klaxon()
		elif e.keycode == KEY_C: changer_vue()
		elif e.keycode == KEY_X: demander_demi()
		elif e.keycode == KEY_ESCAPE: mettre_pause(not pause)
	_lire_doigts()

func _lire_doigts() -> void:
	if robot: return
	var z := []; for i in _doigts: z.append(_doigts[i].z)
	var K := func(a: int, b: int) -> bool: return Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b)
	frein = "frein" in z or K.call(KEY_DOWN, KEY_S); accel = ("gaz" in z or K.call(KEY_UP, KEY_W)) and not frein
	tourne_main = 0.0 if guide() else clampf(float("g_droite" in z or K.call(KEY_RIGHT, KEY_D)) - float("g_gauche" in z or K.call(KEY_LEFT, KEY_A)), -1, 1)

func mettre_pause(oui: bool) -> void:
	if oui and not (etat in [ROULE, APPROCHE, NEGOCIE, DEMI]): return
	pause = oui; _doigts.clear(); _lire_doigts(); hud.pause(oui)
	if oui: sons.taire()
	else: sons.demarrer(profil.moto)

func _notification(q: int) -> void:       # appel, retour à l'accueil, bouton Retour d'Android
	if q in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT] and hud and not robot: mettre_pause(true)
	elif q == NOTIFICATION_WM_GO_BACK_REQUEST and hud:
		if etat == MENU: get_tree().quit()
		elif etat == FIN: retour_menu()
		else: mettre_pause(not pause)

func _klaxon() -> void: son("klaxon"); trafic.klaxonner(s(), x, m.chemin)
func changer_vue() -> void: profil.vue = (profil.vue + 1) % 4; sons.jouer("ui_tab", -8); sauver(); hud.message(["Vue normale", "Vue proche", "Vue haute", "Vue du pilote"][profil.vue], Color.WHITE, 0.7)

func _physics_process(_d: float) -> void:   # clavier, pour jouer sur ordinateur
	if etat < ROULE or robot or pause: return
	_lire_doigts()
	for k in [[KEY_1, "gauche"], [KEY_2, "droit"], [KEY_3, "droite"]]: if Input.is_physical_key_pressed(k[0]): choisir_sens(k[1])

# ------------------------------------------------------------------ pilote automatique (tests)

func _pilote_auto() -> void:
	if etat == NEGOCIE:
		if station: _reponse("plein" if gain + profil.argent >= prix_plein(1.0) else "partir_vide"); return
		if t_nego < 8.0:
			var l: Array = arret.arret.l; var c := []; var sens: String = clef(clients[0]) if clients.size() == 1 and clients[0].phase == 0 else ""
			for q in l:
				if c.size() + clients.size() < 2 and (sens == "" or clef(q) == sens): c.append(q); sens = clef(q)
			_reponse("partir" if c.size() > 0 else "partir_vide", c)
		return
	accel = false
	if etat != ROULE: return
	if demi_voulu > 0: return
	var cote := 1.0; var derriere := false
	for t in route.liste:
		if clients.is_empty() and t.type == "rue" and t.chemin == m.chemin and t.arret and not t.arret.fini and t.arret.cote < 0 and t.s0 + t.arret.u - s() < -14: derriere = true
	if (faut_demi() or (derriere and randf() < 0.02)) and peut_demi(): demander_demi(); return
	var c := route.croix_devant(s()); var veut := ""
	for q in clients: if q.phase == 0: veut = q.sens
	var proche: bool = c != null and c.s0 - s() < 60; var bon := -999.0; var choix := but_x; frein = false; var gp := -1.0
	if clients.is_empty(): for t in [m, m.suite, m.suite.suite if m.suite else null]: if t and t.arret and not t.arret.fini and t.s0 + t.arret.u > s() and (t.arret.cote > 0 or int(t.s0) % 2 == 0): gp = t.s0 + t.arret.u - s(); cote = t.arret.cote
	if essence < 40: for t in [m, m.suite, m.suite.suite if m.suite else null]: if t and t.station and not t.station.fini and t.s0 + t.station.u > s() and t.station.cote > 0: gp = t.s0 + t.station.u - s(); cote = 1.0
	var i := -4.2
	while i < 4.6:
		var note := -absf(i - x) * 0.5; var libre := 30.0
		for a in trafic.autos:
			if a.c or a.m.chemin != m.chemin: continue
			var e := a.s() - s()
			if absf(a.x - i) < a.larg * 0.5 + 0.40 and e > -a.long * 0.5 - 1.2:
				libre = minf(libre, maxf(0, e - a.long * 0.5 - 1.0) * (0.45 if a.sens < 0 else 1.0))
			if e < a.long * 0.5 + 1.0 and e > -a.long * 0.5 - 1.0 and signf(a.x - x) != signf(a.x - i): note -= 60
		note += libre
		for t in [m, m.suite]:
			if t: for q in t.trous: if absf(q.x - i) < q.r + 0.15 and t.s0 + q.u > s() - 1 and t.s0 + q.u < s() + 22: note -= 5
		if i < -1.2: note -= 6
		if veut != "" and proche: note += 14 if (veut == "gauche" and i < -0.8) or (veut == "droite" and i > 2.1) or (veut == "droit" and i > -0.5 and i < 1.8) else 0
		elif gp > 0 and gp < (60.0 if cote > 0 else 26.0) and i * cote > 2.4: note += 12 if cote > 0 else 70
		if note > bon: bon = note; choix = i
		i += 0.45
	but_x = choix
	var devant := 99.0
	for a in trafic.autos:
		if a.c or a.m.chemin != m.chemin: continue
		var e := a.s() - s()
		if absf(a.x - x) < a.larg * 0.5 + 0.38 and e > 0: devant = minf(devant, e - a.long * 0.5 - 0.9)
	var v2: float = vitesse
	if devant < v2 * v2 / 16.0 + 1.2 and vitesse > 2.0: frein = true
	if c and c.rouge and c.s0 - s() < vitesse * vitesse / 14.0 + 2.0 and c.s0 - s() > 0.5: frein = true
	accel = not frein and not (gp > 0 and gp < 4.0 + vitesse * 1.0 and x * cote > 1.9 and vitesse > 1.5)
