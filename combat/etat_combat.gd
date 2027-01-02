class_name EtatCombat
extends RefCounted

enum Phase {
	PLACEMENT,
	COMBAT,
	TERMINE
}

enum TypeCaseDeplacement {
	NORMALE,
	AVEC_EMPRISE,
	BLOQUEE_EMPRISE
}

const DIRECTIONS_DEPLACEMENT: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(-1, 0),
	Vector2i(0, 1),
	Vector2i(0, -1)
]

# Un "signal" Godot : un événement auquel d'autres objets s'abonnent
signal coups_infliges(coups: Array[Coup])
signal deplacement_force(
	entite: Entite,
	depart: Vector2i,
	destination: Vector2i,
	instantane: bool
)

signal sort_joue(acteur: Entite, sort: Sort)
signal tour_commence(acteur: Entite, numero: int)
signal poison_declenche(acteur: Entite, poison: Poison)
signal retrait_applique(acteur: Entite, cible: Entite, origine: String, coup: Coup)
signal effets_modifies(acteur: Entite, cible: Entite, origine: String)
signal combat_acheve
var phase: Phase = Phase.PLACEMENT
var participants: Array[Entite] = []
var cases_placement := {}
var prets := {}
var grille: Grille
var entites: Array[Entite] = []
var zones_persistantes: Array[ZonePersistante] = []
var index_tour := 0
var _prochain_id_zone := 1
## Émis quand une invocation entre en combat (le serveur lui donne un
## identifiant réseau).
signal entite_invoquee(entite: Entite)
var numero_tour := 1


func _init(
	p_grille: Grille,
	p_entites: Array[Entite]
):
	grille = p_grille

	participants = p_entites.duplicate()

	var tries: Array[Entite] = p_entites.duplicate()

	# Tri par Concentration décroissante.
	tries.sort_custom(
		func(a: Entite, b: Entite) -> bool:
			var concentration_a := a.caracteristiques.concentration
			var concentration_b := b.caracteristiques.concentration

			if concentration_a == concentration_b:
				# Priorité à l'équipe A en cas d'égalité.
				if a.equipe != b.equipe:
					return a.equipe < b.equipe

				return p_entites.find(a) < p_entites.find(b)

			return concentration_a > concentration_b
	)

	entites.clear()

	if tries.is_empty():
		return

	# Le combattant ayant la plus grande Concentration
	# détermine l'équipe qui commence.
	var equipe_depart := tries[0].equipe

	var premiers: Array[Entite] = []
	var seconds: Array[Entite] = []

	# Séparer les deux équipes en conservant
	# leur ordre de Concentration.
	for entite in tries:
		if entite.equipe == equipe_depart:
			premiers.append(entite)
		else:
			seconds.append(entite)

	# Alterner entre les deux équipes.
	# Les combattants excédentaires jouent à la fin.
	var nombre := maxi(
		premiers.size(),
		seconds.size()
	)

	for i in range(nombre):
		if i < premiers.size():
			entites.append(premiers[i])

		if i < seconds.size():
			entites.append(seconds[i])

	mettre_a_jour_obstacles()


func entite_active() -> Entite:
	if entites.is_empty():
		return null

	return entites[index_tour]
	
func ordre_de_jeu() -> Array[Entite]:
	var ordre: Array[Entite] = []
	for i in entites.size():
		ordre.append(entites[(index_tour + i) % entites.size()])
	return ordre

func entite_sur(cellule: Vector2i) -> Entite:
	for entite in entites:
		if entite.cellule == cellule:
			return entite
	return null


func cout_pas(
	entite: Entite,
	depart: Vector2i,
	destination: Vector2i
) -> int:
	var emprise_max := 0

	for ennemi in entites:
		if ennemi.equipe == entite.equipe or ennemi.pv <= 0:
			continue

		var au_contact := grille.distance(depart, ennemi.cellule) == 1
		var quitte_contact := grille.distance(destination, ennemi.cellule) > 1

		if au_contact and quitte_contact:
			emprise_max = maxi(
				emprise_max,
				ennemi.caracteristiques.emprise
			)

	return 1 + emprise_max


func calculer_deplacements(
	entite: Entite,
	avec_emprise: bool = true
) -> Dictionary:
	var couts := {}
	var precedents := {}
	var ouverts: Array[Vector2i] = [entite.cellule]

	couts[entite.cellule] = 0

	while not ouverts.is_empty():
		var meilleur_index := 0

		for i in range(1, ouverts.size()):
			if couts[ouverts[i]] < couts[ouverts[meilleur_index]]:
				meilleur_index = i

		var cellule: Vector2i = ouverts.pop_at(meilleur_index)

		for direction in DIRECTIONS_DEPLACEMENT:
			var voisine := cellule + direction

			if not cellule_libre(voisine):
				continue

			var cout_etape := 1

			if avec_emprise:
				cout_etape = cout_pas(entite, cellule, voisine)

			var nouveau_cout: int = couts[cellule] + cout_etape

			if nouveau_cout > entite.pm:
				continue

			if couts.has(voisine):
				if nouveau_cout >= couts[voisine]:
					continue

			couts[voisine] = nouveau_cout
			precedents[voisine] = cellule

			if voisine not in ouverts:
				ouverts.append(voisine)

	return {
		"couts": couts,
		"precedents": precedents
	}


func reconstruire_chemin(
	entite: Entite,
	destination: Vector2i,
	resultats: Dictionary
) -> Array[Vector2i]:
	var couts: Dictionary = resultats["couts"]
	var precedents: Dictionary = resultats["precedents"]

	if not couts.has(destination):
		return []

	var chemin: Array[Vector2i] = [destination]
	var cellule := destination

	while cellule != entite.cellule:
		cellule = precedents[cellule]
		chemin.push_front(cellule)

	return chemin


func previsualiser_deplacements(entite: Entite) -> Dictionary:
	var resultat := {}

	if entite == null or entite.pv <= 0 or entite.pm <= 0:
		return resultat

	var avec_emprise := calculer_deplacements(entite, true)
	var sans_emprise := calculer_deplacements(entite, false)

	var couts_reels: Dictionary = avec_emprise["couts"]
	var couts_normaux: Dictionary = sans_emprise["couts"]

	for cellule in couts_normaux:
		if cellule == entite.cellule:
			continue

		if not couts_reels.has(cellule):
			resultat[cellule] = TypeCaseDeplacement.BLOQUEE_EMPRISE

		elif couts_reels[cellule] > couts_normaux[cellule]:
			resultat[cellule] = TypeCaseDeplacement.AVEC_EMPRISE

		else:
			resultat[cellule] = TypeCaseDeplacement.NORMALE

	return resultat


func chemin_deplacement(
	entite: Entite,
	destination: Vector2i
) -> Array[Vector2i]:
	return reconstruire_chemin(
		entite, destination, calculer_deplacements(entite)
	)


func cout_deplacement(
	entite: Entite,
	destination: Vector2i
) -> int:
	var resultats := calculer_deplacements(entite)
	var couts: Dictionary = resultats["couts"]

	return couts.get(destination, -1)


func accessibles() -> Array[Vector2i]:
	var entite := entite_active()
	var resultats := calculer_deplacements(entite)
	var couts: Dictionary = resultats["couts"]
	var resultat: Array[Vector2i] = []

	for cellule in couts:
		if cellule != entite.cellule:
			resultat.append(cellule)

	return resultat


func deplacer(destination: Vector2i) -> Array[Vector2i]:
	if phase != Phase.COMBAT:
		return []
	var entite := entite_active()

	if entite == null or combat_termine():
		return []

	var chemin := chemin_deplacement(
		entite,
		destination
	)

	if chemin.size() < 2:
		return []

	var parcouru: Array[Vector2i] = [
		entite.cellule
	]

	for i in range(1, chemin.size()):
		var suivante := chemin[i]

		if not deplacer_un_pas(entite, suivante):
			break

		parcouru.append(suivante)

		if entite.pv <= 0:
			break

		if entite.cellule != suivante:
			break

		if combat_termine():
			break

		if entite != entite_active():
			break

	return parcouru


func cellule_libre(cellule: Vector2i) -> bool:
	if grille.est_infranchissable(cellule):
		return false

	return entite_sur(cellule) == null


func deplacer_force(
	entite: Entite,
	destination: Vector2i,
	instantane: bool = false
) -> bool:
	if phase != Phase.COMBAT:
		return false
	if entite not in entites:
		return false

	if entite.pv <= 0:
		return false

	if not cellule_libre(destination):
		return false

	var depart := entite.cellule

	grille.bloquer(depart, false)

	entite.cellule = destination

	mettre_a_jour_obstacles()

	deplacement_force.emit(
		entite,
		depart,
		destination,
		instantane
	)

	traiter_zones_deplacement(
		entite,
		depart,
		destination
	)

	return true


func echanger_positions(
	lanceur: Entite,
	cible: Entite
) -> bool:
	if phase != Phase.COMBAT:
		return false

	if lanceur == null or cible == null:
		return false

	if lanceur == cible:
		return false

	if lanceur not in entites or cible not in entites:
		return false

	if lanceur.pv <= 0 or cible.pv <= 0:
		return false

	var depart_lanceur := lanceur.cellule
	var depart_cible := cible.cellule

	if depart_lanceur == depart_cible:
		return false

	# Libérer les deux anciennes positions.
	grille.bloquer(depart_lanceur, false)
	grille.bloquer(depart_cible, false)

	# Échange simultané des positions.
	lanceur.cellule = depart_cible
	cible.cellule = depart_lanceur

	mettre_a_jour_obstacles()

	# Déplacements instantanés pour les vues.
	deplacement_force.emit(
		lanceur,
		depart_lanceur,
		depart_cible,
		true
	)

	deplacement_force.emit(
		cible,
		depart_cible,
		depart_lanceur,
		true
	)

	# Déclenchements des pièges et glyphes.
	traiter_zones_deplacement(
		lanceur,
		depart_lanceur,
		depart_cible
	)

	traiter_zones_deplacement(
		cible,
		depart_cible,
		depart_lanceur
	)

	return true

func deplacer_en_ligne(
	entite: Entite,
	direction: Vector2i,
	nombre_cases: int
) -> void:
	if direction == Vector2i.ZERO or absi(direction.x) > 1 or absi(direction.y) > 1:
		return

	for i in maxi(0, nombre_cases):
		if entite.pv <= 0:
			break

		if not passage_diagonal_libre(entite.cellule, direction):
			break

		var suivante := entite.cellule + direction

		if not deplacer_force(
			entite,
			suivante
		):
			break

		# Un piège ou glyphe a changé sa position.
		if entite.cellule != suivante:
			break
		
		
## Un pas en diagonale passe entre deux cases : si l'une des deux est un
## obstacle, un bord ou un combattant, le déplacement s'arrête (règle Dofus).
func passage_diagonal_libre(depart: Vector2i, direction: Vector2i) -> bool:
	if direction.x == 0 or direction.y == 0:
		return true
	return cellule_libre(depart + Vector2i(direction.x, 0)) \
		and cellule_libre(depart + Vector2i(0, direction.y))


func portee_max_effective(sort: Sort, lanceur: Entite) -> int:
	if not sort.portee_flexible:
		return sort.portee_max

	return maxi(
		sort.portee_min,
		sort.portee_max + lanceur.caracteristiques.portee
	)
	

func ciblage_valide(
	sort: Sort,
	lanceur: Entite,
	cellule: Vector2i
) -> bool:
	if sort == null:
		return false

	if not grille.cellule_existe(cellule):
		return false

	if cellule in grille.obstacles:
		return false

	var cible := entite_sur(cellule)

	match sort.ciblage:
		Sort.Ciblage.CASE_LIBRE:
			if not cellule_libre(cellule):
				return false

		Sort.Ciblage.CASE_OCCUPEE:
			if cible == null:
				return false

		Sort.Ciblage.ENNEMI:
			if cible == null or cible.equipe == lanceur.equipe:
				return false

		Sort.Ciblage.ALLIE:
			if cible == null or cible.equipe != lanceur.equipe:
				return false

		Sort.Ciblage.LANCEUR:
			if cible != lanceur:
				return false

		Sort.Ciblage.ALLIE_AUTRE:
			if cible == null or cible == lanceur or cible.equipe != lanceur.equipe:
				return false

	# Contraintes propres aux effets.
	for effet in sort.effets:
		if effet == null:
			return false

		if not effet.case_valide(self, lanceur, cellule):
			return false

		if effet is EffetZonePersistante:
			var zone := cellules_zone(
				sort,
				lanceur.cellule,
				cellule
			)

			var surface_valide := false

			for case_zone in zone:
				if not grille.est_infranchissable(case_zone):
					surface_valide = true
					break

			if not surface_valide:
				return false

	return true
	
	
func cellules_a_portee(sort: Sort) -> Array[Vector2i]:
	var lanceur := entite_active()
	var resultat: Array[Vector2i] = []

	for cellule in grille.cellules_dans_rayon(
		lanceur.cellule,
		sort.portee_min,
		portee_max_effective(sort, lanceur)
	):
		if cellule in grille.obstacles:
			continue

		if sort.lancer_en_ligne:
			if cellule.x != lanceur.cellule.x and cellule.y != lanceur.cellule.y:
				continue

		resultat.append(cellule)

	return resultat


func a_ligne_de_vue(sort: Sort, cellule: Vector2i) -> bool:
	if not grille.cellule_existe(cellule):
		return false

	if not sort.ligne_de_vue:
		return true
	var lanceur := entite_active()
	var bloqueurs: Array[Vector2i] = grille.obstacles.duplicate()
	for entite in entites:
		if entite != lanceur:
			bloqueurs.append(entite.cellule)
	return grille.vue_degagee(lanceur.cellule, cellule, bloqueurs)


func cellules_ciblables(sort: Sort) -> Array[Vector2i]:
	var lanceur := entite_active()
	var resultat: Array[Vector2i] = []

	for cellule in cellules_a_portee(sort):
		if not ciblage_valide(sort, lanceur, cellule):
			continue

		if not a_ligne_de_vue(sort, cellule):
			continue

		resultat.append(cellule)

	return resultat


func peut_lancer(lanceur: Entite, sort: Sort) -> bool:
	if phase != Phase.COMBAT:
		return false
	if lanceur == null or sort == null:
		return false

	if lanceur.pv <= 0 or combat_termine():
		return false

	if lanceur.pa < sort.cout_pa:
		return false

	if lanceur.relances.get(sort, 0) > 0:
		return false

	if not sort.condition_remplie(lanceur):
		return false

	var deja_lances: int = lanceur.lancers_ce_tour.get(
		sort, 0
	)

	if (
		sort.lancers_par_tour > 0
		and deja_lances >= sort.lancers_par_tour
	):
		return false

	return true


func lancer_sort(sort: Sort, cellule: Vector2i) -> bool:
	var lanceur := entite_active()

	if not peut_lancer(lanceur, sort):
		return false

	if cellule not in cellules_ciblables(sort):
		return false

	var zone := cellules_zone(
		sort,
		lanceur.cellule,
		cellule
	)

	# Seules les zones déjà présentes peuvent
	# réagir au lancement de ce sort.
	var zones_avant: Array[ZonePersistante] = (
		zones_persistantes.duplicate()
	)

	sort_joue.emit(lanceur, sort)
	lanceur.pa -= sort.cout_pa

	lanceur.lancers_ce_tour[sort] = (
		lanceur.lancers_ce_tour.get(sort, 0) + 1
	)

	if sort.relance > 0:
		lanceur.relances[sort] = sort.relance

	var touchees: Array[Entite] = []

	for entite in entites:
		if entite.pv > 0 and entite.cellule in zone:
			touchees.append(entite)

	# Effets directs.
	appliquer_effets_aux_entites(
		lanceur,
		touchees,
		sort.effets, sort.identifiant
	)

	# Effets ciblant directement une case.
	for effet in sort.effets:
		if lanceur.pv <= 0:
			break

		if effet == null:
			continue

		if effet is EffetZonePersistante:
			continue

		effet.appliquer_sur_case(
			self,
			lanceur,
			cellule
		)

	# Réactions des anciennes zones au sort reçu.
	traiter_zones_sort(zone, zones_avant)

	# Création des nouvelles zones.
	for effet in sort.effets:
		if lanceur.pv <= 0:
			break

		var effet_zone := effet as EffetZonePersistante

		if effet_zone != null:
			effet_zone.poser(
				self,
				lanceur,
				zone,
				cellule
			)

	finaliser_action(lanceur)

	return true
	

func retirer(entite: Entite) -> void:
	var index := entites.find(entite)

	if index == -1:
		return

	entites.erase(entite)

	grille.bloquer(entite.cellule, false)

	if entites.is_empty():
		index_tour = 0
		return

	if index < index_tour:
		index_tour -= 1

	if index_tour >= entites.size():
		index_tour = 0
		numero_tour += 1

	mettre_a_jour_obstacles()


func fin_de_tour() -> void:
	if phase != Phase.COMBAT:
		return
	if combat_termine():
		return

	var sortant := entite_active()

	# Poisons de fin de tour.
	declencher_poisons(
		sortant,
		Poison.Moment.FIN_TOUR
	)

	# Zones persistantes de fin de tour.
	if sortant.pv > 0:
		traiter_zones_tour(
			sortant,
			ZonePersistante.Declencheur.FIN_TOUR
		)

	retirer_entites_mortes()

	if combat_termine():
		return

	if sortant in entites:
		sortant.retrait_pa=0
		sortant.retrait_pm=0
		sortant.pa = sortant.pa_max
		sortant.pm = sortant.pm_max
		sortant.lancers_ce_tour.clear()

		index_tour = (
			(index_tour + 1) % entites.size()
		)

		if index_tour == 0:
			numero_tour += 1

	preparer_tour_actif()


func mettre_a_jour_obstacles():
	for entite in entites:
		grille.bloquer(entite.cellule, entite != entite_active())


func previsualiser_degats(
	sort: Sort,
	cellule: Vector2i,
	critique: bool = false
) -> Dictionary:
	var resultat := {}

	var lanceur := entite_active()

	if not peut_lancer(lanceur, sort):
		return resultat

	if cellule not in cellules_ciblables(sort):
		return resultat

	var zone := cellules_zone(
		sort,
		lanceur.cellule,
		cellule
	)

	var chance := clampi(
		lanceur.caracteristiques.critique, 0, 100
	)

	var mode_critique := (
		chance == 100 or (critique and chance > 0)
	)

	var lanceur_modifie := false
	# Vol de vie : PV rendus au lanceur, additionnés sur toutes les cibles.
	var vol_min_total := 0
	var vol_max_total := 0

	for cible in entites:
		if cible.pv <= 0 or cible.cellule not in zone:
			continue

		var lignes: Array[Dictionary] = []
		var soin_min := 0
		var soin_max := 0

		var bouclier_initial := cible.total_bouclier()

		var bouclier_min := bouclier_initial
		var bouclier_max := bouclier_initial

		var total_brut_min := 0
		var total_brut_max := 0

		var modification_avant := lanceur_modifie
		var approximatif := false

		for effet in sort.effets:
			if not effet.concerne(lanceur, cible):
				continue

			var effet_degats := effet as EffetDegats

			if effet_degats == null:
				if effet is EffetSoin:
					var effet_soin := effet as EffetSoin
					soin_min += effet_soin.soin_effectif(lanceur, effet_soin.soins_min)
					soin_max += effet_soin.soin_effectif(lanceur, effet_soin.soins_max)

				if (
					effet is EffetCaracteristique
					or effet is EffetEtat
					or effet is EffetBouclier
					or effet is EffetSoin
				):
					modification_avant = true

				if cible == lanceur and (
					effet is EffetCaracteristique
					or effet is EffetEtat
				):
					lanceur_modifie = true

				continue

			if modification_avant:
				approximatif = true

			var brut_min := effet_degats.calculer_degats(
				lanceur,
				cible,
				effet_degats.degats_min,
				mode_critique
			)

			var brut_max := effet_degats.calculer_degats(
				lanceur,
				cible,
				effet_degats.degats_max,
				mode_critique
			)

			# Dégâts après absorption du bouclier.
			var perte_min := maxi(
				0, brut_min - bouclier_max
			)

			var perte_max := maxi(
				0, brut_max - bouclier_min
			)

			# Bouclier restant pour les lignes suivantes.
			bouclier_min = maxi(
				0, bouclier_min - brut_max
			)

			bouclier_max = maxi(
				0, bouclier_max - brut_min
			)

			total_brut_min += brut_min
			total_brut_max += brut_max

			if effet_degats.vol_vie > 0:
				vol_min_total += effet_degats.soin_vol_vie(perte_min)
				vol_max_total += effet_degats.soin_vol_vie(perte_max)

			var densite := cible.caracteristiques.densite(
				effet_degats.couleur
			)

			var coefficient := (
				EffetDegats.multiplicateur_densite(densite)
			)

			var vulnerabilite := maxi(
				0, roundi((coefficient - 1.0) * 100.0)
			)

			lignes.append({
				"couleur": effet_degats.couleur,
				"minimum": perte_min,
				"maximum": perte_max,
				"vulnerabilite": vulnerabilite
			})

		if lignes.is_empty() and soin_max <= 0:
			continue

		# Un soin ne dépasse pas les PV max de la cible.
		var manque := maxi(0, cible.pv_max - cible.pv)
		soin_min = mini(soin_min, manque)
		soin_max = mini(soin_max, manque)

		var total_min := maxi(
			0, total_brut_min - bouclier_initial
		)

		var total_max := maxi(
			0, total_brut_max - bouclier_initial
		)

		resultat[cible] = {
			"lignes": lignes,
			"bouclier_min": bouclier_initial - bouclier_max,
			"bouclier_max": bouclier_initial - bouclier_min,
			"total_min": total_min,
			"total_max": total_max,
			"fatal": total_min >= cible.pv and not approximatif and not lignes.is_empty(),
			"critique": mode_critique and not lignes.is_empty(),
			"critique_conditionnel": mode_critique and chance < 100 and not lignes.is_empty(),
			"approximatif": approximatif,
			"soin_min": soin_min,
			"soin_max": soin_max
		}

	# Le lanceur voit dans sa propre infobulle ce que le vol de vie lui rend.
	var manque_lanceur := maxi(0, lanceur.pv_max - lanceur.pv)
	if vol_max_total > 0 and lanceur.pv > 0 and manque_lanceur > 0:
		var entree: Dictionary = resultat.get(lanceur, apercu_vide())
		entree["soin_min"] = mini(entree.get("soin_min", 0) + vol_min_total, manque_lanceur)
		entree["soin_max"] = mini(entree.get("soin_max", 0) + vol_max_total, manque_lanceur)
		entree["vol_vie"] = true
		resultat[lanceur] = entree

	return resultat


## Aperçu sans dégâts (cible seulement soignée, ou lanceur hors zone).
static func apercu_vide() -> Dictionary:
	return {
		"lignes": [],
		"bouclier_min": 0,
		"bouclier_max": 0,
		"total_min": 0,
		"total_max": 0,
		"fatal": false,
		"critique": false,
		"critique_conditionnel": false,
		"approximatif": false,
		"soin_min": 0,
		"soin_max": 0
	}


func cellules_zone(
	sort: Sort,
	origine: Vector2i,
	cible: Vector2i
) -> Array[Vector2i]:
	var resultat: Array[Vector2i] = []

	if not grille.cellule_existe(origine) or not grille.cellule_existe(cible):
		return resultat

	var zone := sort.zone_effective()

	for cellule in zone.cellules(origine, cible):
		if not grille.cellule_existe(cellule):
			continue

		if zone.forme == ZoneEffet.Forme.COULOIRS and not _couloir_ouvert(zone, origine, cible, cellule):
			continue

		resultat.append(cellule)

	return resultat


## Couloirs parallèles (Tempête de sable) : un obstacle arrête son couloir,
## les autres continuent. Serveur, IA, surbrillance et effets passent par ici.
func _couloir_ouvert(zone: ZoneEffet, origine: Vector2i, cible: Vector2i, cellule: Vector2i) -> bool:
	var avance := zone.direction_zone(origine, cible)
	var ecart := cellule - cible
	for i in range(ecart.x * avance.x + ecart.y * avance.y + 1):
		if cellule - avance * i in grille.obstacles:
			return false
	return true


func declencher_poisons(
	entite: Entite,
	moment: Poison.Moment
) -> void:
	var coups: Array[Coup] = []

	for poison: Poison in entite.poisons.duplicate():
		if entite.pv <= 0:
			break

		if poison.moment != moment:
			continue

		var jet := randi_range(
			poison.degats_min,
			poison.degats_max
		)

		var densite := entite.caracteristiques.densite(
			poison.couleur
		)

		var coefficient := (
			EffetDegats.multiplicateur_densite(densite)
		)

		var degats := poison.calculer_degats(
			jet,
			coefficient
		)

		poison_declenche.emit(entite, poison)
		var absorbes := entite.recevoir_degats(degats,poison.auteur.get_ref() if poison.auteur else null)

		if absorbes > 0:
			coups.append(
				Coup.variation(
					entite,
					Coup.Nature.BOUCLIER,
					-absorbes
				)
			)

		var perte_pv := degats - absorbes

		if perte_pv > 0:
			coups.append(
				Coup.new(
					entite,
					perte_pv,
					poison.couleur
				)
			)

		poison.tours_restants -= 1

		if poison.tours_restants <= 0:
			entite.poisons.erase(poison)

	if not coups.is_empty():
		coups_infliges.emit(coups)
		

## Fait entrer une invocation : posée sur la case, jouée par l'IA, placée
## dans l'ordre juste après son invocateur et ses invocations plus anciennes.
## duree : tours de l'invocateur avant de disparaître (0 : permanente).
func invoquer(lanceur: Entite, definition: DefinitionCombattant, cellule: Vector2i, duree: int) -> Entite:
	if definition == null or not cellule_libre(cellule):
		return null
	var e := definition.creer_entite(cellule, lanceur.equipe)
	e.invocateur = lanceur
	e.fiche_invocation = definition.resource_path
	var ia := IaTactique.new()
	ia.preference_cible = definition.ia_cible
	e.ia = ia
	if duree > 0:
		e.expire_invocation = lanceur.tours_commences + duree
	var position := entites.find(lanceur)
	if position < 0:
		position = entites.size() - 1
	position += 1
	while position < entites.size() and _invoque_par(entites[position], lanceur):
		position += 1
	entites.insert(position, e)
	participants.append(e)
	if position <= index_tour:
		index_tour += 1
	prets[e] = true
	mettre_a_jour_obstacles()
	entite_invoquee.emit(e)
	return e


func _invoque_par(e: Entite, lanceur: Entite) -> bool:
	var invocateur := e.invocateur
	while invocateur != null:
		if invocateur == lanceur:
			return true
		invocateur = invocateur.invocateur
	return false


## Invocations arrivées au terme de leur durée : elles disparaissent au
## début du tour concerné de leur invocateur.
func expirer_invocations(entite: Entite) -> void:
	for e in entites:
		if e.invocateur == entite and e.expire_invocation > 0 and entite.tours_commences >= e.expire_invocation:
			e.pv = 0


func nouvel_id_zone() -> int:
	_prochain_id_zone += 1
	return _prochain_id_zone - 1


## Glyphes et pièges à durée en tours du lanceur : retirés au début du tour
## concerné du lanceur, après les déclenchements de début de tour.
func expirer_zones_lanceur(entite: Entite) -> void:
	for zone in zones_persistantes.duplicate():
		if zone.lanceur == entite and zone.expire_lanceur > 0 \
				and entite.tours_commences >= zone.expire_lanceur:
			zones_persistantes.erase(zone)


## Tour de l'entité où un effet subi maintenant compte : le tour en cours si
## elle joue, sinon son prochain tour.
func tour_utile(entite: Entite) -> int:
	return entite.tours_commences + (0 if entite == entite_active() else 1)


## Effets d'un glyphe pour une cible : le retrait de PM d'un même glyphe ne se
## cumule pas dans un même tour de la cible.
func effets_glyphe(zone: ZonePersistante, cible: Entite) -> Array[Effet]:
	var effets: Array[Effet] = []
	var retrait_deja: bool = zone.retraits_pm.get(cible, -1) == tour_utile(cible)
	for effet in zone.effets:
		if effet is EffetRetraitPM:
			if retrait_deja:
				continue
			zone.retraits_pm[cible] = tour_utile(cible)
		effets.append(effet)
	return effets


## Chef-d'œuvre : active une fois chaque glyphe du lanceur, dans l'ordre de
## pose, sur ses occupants concernés à cet instant (jamais les cases vides).
## Ne consomme rien, ne renouvelle aucune durée, ignore les pièges.
func activer_glyphes(lanceur: Entite) -> void:
	for zone in zones_persistantes.duplicate():
		if lanceur.pv <= 0:
			return
		if zone.lanceur != lanceur or zone.type != ZonePersistante.Type.GLYPHE or zone not in zones_persistantes:
			continue
		var occupants: Array[Entite] = []
		for entite in entites:
			if entite.pv > 0 and entite.cellule in zone.cellules and zone.concerne(entite):
				occupants.append(entite)
		for cible in occupants:
			if cible.pv > 0 and cible in entites:
				appliquer_effets_aux_entites(lanceur, [cible], effets_glyphe(zone, cible), zone.nom)


func commencer_tour(entite: Entite) -> void:
	entite.tours_commences += 1
	# Relances des sorts.
	for sort in entite.relances.keys():
		entite.relances[sort] -= 1

		if entite.relances[sort] <= 0:
			entite.relances.erase(sort)

	# Durée des états.
	for etat_actif in entite.etats.duplicate():
		etat_actif.tours_restants -= 1

		if etat_actif.tours_restants <= 0:
			entite.etats.erase(etat_actif)

	# Durée des caractéristiques temporaires.
	entite.diminuer_duree_modificateurs()

	# Expiration des boucliers.
	var points_expires := (
		entite.diminuer_duree_boucliers()
	)

	if points_expires > 0:
		var coups: Array[Coup] = [
			Coup.variation(
				entite,
				Coup.Nature.BOUCLIER,
				-points_expires
			)
		]

		coups_infliges.emit(coups)

	# Poisons de début de tour.
	declencher_poisons(
		entite,
		Poison.Moment.DEBUT_TOUR
	)


func combat_termine() -> bool:
	if entites.is_empty():
		return true

	var equipe := entites[0].equipe

	for entite in entites:
		if entite.equipe != equipe:
			return false

	return true


func expirer_zones() -> void:
	for zone in zones_persistantes.duplicate():
		if (
			numero_tour >= zone.round_expiration
			or zone.lanceur.pv <= 0
		):
			zones_persistantes.erase(zone)


func appliquer_effets_aux_entites(
	lanceur: Entite,
	cibles: Array[Entite],
	effets: Array[Effet],
	origine := ""
) -> void:
	var coups: Array[Coup] = []

	for cible in cibles:
		for effet in effets:
			if lanceur.pv <= 0:
				break

			if cible.pv <= 0 or cible not in entites:
				break

			if effet == null:
				continue

			if effet is EffetZonePersistante:
				continue

			if not effet.concerne(lanceur, cible):
				continue

			var coup := effet.appliquer_en_combat(
				self,
				lanceur,
				cible
			)

			effets_modifies.emit(lanceur, cible, origine)
			if coup == null:
				continue

			if coup.nature in [Coup.Nature.PA,Coup.Nature.PM] and not coup.gain and coup.valeur>0:
				retrait_applique.emit(lanceur,cible,origine,coup)
			if coup.bouclier_absorbe > 0:
				var coup_bouclier := Coup.variation(
					coup.cible,
					Coup.Nature.BOUCLIER,
					-coup.bouclier_absorbe
				)

				coup_bouclier.critique = coup.critique

				coups.append(coup_bouclier)

				if coup.valeur == 0:
					continue

			coups.append(coup)
			coups.append_array(coup.coups_lies)

	if not coups.is_empty():
		coups_infliges.emit(coups)


func activer_zone(
	zone: ZonePersistante,
	declencheurs: Array[Entite]
) -> void:
	if zone not in zones_persistantes:
		return

	if zone.en_declenchement:
		return

	if zone.lanceur.pv <= 0:
		return

	zone.en_declenchement = true

	var cibles: Array[Entite] = []

	if zone.cibles == ZonePersistante.Cibles.ZONE_ENTIERE:
		for entite in entites:
			if entite.pv <= 0:
				continue

			if entite.cellule in zone.cellules:
				cibles.append(entite)

	# Inclure également le déclencheur,
	# notamment lorsqu'il sort de la zone.
	for entite in declencheurs:
		if entite.pv > 0 and entite not in cibles:
			cibles.append(entite)

	# Consommer le piège AVANT ses effets.
	# Cela empêche les déclenchements récursifs.
	if zone.type == ZonePersistante.Type.PIEGE:
		zones_persistantes.erase(zone)

	if zone.type == ZonePersistante.Type.GLYPHE:
		for cible in cibles:
			if cible.pv > 0 and cible in entites:
				appliquer_effets_aux_entites(zone.lanceur, [cible], effets_glyphe(zone, cible), zone.nom)
	else:
		appliquer_effets_aux_entites(
			zone.lanceur,
			cibles,
			zone.effets, zone.nom
		)

	zone.en_declenchement = false


func traiter_zones_deplacement(
	entite: Entite,
	depart: Vector2i,
	destination: Vector2i
) -> void:
	var zones_avant: Array[ZonePersistante] = (
		zones_persistantes.duplicate()
	)

	var declencheurs: Array[Entite] = [entite]

	# Les sorties sont traitées avant les entrées.
	for evenement in [
		ZonePersistante.Declencheur.SORTIE,
		ZonePersistante.Declencheur.ENTREE
	]:
		for zone in zones_avant:
			if entite.pv <= 0:
				return

			# Un effet a déplacé l'entité ailleurs.
			if entite.cellule != destination:
				return

			if zone not in zones_persistantes:
				continue

			if not zone.reagit_a(evenement):
				continue

			if not zone.concerne(entite):
				continue

			var etait_dedans := (
				depart in zone.cellules
			)

			var est_dedans := (
				destination in zone.cellules
			)

			var entre := (
				not etait_dedans and est_dedans
			)

			var sort := (
				etait_dedans and not est_dedans
			)

			if (
				evenement == ZonePersistante.Declencheur.ENTREE
				and entre
			):
				activer_zone(zone, declencheurs)

			elif (
				evenement == ZonePersistante.Declencheur.SORTIE
				and sort
			):
				activer_zone(zone, declencheurs)


func traiter_zones_tour(
	entite: Entite,
	evenement: int
) -> void:
	var declencheurs: Array[Entite] = [entite]

	for zone in zones_persistantes.duplicate():
		if entite.pv <= 0:
			break

		if zone not in zones_persistantes:
			continue

		if not zone.reagit_a(evenement):
			continue

		if not zone.concerne(entite):
			continue

		if entite.cellule not in zone.cellules:
			continue

		activer_zone(zone, declencheurs)


func traiter_zones_sort(
	cellules_sort: Array[Vector2i],
	zones_avant: Array[ZonePersistante]
) -> void:
	for zone in zones_avant:
		if zone not in zones_persistantes:
			continue

		if not zone.reagit_a(
			ZonePersistante.Declencheur.SORT_RECU
		):
			continue

		var intersection: Array[Vector2i] = []

		for cellule in cellules_sort:
			if cellule in zone.cellules:
				intersection.append(cellule)

		if intersection.is_empty():
			continue

		var declencheurs: Array[Entite] = []

		for entite in entites:
			if (
				entite.pv > 0
				and entite.cellule in intersection
			):
				declencheurs.append(entite)

		activer_zone(zone, declencheurs)


func deplacer_un_pas(
	entite: Entite,
	destination: Vector2i
) -> bool:
	if phase != Phase.COMBAT:
		return false
	if combat_termine():
		return false

	if entite != entite_active():
		return false

	if entite.pv <= 0:
		return false

	if grille.distance(entite.cellule, destination) != 1:
		return false

	if not cellule_libre(destination):
		return false

	var depart := entite.cellule

	var cout := cout_pas(
		entite,
		depart,
		destination
	)

	if entite.pm < cout:
		return false

	entite.pm -= cout

	grille.bloquer(depart, false)

	entite.cellule = destination

	mettre_a_jour_obstacles()

	# Afficher les PM perdus à cause de l'Emprise.
	if cout > 1:
		var coups: Array[Coup] = [
			Coup.variation(
				entite,
				Coup.Nature.PM,
				-(cout - 1)
			)
		]

		coups_infliges.emit(coups)

	traiter_zones_deplacement(
		entite,
		depart,
		destination
	)

	finaliser_action(entite)

	return true


func retirer_entites_mortes() -> void:
	var ronde_en_cours := numero_tour
	var active := entite_active()

	# Les invocations disparaissent avec leur invocateur (en chaîne).
	var change := true
	while change:
		change = false
		for entite in entites:
			if entite.invocateur != null and entite.pv > 0 and (
					entite.invocateur.pv <= 0 or entite.invocateur not in entites):
				entite.pv = 0
				change = true

	for entite in entites.duplicate():
		if entite != active and entite.pv <= 0:
			retirer(entite)

	if active != null and active.pv <= 0:
		retirer(active)

	for zone in zones_persistantes.duplicate():
		if zone.lanceur.pv <= 0:
			zones_persistantes.erase(zone)

	if phase == Phase.COMBAT and combat_termine():
		numero_tour = ronde_en_cours
		phase = Phase.TERMINE

		combat_acheve.emit()


func preparer_tour_actif() -> void:
	while not combat_termine():
		expirer_zones()

		var entite := entite_active()

		# Traitements existants : états, boucliers,
		# caractéristiques et poisons.
		tour_commence.emit(entite, numero_tour)
		commencer_tour(entite)

		if entite.pv > 0:
			traiter_zones_tour(
				entite,
				ZonePersistante.Declencheur.DEBUT_TOUR
			)
		expirer_zones_lanceur(entite)
		expirer_invocations(entite)

		retirer_entites_mortes()

		if entite in entites:
			break

	mettre_a_jour_obstacles()


func finaliser_action(acteur: Entite) -> void:
	retirer_entites_mortes()

	if combat_termine():
		return

	if acteur not in entites:
		preparer_tour_actif()

	mettre_a_jour_obstacles()

func initialiser_placement(carte: Carte) -> bool:
	if phase != Phase.PLACEMENT:
		return false

	if combat_termine():
		return false

	var zones := {
		0: carte.cases_de("A"),
		1: carte.cases_de("B")
	}

	var occupees: Array[Vector2i] = []

	for entite in entites:
		if not zones.has(entite.equipe):
			return false

		if entite.cellule not in zones[entite.equipe]:
			return false

		if grille.est_infranchissable(entite.cellule):
			return false

		if entite.cellule in occupees:
			return false

		occupees.append(entite.cellule)

	cases_placement = zones

	prets.clear()

	for entite in entites:
		prets[entite] = false

	return true


func cases_placement_equipe(
	equipe: int
) -> Array[Vector2i]:
	var resultat: Array[Vector2i] = []

	if cases_placement.has(equipe):
		resultat.assign(cases_placement[equipe])

	return resultat


func est_pret(entite: Entite) -> bool:
	return prets.get(entite, false)


func definir_pret(
	entite: Entite,
	valeur: bool
) -> bool:
	if phase != Phase.PLACEMENT:
		return false

	if entite not in entites:
		return false

	if not prets.has(entite):
		return false

	prets[entite] = valeur

	return true


func nombre_prets() -> int:
	var nombre := 0

	for entite in entites:
		if est_pret(entite):
			nombre += 1

	return nombre


func tous_prets() -> bool:
	if entites.is_empty():
		return false

	return nombre_prets() == entites.size()


func placer_entite(
	entite: Entite,
	destination: Vector2i
) -> bool:
	if phase != Phase.PLACEMENT:
		return false

	if entite not in entites:
		return false

	if est_pret(entite):
		return false

	if destination not in cases_placement_equipe(
		entite.equipe
	):
		return false

	if not cellule_libre(destination):
		return false

	var depart := entite.cellule

	grille.bloquer(depart, false)

	entite.cellule = destination

	mettre_a_jour_obstacles()

	return true


func demarrer_combat(
	forcer: bool = false
) -> bool:
	if phase != Phase.PLACEMENT:
		return false

	if cases_placement.is_empty():
		return false

	if combat_termine():
		return false

	if not forcer and not tous_prets():
		return false

	for entite in entites:
		prets[entite] = true

	phase = Phase.COMBAT

	index_tour = 0
	numero_tour = 1

	mettre_a_jour_obstacles()

	return true
