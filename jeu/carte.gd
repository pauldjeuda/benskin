class_name Carte extends Control
# Plan du quartier, orienté dans le sens de la marche : itinéraire, carrefour, clients, bouchons, arrivée.
var jeu
var cap := 0.0
var oy := 0.76
var ech := 0.8
var o := Vector2.ZERO
var ici := Vector2.ZERO
var image := 0
const ROUTE := Color("#f4efe4")
const BORD := Color("#cfc6b4")
const FOND := Color("#e3dccb")
const BATI := Color("#d3c9b5")
const TRAJET := Color("#1a73e8")
const BOUCHON := Color("#e0382a")

func _ready() -> void: clip_contents = true; mouse_filter = MOUSE_FILTER_IGNORE

func _process(d: float) -> void:
	if not jeu.hud.gps.is_visible_in_tree() or jeu.m == null: return
	var t: Transform3D = jeu.m.pos(jeu.u, 0); var v := -t.basis.z; cap = lerp_angle(cap, atan2(v.x, -v.z), 1 - exp(-6 * d)); ici = Vector2(t.origin.x, t.origin.z); image += 1
	if image % 3 != 0: return              # 20 images par seconde suffisent pour un plan
	(get_parent() as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE; d *= 3.0
	var but := 1.75 if jeu.dc < 45 or jeu.dans_virage() else clampf(size.y * 0.62 / maxf(jeu.dc, 60.0), 0.62, 1.5)
	ech = lerpf(ech, but * size.y / 250.0, 1 - exp(-2 * d)); oy = lerpf(oy, 0.42 if jeu.faut_demi() else 0.76, 1 - exp(-3 * d)); o = Vector2(size.x * 0.5, size.y * oy); queue_redraw()

func p(w: Vector2) -> Vector2: return o + (w - ici).rotated(-cap) * ech
func ligne(l: PackedVector2Array, c: Color, e: float) -> void:
	if l.size() > 1: draw_polyline(l, c, e); draw_circle(l[0], e * 0.5, c); draw_circle(l[-1], e * 0.5, c)
func trace(t) -> PackedVector2Array:
	var l := PackedVector2Array()
	for q in t.plan: l.append(p(q))
	return l

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), FOND)
	if jeu == null or jeu.m == null: return
	var l: Array = jeu.route.liste.duplicate()
	if jeu.m.type == "tourne": l.append(jeu.m)
	var vus := []
	var murs := PackedVector2Array()          # pâtés de maisons : un seul dessin pour tous
	var cr = jeu.croix; var loin_: float = cr.s0 if cr else 1e9
	l = l.filter(func(t): return t.chemin == jeu.m.chemin or t.s0 > loin_ or t == jeu.m)
	for t in l:
		if t.type != "rue": vus.append(t); continue
		var c := p(t.plan[2])
		if c.y < -40 or c.y > size.y + 60 or c.x < -60 or c.x > size.x + 60: continue
		vus.append(t); var e: Vector2 = t.plan[4] - t.plan[0]; var n := Vector2(-e.y, e.x).normalized(); e = e.normalized()
		for s in [-1, 1]:
			for i in 2: var q: Vector2 = t.plan[1 + i * 2] + n * s * 13.5; murs.append(p(q - e * 4.4)); murs.append(p(q + e * 4.4))
	if murs.size() > 0: draw_multiline(murs, BATI, 10.0 * ech)
	var w := maxf(11.0 * ech, 9.0)
	for t in vus: ligne(trace(t), BORD, w + 4)
	for t in vus: ligne(trace(t), ROUTE, w)
	for t in vus: if t.bouchon: ligne(trace(t), BOUCHON.lerp(ROUTE, 0.25), w * 0.62)
	_itineraire(w)
	for t in vus:
		if t.type == "croix":
			var c := p(t.plan[2]); var k: Color = Color("#d93025") if t.rouge else Color("#1e9e4a"); draw_circle(c, 7, Color.WHITE); draw_circle(c, 5, k)
		if t.arret and not t.arret.fini:
			var w4: Vector3 = t.pos(t.arret.u, 9 * t.arret.cote).origin; var c := p(Vector2(w4.x, w4.z)); _bulle(c, Color("#1e9e4a"), str(t.arret.l.size()))
	for t in vus: if t.station and not t.station.fini and t.s0 + 12 > jeu.s() - 60: var w3: Vector3 = t.pos(t.station.u, 9 * t.station.cote).origin; _bulle(p(Vector2(w3.x, w3.z)), Color("#e8710a"), "E")
	var a := PackedVector2Array([Vector2(0, -17), Vector2(12, 12), Vector2(0, 6), Vector2(-12, 12)]); var q := PackedVector2Array(); var g := PackedVector2Array()
	var moi := o + Vector2(jeu.x * ech, 0)
	for v in a: q.append(moi + v); g.append(moi + v * 1.38 + Vector2(0, 1))
	draw_colored_polygon(g, Color.WHITE); draw_colored_polygon(q, Color("#c8140f"))

func _bulle(c: Vector2, k: Color, t: String) -> void:
	draw_circle(c, 15, Color.WHITE); draw_circle(c, 12.5, k)
	var f: Font = jeu.hud.f_gras; var z := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 21); draw_string(f, c + Vector2(-z.x / 2, 7.5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color.WHITE)

func _itineraire(w: float) -> void:           # du guidon jusqu'à la destination de chaque client
	if jeu.clients.is_empty(): return
	if jeu.faut_demi():                    # l'itinéraire part derrière nous
		var arr := PackedVector2Array([p(ici)]); var t0 = jeu.m; var v0: float = jeu.u
		while t0 and t0.type == "rue" and arr.size() < 40:
			while v0 > 0.01: v0 = maxf(v0 - 4.0, 0.0); var w5: Vector3 = t0.pos(v0, 0).origin; arr.append(p(Vector2(w5.x, w5.z)))
			t0 = t0.avant; v0 = t0.long if t0 else 0.0
		ligne(arr, Color("#0b4fae"), w * 0.62 + 3); ligne(arr, TRAJET, w * 0.62); return
	var fins := []; var loin := 0.0; var avant := false
	for q in jeu.clients:
		if q.phase == 0: avant = true
	var pts := PackedVector2Array(); var t = jeu.m; var u: float = jeu.u; var fait := 0.0; var tourne := false; var limite := 520.0; var arrivees := []
	for q in jeu.clients: arrivees.append([q, q.reste])
	arrivees.sort_custom(func(a, b): return a[1] < b[1])
	pts.append(p(ici)); var garde := 0
	while t and garde < 60:
		garde += 1
		while u < t.long - 0.01:
			u = minf(u + 4.0, t.long); fait += 4.0; var w3: Vector3 = t.pos(u, 0).origin; pts.append(p(Vector2(w3.x, w3.z)))
			for r in arrivees:
				var phase0: bool = r[0].phase == 0
				if r.size() < 3 and ((phase0 and tourne and fait >= r[1]) or (not phase0 and fait >= r[1])): r.append(pts[-1])
			if arrivees[-1].size() > 2 and arrivees[0].size() > 2: break
		if arrivees[-1].size() > 2 and arrivees[0].size() > 2: break
		var n = t.suite
		if n and n.type == "croix":
			if tourne or not avant:
				n = n.suite; tourne = true
				if n: pts.append(p(n.plan[0]))
			else:
				var sens: String = jeu._sens_client(); var a := 0.0 if sens == "droit" else PI / 2 * (1 if sens == "gauche" else -1); var lg := 20.0 if a == 0.0 else 15.708
				for i in range(1, 7): var w3: Vector3 = (n.t * Route.courbe(a, lg, lg * i / 6.0, 0)).origin; pts.append(p(Vector2(w3.x, w3.z)))
				tourne = true; fait = 0.0; n = n.bras[sens]
		t = n; u = 0.0
	ligne(pts, Color("#0b4fae"), w * 0.62 + 3); ligne(pts, TRAJET, w * 0.62)
	for r in arrivees:
		var c: Vector2 = r[2] if r.size() > 2 else pts[-1]
		c = c.clamp(Vector2(16, 34), size - Vector2(16, 10)); var k := Color("#c8140f")
		draw_colored_polygon(PackedVector2Array([c, c + Vector2(-9, -16), c + Vector2(9, -16)]), k); draw_circle(c + Vector2(0, -21), 11.5, k); draw_circle(c + Vector2(0, -21), 5, Color.WHITE)
