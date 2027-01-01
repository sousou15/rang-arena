extends RefCounted
# Les instantanés ne contiennent que des valeurs, jamais des objets Godot.

const POINTS := ["pv", "pv_max", "pa", "pa_max", "pm", "pm_max","retrait_pa","retrait_pm"]
const POISON := ["nom", "degats_min", "degats_max", "couleur", "tours_restants",
	"moment", "multiplicateur", "bonus_aura"]
const ZONE := ["nom", "type", "visibilite", "cellules", "round_expiration",
	"declencheurs", "cibles", "filtre"]
## Identité et tracé des glyphes et pièges (lus avec get côté client).
const ZONE_TRACE := ["id", "centre", "rayon", "couleur", "motif", "expire_lanceur"]
const COUP := ["valeur", "couleur", "soin", "critique", "nature", "gain",
	"bouclier_absorbe", "points_resistes"]


static func lire(objet: Object, proprietes: Array) -> Dictionary:
	var d := {}
	for cle in proprietes:
		d[cle] = objet.get(cle)
	return d


static func ecrire(objet: Object, d: Dictionary, proprietes: Array) -> void:
	for cle in proprietes:
		objet.set(cle, d[cle])


static func encoder_sorties(e: Entite, d: Dictionary) -> Dictionary:
	var resultat := {}
	for sort in d:
		var i := e.sorts.find(sort)
		if i >= 0:
			resultat[i] = d[sort]
	return resultat


static func decoder_sorties(e: Entite, d: Dictionary) -> Dictionary:
	var resultat := {}
	for i in d:
		if i >= 0 and i < e.sorts.size():
			resultat[e.sorts[i]] = d[i]
	return resultat


static func encoder(e: Entite, id: int, reference: String, niveau: int) -> Dictionary:
	var d := lire(e, POINTS)
	d.merge({"id": id, "reference": reference, "nom": e.nom, "niveau": niveau,
		"cellule": e.cellule, "equipe": e.equipe})
	d["bilan"]=e.bilan.duplicate()
	d["caracteristiques"] = lire(e.caracteristiques, Caracteristiques.PROPRIETES)
	d["lancers"] = encoder_sorties(e, e.lancers_ce_tour)
	d["relances"] = encoder_sorties(e, e.relances)
	d["etats"] = []
	for effet in e.etats:
		d["etats"].append([effet.nom, effet.tours_restants, effet.couleur, effet.bonus_degats])
	d["boucliers"] = []
	for b in e.boucliers:
		d["boucliers"].append([b.points, b.tours_restants, b.cristal])
	d["poisons"] = []
	for p in e.poisons:
		d["poisons"].append(lire(p, POISON))
	d["modificateurs"] = []
	for m in e.modificateurs_caracteristiques:
		d["modificateurs"].append([m.caracteristique, m.variation, m.tours_restants])
	return d


static func appliquer(e: Entite, d: Dictionary) -> void:
	ecrire(e, d, POINTS)
	e.bilan=d.get("bilan",[0,0,0,0])
	e.bonus_fixe = int(d.get("bonus_fixe", 0))
	e.nom = d["nom"]
	e.cellule = d["cellule"]
	ecrire(e.caracteristiques, d["caracteristiques"], Caracteristiques.PROPRIETES)
	e.lancers_ce_tour = decoder_sorties(e, d["lancers"])
	e.relances = decoder_sorties(e, d["relances"])
	e.etats.clear()
	for ligne in d["etats"]:
		e.etats.append(Etat.new(ligne[0], ligne[1], ligne[2], ligne[3]))
	e.boucliers.clear()
	for ligne in d["boucliers"]:
		var b := Bouclier.new(ligne[0], ligne[1])
		b.cristal = ligne.size() > 2 and bool(ligne[2])
		e.boucliers.append(b)
	e.poisons.clear()
	for ligne in d["poisons"]:
		var p := Poison.new()
		ecrire(p, ligne, POISON)
		e.poisons.append(p)
	e.modificateurs_caracteristiques.clear()
	for ligne in d["modificateurs"]:
		e.modificateurs_caracteristiques.append(ModificateurCaracteristique.new(ligne[0], ligne[1], ligne[2]))
