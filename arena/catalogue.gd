class_name CatalogueArena
extends RefCounted
## Fiches de classe chargées une fois et gardées (v0.8.3) : sans ce cache,
## chaque appel rechargeait la fiche, ce qui rendait l'historique très lent.
static var _fiches := {}
static var CLASSES: Array[String] = decouvrir()

static func decouvrir() -> Array[String]:
	var ids: Array[String] = []
	var ordres := {}
	for dossier in DirAccess.get_directories_at("res://personnages"):
		var chemin := "res://personnages/%s/classe.tres" % dossier
		if ResourceLoader.exists(chemin):
			var fiche := load(chemin) as ClassePersonnage
			if fiche != null:
				_fiches[dossier] = fiche
				ids.append(dossier)
				ordres[dossier] = fiche.ordre
	ids.sort_custom(func(a,b): return a < b if ordres[a] == ordres[b] else ordres[a] < ordres[b])
	return ids

const COMMUNS := ["rondache","pas","souffle","bandage","tir","vigilance"]
const CARTE = preload("res://donnees/grand_theatre.tres")
static func classe(id: String) -> ClassePersonnage:
	if id not in CLASSES:
		return null
	if not _fiches.has(id):
		_fiches[id] = load("res://personnages/%s/classe.tres" % id)
	var c: ClassePersonnage = _fiches[id]
	if c.portrait == null:
		c.portrait = c.portrait_selection
	return c
static func sort_id(id: String) -> Sort:
	if id not in COMMUNS:
		return null
	return load("res://donnees/sorts/%s.tres" % id)
static func sorts(id: String, communs: Array) -> Array[Sort]:
	var liste: Array[Sort] = []
	var c := classe(id)
	if c == null or communs.size() != 4:
		return liste
	liste.assign(c.sorts)
	var vus := {}
	for cle in communs:
		if cle not in COMMUNS or vus.has(cle):
			return []
		vus[cle] = true
		liste.append(sort_id(cle))
	return liste
static func fiche_valide(f: Dictionary) -> bool:
	return f.get("teinte",Color.WHITE) is Color and f.get("nom") is String and f.nom.strip_edges().length() in range(1,25) and f.get("classe") is String and f.get("communs") is Array and sorts(f.classe,f.communs).size() == 10
