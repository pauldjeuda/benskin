extends SceneTree
var j; var f := 0; var n := 0; var att := -1; var et := 0; var liste := []
func _initialize(): seed(4); j = load("res://main.tscn").instantiate(); root.add_child(j)
func snap(k): att = 5; liste.append(k)
func _process(_d):
	if not ('etat' in j) or j.etat == 0: return false
	f += 1
	if att >= 0:
		att -= 1
		if att == 0: root.get_texture().get_image().save_png("/tmp/d_%s.png" % liste[-1]); att = -1
		else: RenderingServer.render_loop_enabled = true
		return false
	RenderingServer.render_loop_enabled = false
	match et:
		0:
			j.profil.qualite = 2; j.profil.moto = 0; j.profil.pilote = 0; j.profil.vue = 0; j.profil.manette = 1; j.equiper(); j.regler(); j.nouvelle_partie(); j.robot = true; j.meteo.heure = 11.0; et = 1
		1:
			j.sante = 100
			for t in j.route.liste:
				if t.arret and not t.arret.fini and t.arret.cote < 0 and t.chemin == j.m.chemin and t.s0 + t.arret.u - j.s() < 26 and t.s0 + t.arret.u - j.s() > 14 and j.etat == 2 and j.clients.is_empty(): j.robot = false; j.accel = true; et = 2; j.set_meta("t", t)
		2:
			var t = j.get_meta("t"); j.but_x = -4.0; j.accel = j.vitesse < 5 and t.s0 + t.arret.u - j.s() > 9
			if j.etat == 4: et = 3; n = 0
			elif t.s0 + t.arret.u < j.s() - 5 or t.arret.fini: et = 1; j.robot = true
		3:
			n += 1
			if n == 40: snap("gauche")
			if n == 45: j._reponse("partir", [j.arret.arret.l[0]])
			if n == 75: snap("consigne")
			if n == 80: j.demander_demi()
			if j.etat == 6 and not j.has_meta("d"): j.set_meta("d", 1); n = 100
			if n == 104: snap("t1")
			if n == 122: snap("t2")
			if n == 140: snap("t3")
			if n > 105: j.accel = true
			if n == 175: snap("fin")
			if n > 180: print("ok essais x ", j.x, " demi ", j.faut_demi(), " etat ", j.etat); quit()
	if f > 20000: print("trop long ", et); quit()
	return false
