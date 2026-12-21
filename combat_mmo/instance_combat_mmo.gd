class_name InstanceCombatMMO
extends RefCounted
# Instance exclusivement serveur. Aucun noeud graphique ni timer individuel.
const CODEC := preload("res://combat_mmo/codec_combat.gd")
const PREPARATION_MS := 30000
const TOUR_MS := 60000
const PAUSE_ACTION_MS := 350
var id: int
var carte: Carte = CatalogueArena.CARTE
var joueurs: Dictionary = {}
var entites: Dictionary = {}
var references: Dictionary = {}
var niveaux: Dictionary = {}
var teintes := {}
var ids: Dictionary = {}
var etat: EtatCombat
var echeance := 0
var debut := -1
var fin := -1
var prochaine_action := 0
var actions_ia := 0
var revision := 0
var coups: Array = []
var chemin: Array[Vector2i] = []
var acteur_marche := 0
var lancement := {}

func initialiser(membres: Dictionary, maintenant: int) -> bool:
	var compte := [0,0]
	var participants: Array[Entite] = []
	for cle in membres:
		var fiche: Dictionary = membres[cle]
		var equipe: int = fiche.equipe
		var definition := CatalogueArena.classe(fiche.classe)
		var places := carte.cases_de("A" if equipe == 0 else "B")
		places.sort_custom(func(a,b):
			var da := absi(a.y-10)*2 + int(a.y>10 if equipe==0 else a.y<10)
			var db := absi(b.y-10)*2 + int(b.y>10 if equipe==0 else b.y<10)
			return da<db)
		var cellule := places[compte[equipe]]
		compte[equipe] += 1
		var e := definition.creer_entite(cellule,equipe)
		e.nom = fiche.nom
		e.sorts = CatalogueArena.sorts(fiche.classe,fiche.communs)
		if cle < 0:
			e.ia = IaAggressive.new()
		else:
			joueurs[cle] = true
		entites[cle] = e
		references[cle] = fiche.classe
		niveaux[cle] = 1
		teintes[cle] = fiche.get("teinte",Color.WHITE)
		ids[e] = cle
		participants.append(e)
	etat = EtatCombat.new(Grille.new(carte),participants)
	if not etat.initialiser_placement(carte):
		return false
	for e in participants:
		if e.ia != null:
			etat.definir_pret(e,true)
	etat.coups_infliges.connect(_memoriser_coups)
	echeance = maintenant + PREPARATION_MS
	return true

func retirer(id_joueur: int, maintenant: int) -> void:
	if not entites.has(id_joueur) or etat.phase == EtatCombat.Phase.TERMINE:
		return
	var e: Entite = entites[id_joueur]
	var actif := etat.entite_active()
	e.pv = 0
	if etat.phase == EtatCombat.Phase.PLACEMENT:
		etat.phase = EtatCombat.Phase.COMBAT
	etat.retirer_entites_mortes()
	if etat.phase == EtatCombat.Phase.COMBAT and actif == e:
		etat.preparer_tour_actif()
	_apres_action(actif,maintenant)

func _memoriser_coups(liste: Array[Coup]) -> void:
	for coup in liste:
		var d := CODEC.lire(coup, CODEC.COUP)
		d["cible"] = ids.get(coup.cible, 0)
		coups.append(d)


func demarrer(maintenant: int, forcer: bool = false) -> bool:
	if joueurs.is_empty() or not etat.demarrer_combat(forcer):
		return false
	debut = maintenant
	echeance = maintenant + TOUR_MS
	prochaine_action = maintenant + 700
	actions_ia = 0
	etat.preparer_tour_actif()
	_apres_action(etat.entite_active(), maintenant)
	return true


func action(id_joueur: int, type: String, cellule: Vector2i, index_sort: int,
		maintenant: int) -> bool:
	if not joueurs.has(id_joueur):
		return false
	var e: Entite = entites[id_joueur]
	if etat.phase == EtatCombat.Phase.PLACEMENT:
		if maintenant >= echeance:
			return false
		match type:
			"placement":
				return etat.placer_entite(e, cellule)
			"pret":
				if not etat.definir_pret(e, not etat.est_pret(e)):
					return false
				demarrer(maintenant)
				return true
		return false
	if etat.phase != EtatCombat.Phase.COMBAT or e != etat.entite_active() \
			or maintenant >= echeance or maintenant < prochaine_action:
		return false
	match type:
		"deplacer":
			if not _deplacer(cellule, maintenant):
				return false
		"sort":
			if index_sort < 0 or index_sort >= e.sorts.size() \
					or not etat.lancer_sort(e.sorts[index_sort], cellule):
				return false
			lancement = {"acteur": id_joueur,"sort":index_sort,"cellule":cellule}
			prochaine_action = maintenant + PAUSE_ACTION_MS
		"tour":
			etat.fin_de_tour()
		_:
			return false
	_apres_action(e, maintenant)
	return true


func _deplacer(cellule: Vector2i, maintenant: int) -> bool:
	var actif := etat.entite_active()
	var trajet := etat.deplacer(cellule)
	if trajet.size() < 2:
		return false
	chemin = trajet
	acteur_marche = ids[actif]
	prochaine_action = maintenant + (trajet.size() - 1) * 250
	return true


func _apres_action(ancien: Entite, maintenant: int) -> void:
	if etat.phase == EtatCombat.Phase.TERMINE:
		if fin < 0:
			fin = maintenant
	elif ancien != etat.entite_active():
		echeance = maintenant + TOUR_MS
		prochaine_action = maxi(prochaine_action, maintenant + 500)
		actions_ia = 0


func actualiser(maintenant: int) -> bool:
	if etat.phase == EtatCombat.Phase.PLACEMENT:
		return maintenant >= echeance and demarrer(maintenant, true)
	if etat.phase != EtatCombat.Phase.COMBAT:
		return false
	var actif := etat.entite_active()
	if actif == null:
		return false
	if maintenant >= echeance:
		etat.fin_de_tour()
		echeance = maintenant + TOUR_MS
		actions_ia = 0
		_apres_action(actif, maintenant)
		return true
	if actif.ia == null or maintenant < prochaine_action:
		return false
	var a: Dictionary = actif.ia.prochaine_action(etat) if actions_ia < 20 else {"type": "passer"}
	actions_ia += 1
	prochaine_action = maintenant + 650
	match a["type"]:
		"deplacer":
			if not _deplacer(a["cellule"], maintenant):
				etat.fin_de_tour()
		"sort":
			if not etat.lancer_sort(a["sort"], a["cellule"]):
				etat.fin_de_tour()
			else:
				lancement = {"acteur": ids[actif],"sort": actif.sorts.find(a["sort"]),"cellule":a["cellule"]}
		_:
			etat.fin_de_tour()
	_apres_action(actif, maintenant)
	return true


func instantane(maintenant: int) -> Dictionary:
	revision += 1
	var participants := []
	var ordre := []
	var prets := []
	for cle in entites:
		var fiche := CODEC.encoder(entites[cle], cle, references[cle], niveaux[cle])
		var noms := []
		for sort in entites[cle].sorts:
			noms.append(sort.identifiant)
		fiche["sorts"] = noms
		fiche["teinte"] = teintes[cle]
		participants.append(fiche)
	for e in etat.entites:
		ordre.append(ids[e])
		if etat.est_pret(e):
			prets.append(ids[e])
	var zones := []
	for z in etat.zones_persistantes:
		if z.visibilite == ZonePersistante.Visibilite.TOUS or z.type == ZonePersistante.Type.GLYPHE:
			var d := CODEC.lire(z, CODEC.ZONE)
			d["lanceur"] = ids[z.lanceur]
			zones.append(d)
	var resultat := {"id": id, "revision": revision, "carte": carte.nom,
		"participants": participants, "ordre": ordre, "prets": prets, "zones": zones,
		"phase": etat.phase, "index_tour": etat.index_tour, "numero_tour": etat.numero_tour,
		"restant_ms": maxi(0, echeance - maintenant), "coups": coups.duplicate(true),
		"action_ms": maxi(0, prochaine_action - maintenant),
		"chemin": chemin.duplicate(), "acteur_marche": acteur_marche, "lancement": lancement.duplicate(),
		"duree_combat": 0.0 if debut < 0 else float((fin if fin >= 0 else maintenant) - debut) / 1000.0}
	coups.clear()
	lancement.clear()
	chemin.clear()
	acteur_marche = 0
	return resultat
