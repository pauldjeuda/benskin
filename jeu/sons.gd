class_name Sons extends Node
# Moteur par moto (boucles fondues selon le régime), ville, pluie, circulation avec effet Doppler, chocs, menus.
const TYPES := ["mono", "scoot", "mono", "twin", "four", "four"]
const REGIMES := {"mono": [1600, 3600, 6200, 8600], "scoot": [1800, 4000, 6500, 8800], "twin": [1500, 3800, 6800, 9800], "four": [1600, 4600, 8600, 13000]}
const RAPPORTS := [0.27, 0.43, 0.59, 0.74, 0.88, 1.04]
var jeu
var un := {}                 # sons joués une fois
var boucles := {}            # nom -> lecteur
var moteurs: Array[AudioStreamPlayer] = []
var type := ""
var rapport := 0
var tours := 1500.0
var charge := 0.0
var coupe := 0.0
var voix: Array[AudioStreamPlayer3D] = []
var klax: Array[AudioStreamPlayer3D] = []
var _dist := {}

func _ready() -> void:
	for n in ["choc_thud", "choc_crunch", "choc_glass", "trou", "eclab", "passe", "rapport", "tonnerre", "plein", "klaxon", "ui_open", "ui_close", "ui_confirm", "ui_back", "ui_refuse", "ui_notify", "ui_start", "ui_tab", "ui_tick1", "ui_tick2", "ui_tick3", "ui_toggleOn", "ui_holdDone"]:
		var a := AudioStreamPlayer.new(); a.stream = load("res://son/%s.wav" % n); a.max_polyphony = 3; add_child(a); un[n] = a
	for n in ["ville_day", "ville_night", "ville_people", "pluie", "vent", "pneu"]:
		var a := AudioStreamPlayer.new(); a.stream = _boucle(n); a.volume_db = -60; add_child(a); boucles[n] = a
	for i in 3: var v := _p3d(_boucle("roule"), 9.0); voix.append(v)
	for i in 2: var v := _p3d(load("res://son/klaxon.wav"), 12.0); klax.append(v)
	for i in 5: var a := AudioStreamPlayer.new(); a.volume_db = -60; add_child(a); moteurs.append(a)

func _p3d(s: AudioStream, taille: float) -> AudioStreamPlayer3D:
	var v := AudioStreamPlayer3D.new(); v.stream = s; v.unit_size = taille; v.max_distance = 90; v.volume_db = -8; add_child(v); return v

func _boucle(n: String) -> AudioStream:
	if ResourceLoader.exists("res://son/%s.ogg" % n): var o: AudioStreamOggVorbis = load("res://son/%s.ogg" % n); o.loop = true; return o
	var w: AudioStreamWAV = load("res://son/%s.wav" % n); w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = int(w.get_length() * w.mix_rate); return w

func jouer(n: String, db := -6.0, ton := 1.0) -> void:
	if un.has(n): un[n].volume_db = db; un[n].pitch_scale = ton; un[n].play()

func choc(force: float) -> void:
	jouer("choc_thud", -5 + 5 * minf(force, 1), randf_range(0.9, 1.1))
	if force > 0.35: jouer("choc_crunch", -8 + 7 * minf(force, 1.2), randf_range(0.92, 1.08))
	if force > 0.85: jouer("choc_glass", -7, randf_range(0.95, 1.05))

func demarrer(moto: int) -> void:
	var t: String = TYPES[moto]
	if t != type:
		type = t
		for i in 4: moteurs[i].stream = _boucle("m_%s_%d" % [t, i])
		moteurs[4].stream = _boucle("m_%s_off" % t)
	rapport = 0; tours = REGIMES[t][0]
	for a in moteurs: if not a.playing: a.volume_db = -60; a.play()
	for n in boucles: if not boucles[n].playing: boucles[n].play()
	for v in voix: if not v.playing: v.play()

func taire() -> void:
	for a in moteurs: a.stop()
	for v in voix: v.stop()

func _db(x: float) -> float: return linear_to_db(maxf(x, 0.0005))
func _vers(a, cible: float, d: float) -> void: a.volume_db = lerpf(a.volume_db, _db(cible), 1 - exp(-9 * d))

# renvoie la part du régime maximal, pour le compte-tours
func avancer(d: float, v: float, vmax: float, gaz: float, derape: float) -> float:
	if type == "": return 0.0
	var R: Array = REGIMES[type]; var haut: float = R[3] * 1.04; var bas: float = R[0] * 0.85; var cible: float; coupe = maxf(0, coupe - d)
	if type == "scoot": cible = lerpf(bas, haut * (0.55 + 0.33 * gaz), clampf(v / 6.0, 0, 1)) + haut * 0.10 * v / vmax; rapport = 0
	else:
		cible = haut * v / (vmax * RAPPORTS[rapport])
		if cible > haut * lerpf(0.72, 0.95, gaz) and rapport < 5 and coupe <= 0: rapport += 1; coupe = 0.16; jouer("rapport", -17)
		elif cible < haut * 0.42 and rapport > 0 and coupe <= 0: rapport -= 1; coupe = 0.10; jouer("rapport", -20, 0.9)
		cible = maxf(cible, bas + gaz * bas * 0.8)
	tours = lerpf(tours, clampf(cible, bas, haut * 1.02), 1 - exp(-(16.0 if coupe <= 0 else 9.0) * d)); charge = lerpf(charge, gaz if coupe <= 0 else 0.0, 1 - exp(-12 * d))
	var i := 0
	while i < 2 and tours > R[i + 1]: i += 1
	var f := clampf((tours - R[i]) / (R[i + 1] - R[i]), 0, 1); var vol := 0.16 + 0.17 * tours / haut
	for k in 4:
		var g := cos(f * PI / 2) if k == i else (sin(f * PI / 2) if k == i + 1 else 0.0)
		moteurs[k].pitch_scale = clampf(tours / R[k], 0.3, 3.0); _vers(moteurs[k], g * vol * (0.30 + 0.70 * charge), d * 2)
	moteurs[4].pitch_scale = clampf(tours / R[1], 0.3, 3.5); _vers(moteurs[4], vol * 0.75 * (1.0 - charge), d * 2)
	var M: Meteo = jeu.meteo
	_vers(boucles.ville_day, 0.30 * (1 - M.nuit), d); _vers(boucles.ville_night, 0.40 * M.nuit, d); _vers(boucles.ville_people, (0.34 if v < 3 else 0.10) * (1 - 0.5 * M.nuit) * (1 - 0.6 * M.pluie), d)
	_vers(boucles.pluie, 0.50 * M.pluie, d); _vers(boucles.vent, 0.32 * pow(clampf(v / 26.0, 0, 1), 1.6), d); _vers(boucles.pneu, 0.42 * derape, d * 2); boucles.vent.pitch_scale = 0.8 + v / 40.0
	return tours / haut

func circulation(d: float, cam: Vector3, v_cam: Vector3) -> void:   # les 3 véhicules les plus proches, avec effet Doppler
	var l := []
	for a in jeu.trafic.autos: var q: float = a.n.global_position.distance_squared_to(cam); if q < 1600: l.append([q, a])
	l.sort_custom(func(x, y): return x[0] < y[0])
	for i in voix.size():
		var s := voix[i]
		if i >= l.size(): _vers(s, 0.0, d); continue
		var a = l[i][1]; var p: Vector3 = a.n.global_position; var r := p - cam; var n := r.normalized(); var va: Vector3 = -a.n.global_basis.z * a.v
		s.global_position = s.global_position.lerp(p, 1 - exp(-14 * d)) if s.global_position.distance_to(p) < 12 else p
		s.pitch_scale = clampf((343.0 + v_cam.dot(n)) / (343.0 + va.dot(n)), 0.8, 1.25) * (0.85 if a.modele == "bus" else (1.25 if a.modele.begins_with("moto") else 1.0)); _vers(s, 0.10 + 0.55 * clampf(a.v / 9.0, 0, 1), d)

func klaxonne(p: Vector3, graine: int) -> void:
	for k in klax:
		if not k.playing: k.global_position = p; k.pitch_scale = 0.78 + 0.11 * (graine % 5); k.play(); return
