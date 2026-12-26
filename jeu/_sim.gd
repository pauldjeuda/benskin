extends SceneTree
var j; var p := 0; var f := 0; var N := 12; var t0 := 0; var bl := 0; var nd := 0; var err := 0; var maxi := 0.0
func verif():
	for t in j.route.liste:
		var suites = [t.suite] if t.type != 'croix' else [t.bras['gauche'], t.bras['droit'], t.bras['droite']]
		if t.type == 'croix' and (t.choix != '' or t.s0 < j.s()): suites = []
		for k in suites.size():
			var q = suites[k]
			if q == null or q.type == 'tourne' or (q.type == 'croix' and q.avant != t): continue
			var a = t.pos(t.long, 0) if t.type != 'croix' else t.t * [Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-10, 0, -10)), Transform3D(Basis(), Vector3(0, 0, -20)), Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(10, 0, -10))][k]
			if t.type == 'croix' and q.avant != t: err += 1; continue
			var e = a.origin.distance_to(q.t.origin) + (a.basis.z - q.t.basis.z).length() + absf(t.s0 + 20.0 - q.s0) * 0.01; maxi = maxf(maxi, e)
			if e > 0.05: err += 1; if err < 6: print('RACCORD ', t.type, ' ', k, ' ', snappedf(e, .01), ' s ', t.s0, ' ', q.s0, ' joueur ', j.s())
func _initialize(): j = load("res://main.tscn").instantiate(); root.add_child(j); t0 = Time.get_ticks_msec()
func _process(_d):
	if not ('etat' in j) or Time.get_ticks_msec() - t0 > 200000: print('garde'); quit(); return true
	if j.etat == 0: return false
	f += 1
	if f == 2: seed(p); j.profil.moto = p % 6; j.profil.pilote = p % 6; j.equiper(); j.nouvelle_partie(); j.robot = true; j.trafic.roule_sur_trou = 0
	if f > 2 and j.etat == 2 and j.vitesse < 0.4: bl += 1
	else: bl = 0
	if f > 2 and j.stat.demis != nd: nd = j.stat.demis; verif()
	if bl == 240:
		var pr := []
		for a in j.trafic.autos: if a.n.global_position.distance_to(j.ancre.global_position) < 9: pr.append([a.modele, a.sens, a.c != null, snappedf(a.v, .1), snappedf(a.x, .1), a.pause, snappedf((a.s() - j.s()) if a.c == null else a.a, .1)])
		print("BLOQUE type ", j.m.type, " x ", j.x, " but ", j.but_x, " dc ", j.dc, " voulu ", j.voulu, " guide ", j.guide(), " frein ", j.frein, " place ", j._place_devant(16), " autour ", pr)
	if f > 2 and (j.etat == 5 or f > 9000):
		print("moto %d : %d s, %d m, gain %d, clients depos. %d, autos sur trou %d, autos %d, %s" % [p % 6, f / 30, j.distance, j.gain, j.courses, j.trafic.roule_sur_trou, j.trafic.autos.size(), j.stat], " essence %d heure %s pluie %.1f missions %d serie %d" % [j.essence, j.meteo.texte(), j.meteo.pluie, j.gagne_missions, j.meilleure_serie]); p += 1; f = 0
		if p == N: print("raccords faux ", err, " ecart max ", maxi, " ms/image ", float(Time.get_ticks_msec() - t0)); quit()
	return false
