class_name Entite
extends RefCounted

var retrait_pa := 0
var retrait_pm := 0
var bilan := [0,0,0,0]
var nom: String
var pv_max: int
var boucliers: Array[Bouclier] = []
var poisons: Array[Poison] = []
var pv: int
var pa_max: int
var pa: int
var pm_max: int
var pm: int
var cellule: Vector2i
var equipe: int
var lancers_ce_tour := {}
## Nombre de tours commencés par cette entité (expiration des glyphes et
## pièges au rythme de leur lanceur, retraits de PM non cumulés).
var tours_commences := 0
## Invocation : l'entité qui l'a invoquée (null pour un joueur ou un bot).
## Ses dégâts sont fixes (EffetDegats) et crédités à son invocateur ; elle
## disparaît avec lui.
var invocateur: Entite = null
## Dégâts fixes ajoutés à chaque coup d'une invocation (futurs sorts de
## l'invocateur, par exemple « +100 dommages »). Aucun multiplicateur.
var bonus_fixe := 0
## Tour de l'invocateur (tours_commences) au début duquel l'invocation
## disparaît ; 0 : permanente.
var expire_invocation := 0
## Chemin de la fiche de créature (res://…), envoyé aux clients.
var fiche_invocation := ""
var relances := {}
var etats: Array[Etat] = []
var sorts: Array[Sort] = []
var ia: Ia = null

var caracteristiques := Caracteristiques.new()
var caracteristiques_base: Caracteristiques

var modificateurs_caracteristiques: Array[ModificateurCaracteristique] = []

var pv_base: int
var pa_base: int
var pm_base: int

func _init(
	p_nom: String,
	p_pv: int,
	p_pa: int,
	p_pm: int,
	p_cellule: Vector2i,
	p_equipe: int,
	p_caracteristiques: Caracteristiques = null
):
	nom = p_nom
	cellule = p_cellule
	equipe = p_equipe

	pv_base = p_pv
	pa_base = p_pa
	pm_base = p_pm

	if p_caracteristiques != null:
		caracteristiques_base = (
			p_caracteristiques.duplicate(true) as Caracteristiques
		)
	else:
		caracteristiques_base = Caracteristiques.new()

	actualiser_caracteristiques()

	pv = pv_max
	pa = pa_max
	pm = pm_max

func bonus_degats(couleur: int) -> int:
	var total := 0
	for etat_actif in etats:
		if etat_actif.couleur == couleur or etat_actif.couleur == -1:
			total += etat_actif.bonus_degats
	return total


func total_bouclier() -> int:
	var total := 0

	for bouclier in boucliers:
		total += bouclier.points

	return total


func ajouter_bouclier(points: int, duree: int) -> int:
	if pv <= 0 or points <= 0 or duree <= 0:
		return 0

	boucliers.append(Bouclier.new(points, duree))

	return points


## Points de bouclier hors couche de Cristallisation.
func est_invocation() -> bool:
	return invocateur != null


func total_bouclier_hors_cristal() -> int:
	var total := 0
	for bouclier in boucliers:
		if not bouclier.cristal:
			total += bouclier.points
	return total


func a_couche_cristal() -> bool:
	for bouclier in boucliers:
		if bouclier.cristal:
			return true
	return false


## Couche de Cristallisation placée en tête : elle est consommée en premier,
## l'ordre relatif des autres boucliers ne change pas.
func ajouter_couche_cristal(points: int, duree: int) -> int:
	if pv <= 0 or points <= 0 or duree <= 0 or a_couche_cristal():
		return 0
	var couche := Bouclier.new(points, duree)
	couche.cristal = true
	boucliers.insert(0, couche)
	return points


func recevoir_degats(quantite: int, auteur: Entite = null) -> int:
	var restants := maxi(0, quantite)
	var absorbes := 0

	while restants > 0 and not boucliers.is_empty():
		var bouclier := boucliers[0]

		var absorption := mini(
			restants, bouclier.points
		)

		bouclier.points -= absorption
		restants -= absorption
		absorbes += absorption

		if bouclier.points <= 0:
			boucliers.pop_front()

	var perte := mini(pv,restants)
	bilan[2]+=perte
	if auteur:
		# Les dégâts d'une invocation comptent pour son invocateur.
		var credit := auteur
		while credit.invocateur != null:
			credit = credit.invocateur
		credit.bilan[0]+=perte
	pv -= perte

	return absorbes


func diminuer_duree_boucliers() -> int:
	var points_expires := 0

	for i in range(boucliers.size() - 1, -1, -1):
		var bouclier := boucliers[i]

		bouclier.tours_restants -= 1

		if bouclier.tours_restants <= 0:
			points_expires += bouclier.points
			boucliers.remove_at(i)

	return points_expires


func actualiser_caracteristiques() -> void:
	var ancien_pa_max := pa_max
	var ancien_pm_max := pm_max

	caracteristiques = (
		caracteristiques_base.duplicate(true) as Caracteristiques
	)

	for modificateur in modificateurs_caracteristiques:
		caracteristiques.modifier(
			modificateur.caracteristique,
			modificateur.variation
		)

	pv_max = maxi(
		1, pv_base + caracteristiques.vitalite
	)

	pa_max = maxi(
		0, pa_base + caracteristiques.bonus_pa
	)

	pm_max = maxi(
		0, pm_base + caracteristiques.bonus_pm
	)

	# Modifier les PA et PM disponibles selon
	# la variation de leurs maximums.
	pa = maxi(0, pa + pa_max - ancien_pa_max)
	pm = maxi(0, pm + pm_max - ancien_pm_max)

	# La vitalité modifie les PV maximums,
	# mais ne constitue pas un soin.
	pv = clampi(pv, 0, pv_max)
	
	
func ajouter_modificateur(
	type: Caracteristiques.Type,
	variation: int,
	duree: int
) -> bool:
	if pv <= 0 or variation == 0 or duree <= 0:
		return false

	var modificateur := ModificateurCaracteristique.new(
		type,
		variation,
		duree
	)

	modificateurs_caracteristiques.append(modificateur)

	actualiser_caracteristiques()

	return true	


func diminuer_duree_modificateurs() -> void:
	var modification := false

	for i in range(
		modificateurs_caracteristiques.size() - 1,
		-1,
		-1
	):
		var modificateur := modificateurs_caracteristiques[i]

		modificateur.tours_restants -= 1

		if modificateur.tours_restants <= 0:
			modificateurs_caracteristiques.remove_at(i)
			modification = true

	if modification:
		actualiser_caracteristiques()
