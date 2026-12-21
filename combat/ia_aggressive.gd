class_name IaAggressive
extends Ia


func prochaine_action(etat: EtatCombat) -> Dictionary:
	var entite := etat.entite_active()
	var ennemis := ennemis_de(etat, entite)
	if ennemis.is_empty():
		return {"type": "passer"}

	# 1. Un sort touche un ennemi depuis ma case ?
	var tir := meilleur_tir(etat, entite, entite.cellule, ennemis)
	if not tir.is_empty():
		return {"type": "sort", "sort": tir["sort"], "cellule": tir["cellule"]}

	var atteignables := etat.accessibles()

	# 2. Une case atteignable me permet de toucher ? Je prends la moins chère.
	var meilleure_case := entite.cellule
	var meilleur_cout := INF
	for cellule in atteignables:
		if meilleur_tir(etat, entite, cellule, ennemis).is_empty():
			continue
		var cout := cout_deplacement(etat, entite, cellule)
		if cout < meilleur_cout:
			meilleur_cout = cout
			meilleure_case = cellule
	if meilleure_case != entite.cellule:
		return {"type": "deplacer", "cellule": meilleure_case}

	# 3. Sinon je me rapproche au maximum de l'ennemi le plus proche.
	var meilleure_distance := distance_ennemi_proche(etat, entite.cellule, ennemis)
	meilleur_cout = 0.0
	for cellule in atteignables:
		var distance := distance_ennemi_proche(etat, cellule, ennemis)
		var cout := cout_deplacement(etat, entite, cellule)
		if distance < meilleure_distance or (
			distance == meilleure_distance
			and meilleure_case != entite.cellule
			and cout < meilleur_cout
		):
			meilleure_distance = distance
			meilleur_cout = cout
			meilleure_case = cellule
	if meilleure_case != entite.cellule:
		return {"type": "deplacer", "cellule": meilleure_case}

	return {"type": "passer"}


func ennemis_de(etat: EtatCombat, entite: Entite) -> Array[Entite]:
	var resultat: Array[Entite] = []
	for autre in etat.entites:
		if autre.equipe != entite.equipe:
			resultat.append(autre)
	return resultat


func cout_deplacement(
	etat: EtatCombat,
	entite: Entite,
	cellule: Vector2i
) -> int:
	return etat.cout_deplacement(entite, cellule)

func distance_ennemi_proche(
	etat: EtatCombat, cellule: Vector2i, ennemis: Array[Entite]
) -> float:
	var plus_proche := INF
	for ennemi in ennemis:
		plus_proche = minf(plus_proche, etat.grille.distance(cellule, ennemi.cellule))
	return plus_proche


# Premier sort lançable qui touche un ennemi depuis "origine"
func meilleur_tir(
	etat: EtatCombat,
	entite: Entite,
	origine: Vector2i,
	ennemis: Array[Entite]
) -> Dictionary:
	for sort in entite.sorts:
		if not etat.peut_lancer(entite, sort):
			continue

		var candidats: Array[Vector2i] = []

		# Priorité aux tirs directs.
		for ennemi in ennemis:
			candidats.append(ennemi.cellule)

		# Chercher également les tirs indirects de zone.
		if sort.zone_effet != null or sort.rayon_zone > 0:
			var cellules := etat.grille.cellules_dans_rayon(
				origine,
				sort.portee_min,
				etat.portee_max_effective(sort, entite)
			)

			for cellule in cellules:
				if cellule not in candidats:
					candidats.append(cellule)

		for cellule in candidats:
			# Pendant une simulation de déplacement,
			# éviter les ambiguïtés d'occupation.
			if origine != entite.cellule:
				if cellule == origine or cellule == entite.cellule:
					continue

			if not peut_toucher(
				etat, entite, sort, origine, cellule
			):
				continue

			var zone := etat.cellules_zone(
				sort,
				origine,
				cellule
			)

			for ennemi in ennemis:
				if ennemi.cellule not in zone:
					continue

				for effet in sort.effets:
					if effet == null:
						continue

					if effet is EffetDeplacement:
						if effet.type_deplacement == EffetDeplacement.TypeDeplacement.TELEPORTATION:
							continue

					if effet.concerne(entite, ennemi):
						return {
							"sort": sort,
							"cellule": cellule
						}

	return {}


func peut_toucher(
	etat: EtatCombat,
	entite: Entite,
	sort: Sort,
	origine: Vector2i,
	cible: Vector2i
) -> bool:
	var grille := etat.grille
	var portee_max := etat.portee_max_effective(sort, entite)

	if not etat.ciblage_valide(sort, entite, cible):
		return false

	if cible not in grille.cellules_dans_rayon(
		origine, sort.portee_min, portee_max
	):
		return false

	if sort.lancer_en_ligne:
		if cible.x != origine.x and cible.y != origine.y:
			return false

	if not sort.ligne_de_vue:
		return true

	var bloqueurs: Array[Vector2i] = grille.obstacles.duplicate()

	for autre in etat.entites:
		if autre != entite:
			bloqueurs.append(autre.cellule)

	return grille.vue_degagee(origine, cible, bloqueurs)
