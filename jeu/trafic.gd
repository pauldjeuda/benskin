class_name Trafic extends Node3D
# Circulation : suit sa voie, garde ses distances, s'arrête au feu rouge et contourne les trous.

const TEINTES := ["#bfc1c6", "#1a2c4d", "#7a1512", "#ebebe6", "#2b2d2e", "#4a6b52"]

class Auto:
	var n: Node3D
	var modele := ""
	var m: Route.Troncon
	var u := 0.0
	var x := 0.0
	var voie := 0.0
	var sens := 1
	var v := 7.0
	var vmax := 8.0
	var long := 4.4
	var larg := 1.75
	var pause := 0.0
	var frole := false
	var c: Route.Troncon        # carrefour, pour ceux qui traversent
	var a := 0.0
	var dx := 0.0
	var cible := 7.0
	var but := 0.0
	var phares: MeshInstance3D
	var stops: MeshInstance3D
	var cede := 0.0             # se range après un coup de klaxon
	func s() -> float: return m.s0 + u

var route: Route
var autos: Array[Auto] = []
var _libres := {}
var _h := {}
var joueur := {s = 0.0, x = 0.0, vise = 99.0, pos = Vector3.ZERO, v = 0.0, chemin = 0, actif = false}
var temps := 0.0
var roule_sur_trou := 0     # compteur de contrôle, doit rester à 0
var difficulte := 0.0
var image := 0
var nuit := 0.0
var pluie := 0.0

func vider() -> void:
	for i in range(autos.size() - 1, -1, -1): _retirer(i)
	_h.clear()

func _retirer(i: int) -> void:
	var a := autos[i]; a.n.visible = false; a.n.position.y = -50
	if not _libres.has(a.modele): _libres[a.modele] = []
	_libres[a.modele].append(a.n); autos.remove_at(i)

func _creer(modele := "") -> Auto:
	var a := Auto.new(); var r := randf()
	if modele == "": modele = "taxi" if r < 0.46 else ("berline%d" % (randi() % TEINTES.size()) if r < 0.68 else ("bus" if r < 0.84 else "moto%d" % (randi() % 3)))
	a.modele = modele; a.vmax = randf_range(6.5, 9.0)
	if modele == "bus": a.long = 4.9; a.larg = 1.8; a.vmax = randf_range(6, 7.5)
	elif modele.begins_with("moto"): a.long = 2.0; a.larg = 0.75; a.vmax = randf_range(8, 11)
	if _libres.has(modele) and _libres[modele].size() > 0: a.n = _libres[modele].pop_back(); a.n.visible = true
	else:
		a.n = Node3D.new(); add_child(a.n)
		if modele.begins_with("moto"):
			for k in ["moto0", "mini%s" % modele[4]]: var q := route.scene(k); Materiaux.appliquer(q, [Color("#b01512"), Color("#1c3f8f"), Color("#202224")][int(modele[4])]); a.n.add_child(q)
			if modele == "moto1": var q := route.scene("minip"); Materiaux.appliquer(q); a.n.add_child(q)
		else:
			var q := route.scene("berline" if modele.begins_with("berline") else modele)
			Materiaux.appliquer(q, Color(TEINTES[int(modele[7])]) if modele.begins_with("berline") else Color.WHITE); a.n.add_child(q)
	if a.n.has_meta("ph"): a.phares = a.n.get_meta("ph"); a.stops = a.n.get_meta("st")
	else:
		var mo := modele.begins_with("moto"); a.phares = MeshInstance3D.new(); a.phares.mesh = Materiaux.phares(a.long, a.larg, mo); a.stops = MeshInstance3D.new(); a.stops.mesh = Materiaux.stops(a.long, a.larg, mo)
		for q in [a.phares, a.stops]: q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.visible = false; a.n.add_child(q)
		a.n.set_meta("ph", a.phares); a.n.set_meta("st", a.stops)
	autos.append(a)
	return a

func _sain(m: Route.Troncon, a: Auto) -> void:
	for t in m.trous:
		if absf(t.x - a.voie) < a.larg * 0.5 + t.r and absf(t.u - a.u) < a.long * 0.5 + t.ru + 1.0:
			var c: float = signf(a.voie - t.x) if absf(a.voie - t.x) > 0.3 else 0.0
			if c != 0: a.x = t.x + c * (a.larg * 0.5 + t.r + 0.20)
			else: a.u = clampf(t.u + (a.long * 0.5 + t.ru + 1.2) * (-1 if t.u > 10 else 1), 0.5, 19.5)
	a.but = a.x; a.cible = a.v

func peupler(m: Route.Troncon, bras: bool) -> void:
	if m.s0 < 45: return
	if bras:                       # rue latérale : quelques voitures qui s'éloignent
		if randf() < 0.4: var a := _creer(); a.m = m; a.u = randf_range(4, 16); a.voie = 0.0; a.x = 0.0; _sain(m, a)
		return
	if m.bouchon:
		for voie in [0.0, 2.7]:
			var u := randf_range(1.5, 3.0)
			while u < 19:
				var a := _creer(); a.m = m; a.u = u; a.voie = voie; a.x = voie; a.v = 1.0; _sain(m, a); u += a.long * 0.5 + randf_range(4.4, 5.2)
	else:
		for voie in [0.0, 2.7]:
			if randf() < 0.36 + 0.22 * difficulte: var a := _creer(); a.m = m; a.u = randf_range(4, 16); a.voie = voie; a.x = voie; _sain(m, a)
	if randf() < 0.42 + 0.25 * difficulte:
		var b := _creer(); b.m = m; b.u = randf_range(4, 16); b.voie = -2.7; b.x = -2.7; b.sens = -1; b.vmax = randf_range(8, 11); b.v = b.vmax; _sain(m, b)

func partis(l: Array) -> void:
	for i in range(autos.size() - 1, -1, -1):
		if l.has(autos[i].m) or l.has(autos[i].c): _retirer(i)

# Le joueur a tourné : ceux qui traversaient deviennent la circulation de sa nouvelle rue.
func tourner(c: Route.Troncon, sens: String) -> void:
	if sens == "droit": return
	var bras: Route.Troncon = c.bras[sens]; var d := 1 if sens == "droite" else -1
	for i in range(autos.size() - 1, -1, -1):
		var a := autos[i]
		if a.c == c:
			var le_long := a.a * a.sens * d - 10.0
			if le_long > 1:
				var m := bras; var u := le_long
				while u > m.long and m.suite: u -= m.long; m = m.suite
				if u > m.long: _retirer(i); continue
				a.m = m; a.u = u; a.c = null; var meme := a.sens == d; a.sens = 1 if meme else -1; a.x = 2.7 * a.sens; a.voie = a.x; a.but = a.x; a.cible = a.v

func retourner(r: Dictionary) -> void:                # la route a changé de sens : ceux d'en face sont maintenant avec nous
	for i in range(autos.size() - 1, -1, -1):
		var a := autos[i]
		if a.c:
			if a.c == r.croix or not (a.c in route.liste): _retirer(i)
			elif a.c in r.tournes: a.sens = -a.sens
			continue
		if a.m == r.croix or not (a.m in route.liste): _retirer(i); continue
		if a.m in r.tournes: a.u = a.m.long - a.u; a.x = -a.x; a.voie = -a.voie; a.but = -a.but; a.dx = -a.dx; a.sens = -a.sens
	for t in r.tournes: t.bouchon = false

func degage(s: float, chemin: int, porte: float) -> bool:   # la chaussée est libre autour du joueur
	for a in autos: if a.c == null and a.m.chemin == chemin and absf(a.s() - s) < porte + a.long * 0.5: return false
	return true

func avancer(d: float) -> void:
	temps += d; image += 1
	_traverser(d)
	for i in range(autos.size() - 1, -1, -1):
		var a := autos[i]
		if a.c: continue
		a.pause = maxf(0, a.pause - d); a.cede = maxf(0, a.cede - d); a.phares.visible = nuit > 0.25 or pluie > 0.35; a.stops.visible = nuit > 0.25 or a.cible < a.v - 0.5 or a.v < 0.2
		if (image + i) % 3 == 0 or image < 4: _reflechir(a, d)
		var cible := a.cible; var but := a.but
		a.v = move_toward(a.v, cible, (3.0 if cible > a.v else 9.0) * d)
		var av := a.x; var vlat := minf(2.6, 0.6 + a.v * 0.45)
		a.x = move_toward(a.x, lerpf(a.x, but, minf(1.0, 4.0 * d)), vlat * d); a.dx = lerpf(a.dx, (a.x - av) / maxf(d, 0.001), minf(1.0, 8 * d))
		a.u += a.v * a.sens * d
		if a.u > a.m.long:
			if a.m.suite == null or (joueur.actif and a.s() > joueur.s + 230): _retirer(i); continue
			a.u -= a.m.long; a.m = a.m.suite
		elif a.u < 0:
			if a.m.avant == null: _retirer(i); continue
			a.m = a.m.avant; a.u += a.m.long
		if joueur.actif and (a.s() < joueur.s - 28): _retirer(i); continue
		var t := a.m.pos(a.u, a.x)
		if a.sens < 0: t.basis = t.basis.rotated(Vector3.UP, PI)
		t.basis = t.basis.rotated(Vector3.UP, clampf(-a.dx * a.sens / maxf(a.v, 3.0), -0.35, 0.35))
		t.origin.y = 0.012 + sin(temps * 8 + a.long * 9 + a.u) * 0.006
		a.n.global_transform = t

# La décision (vitesse, place sur la route) est prise une image sur trois : c'est invisible et trois fois plus léger.
func _reflechir(a: Auto, d: float) -> void:
	var cible := a.vmax * (1.0 - 0.18 * pluie) + (3.0 if a.cede > 0 else 0.0); var s := a.s()
	if a.m.bouchon and a.sens > 0: cible = 1.7 + 1.5 * sin(temps * 0.7 + a.m.s0)
	if a.pause > 0: cible = 0
	elif a.sens > 0 and a.voie > 2 and not a.m.bouchon and a.modele == "taxi" and randf() < 0.09 * d and s - joueur.s > 25 and a.m.trous.is_empty(): a.pause = randf_range(2.5, 4.5)
	# distance avec celui de devant, ou avec le joueur
	var place := 60.0
	for b in autos:
		if b == a or b.c or b.sens != a.sens or b.m.chemin != a.m.chemin: continue
		var e := (b.s() - s) * a.sens
		if e > 0 and e < 40 and absf(b.x - a.x) < (a.larg + b.larg) * 0.5 + 0.1: place = minf(place, e - (a.long + b.long) * 0.5 - 1.3)
	if joueur.actif and a.m.chemin == joueur.chemin:
		var e: float = (joueur.s - s) * a.sens
		if joueur.get("demi", false) and e > a.long * 0.5 and e < 34: place = minf(place, e - a.long * 0.5 - 6.0)      # il fait demi-tour : tout le monde attend
		elif a.sens < 0 and joueur.v < 4.0 and e > a.long * 0.5 and e < 26 and absf(joueur.x - a.x) < a.larg * 0.5 + 0.40: place = minf(place, e - a.long * 0.5 - 2.5)
		if a.sens > 0 and e > a.long * 0.5 + 0.2 and e < 30 and (absf(joueur.x - a.x) < a.larg * 0.5 + 0.45 or absf(joueur.vise - a.x) < a.larg * 0.5 + 0.45): place = minf(place, e - a.long * 0.5 - 2.2)
	# feu rouge
	var suivant := a.m.suite if a.sens > 0 else a.m.avant
	if suivant and suivant.type == "croix" and (suivant.rouge or (a.sens < 0 and suivant.priorite == "gauche")):
		var e := (a.m.long - a.u) if a.sens > 0 else a.u
		if e > a.long * 0.5 - 1.0: place = minf(place, e - a.long * 0.5 - 0.8)
	if a.sens < 0 and a.voie > -1.0 and _libre(a, -2.7): a.voie = -2.7      # en face, on se range sur sa voie
	# trous : on se décale, on change de voie, ou on attend
	var but := a.voie + (0.35 if a.pause > 0 else 0.0) + (0.0 if a.cede <= 0 else (0.55 if a.voie > 2 else -0.45)); var proche := 1e9
	for m: Route.Troncon in [a.m, a.m.suite if a.sens > 0 else a.m.avant, a.m.avant if a.sens > 0 else a.m.suite]:
		if m == null: continue
		for t in m.trous:
			var e: float = (m.s0 + t.u - s) * a.sens
			if e < -a.long * 0.5 - 1.5 or e > 26: continue
			var ecart := a.larg * 0.5 + float(t.r) + 0.20
			if absf(a.voie - t.x) < ecart:
				var cote := signf(a.voie - t.x) if absf(a.voie - t.x) > 0.3 else 0.0
				var essai: float = t.x + cote * ecart
				var bord: float = e - a.long * 0.5 - float(t.ru)
				if cote != 0 and absf(essai - a.voie) < 0.75:
					if absf(e) < proche: proche = absf(e); but = essai          # c'est le trou le plus proche qui commande
					if bord > -0.3 and (essai - a.x) * cote > 0.12: place = minf(place, maxf(0.0, bord - 0.5))   # on ralentit tant qu'on n'est pas assez décalé
				elif e > 0:
					var autre := (2.7 if a.voie < 1 else 0.0) if a.sens > 0 else (0.0 if a.voie < -1 else -2.7)
					if e < 24 and _libre(a, autre): a.voie = autre; but = autre
					elif e < 24 and bord > -0.3: place = minf(place, maxf(0.0, bord - 2.8))
			elif absf(a.x - t.x) < ecart - 0.12 and e > 0:      # il change de voie : il finit de se décaler avant le trou
				place = minf(place, maxf(0.0, e - a.long * 0.5 - float(t.ru) - 0.5))
			if absf(e) < a.long * 0.5 - 0.6 and absf(absf(a.x - t.x) - a.larg * 0.38) < float(t.r) * 0.7:
				roule_sur_trou += 1
	a.cible = minf(cible, sqrt(maxf(0.0, 2.0 * 4.0 * place))); a.but = but

func klaxonner(s: float, x: float, chemin: int) -> bool:   # le véhicule juste devant se pousse et accélère
	var b: Auto = null
	for a in autos:
		if a.c == null and a.sens > 0 and a.m.chemin == chemin and absf(a.x - x) < 1.5 and a.s() > s and a.s() - s < 16 and (b == null or a.s() < b.s()): b = a
	if b: b.cede = 2.6; b.pause = 0.0
	return b != null

func _libre(a: Auto, voie: float) -> bool:
	for m in [a.m, a.m.suite, a.m.avant]:
		if m: for t in m.trous: if (absf(t.x - signf(voie + a.voie) * 1.35) < 0.4 or absf(t.x - voie) < 1.2) and absf((m.s0 + t.u - a.s()) * a.sens - 4.0) < 11.0: return false
	for b in autos:
		if b != a and not b.c and b.sens == a.sens and b.m.chemin == a.m.chemin and absf(b.x - voie) < 1.7 and absf(b.s() - a.s()) < (a.long + b.long) * 0.5 + 2.0: return false
	if a.sens < 0 and voie > -1.0 and joueur.actif and joueur.chemin == a.m.chemin and a.s() > joueur.s and a.s() - joueur.s < 45: return false
	return not (joueur.actif and joueur.chemin == a.m.chemin and absf(joueur.x - voie) < 1.5 and absf(joueur.s - a.s()) < a.long * 0.5 + 3.0)

func _traverser(d: float) -> void:
	for c in route.liste:
		if c.type != "croix" or c.s0 - joueur.s > 120 or c.s0 + 45 < joueur.s or c.choix != "" and joueur.s > c.s0 + 30: continue
		var vert := c.feu >= 11 and c.feu < 15.5
		for sens in [1, -1]:
			var k := [c, sens]
			if not _h.has(k): _h[k] = randf_range(0, 1.0)
			_h[k] -= d
			if _h[k] <= 0 and (c.choix == "" or c.choix == "droit"):
				_h[k] = randf_range(1.7, 4.2)
				var plein := false
				for b in autos: if b.c == c and b.sens == sens and b.a < -58: plein = true
				if not plein: var a := _creer(); a.c = c; a.m = null; a.sens = sens; a.a = -66.0; a.vmax = randf_range(8, 10); a.v = a.vmax
	for i in range(autos.size() - 1, -1, -1):
		var a := autos[i]
		if not a.c: continue
		var place := 60.0; var vert := a.c.feu >= 11 and a.c.feu < 15.5
		if not vert and a.a < -10.5: place = -11.0 - a.a - a.long * 0.5
		for b in autos:
			if b != a and b.c == a.c and b.sens == a.sens and b.a > a.a: place = minf(place, b.a - a.a - (a.long + b.long) * 0.5 - 1.2)
		if a.c.choix != "" and joueur.actif:      # ne jamais couper la route du joueur
			var p: Vector3 = a.n.global_transform.affine_inverse() * joueur.pos
			if absf(p.x) < 2.2 and p.z < 0 and p.z > -14: place = minf(place, -p.z - a.long * 0.5 - 1.5)
		a.phares.visible = nuit > 0.25 or pluie > 0.35; a.stops.visible = nuit > 0.25
		a.v = move_toward(a.v, minf(a.vmax, sqrt(maxf(0.0, 8.0 * place))), (3.5 if place > 10 else 9.0) * d); a.a += a.v * d
		if a.a > 88: _retirer(i); continue
		a.n.global_transform = a.c.t * Transform3D(Basis(Vector3.UP, -PI / 2 * a.sens), Vector3(a.a * a.sens, 0.012, -10 + 2.7 * a.sens))
