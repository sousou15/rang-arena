class_name InstanceCombatMMO
extends RefCounted
# Instance exclusivement serveur. Aucun noeud graphique ni timer individuel.
const CODEC := preload("res://combat_mmo/codec_combat.gd")
const PREPARATION_MS := 30000
const TOUR_MS := 60000
const PAUSE_ACTION_MS := 350
var id: int
## Délai avant de passer le tour d'un joueur déconnecté (fixé par le serveur).
var grace_absent_ms := 10000
var carte: Carte = CatalogueArena.CARTE
var joueurs: Dictionary = {}
var entites: Dictionary = {}
var references: Dictionary = {}
var niveaux: Dictionary = {}
var teintes := {}
var palettes := {}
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
var debut_tour := 0
## Identifiants des joueurs humains déconnectés -> instant de la déconnexion.
var absents := {}
## Instant du gel quand plus aucun humain n'est connecté, -1 sinon.
var suspendu_depuis := -1
## Identifiant durable du combat (résultat officiel), date UTC de création
## et personnage de l'API de chaque joueur (vide sans compte).
var uuid := Protocole.nouvel_uuid()
var debut_unix := Time.get_unix_time_from_system()
var personnages := {}
var prochain_message := {}
var journal := preload("res://combat_mmo/journal.gd").new()
## Identifiants réseau des invocations : négatifs et loin de ceux des bots.
const PREMIER_ID_INVOCATION := -1000000
var _prochain_id_invocation := PREMIER_ID_INVOCATION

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
			e.ia = IaTactique.new()
		else:
			joueurs[cle] = true
		entites[cle] = e
		references[cle] = fiche.classe
		niveaux[cle] = 1
		teintes[cle] = fiche.get("teinte",Color.WHITE)
		# N'envoyer que les cinq couleurs normalisées, même en mode sans compte.
		var palette := {}
		if fiche.get("couleurs") is Dictionary:
			for i in range(1,6):
				var zone := "color_%d" % i
				var valeur = fiche.couleurs.get(zone)
				if valeur is String and Color.html_is_valid(valeur):
					palette[zone] = "#" + Color.html(valeur).to_html(false)
		palettes[cle] = palette
		personnages[cle] = str(fiche.get("personnage",""))
		ids[e] = cle
		participants.append(e)
	etat = EtatCombat.new(Grille.new(carte),participants)
	if not etat.initialiser_placement(carte):
		return false
	for e in participants:
		if e.ia != null:
			etat.definir_pret(e,true)
	journal.brancher(etat, ids)
	etat.coups_infliges.connect(_memoriser_coups)
	etat.entite_invoquee.connect(_enregistrer_invocation)
	echeance = maintenant + PREPARATION_MS
	return true

## Le joueur reste dans le combat quoi qu'il arrive : seule sa présence change.
func definir_connexion(id_joueur: int, connecte: bool, maintenant: int) -> void:
	if not joueurs.has(id_joueur):
		return
	if connecte == absents.has(id_joueur):
		journal.ajout("retour" if connecte else "absence", id_joueur)
	if connecte:
		absents.erase(id_joueur)
	elif not absents.has(id_joueur):
		absents[id_joueur] = maintenant


func est_absent(id_joueur: int) -> bool:
	return absents.has(id_joueur)


func termine() -> bool:
	return etat.phase == EtatCombat.Phase.TERMINE


## Gèle les minuteries quand plus aucun humain n'est connecté.
func suspendre(maintenant: int) -> void:
	if suspendu_depuis < 0:
		suspendu_depuis = maintenant


## Reprend là où le combat s'était arrêté : les minuteries sont décalées
## de la durée du gel, jamais réinitialisées.
func reprendre(maintenant: int) -> void:
	if suspendu_depuis < 0:
		return
	var duree := maxi(0, maintenant - suspendu_depuis)
	suspendu_depuis = -1
	echeance += duree
	prochaine_action += duree
	debut_tour += duree
	if debut >= 0:
		debut += duree
	for cle in absents:
		absents[cle] += duree


## Une invocation reçoit un identifiant réseau ; elle reste dans « entites »
## (avec 0 PV une fois disparue) pour que les clients la retirent.
func _enregistrer_invocation(e: Entite) -> void:
	var cle := _prochain_id_invocation
	_prochain_id_invocation -= 1
	entites[cle] = e
	references[cle] = e.fiche_invocation
	niveaux[cle] = 1
	teintes[cle] = Color.WHITE
	palettes[cle] = {}
	ids[e] = cle
	journal.vie[e] = e.pv


func _memoriser_coups(liste: Array[Coup]) -> void:
	journal.impacts(liste)
	for coup in liste:
		var d := CODEC.lire(coup, CODEC.COUP)
		d["cible"] = ids.get(coup.cible, 0)
		coups.append(d)


func demarrer(maintenant: int, forcer: bool = false) -> bool:
	if joueurs.is_empty() or not etat.demarrer_combat(forcer):
		return false
	debut = maintenant
	debut_tour = maintenant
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
			lancement = _lancement(e, id_joueur, index_sort, cellule)
			prochaine_action = maintenant + PAUSE_ACTION_MS
		"tour":
			etat.fin_de_tour()
		_:
			return false
	_apres_action(e, maintenant)
	return true


func _lancement(e: Entite, id_acteur: int, index_sort: int, cellule: Vector2i) -> Dictionary:
	var l := {"acteur": id_acteur, "sort": index_sort, "cellule": cellule}
	if index_sort >= 0 and index_sort < e.sorts.size() and pose_zone_cachee(e.sorts[index_sort]):
		l["cache"] = true
		l["equipe"] = e.equipe
		l["origine"] = e.cellule
	return l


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
			journal.ajout("fin", 0, str(etat.entites[0].equipe if etat.entites else -1))
	elif ancien != etat.entite_active():
		debut_tour = maintenant
		echeance = maintenant + TOUR_MS
		prochaine_action = maxi(prochaine_action, maintenant + 500)
		actions_ia = 0


func actualiser(maintenant: int) -> bool:
	if suspendu_depuis >= 0:
		return false
	if etat.phase == EtatCombat.Phase.PLACEMENT:
		return maintenant >= echeance and demarrer(maintenant, true)
	if etat.phase != EtatCombat.Phase.COMBAT:
		return false
	var actif := etat.entite_active()
	if actif == null:
		return false
	if maintenant >= _echeance_effective():
		journal.ajout("auto", ids[actif])
		# Fin du temps ou joueur absent : fin de tour normale, avec poisons,
		# zones et effets de début du tour suivant.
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
				lancement = _lancement(actif, ids[actif], actif.sorts.find(a["sort"]), a["cellule"])
		_:
			etat.fin_de_tour()
	_apres_action(actif, maintenant)
	return true


func _zone_publique(z: ZonePersistante) -> bool:
	return z.visibilite == ZonePersistante.Visibilite.TOUS or (
		z.type == ZonePersistante.Type.GLYPHE and z.visibilite != ZonePersistante.Visibilite.ALLIES)


func _encoder_zone(z: ZonePersistante) -> Dictionary:
	var d := CODEC.lire(z, CODEC.ZONE)
	d.merge(CODEC.lire(z, CODEC.ZONE_TRACE))
	d["lanceur"] = ids[z.lanceur]
	return d


## Sort qui pose une zone cachée aux adversaires (piège).
static func pose_zone_cachee(sort: Sort) -> bool:
	for effet in sort.effets:
		var z := effet as EffetZonePersistante
		if z != null and z.visibilite != ZonePersistante.Visibilite.TOUS and (
				z.type == ZonePersistante.Type.PIEGE or z.visibilite == ZonePersistante.Visibilite.ALLIES):
			return true
	return false


## Instantané propre à un joueur : ajoute les zones cachées que son équipe
## voit, et masque la case d'un piège posé par l'autre équipe (le lancer
## pointe alors sur le lanceur). Aucune position cachée ne part ailleurs.
func pour_joueur(d: Dictionary, id_joueur: int) -> Dictionary:
	if not entites.has(id_joueur):
		return d
	var equipe: int = entites[id_joueur].equipe
	var copie := d.duplicate()
	var zones: Array = d.get("zones", []).duplicate()
	for z in etat.zones_persistantes:
		if not _zone_publique(z) and z.visible_pour(equipe) and ids.has(z.lanceur):
			zones.append(_encoder_zone(z))
	copie["zones"] = zones
	var l: Dictionary = d.get("lancement", {})
	if l.get("cache", false) and int(l.get("equipe", -1)) != equipe:
		var masque := l.duplicate()
		masque["cellule"] = masque.get("origine", Vector2i.ZERO)
		copie["lancement"] = masque
	return copie


## Fin effective du tour actif : l'échéance normale, ou plus tôt si le joueur
## actif est déconnecté depuis la durée de grâce.
func _echeance_effective() -> int:
	if etat.phase != EtatCombat.Phase.COMBAT:
		return echeance
	var actif := etat.entite_active()
	if actif == null:
		return echeance
	var cle: int = ids.get(actif, 0)
	if not absents.has(cle):
		return echeance
	return mini(echeance, maxi(debut_tour, int(absents[cle])) + grace_absent_ms)


## État complet du combat. Avec consommer = false, les événements en attente
## (coups, lancer, marche) restent réservés à la prochaine diffusion commune :
## sert à resynchroniser un seul joueur qui revient.
func instantane(maintenant: int, consommer := true) -> Dictionary:
	revision += 1
	journal.actualiser()
	var participants := []
	var ordre := []
	var prets := []
	for cle in entites:
		var fiche := CODEC.encoder(entites[cle], cle, references[cle], niveaux[cle])
		var noms := []
		for sort in entites[cle].sorts:
			noms.append(sort.identifiant)
		fiche["effets"] = journal.fiche(entites[cle])
		fiche["sorts"] = noms
		fiche["teinte"] = teintes[cle]
		fiche["couleurs"] = palettes[cle].duplicate()
		var e_fiche: Entite = entites[cle]
		if e_fiche.invocateur != null:
			fiche["invocateur"] = ids.get(e_fiche.invocateur, 0)
			fiche["bonus_fixe"] = e_fiche.bonus_fixe
		participants.append(fiche)
	for e in etat.entites:
		ordre.append(ids[e])
		if etat.est_pret(e):
			prets.append(ids[e])
	# Zones visibles par tous ; les pièges cachés sont ajoutés par
	# pour_joueur(), seulement pour l'équipe qui peut les voir.
	var zones := []
	for z in etat.zones_persistantes:
		if _zone_publique(z):
			zones.append(_encoder_zone(z))
	var reference := suspendu_depuis if suspendu_depuis >= 0 else maintenant
	var resultat := {"id": id, "revision": revision, "carte": carte.nom,
		"participants": participants, "ordre": ordre, "prets": prets, "zones": zones,
		"phase": etat.phase, "index_tour": etat.index_tour, "numero_tour": etat.numero_tour,
		"restant_ms": maxi(0, _echeance_effective() - reference),
		"duree_tour_ms": TOUR_MS, "duree_placement_ms": PREPARATION_MS,
		"absents": absents.keys(), "suspendu": suspendu_depuis >= 0,
		"coups": [], "action_ms": maxi(0, prochaine_action - reference),
		"chemin": [], "acteur_marche": 0, "lancement": {},
		"duree_combat": 0.0 if debut < 0 else float((fin if fin >= 0 else reference) - debut) / 1000.0}
	resultat["journal"] = journal.diffusion() if consommer else ([] if termine() else journal.lignes.duplicate())
	if not consommer:
		return resultat
	resultat["coups"] = coups.duplicate(true)
	resultat["chemin"] = chemin.duplicate()
	resultat["acteur_marche"] = acteur_marche
	resultat["lancement"] = lancement.duplicate()
	coups.clear()
	lancement.clear()
	chemin.clear()
	acteur_marche = 0
	return resultat
