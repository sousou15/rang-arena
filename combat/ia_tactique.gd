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
# Kits mobiles (conversion PM → PA, élan, téléportation sur case libre) :
# plan_mobilite() passe avant l'attaque ; voir plus bas.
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
	var mobile := plan_mobilite(etat, entite)
	if not mobile.is_empty():
		return mobile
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


# --- Kits mobiles : conversion PM → PA, élan et téléportation (Zoeth) ---

## Déplacement du lanceur lui-même sur une case libre (élan, téléportation).
static func est_mobilite(sort: Sort) -> bool:
	for effet in sort.effets:
		var d := effet as EffetDeplacement
		if d != null and d.type_deplacement in [EffetDeplacement.TypeDeplacement.ELAN,
				EffetDeplacement.TypeDeplacement.TELEPORTATION]:
			return true
	return false


static func est_conversion(sort: Sort) -> bool:
	for effet in sort.effets:
		if effet is EffetConversionPM:
			return true
	return false


## Kit concerné : au moins une conversion ou un élan dans le grimoire de
## classe. Les autres classes gardent exactement leur comportement.
static func kit_mobile(entite: Entite) -> bool:
	for sort in entite.sorts:
		if est_conversion(sort):
			return true
		for effet in sort.effets:
			if effet is EffetDeplacement and effet.type_deplacement == EffetDeplacement.TypeDeplacement.ELAN:
				return true
	return false


## Coût du sort offensif le moins cher du grimoire (pour ne pas se déplacer
## sans pouvoir frapper ensuite).
static func cout_attaque_min(entite: Entite) -> int:
	var minimum := 999
	for sort in entite.sorts:
		for effet in sort.effets:
			if effet is EffetDegats or effet is EffetPoison:
				minimum = mini(minimum, sort.cout_pa)
	return minimum


func plan_mobilite(etat: EtatCombat, entite: Entite) -> Dictionary:
	if not kit_mobile(entite):
		return {}
	var ennemis := ennemis_de(etat, entite)
	var conversion: Sort = null
	for sort in entite.sorts:
		if est_conversion(sort) and etat.peut_lancer(entite, sort) \
				and entite.cellule in etat.cellules_ciblables(sort):
			conversion = sort
	var attaque_min := cout_attaque_min(entite)
	# 1. Déjà à portée : les PM ne servent plus, on les convertit, puis le
	#    sort à condition (Dernière prise) passe avant les autres attaques.
	if not meilleur_tir(etat, entite, entite.cellule, ennemis).is_empty():
		if conversion != null:
			return {"type": "sort", "sort": conversion, "cellule": entite.cellule}
		return tir_conditionnel(etat, entite, ennemis)
	# 2. Pas à portée : marcher puis convertir le reste (A), ou convertir tout
	#    de suite puis utiliser un élan ou une téléportation (B).
	var cout_marche := INF
	for cellule in etat.accessibles():
		if not meilleur_tir(etat, entite, cellule, ennemis).is_empty():
			cout_marche = minf(cout_marche, cout_deplacement(etat, entite, cellule))
	var pa_apres_marche := -1.0
	if cout_marche < INF:
		pa_apres_marche = entite.pa + ((entite.pm - cout_marche) if conversion != null else 0)
	var budget := entite.pa + (entite.pm if conversion != null else 0)
	var saut := saut_vers_tir(etat, entite, ennemis, budget, attaque_min)
	if conversion != null and not saut.is_empty() and budget - saut.cout > pa_apres_marche:
		return {"type": "sort", "sort": conversion, "cellule": entite.cellule}
	if cout_marche < INF:
		return {}  # IaAggressive marche jusqu'à la case de tir la moins chère.
	# 3. Plus de marche utile : le saut qui met à portée, sinon celui qui
	#    rapproche le plus (seulement sans PM, pour ne rien gaspiller).
	saut = saut_vers_tir(etat, entite, ennemis, entite.pa, attaque_min)
	if not saut.is_empty():
		return {"type": "sort", "sort": saut.sort, "cellule": saut.cellule}
	if entite.pm == 0:
		return saut_rapprochant(etat, entite, ennemis, attaque_min)
	return {}


## Meilleur élan ou téléportation depuis lequel un tir devient possible :
## {"sort", "cellule", "cout"} ou {}.
func saut_vers_tir(etat: EtatCombat, entite: Entite, ennemis: Array[Entite], budget: int,
		attaque_min: int) -> Dictionary:
	var meilleur := {}
	for sort in entite.sorts:
		if not est_mobilite(sort) or sort.cout_pa > budget or budget - sort.cout_pa < attaque_min:
			continue
		if not _lancable_sans_pa(etat, entite, sort):
			continue
		for cellule in etat.cellules_ciblables(sort) if entite.pa >= sort.cout_pa else _cases_sans_pa(etat, entite, sort):
			if meilleur_tir(etat, entite, cellule, ennemis).is_empty():
				continue
			if meilleur.is_empty() or sort.cout_pa < meilleur.cout:
				meilleur = {"sort": sort, "cellule": cellule, "cout": sort.cout_pa}
	return meilleur


func saut_rapprochant(etat: EtatCombat, entite: Entite, ennemis: Array[Entite],
		attaque_min: int) -> Dictionary:
	var distance := distance_ennemi_proche(etat, entite.cellule, ennemis)
	var meilleur := {}
	for sort in entite.sorts:
		if not est_mobilite(sort) or not etat.peut_lancer(entite, sort):
			continue
		if entite.pa - sort.cout_pa < attaque_min and entite.pa >= attaque_min:
			continue
		for cellule in etat.cellules_ciblables(sort):
			var d := distance_ennemi_proche(etat, cellule, ennemis)
			if d < distance:
				distance = d
				meilleur = {"type": "sort", "sort": sort, "cellule": cellule}
	return meilleur


## Sort à condition (apres_sort) lançable sur un ennemi depuis la case.
func tir_conditionnel(etat: EtatCombat, entite: Entite, ennemis: Array[Entite]) -> Dictionary:
	for sort in entite.sorts:
		if sort.apres_sort.is_empty() or not etat.peut_lancer(entite, sort):
			continue
		for ennemi in ennemis:
			if peut_toucher(etat, entite, sort, entite.cellule, ennemi.cellule):
				return {"type": "sort", "sort": sort, "cellule": ennemi.cellule}
	return {}


## peut_lancer() sans le test des PA (simulation après conversion).
func _lancable_sans_pa(etat: EtatCombat, entite: Entite, sort: Sort) -> bool:
	if entite.pa >= sort.cout_pa:
		return etat.peut_lancer(entite, sort)
	var pa := entite.pa
	entite.pa = sort.cout_pa
	var ok := etat.peut_lancer(entite, sort)
	entite.pa = pa
	return ok


func _cases_sans_pa(etat: EtatCombat, entite: Entite, sort: Sort) -> Array[Vector2i]:
	var pa := entite.pa
	entite.pa = sort.cout_pa
	var cases := etat.cellules_ciblables(sort)
	entite.pa = pa
	return cases
