extends PasserelleBackend
# API simulée pour les tests du serveur de jeu (réponses immédiates).

var tickets := {}
var personnages := {}
var resultats := {}
var en_panne := false
## Seule la lecture des amis échoue (API qui redémarre au mauvais moment).
var amis_en_panne := false
## Nombre d'appels à lire_amis.
var lectures_amis := 0
var refuser_resultats := false
var envois := 0
## compte -> [comptes amis]
var amis := {}


func nouveau_compte(nom: String) -> String:
	return Protocole.nouvel_uuid()


func ticket(compte: String, nom: String) -> String:
	var t := Protocole.nouveau_jeton()
	tickets[t] = {"compte": compte, "nom": nom}
	return t


func personnage(compte: String, classe: String, nom: String, communs := []) -> String:
	var id := Protocole.nouvel_uuid()
	var sorts: Array = CatalogueArena.classe(classe).sorts.map(func(s): return s.identifiant)
	sorts.append_array(communs if communs else CatalogueArena.COMMUNS.slice(0, 4))
	personnages[id] = {"id": id, "account_id": compte, "name": nom, "class_id": classe,
		"colors": {"color_1": "#A72F48", "color_2": "#FFFFFF", "color_3": "#FFFFFF",
			"color_4": "#FFFFFF", "color_5": "#FFFFFF"}, "spells": sorts}
	return id


func valider_ticket(t: String, rappel: Callable) -> void:
	if en_panne:
		rappel.call({"ok": false, "indisponible": true})
	elif tickets.has(t):
		var c: Dictionary = tickets[t]
		tickets.erase(t)
		rappel.call({"ok": true, "compte": c.compte, "nom": c.nom})
	else:
		rappel.call({"ok": false, "indisponible": false})


func lire_personnage(compte: String, id: String, rappel: Callable) -> void:
	var p: Dictionary = personnages.get(id, {})
	if en_panne:
		rappel.call({"ok": false, "indisponible": true})
	elif p.is_empty() or p.account_id != compte or p.get("supprime", false):
		rappel.call({"ok": false, "indisponible": false})
	else:
		rappel.call({"ok": true, "personnage": p.duplicate(true)})


func envoyer_resultat(r: Dictionary, rappel: Callable) -> void:
	envois += 1
	if en_panne:
		rappel.call({"ok": false, "definitif": false})
	elif refuser_resultats or (resultats.has(r.id) and JSON.stringify(resultats[r.id]) != JSON.stringify(r)):
		rappel.call({"ok": false, "definitif": true, "code": 409})
	else:
		resultats[r.id] = r.duplicate(true)
		rappel.call({"ok": true})


func lire_amis(compte: String, rappel: Callable) -> void:
	lectures_amis += 1
	if en_panne or amis_en_panne:
		rappel.call({"ok": false, "indisponible": true})
	else:
		rappel.call({"ok": true, "amis": amis.get(compte, []).duplicate()})


func rendre_amis(a: String, b: String) -> void:
	for paire in [[a, b], [b, a]]:
		if not amis.has(paire[0]):
			amis[paire[0]] = []
		amis[paire[0]].append(paire[1])


func lire_catalogue(rappel: Callable) -> void:
	var classes := []
	for id in CatalogueArena.CLASSES:
		classes.append({"id": id, "spells": CatalogueArena.classe(id).sorts.map(func(s): return s.identifiant)})
	rappel.call({"ok": true, "catalogue": {"classes": classes, "common_spells": CatalogueArena.COMMUNS}})
