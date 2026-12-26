class_name Route extends Node3D
# La ville : une suite de tronçons de 20 m (droits ou courbes) et de carrefours.
# Repère d'un tronçon : u = distance parcourue dedans, x = position en travers (droite positive).

const L := 20.0
const DEMI := 5.5
const VOIES := [-2.7, 0.0, 2.7]     # -2.7 : sens inverse ; 0 et 2.7 : notre sens

class Troncon:
	var t: Transform3D              # entrée du tronçon, -Z vers l'avant
	var long := 20.0
	var angle := 0.0                # + = vers la gauche
	var s0 := 0.0                   # distance depuis le départ
	var type := "rue"               # rue | croix | tourne
	var suite: Troncon
	var avant: Troncon
	var bras := {}                  # carrefour : "gauche", "droit", "droite" -> premier tronçon
	var bouchon := false
	var trous: Array = []           # {u, x, r, n}
	var noeuds: Array[Node] = []
	var feu := 0.0                  # horloge du feu
	var rouge := false
	var lampes: Array = []
	var station: Dictionary = {}    # vendeur de carburant
	var arret: Dictionary = {}      # groupe de clients
	var chemin := 0                 # même numéro = même route
	var choix := ""
	var bouts := {}
	var pret := false               # planifié mais pas encore construit
	var mince := false
	var reste := -1
	var priorite := ""              # le joueur arrive : sa direction passe au vert
	var plan := PackedVector2Array()   # axe vu de dessus, pour la carte

	func pos(u: float, x: float) -> Transform3D:
		return t * Route.courbe(angle, long, u, x)

static func courbe(angle: float, long: float, u: float, x: float) -> Transform3D:
	if absf(angle) < 0.001: return Transform3D(Basis(), Vector3(x, 0, -u))
	var r := long / angle; var a := angle * u / long
	return Transform3D(Basis(Vector3.UP, a), Vector3(-r + (r + x) * cos(a), 0, -(r + x) * sin(a)))

var liste: Array[Troncon] = []      # tous les tronçons vivants
var dernier: Troncon                # bout de la route en face
var depuis_croix := 0
var prochaine_croix := 12
var cap := 0.0                      # somme des virages depuis le dernier carrefour
var virage: Array[float] = []       # virages déjà décidés
var numero := 0
var facile := true
var _cache := {}
var _scenes := {}
var nouveau := Callable()           # prévient le jeu : peupler ce tronçon

func scene(n: String) -> Node3D:
	if not _scenes.has(n): _scenes[n] = load("res://mod/%s.glb" % n)
	return _scenes[n].instantiate()

func demarrer() -> void:
	for m in liste: _liberer(m)
	liste.clear(); virage.clear(); depuis_croix = 0; prochaine_croix = 12; cap = 0; numero = 0; facile = true; _bouchon_ici = false; num_chemin = 0
	var a := Troncon.new(); a.t = Transform3D(Basis(), Vector3(0, 0, 30)); a.s0 = -30; liste.append(a); dernier = a; _tracer(a)
	while dernier.type != "croix": _allonger(dernier.s0 < 50)
	while construire(0.0): pass

func _liberer(m: Troncon) -> void:
	for n in m.noeuds: n.queue_free()
	m.noeuds.clear(); m.suite = null; m.avant = null; m.bras.clear()

# ---- géométrie courbée, calculée une fois puis réutilisée

func _plier(src: Mesh, angle: float, cote: int) -> ArrayMesh:
	var am := ArrayMesh.new()
	for i in src.get_surface_count():
		var a := src.surface_get_arrays(i)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		for k in v.size():
			var p := v[k]; var q := n[k]
			if cote > 0: p.x += DEMI
			else: p = Vector3(-DEMI - p.x, p.y, -L - p.z); q = Vector3(-q.x, q.y, -q.z)
			var c := courbe(angle, L, -p.z, p.x)
			v[k] = c.origin + Vector3(0, p.y, 0); n[k] = c.basis * q
		a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TANGENT] = null
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var nom: String = src.surface_get_material(i).resource_name if src.surface_get_material(i) else "uni"
		am.surface_set_material(i, Materiaux.prendre(nom))
	return am

func _bloc(nom: String, angle: float, cote: int) -> ArrayMesh:
	var k := "%s|%.3f|%d" % [nom, angle, cote]
	if not _cache.has(k):
		var s := scene(nom); var mi: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]
		_cache[k] = _plier(mi.mesh, angle, cote); s.free()
	return _cache[k]

func _ruban(angle: float) -> ArrayMesh:
	var k := "ruban%.3f" % angle
	if not _cache.has(k):
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var nu := 12; var nx := 4
		for i in nu + 1:
			for j in nx + 1:
				var x := lerpf(-DEMI, DEMI, float(j) / nx); var c := courbe(angle, L, L * i / nu, x)
				st.set_normal(Vector3.UP); st.set_tangent(Plane(c.basis.x, 1.0)); st.set_uv(Vector2(float(j) / nx, 1.0 - float(i) / nu)); st.add_vertex(c.origin + Vector3(0, 0.012, 0))
		for i in nu:
			for j in nx:
				var a := i * (nx + 1) + j; var b := a + nx + 1
				for q in [a, b, a + 1, a + 1, b, b + 1]: st.add_index(q)
		var m := st.commit(); m.surface_set_material(0, Materiaux.prendre("route")); _cache[k] = m
	return _cache[k]

var de_nuit := false
func _halos(angle: float) -> ArrayMesh:
	var k := "halo%.3f" % angle
	if not _cache.has(k):
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for q in [[0.0, 4.4], [20.0, -4.4]]:
			var c := courbe(angle, L, q[0], q[1]); c.origin.y = 6.1; Materiaux._carre(st, c.origin, c.basis.x * 0.95, Vector3(0, 0.95, 0), Color(1, 0.74, 0.42, 0.75)); Materiaux._carre(st, c.origin, c.basis.z * 0.95, Vector3(0, 0.95, 0), Color(1, 0.74, 0.42, 0.75))
		_cache[k] = st.commit(); _cache[k].surface_set_material(0, Materiaux.lueur())
	return _cache[k]

func _poser(m: Troncon, mesh: Mesh, local := Transform3D(), ombre := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = mesh; add_child(mi); mi.global_transform = m.t * local
	if not ombre: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.noeuds.append(mi)
	return mi

func _habiller(m: Troncon, mince := false) -> void:
	_poser(m, _ruban(m.angle), Transform3D(), false)
	numero += 1
	for c in [1, -1]:
		var nom := "mince%d" % ((numero + (1 if c > 0 else 0)) % 2) if mince else "bloc%d" % posmod(numero * 3 + (0 if c > 0 else 2) + numero / 5, 5)
		_poser(m, _bloc(nom, m.angle, c))
	var h := _poser(m, _halos(m.angle), Transform3D(), false); h.add_to_group("nuit"); h.visible = de_nuit

func prechauffer() -> bool:         # prépare les morceaux courbes pendant le menu, un par image
	for a in [0.0, 0.3927, -0.3927, 0.19635, -0.19635]:
		_ruban(a)
		for b in 5:
			for c in [1, -1]:
				if not _cache.has("bloc%d|%.3f|%d" % [b, a, c]): _bloc("bloc%d" % b, a, c); return false
	for b in 2:
		for c in [1, -1]:
			if not _cache.has("mince%d|0.000|%d" % [b, c]): _bloc("mince%d" % b, 0.0, c); return false
	return true

# ---- construction de la suite

func _tracer(m: Troncon) -> void:
	for i in 5: var p := m.pos(m.long * i / 4.0, 0).origin; m.plan.append(Vector2(p.x, p.z))

func construire(s: float) -> bool:  # construit au plus un tronçon par image : pas d'à-coup
	for m in liste:
		if m.pret or m.s0 > s + 165: continue
		m.pret = true
		if m.type == "croix": _batir_croix(m)
		else:
			_habiller(m, m.mince)
			if nouveau.is_valid(): nouveau.call(m, m.reste)
		return true
	return false

func _ajouter(prec: Troncon, t: Transform3D, angle: float, s0: float) -> Troncon:
	var m := Troncon.new(); m.t = t; m.angle = angle; m.s0 = s0; m.avant = prec; m.chemin = prec.chemin; liste.append(m); _tracer(m)
	return m

func _allonger(calme := false) -> void:
	var p := dernier
	var sortie := p.pos(p.long, 0)
	if p.type == "croix": return
	if depuis_croix >= prochaine_croix:
		var c := _ajouter(p, sortie, 0, p.s0 + p.long); p.suite = c; c.type = "croix"; _croix(c); dernier = c
		return
	depuis_croix += 1
	var reste := prochaine_croix - depuis_croix; var angle := 0.0
	if virage.size() > 0: angle = virage.pop_front()
	elif reste > 5 and depuis_croix > 2 and not calme and randf() < 0.62:
		var sens := signf(-cap) if absf(cap) > 0.8 else [1.0, -1.0].pick_random()
		if randf() < 0.55:          # grand virage à 90°
			for i in 4: virage.append(sens * 0.3927)
		else:                       # S
			virage.append_array([sens * 0.19635, sens * 0.19635, -sens * 0.19635, -sens * 0.19635])
		angle = virage.pop_front()
	cap += angle
	var m := _ajouter(p, sortie, angle, p.s0 + p.long); p.suite = m
	m.mince = reste == 0; m.reste = reste; dernier = m
	if reste == 7: _bouchon_ici = not facile and randf() < 0.6
	m.bouchon = reste >= 2 and reste < 7 and _bouchon_ici      # les 40 derniers mètres restent fluides

var _bouchon_ici := false
var num_chemin := 0

func _croix(c: Troncon) -> void:
	c.feu = randf_range(0, 14)
	for nom in ["gauche", "droit", "droite"]:
		var l: Transform3D = {"gauche": Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-10, 0, -10)), "droit": Transform3D(Basis(), Vector3(0, 0, -20)), "droite": Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(10, 0, -10))}[nom]
		var prec := c
		for i in (8 if nom == "droit" else 4):
			var m := _ajouter(prec, c.t * l if i == 0 else prec.pos(L, 0), 0, c.s0 + 20 + i * L)
			if i == 0 and nom != "droit": num_chemin += 1; m.chemin = num_chemin
			m.mince = i == 0
			if i == 0: c.bras[nom] = m
			else: prec.suite = m
			prec = m
	c.suite = c.bras["droit"]

func _batir_croix(c: Troncon) -> void:
	var q := PlaneMesh.new(); q.size = Vector2(20, 20); q.material = Materiaux.prendre("croix")
	_poser(c, q, Transform3D(Basis(), Vector3(0, 0.012, -10)), false)
	for a in 4:
		var f := scene("feu"); Materiaux.appliquer(f); add_child(f); c.noeuds.append(f)
		f.global_transform = c.t * Transform3D(Basis(), Vector3(0, 0, -10)) * Transform3D(Basis(Vector3.UP, a * PI / 2), Vector3(7.3, 0, -7.3))
		for px in [-2.6, 0.0]:
			for k in 3:
				var mi := MeshInstance3D.new(); mi.mesh = _lampe(k); f.add_child(mi); mi.position = Vector3(px, (3.15 if px < 0 else 2.35) + 0.27 - k * 0.27, 0.135)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; c.lampes.append([a % 2, k, mi])
	for nom in ["gauche", "droite"]:   # un immeuble ferme la perspective des rues latérales
		var f: Troncon = c.bras[nom]
		while f.suite: f = f.suite
		var mi := MeshInstance3D.new(); mi.mesh = _bloc("bloc0", 0.0, 1); add_child(mi); c.noeuds.append(mi); c.bouts[nom] = mi
		mi.global_transform = f.t * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(10, 0, -15.0))

func _lampe(k: int) -> Mesh:
	var n := "lampe%d" % k
	if not _cache.has(n):
		var s := CylinderMesh.new(); s.top_radius = 0.095; s.bottom_radius = 0.095; s.height = 0.02; s.radial_segments = 14; s.rings = 0
		var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.albedo_color = [Color(1, 0.12, 0.06), Color(1, 0.7, 0.1), Color(0.15, 1, 0.35)][k]; s.material = mt
		var st := SurfaceTool.new(); st.append_from(s, 0, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO)); var am := st.commit(); am.surface_set_material(0, mt); _cache[n] = am
	return _cache[n]

func feux(d: float) -> void:        # cycle : 8 s vert, 2 s orange, 7 s rouge pour nous
	for c in liste:
		if c.type != "croix": continue
		c.feu = 2.0 if c.priorite != "" else fmod(c.feu + d, 18.0)
		var nous := 2 if c.feu < 8 else (1 if c.feu < 10 else 0)
		var eux := 0 if c.feu < 11 else (2 if c.feu < 15.5 else (1 if c.feu < 17 else 0))
		c.rouge = nous != 2
		for l in c.lampes: l[2].visible = l[1] == (nous if l[0] == 0 else eux)

# Le joueur entre dans le carrefour : on garde le bras choisi, on construit la suite.
func choisir(c: Troncon, sens: String) -> Troncon:
	var pris: Troncon = c.bras[sens]
	var v := Troncon.new(); v.t = c.t; v.s0 = c.s0; v.type = "tourne"; v.avant = c.avant; v.suite = pris
	if sens == "droit": v.long = 20.0
	else: v.long = 15.708; v.angle = PI / 2 * (1 if sens == "gauche" else -1)
	c.choix = sens; v.chemin = c.chemin if sens == "droit" else pris.chemin; pris.avant = v; c.suite = pris
	if c.bouts.has(sens) and is_instance_valid(c.bouts[sens]): c.bouts[sens].visible = false
	var fin := pris
	while fin.suite: fin = fin.suite
	dernier = fin; depuis_croix = 4; prochaine_croix = randi_range(12, 17); cap = 0; virage.clear(); _bouchon_ici = false; facile = false; _tracer(v)
	return v

func avancer(m: Troncon) -> void:   # appelé à chaque nouveau tronçon : prolonge devant, efface derrière
	while dernier.type != "croix": _allonger()

# ---- demi-tour : la même ville, parcourue dans l'autre sens.

func _inverser(t: Troncon, s: float) -> void:      # l'entrée devient la sortie ; les objets posés ne bougent pas
	t.t = t.pos(t.long, 0) * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO); t.angle = -t.angle; t.s0 = 2 * s - t.s0 - t.long
	var a := t.suite; t.suite = t.avant; t.avant = a; t.plan.reverse()
	for q in t.trous: q.u = t.long - q.u; q.x = -q.x
	for q in [t.arret, t.station]: if not q.is_empty(): q.u = t.long - q.u; q.cote = -q.cote

func _file(t: Troncon) -> Array[Troncon]:          # les tronçons qui se suivent à partir de celui-ci
	var l: Array[Troncon] = []
	while t and t.type == "rue" and t in liste: l.append(t); t = t.suite
	return l

func _numeroter(l: Array[Troncon], c: Troncon, chemin: int) -> void:
	while l.size() < 4:
		var p: Troncon = l[-1] if l.size() > 0 else null
		if p == null: return
		var m := _ajouter(p, p.pos(p.long, 0), 0, 0); p.suite = m; l.append(m)
	l[0].avant = c; l[-1].suite = null
	for i in l.size(): l[i].s0 = c.s0 + 20 + i * L; l[i].chemin = chemin

func retourner(m: Troncon, s: float) -> Dictionary:      # renvoie {tournes, partis}
	var p0 := m                                        # premier tronçon de cette rue, dans l'ancien sens
	while p0.avant and p0.avant.type == "rue" and p0.avant in liste: p0 = p0.avant
	var partis: Array[Troncon] = []; var pc: Troncon = null; var fige: Array[Troncon] = []; var approche: Troncon = null; var sens := ""
	var av := p0.avant
	if av and av.type == "tourne":                       # on revient vers un carrefour déjà passé
		for c in liste: if c.type == "croix" and c.choix != "" and c.suite == p0: pc = c
		if pc and not (pc.avant in liste): pc = null
		if pc:
			sens = pc.choix; approche = pc.avant
			for k in ["gauche", "droit", "droite"]: if k != sens: fige.append_array(_file(pc.bras[k]))
	elif av and av.type == "croix" and av in liste:      # carrefour laissé derrière après un premier demi-tour
		var entier := av.choix == ""
		for k in av.bras: if _file(av.bras[k]).is_empty() and not (av.bras[k] in liste): entier = false
		if not entier: partis.append(av)
	if pc == null and not (av and av.type == "croix" and partis.is_empty()):      # rien de réutilisable derrière : la rue continuera
		var ch := _carrefours_devant(m)
		for t in liste:
			if t.s0 + t.long <= p0.s0 + 0.1 or (t.chemin != m.chemin and t.s0 < s and not ch.has(t)): if not (t in partis): partis.append(t)
	for t in partis: liste.erase(t)
	var tournes: Array[Troncon] = []
	var entree := p0.t * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO); var s_c := 2 * s - p0.s0
	for t in liste:
		if t == pc or t in fige: continue
		_inverser(t, s); tournes.append(t)
	if pc:
		pc.t = entree; pc.s0 = s_c; pc.avant = p0; p0.suite = pc; pc.choix = ""; pc.priorite = ""; pc.plan.clear(); _tracer(pc)
		var b: Dictionary = pc.bras; var neuf := {}
		if sens == "gauche": neuf = {"gauche": b["droit"], "droit": b["droite"], "droite": approche}
		elif sens == "droite": neuf = {"gauche": approche, "droit": b["gauche"], "droite": b["droit"]}
		else: neuf = {"gauche": b["droite"], "droit": approche, "droite": b["gauche"]}
		pc.bras = neuf; pc.suite = neuf["droit"]
		for k in neuf:
			num_chemin += 1; _numeroter(_file(neuf[k]), pc, m.chemin if k == "droit" else num_chemin)
	for t in liste:                                    # plus aucun lien vers un tronçon effacé
		if t.suite and not (t.suite in liste): t.suite = null
		if t.avant and not (t.avant in liste): t.avant = null
	var fin := m
	while fin.suite and fin.type != "croix": fin = fin.suite
	dernier = fin; virage.clear(); cap = 0; facile = false; _bouchon_ici = false
	if fin.type != "croix": depuis_croix = 4; prochaine_croix = randi_range(9, 13)
	for t in partis: _liberer(t)
	while dernier.type != "croix": _allonger()
	return {tournes = tournes, partis = partis, croix = pc}

func _carrefours_devant(m: Troncon) -> Dictionary:       # le carrefour d'en face et ses rues : à garder
	var g := {}; var t := m
	while t and t.type != "croix": t = t.suite
	if t:
		g[t] = true
		for k in t.bras: for q in _file(t.bras[k]): g[q] = true
	return g

func nettoyer(s: float) -> Array[Troncon]:
	var partis: Array[Troncon] = []
	for i in range(liste.size() - 1, -1, -1):
		var m := liste[i]
		if m.s0 + 20 < s - 85: partis.append(m); liste.remove_at(i); _liberer(m)
	return partis

func croix_devant(s: float) -> Troncon:
	for m in liste:
		if m.type == "croix" and m.s0 > s: return m
	return null
