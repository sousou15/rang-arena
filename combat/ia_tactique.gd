class_name IaTactique
extends IaAggressive
# IA d'entraînement capable d'utiliser tout le grimoire d'une classe.
# Les sorts sont classés d'après leurs effets (jamais d'après leur nom) :
# une nouvelle classe est donc jouée sans modifier ce script.
#
# Priorités d'un tour :
#   1. Soin quand un allié (ou soi-même) passe sous SEUIL_SOIN.
#   2. Renfort (état, caractéristique, gain de PA/PM) juste avant une attaque.
#   3. Attaque ou rapprochement (IaAggressive).
#   4. Bouclier avec les PA restants quand un ennemi menace.
# Pour une IA plus fine, surcharger evaluer_soutien() ou ces seuils.

const SEUIL_SOIN := 0.6
const DISTANCE_MENACE := 9

enum Role { AUCUN, SOIN, BOUCLIER, RENFORT }


func prochaine_action(etat: EtatCombat) -> Dictionary:
	var entite := etat.entite_active()
	if ennemis_de(etat, entite).is_empty():
		return {"type": "passer"}
	var soin := meilleur_soutien(etat, entite, Role.SOIN)
	if not soin.is_empty():
		return soin
	var base := super.prochaine_action(etat)
	if base["type"] == "sort":
		var renfort := meilleur_soutien(etat, entite, Role.RENFORT, base["sort"])
		return renfort if not renfort.is_empty() else base
	if base["type"] == "deplacer":
		return base
	var bouclier := meilleur_soutien(etat, entite, Role.BOUCLIER)
	return bouclier if not bouclier.is_empty() else base


## Rôle de soutien d'un sort : déterminé par ses effets destinés aux alliés.
static func role(sort: Sort) -> Role:
	var resultat := Role.AUCUN
	for effet in sort.effets:
		if effet == null or effet.filtre == Effet.Filtre.ENNEMIS:
			continue
		if effet is EffetSoin:
			return Role.SOIN
		if effet is EffetBouclier:
			resultat = Role.BOUCLIER
		elif resultat == Role.AUCUN and (effet is EffetEtat or effet is EffetCaracteristique
				or effet is EffetGainPA or effet is EffetGainPM):
			resultat = Role.RENFORT
	return resultat


## Premier sort de soutien utile du rôle demandé : {"type","sort","cellule"} ou {}.
## attaque : sort offensif prévu ensuite (le renfort doit laisser assez de PA).
func meilleur_soutien(etat: EtatCombat, entite: Entite, voulu: Role,
		attaque: Sort = null) -> Dictionary:
	for sort in entite.sorts:
		if role(sort) != voulu or not etat.peut_lancer(entite, sort):
			continue
		if attaque != null and entite.pa - sort.cout_pa < attaque.cout_pa:
			continue
		for cellule in etat.cellules_ciblables(sort):
			var zone := etat.cellules_zone(sort, entite.cellule, cellule)
			for allie in etat.entites:
				if allie.equipe != entite.equipe or allie.cellule not in zone:
					continue
				if evaluer_soutien(etat, entite, allie, sort, voulu):
					return {"type": "sort", "sort": sort, "cellule": cellule}
	return {}


## Le sort apporte-t-il réellement quelque chose à cet allié ?
func evaluer_soutien(etat: EtatCombat, lanceur: Entite, allie: Entite, sort: Sort,
		voulu: Role) -> bool:
	var concerne := false
	for effet in sort.effets:
		if effet != null and effet.concerne(lanceur, allie):
			concerne = true
	if not concerne:
		return false
	match voulu:
		Role.SOIN:
			return allie.pv < allie.pv_max * SEUIL_SOIN
		Role.BOUCLIER:
			return allie.boucliers.is_empty() and _menace(etat, allie)
		Role.RENFORT:
			return not _deja_renforce(allie, sort)
	return false


func _menace(etat: EtatCombat, allie: Entite) -> bool:
	return distance_ennemi_proche(etat, allie.cellule, ennemis_de(etat, allie)) <= DISTANCE_MENACE


func _deja_renforce(allie: Entite, sort: Sort) -> bool:
	for effet in sort.effets:
		if effet is EffetEtat:
			for etat_actif in allie.etats:
				if etat_actif.nom == effet.nom:
					return true
		elif effet is EffetCaracteristique:
			for m in allie.modificateurs_caracteristiques:
				if m.caracteristique == effet.caracteristique and m.variation > 0:
					return true
	return false
