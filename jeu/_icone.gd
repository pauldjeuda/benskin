extends SceneTree
var j; var f := 0
func _initialize(): j = load("res://main.tscn").instantiate(); root.add_child(j)
func _process(_d):
	if not ('etat' in j) or j.etat != 1: return false
	f += 1
	if f == 1: j.profil.qualite = 2; j.profil.moto = 0; j.profil.pilote = 0; j.profil.couleurs[0] = 0; j.equiper(); j.regler(); j.hud.visible = false
	if f < 30: j.trafic.vider(); return false
	j.set_process(false)
	var t = j.ancre.global_transform; j.cam.fov = 34; j.cam.global_position = t * Vector3(-2.5, 1.15, -3.3); j.cam.look_at(t * Vector3(0, 0.88, -0.05))
	if f == 42: root.get_texture().get_image().save_png("/tmp/icone.png"); quit()
	return false
