class_name Carriere
# Grades et missions. Trois missions en cours ; une mission réussie est payée puis remplacée.
const GRADES := [[0, "Débutant"], [300, "Benskineur"], [900, "Chauffeur connu"], [2000, "As du quartier"], [4000, "Roi du carrefour"], [7500, "Légende de Douala"]]
const POOL := [
	["client", 5, "Dépose %d clients", 600], ["client", 12, "Dépose %d clients", 1400], ["bache", 3, "Bâche %d fois", 800], ["bache", 6, "Bâche %d fois", 1700],
	["content", 4, "Dépose %d clients de bonne humeur", 900], ["content", 8, "Dépose %d clients de bonne humeur", 1800], ["metres", 3000, "Roule %d m", 500], ["metres", 8000, "Roule %d m", 1300],
	["propre", 600, "Roule %d m d'affilée sans choc", 900], ["propre", 1200, "Roule %d m d'affilée sans choc", 2000], ["pluie", 3, "Dépose %d clients sous la pluie", 1200], ["nuit", 4, "Dépose %d clients la nuit", 1200],
	["frole", 15, "Passe %d fois tout près d'un véhicule", 700], ["virage", 8, "Tourne à %d carrefours", 700], ["gain", 4000, "Gagne %d F en une partie", 1500], ["serie", 4, "Enchaîne %d clients contents", 1500]]

static func grade(xp: int) -> int:
	var g := 0
	for i in GRADES.size(): if xp >= GRADES[i][0]: g = i
	return g

static func completer(p: Dictionary) -> void:
	while p.missions.size() < 3:
		var i := randi() % POOL.size(); var ok := true
		for m in p.missions: if POOL[m[0]][0] == POOL[i][0]: ok = false
		if ok: p.missions.append([i, 0])

static func texte(m: Array) -> String: return POOL[m[0]][2] % POOL[m[0]][1]

# mode : "+" ajoute, "=" garde le maximum atteint. Renvoie les missions réussies.
static func note(p: Dictionary, cle: String, v: float, mode := "+") -> Array:
	var faites := []
	for m in p.missions.duplicate():
		var q: Array = POOL[m[0]]
		if q[0] != cle: continue
		m[1] = m[1] + v if mode == "+" else maxf(m[1], v)
		if m[1] >= q[1]: faites.append([texte(m), q[3]]); p.missions.erase(m); p.argent += q[3]; p.xp += 60 + int(q[3] / 20.0)
	if faites.size() > 0: completer(p)
	return faites
