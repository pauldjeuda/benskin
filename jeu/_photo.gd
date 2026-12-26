extends SceneTree
# Captures automatiques. Rendu coupé entre deux captures : exige --fixed-fps (pas de particules GPU ici).
var j; var f := 0; var att := -1; var nom := ""; var faits := {}; var L := OS.get_cmdline_user_args(); var k := 0
func _initialize(): seed(12); j = load("res://main.tscn").instantiate(); root.add_child(j)
func veux(n, c): if c and not faits.has(n) and att < 0: faits[n] = 1; nom = n; att = 6
func _process(_d):
	f += 1
	if att >= 0:
		att -= 1
		if att == 0:
			root.get_texture().get_image().save_png("/tmp/p_%s.png" % nom); print(nom, " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " h ", j.meteo.texte(), " pluie ", snappedf(j.meteo.pluie, .01), " eau ", snappedf(j.meteo.eau, .01)); att = -1
	elif j.etat == 1:
		if j.profil.qualite != 2: j.profil.qualite = 2; j.profil.vue = 0; j.profil.manette = 0; j.profil.moto = 0; j.profil.pilote = 0; j.equiper(); j.regler()
		if f > 60: veux("menu", true)
		if faits.has("menu") and att < 0 and not faits.has("missions"): j.hud.missions(); veux("missions", true)
		elif faits.has("missions") and att < 0 and not faits.has("regl"): j.hud.onglet = 2; j.hud.parametres(); veux("regl", true)
		elif faits.has("regl") and att < 0: j.nouvelle_partie(); j.robot = true; j.meteo.heure = 13.0; k = f
	elif j.etat >= 2 and j.etat < 5:
		j.sante = 100; var r: bool = j.etat == 2; var c: bool = j.clients.size() > 0; var n := f - k
		if n > 60 and not faits.has("jour"): veux("jour", r and j.vitesse > 9)
		elif not faits.has("soir") and faits.has("jour"): j.meteo.heure = 17.7; veux("soir", r and n > 300 and c)
		elif not faits.has("nuit") and faits.has("soir"): j.meteo.heure = 21.0; veux("nuit", r and n > 600 and j.vitesse > 8)
		elif not faits.has("nuitcroix") and faits.has("nuit"): j.meteo.heure = 21.0; veux("nuitcroix", r and j.dc < 40 and j.dc > 20)
		elif not faits.has("pluie") and faits.has("nuitcroix"): j.meteo.heure = 14.0; j.meteo.pluie = 0.9; j.meteo.but_pluie = 0.9; j.meteo.couvert = 1; j.meteo.but_couvert = 1; j.meteo.eau = 0.75; j.meteo.eclair = 0; veux("pluie", r and j.vitesse > 9)
		elif not faits.has("pluienuit") and faits.has("pluie"): j.meteo.heure = 20.5; j.meteo.pluie = 0.8; j.meteo.eau = 0.8; j.meteo.eclair = 0; veux("pluienuit", r and j.vitesse > 9)
		elif not faits.has("pilote") and faits.has("pluienuit"): j.meteo.heure = 9.0; j.meteo.pluie = 0; j.meteo.but_pluie = 0; j.meteo.eau = 0; j.meteo.couvert = 0.3; j.profil.vue = 3; veux("pilote", r and j.vitesse > 9 and f % 50 == 0)
		elif not faits.has("station") and faits.has("pilote"):
			j.profil.vue = 0; j.essence = 20; j.robot = not (j.etat in [3, 4] and j.station != null)
			veux("station", j.etat == 4 and j.station != null)
		elif faits.has("station") and att < 0: j.robot = true; j._perdre(500)
	elif j.etat == 5: veux("bilan", true); if att < 0: quit()
	RenderingServer.render_loop_enabled = att >= 0
	if f > 30000: quit()
	return false
