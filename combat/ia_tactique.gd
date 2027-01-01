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
# Kits protecteurs (au moins trois sorts de bouclier, ou Cristallisation) :
# plan_protection() protège d'abord les alliés exposés, regroupe les
# couvertures, puis laisse l'attaque se faire.
# Kits peintres (glyphes, pièges, Chef-d'œuvre) : plan_peintre() active ses
# glyphes quand c'est utile, peint où il y a du monde, pose un piège par tour
# dans un passage étroit. Il ne lit jamais les pièges adverses.
# Kits invocateurs (Syro) : plan_invocateur() prend d'abord son bonus de PA,
# puis invoque sur la case libre la plus proche d'un ennemi.
# Attaque centrée sur soi (pulsation du Grelottant) : plan_pulsation() se
# place là où elle touche le plus d'ennemis.
# preference_cible = "fragile" (Bonhomme) : poursuit l'ennemi accessible le
# plus fragile.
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
	var invocation := plan_invocateur(etat, entite)
	if not invocation.is_empty():
		return invocation
	var pulsation := plan_pulsation(etat, entite)
	if not pulsation.is_empty():
		return pulsation
	var peinture := plan_peintre(etat, entite)
	if not peinture.is_empty():
		return peinture
	var protection := plan_protection(etat, entite)
	if not protection.is_empty():
		return protection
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


# --- Kits protecteurs : boucliers individuels, de zone et Cristallisation (Silex) ---

const SEUIL_CRISTAL := 900
const BOUCLIER_SUFFISANT := 400


static func est_cristallisation(sort: Sort) -> bool:
	for effet in sort.effets:
		if effet is EffetCristallisation:
			return true
	return false


static func kit_protecteur(entite: Entite) -> bool:
	var boucliers := 0
	for sort in entite.sorts.slice(0, 6):
		if est_cristallisation(sort):
			return true
		if role(sort) == Role.BOUCLIER:
			boucliers += 1
	return boucliers >= 3


func plan_protection(etat: EtatCombat, entite: Entite) -> Dictionary:
	if not kit_protecteur(entite):
		return {}
	var allies: Array[Entite] = []
	for autre in etat.entites:
		if autre.equipe == entite.equipe and autre.pv > 0:
			allies.append(autre)
	# 1. Cristallisation quand les boucliers des alliés valent la peine.
	var total := 0
	for allie in allies:
		if EffetCristallisation.eligible(allie):
			total += allie.total_bouclier_hors_cristal()
	for sort in entite.sorts:
		if est_cristallisation(sort) and total >= SEUIL_CRISTAL and etat.peut_lancer(entite, sort) \
				and entite.cellule in etat.cellules_ciblables(sort):
			return {"type": "sort", "sort": sort, "cellule": entite.cellule}
	# 2. Couverture de zone : la case qui protège le plus d'alliés exposés (au moins deux).
	var meilleur := {}
	var couverts_max := 1
	for sort in entite.sorts:
		if role(sort) != Role.BOUCLIER or not etat.peut_lancer(entite, sort):
			continue
		if sort.zone_effective().rayon_max < 1:
			continue
		for cellule in etat.cellules_ciblables(sort):
			var zone := etat.cellules_zone(sort, entite.cellule, cellule)
			var couverts := 0
			for allie in allies:
				if allie.cellule in zone and _expose(etat, allie):
					couverts += 1
			if couverts > couverts_max:
				couverts_max = couverts
				meilleur = {"type": "sort", "sort": sort, "cellule": cellule}
	if not meilleur.is_empty():
		return meilleur
	# 3. Bouclier individuel sur l'allié le plus exposé (le moins cher d'abord).
	var ennemis := ennemis_de(etat, entite)
	var cibles := allies.filter(func(a): return _expose(etat, a))
	cibles.sort_custom(func(a, b): return distance_ennemi_proche(etat, a.cellule, ennemis) \
		< distance_ennemi_proche(etat, b.cellule, ennemis))
	var individuels := entite.sorts.filter(func(s): return role(s) == Role.BOUCLIER \
		and s.zone_effective().rayon_max < 1 and etat.peut_lancer(entite, s))
	individuels.sort_custom(func(a, b): return a.cout_pa < b.cout_pa)
	for allie in cibles:
		for sort in individuels:
			if allie.cellule in etat.cellules_ciblables(sort):
				return {"type": "sort", "sort": sort, "cellule": allie.cellule}
	return {}


## Allié menacé et encore peu protégé.
func _expose(etat: EtatCombat, allie: Entite) -> bool:
	return allie.total_bouclier() < BOUCLIER_SUFFISANT and _menace(etat, allie)


# --- Kits peintres : glyphes, pièges, Chef-d'œuvre (Kinnik) ---

static func zone_du_sort(sort: Sort) -> EffetZonePersistante:
	for effet in sort.effets:
		if effet is EffetZonePersistante:
			return effet
	return null


static func est_chef_d_oeuvre(sort: Sort) -> bool:
	for effet in sort.effets:
		if effet is EffetChefDOeuvre:
			return true
	return false


static func kit_peintre(entite: Entite) -> bool:
	var glyphes := 0
	for sort in entite.sorts.slice(0, 6):
		if est_chef_d_oeuvre(sort):
			return true
		var z := zone_du_sort(sort)
		if z != null and z.type == ZonePersistante.Type.GLYPHE:
			glyphes += 1
	return glyphes >= 2


## Une entité profite-t-elle de cette zone (ennemi visé, ou allié blessé
## pour une zone de soin) ?
static func profite(zone_lanceur_equipe: int, filtre: Effet.Filtre, effets: Array, entite: Entite) -> bool:
	var soin := false
	for effet in effets:
		if effet is EffetSoin:
			soin = true
	if filtre == Effet.Filtre.ALLIES or soin:
		return entite.equipe == zone_lanceur_equipe and entite.pv <= entite.pv_max - 300
	return entite.equipe != zone_lanceur_equipe


func plan_peintre(etat: EtatCombat, entite: Entite) -> Dictionary:
	if not kit_peintre(entite):
		return {}
	# 1. Chef-d'œuvre : au moins deux activations utiles.
	for sort in entite.sorts:
		if not est_chef_d_oeuvre(sort) or not etat.peut_lancer(entite, sort) \
				or entite.cellule not in etat.cellules_ciblables(sort):
			continue
		var utiles := 0
		for zone in etat.zones_persistantes:
			if zone.lanceur != entite or zone.type != ZonePersistante.Type.GLYPHE:
				continue
			for autre in etat.entites:
				if autre.pv > 0 and autre.cellule in zone.cellules and zone.concerne(autre) \
						and profite(entite.equipe, zone.filtre, zone.effets, autre):
					utiles += 1
		if utiles >= 2:
			return {"type": "sort", "sort": sort, "cellule": entite.cellule}
	# 2. Glyphe là où il y a le plus de monde concerné.
	var meilleur := {}
	var score_max := 0
	for sort in entite.sorts:
		var z := zone_du_sort(sort)
		if z == null or z.type != ZonePersistante.Type.GLYPHE or not etat.peut_lancer(entite, sort):
			continue
		for cellule in etat.cellules_ciblables(sort):
			var zone := etat.cellules_zone(sort, entite.cellule, cellule)
			var score := 0
			for autre in etat.entites:
				if autre.pv > 0 and autre.cellule in zone and profite(entite.equipe, z.filtre, z.effets_associes, autre):
					score += 2 if autre.cellule == cellule else 1
			if score > score_max:
				score_max = score
				meilleur = {"type": "sort", "sort": sort, "cellule": cellule}
	if not meilleur.is_empty():
		return meilleur
	# 3. Un piège par tour, au contact d'un ennemi, de préférence dans un
	#    passage étroit (cases voisines bloquées) et du côté du lanceur.
	var ennemis := ennemis_de(etat, entite)
	for sort in entite.sorts:
		var z := zone_du_sort(sort)
		if z == null or z.type != ZonePersistante.Type.PIEGE or not etat.peut_lancer(entite, sort):
			continue
		if int(entite.lancers_ce_tour.get(sort, 0)) > 0:
			continue
		var case_piege := Vector2i(-1, -1)
		var meilleur_score := -1
		for cellule in etat.cellules_ciblables(sort):
			for ennemi in ennemis:
				if etat.grille.distance(cellule, ennemi.cellule) != 1:
					continue
				var bloquees := 0
				for d in EtatCombat.DIRECTIONS_DEPLACEMENT:
					if not etat.cellule_libre(cellule + d):
						bloquees += 1
				var score := bloquees * 2
				if etat.grille.distance(cellule, entite.cellule) < etat.grille.distance(ennemi.cellule, entite.cellule):
					score += 3
				if score > meilleur_score:
					meilleur_score = score
					case_piege = cellule
		if case_piege.x >= 0:
			return {"type": "sort", "sort": sort, "cellule": case_piege}
	return {}


# --- Kits invocateurs, pulsations et cibles fragiles (Syro et ses créatures) ---

## "" : l'ennemi le plus proche ; "fragile" : l'ennemi accessible qui a le
## moins de PV (réglé par DefinitionCombattant.ia_cible à l'invocation).
var preference_cible := ""


func ennemis_de(etat: EtatCombat, entite: Entite) -> Array[Entite]:
	var tous := super.ennemis_de(etat, entite)
	if preference_cible != "fragile" or tous.size() < 2:
		return tous
	var portee := 0
	for sort in entite.sorts:
		portee = maxi(portee, sort.portee_max)
	var fragile: Entite = null
	for ennemi in tous:
		if etat.grille.distance(entite.cellule, ennemi.cellule) > entite.pm + portee + 1:
			continue
		if fragile == null or ennemi.pv < fragile.pv:
			fragile = ennemi
	if fragile == null:
		return tous
	var seul: Array[Entite] = [fragile]
	return seul


static func est_invocation_sort(sort: Sort) -> bool:
	for effet in sort.effets:
		if effet is EffetInvocation:
			return true
	return false


## Sort sur soi qui augmente ses propres PA (Debout les morts !).
static func est_gain_pa_personnel(sort: Sort) -> bool:
	if sort.ciblage != Sort.Ciblage.LANCEUR:
		return false
	for effet in sort.effets:
		if effet is EffetCaracteristique and effet.caracteristique == Caracteristiques.Type.BONUS_PA and effet.variation > 0:
			return true
	return false


static func kit_invocateur(entite: Entite) -> bool:
	for sort in entite.sorts.slice(0, 6):
		if est_invocation_sort(sort):
			return true
	return false


func plan_invocateur(etat: EtatCombat, entite: Entite) -> Dictionary:
	if not kit_invocateur(entite):
		return {}
	# 1. Le bonus de PA d'abord : il rapporte presque ce qu'il coûte.
	for sort in entite.sorts:
		if est_gain_pa_personnel(sort) and etat.peut_lancer(entite, sort) \
				and entite.cellule in etat.cellules_ciblables(sort):
			return {"type": "sort", "sort": sort, "cellule": entite.cellule}
	# 2. Invocations, sur la case libre la plus proche d'un ennemi.
	var ennemis := ennemis_de(etat, entite)
	for sort in entite.sorts:
		if not est_invocation_sort(sort) or not etat.peut_lancer(entite, sort):
			continue
		var meilleure := Vector2i(-1, -1)
		var distance := INF
		for cellule in etat.cellules_ciblables(sort):
			var d := distance_ennemi_proche(etat, cellule, ennemis)
			if d < distance:
				distance = d
				meilleure = cellule
		if meilleure.x >= 0:
			return {"type": "sort", "sort": sort, "cellule": meilleure}
	return {}


## Attaque de zone centrée sur soi (ciblage lanceur, zone, dégâts aux ennemis).
static func est_pulsation(sort: Sort) -> bool:
	if sort.ciblage != Sort.Ciblage.LANCEUR or sort.zone_effective().rayon_max < 1:
		return false
	for effet in sort.effets:
		if effet is EffetDegats and effet.filtre == Effet.Filtre.ENNEMIS:
			return true
	return false


func plan_pulsation(etat: EtatCombat, entite: Entite) -> Dictionary:
	var pulsation: Sort = null
	for sort in entite.sorts:
		if est_pulsation(sort) and etat.peut_lancer(entite, sort):
			pulsation = sort
			break
	if pulsation == null:
		return {}
	var ennemis := ennemis_de(etat, entite)
	var touches := func(centre: Vector2i) -> int:
		var zone := etat.cellules_zone(pulsation, centre, centre)
		return ennemis.filter(func(e): return e.cellule in zone).size()
	var ici: int = touches.call(entite.cellule)
	var meilleure := entite.cellule
	var meilleur: int = ici
	for cellule in etat.accessibles():
		var n: int = touches.call(cellule)
		if n > meilleur:
			meilleur = n
			meilleure = cellule
	if meilleure != entite.cellule:
		return {"type": "deplacer", "cellule": meilleure}
	if ici > 0:
		return {"type": "sort", "sort": pulsation, "cellule": entite.cellule}
	return {}
