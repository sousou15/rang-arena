class_name SceneCombatMMO
extends SceneCombat
# La scène du combat classique sert à rendre une copie de l'état serveur.
# Aucune simulation IA, aucun lancer de sort ni minuterie locale décisoire.
const CODEC := preload("res://combat_mmo/codec_combat.gd")
const CONTROLEUR := preload("res://combat_mmo/controleur_combat_mmo.gd")

var id_combat := 0
var id_local := 0
var dernier_instantane := {}
var revision := 0
var entites_reseau := {}
var definitions_monstres := {}
var echeance_locale := 0
var action_locale := 0
var duree_reseau := 0.0
var tween_marche: Tween
var outils
var info: Label
var fin_info := 0
var connexion_perdue := false
## Entités dont le joueur est déconnecté (marquées dans la frise).
var deconnectes := {}


func configurer(p_carte: Carte, donnees: Dictionary, joueur: int) -> void:
	carte = p_carte
	id_combat = donnees["id"]
	id_local = joueur
	dernier_instantane = donnees


func _ready():
	controleur.free()
	controleur = CONTROLEUR.new()
	super._ready()
	if etat == null:
		return
	camera.make_current()
	Preferences.contexte("combat")
	# Aucun abandon volontaire : une fois le placement commencé, on ne quitte
	# le combat qu'à sa fin (écran de résultats).
	info = Label.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_theme_color_override("font_color", Color("#ffdaba"))
	info.add_theme_color_override("font_shadow_color", Color.BLACK)
	info.add_theme_constant_override("shadow_offset_x", 1)
	info.add_theme_constant_override("shadow_offset_y", 2)
	$CanvasLayer.add_child(info)
	info.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 18)
	info.offset_top = -95
	info.offset_bottom = -68
	info.position = Vector2(740,780)
	outils = preload("res://ui/combat/outils.gd").new()
	add_child(outils)
	outils.recevoir(dernier_instantane)
	rafraichir()


## Le bandeau de reconnexion du menu informe le joueur ; ici on bloque
## seulement l'envoi d'actions jusqu'au prochain instantané.
func signaler_deconnexion() -> void:
	connexion_perdue = true
	if outils:
		outils.chat.oublier_messages()


## Mise à jour légère de la présence des joueurs (sans instantané complet).
func appliquer_presence(d: Dictionary) -> void:
	if d.get("id") != id_combat or etat == null:
		return
	outils.recevoir(d)
	_lire_absents(d.get("absents", []))
	rafraichir()


func _lire_absents(absents: Array) -> void:
	deconnectes.clear()
	for id in absents:
		var e: Entite = entites_reseau.get(id)
		if e != null:
			deconnectes[e] = true


func afficher_refus(message: String) -> void:
	if info != null:
		info.text = message
		fin_info = Time.get_ticks_msec() + 1800


func initialiser_combat() -> bool:
	grille = Grille.new(carte)
	if not _lire_participants(dernier_instantane):
		return false
	joueur_local = entites_reseau.get(id_local)
	if joueur_local == null:
		return false
	sorts_joueur = joueur_local.sorts
	var participants: Array[Entite] = []
	participants.assign(entites_reseau.values())
	etat = EtatCombat.new(grille, participants)
	etat.cases_placement = {0: carte.cases_de("A"), 1: carte.cases_de("B")}
	_lire_etat(dernier_instantane)
	return true


func _lire_participants(d: Dictionary) -> bool:
	for fiche: Dictionary in d["participants"]:
		var id: int = fiche["id"]
		if not entites_reseau.has(id):
			# Une invocation arrive avec le chemin de sa fiche de créature.
			var invocation := str(fiche["reference"]).begins_with("res://")
			var definition: DefinitionCombattant = (load(fiche["reference"]) as DefinitionCombattant) if invocation \
				else CatalogueArena.classe(fiche["reference"])
			if definition == null:
				push_error("Définition combat inconnue : " + fiche["reference"])
				return false
			var e := definition.creer_entite(fiche["cellule"], fiche["equipe"])
			if not invocation:
				e.sorts = CatalogueArena.sorts(fiche.reference, fiche.sorts.slice(6))
			entites_reseau[id] = e
			definitions_participants[e] = definition
			portraits[e] = definition.portrait
			var vue := definition.creer_vue()
			if vue == null:
				vue = EntiteVue.new()
			if fiche.pv <= 0:
				vue.free()
				CODEC.appliquer(e, fiche)
				continue
			noeuds[e] = vue
			vue.palette = fiche.get("couleurs",{}).duplicate()
			if not vue.palette.has("color_1"):
				vue.palette.color_1 = fiche.get("teinte",Color.WHITE)
			vue.teinter(fiche.get("teinte",Color.WHITE))
			if not vue.classe_fx.is_empty():
				vue.regarder(Vector2i.RIGHT if e.equipe == 0 else Vector2i.LEFT)
		CODEC.appliquer(entites_reseau[id], fiche)
		if int(fiche.get("invocateur", 0)) != 0:
			entites_reseau[id].invocateur = entites_reseau.get(fiche["invocateur"])
	return true


func _lire_etat(d: Dictionary) -> void:
	var presents := {}
	for fiche in d["participants"]:
		presents[fiche["id"]] = true
	for id in entites_reseau.keys():
		if not presents.has(id):
			var e: Entite = entites_reseau[id]
			entites_reseau.erase(id)
			definitions_participants.erase(e)
			portraits.erase(e)
	etat.participants.assign(entites_reseau.values())
	etat.entites.clear()
	for id in d["ordre"]:
		etat.entites.append(entites_reseau[id])
	etat.phase = d["phase"]
	etat.index_tour = d["index_tour"]
	etat.numero_tour = d["numero_tour"]
	etat.prets.clear()
	for id in d["prets"]:
		etat.prets[entites_reseau[id]] = true
	etat.zones_persistantes.clear()
	for ligne: Dictionary in d["zones"]:
		var z := ZonePersistante.new()
		for cle in CODEC.ZONE:
			if cle == "cellules":
				z.cellules.assign(ligne[cle])
			else:
				z.set(cle, ligne[cle])
		for cle in CODEC.ZONE_TRACE:
			if ligne.has(cle):
				z.set(cle, ligne[cle])
		z.lanceur = entites_reseau[ligne["lanceur"]]
		etat.zones_persistantes.append(z)
	etat.mettre_a_jour_obstacles()
	_lire_absents(d.get("absents", []))
	revision = d["revision"]
	echeance_locale = Time.get_ticks_msec() + int(d["restant_ms"])
	duree_reseau = d["duree_combat"]
	action_locale = Time.get_ticks_msec() + int(d.get("action_ms", 0))


# La simulation est mise à jour immédiatement. La file ne contient que les
# actions à représenter, avec les cellules d'avant l'instantané du serveur.
const Effet = preload("res://rang_fx/sort_combat.gd")
const Glace = preload("res://personnages/syro/vfx/glace/glace.gd")
const GlaceCreatures = preload("res://personnages/syro/vfx/glace/creatures.gd")
const Sable = preload("res://personnages/mili/vfx/sable/sable.gd")
const CREATURES = ["decongele", "bonhomme", "grelottant"]
const CatalogueFX = preload("res://rang_fx/repere.gd")
var file_fx: Array[Dictionary] = []
var maintien := {}
var fin_differee := false
var pas_attendus := {}

func _preparer_fx(lancement: Dictionary, coups: Array[Coup], avant: Dictionary) -> bool:
	if lancement.is_empty():
		return false
	var acteur: Entite = entites_reseau.get(lancement.acteur)
	if not noeuds.has(acteur) or lancement.sort < 0 or lancement.sort >= acteur.sorts.size():
		return false
	var sort: Sort = acteur.sorts[lancement.sort]
	var id := sort.identifiant
	if not CatalogueFX.CATALOGUE.data.has(id):
		return false
	var d: Dictionary = CatalogueFX.CATALOGUE.data[id]
	var vue: EntiteVue = noeuds[acteur]
	if not vue.rig and d.classe != "commun":
		return false
	var vise: Entite
	var morts: Array[Entite] = []
	var mouvements := {}
	var departs := {}
	for e in avant:
		if avant[e] == lancement.cellule:
			vise = e
		if e not in etat.entites and not maintien.has(e):
			maintien[e] = true
			morts.append(e)
		elif e.cellule != avant[e] and noeuds.has(e):
			mouvements[e] = e.cellule
			departs[e] = grille.cellule_vers_position(avant[e])
	# Mirage mortel : la victime a bien changé de place avant de tomber.
	if id == "mirage" and vise in morts and mouvements.has(acteur):
		vise.cellule = avant[acteur]
		mouvements[vise] = vise.cellule
		departs[vise] = grille.cellule_vers_position(avant[vise])
	# Syro : sa créature reste cachée jusqu'à ce que la glace la libère.
	var arrivee: EntiteVue
	if d.classe == "syro":
		for e in noeuds:
			if not avant.has(e) and e.invocateur == acteur and e.cellule == lancement.cellule:
				arrivee = noeuds[e]
				arrivee.hide()
	file_fx.append({"acteur":acteur, "sort":sort, "fiche":d, "vise":vise,
		"origine":avant.get(acteur,acteur.cellule), "case":lancement.cellule,
		"morts":morts, "mouvements":mouvements, "departs":departs, "coups":coups, "arrivee":arrivee, "temps":0.0,
		"demarre":false, "frappe":false, "cadence":1.0})
	return true

func _lancer_visuel(a: Dictionary) -> void:
	var v: EntiteVue = noeuds.get(a.acteur)
	if not is_instance_valid(v):
		return
	var d: Dictionary = a.fiche
	var s: Sort = a.sort
	v.regarder(a.case-a.origine)
	# Accélérer les longues incantations sans changer la cadence du serveur.
	var cadence: float = d.get("cadence",clampf(float(d.impact)/15.0,1.15,2.4))
	if file_fx.size()>1:
		cadence *= 1.25
	a.cadence = cadence
	if v.rig and v.lecteur.has_animation(d.clip):
		if v.lecteur.current_animation == d.clip:
			v.lecteur.stop(true)
		v.lecteur.play(d.clip,0.065,cadence)
		v.lecteur.advance(0.0)
		v.rig.actualiser()
		v.action_jusqua = Time.get_ticks_msec()+int(v.lecteur.current_animation_length*1000/cadence)
	else:
		v.lancer_sort(s.animation_lanceur,s.duree_visuelle)
	son(s.son_lancement,v.position)
	# Les VFX provisoires ne servent qu'aux classes sans shader propre.
	if not Effet.PROPRES.has(d.classe):
		fx(s.effet_lancement,v.position)
	# Syro et ses créatures : vraie glace 3D.
	var effet: Node = Glace.new() if d.classe == "syro" else Sable.new() if d.classe == "mili" else GlaceCreatures.new() if d.classe in CREATURES else Effet.new()
	if d.classe == "syro":
		effet.creature = a.arrivee
	# Mili : le sable suit le vrai trajet et les vraies cases, reçus du serveur.
	if d.classe == "mili":
		effet.trajets = _trajets(a)
		effet.porteur = a.acteur
		for c in etat.cellules_zone(s, a.origine, a.case):
			effet.cases.append(grille.cellule_vers_position(c))
	add_child(effet)
	effet.installer(camera,v,noeuds.get(a.vise),grille.cellule_vers_position(a.case),
		grille.cellule_vers_position(a.origine),s.identifiant,d,cadence)
	a.effet = effet
	a.demarre = true

## [vue, départ, arrivée] de chaque combattant déplacé par ce lancer.
func _trajets(a: Dictionary) -> Array:
	var liste := []
	for e in a.mouvements:
		if noeuds.has(e):
			liste.append([noeuds[e], a.departs[e], grille.cellule_vers_position(a.mouvements[e])])
	return liste


func _impact_visuel(a: Dictionary, secondaire: bool) -> void:
	var s: Sort = a.sort
	var pos := grille.cellule_vers_position(a.case)
	if not secondaire:
		son(s.son_impact,pos)
		if not Effet.PROPRES.has(a.fiche.classe):
			fx(s.effet_impact,pos)
		if is_instance_valid(a.arrivee) and not a.has("effet"):
			a.arrivee.show() # l'effet n'a pas pu se lancer : jamais de créature invisible
		if s.identifiant == "chef_d_oeuvre":
			vue_zones.eclater(a.acteur)
		for e in a.mouvements:
			if not noeuds.has(e) or e.cellule != a.mouvements[e]:
				continue
			var v: EntiteVue = noeuds[e]
			var but := grille.cellule_vers_position(e.cellule)
			if s.identifiant in ["pas","ruee","en_roue_libre","faux_raccord","mirage","pas_des_dunes"]:
				v.position = but
			else:
				v.glisser(but)
	var visibles: Array[Coup] = []
	for coup: Coup in a.coups:
		var suite := coup.soin and s.identifiant in ["jugement","ponction","onde"]
		if suite == secondaire:
			visibles.append(coup)
	affichage_coups.afficher(visibles)
	_reactions(visibles,s.animation_cible,a.acteur)
	if not secondaire:
		for e in a.morts:
			maintien.erase(e)
		_retirer_morts()

func _retirer_morts() -> void:
	var presents: Array[Entite] = etat.entites.duplicate()
	for e in maintien:
		presents.append(e)
	animations.retirer_morts(presents)

## Un glyphe apparaît quand le pinceau touche le sol, pas à l'arrivée de l'instantané.
func _retenir_glyphes() -> void:
	vue_zones.retenu = file_fx.any(func(a): return not a.frappe and a.fiche.classe == "kinnik")

func _avancer_fx(delta: float) -> void:
	_retenir_glyphes()
	if file_fx.is_empty():
		return
	var a: Dictionary = file_fx.front()
	if not a.demarre:
		_lancer_visuel(a)
		if a.demarre:
			return
	var d: Dictionary = a.fiche
	a.temps += delta*a.cadence
	var image: float = a.temps*30.0
	# La case finale vient exclusivement de l’instantané du serveur.
	if a.sort.identifiant in ["ruee","en_roue_libre","pas_des_dunes"] and a.mouvements.has(a.acteur) and noeuds.has(a.acteur):
		var vue: EntiteVue = noeuds[a.acteur]
		var debut := grille.cellule_vers_position(a.origine)
		var fin_ruee := grille.cellule_vers_position(a.mouvements[a.acteur])
		vue.position = debut.lerp(fin_ruee,smoothstep(float(d.depart) if a.sort.identifiant in ["en_roue_libre","pas_des_dunes"] else 0.0,d.impact,image))
	if not a.frappe and image >= d.impact:
		a.frappe = true
		_impact_visuel(a,false)
	var fin: float = d.get("secondaire",d.get("retour",d.get("impact_2",d.impact)))
	if image < fin:
		return
	_impact_visuel(a,true)
	file_fx.pop_front()
	if file_fx.is_empty() and not pas_attendus.is_empty():
		var marche: Entite = pas_attendus.entite
		if marche in etat.entites and noeuds.has(marche):
			_marcher(marche,pas_attendus.trajet)
		pas_attendus.clear()
	if file_fx.is_empty() and fin_differee:
		fin_differee = false
		afficher_resultats_combat()

func appliquer_instantane(d: Dictionary) -> void:
	if d["id"] != id_combat or d["revision"] <= revision or etat == null:
		return
	pas_attendus.clear()
	if tween_marche != null and tween_marche.is_valid():
		tween_marche.kill()
	animations.en_mouvement = false
	var avant := {}
	for e in etat.entites:
		avant[e] = e.cellule
		grille.bloquer(e.cellule, false)
	if not _lire_participants(d):
		return
	_lire_etat(d)
	dernier_instantane = d
	outils.recevoir(d)
	if is_instance_valid(get_node_or_null("Fiche")):
		get_node("Fiche").free()
		if etat.phase != EtatCombat.Phase.TERMINE and definitions_participants.has(joueur_local):
			preload("res://ui/rang/fiche.gd").ouvrir(self,joueur_local,definitions_participants[joueur_local])
	var liste: Array[Coup] = []
	for ligne: Dictionary in d["coups"]:
		var e: Entite = entites_reseau.get(ligne["cible"])
		if e != null:
			var coup := Coup.new(e, ligne["valeur"], ligne["couleur"])
			CODEC.ecrire(coup, ligne, CODEC.COUP)
			liste.append(coup)
	var anime := _preparer_fx(d.get("lancement",{}),liste,avant)
	_retenir_glyphes()
	if not anime and not liste.is_empty():
		affichage_coups.afficher(liste)
	
	var marche: Entite = entites_reseau.get(d["acteur_marche"])
	for e in etat.entites:
		if not noeuds.has(e):
			continue
		var vue: EntiteVue = noeuds[e]
		if not vue.is_inside_tree():
			add_child(vue, true)
			socles.ajouter(e)
		if e != marche or d["chemin"].size() < 2:
			if file_fx.any(func(a):return not a.frappe and a.mouvements.get(e) == e.cellule):
				continue
			if not avant.has(e) or avant[e]!=e.cellule:
				vue.arreter_glissade()
			if not vue.en_glissade():
				animations.placer(e)
	if marche != null and noeuds.has(marche) and d["chemin"].size() >= 2:
		if file_fx.is_empty():
			_marcher(marche,d["chemin"])
		else:
			pas_attendus = {"entite":marche, "trajet":d["chemin"]}
	if not tour_du_joueur():
		controleur.sort_selectionne = null
	rafraichir()
	if not anime:
		_presenter(d.get("lancement",{}),liste)
	_retirer_morts()


func _marcher(marche: Entite,trajet: Array) -> void:
	var vue: EntiteVue = noeuds[marche]
	vue.arreter_glissade()
	vue.position = grille.cellule_vers_position(trajet[0])
	animations.en_mouvement = true
	Preferences.jouer(Preferences.BANQUE.deplacement)
	vue.jouer_marche()
	tween_marche = vue.create_tween().set_trans(Tween.TRANS_LINEAR)
	for i in range(1, trajet.size()):
		tween_marche.tween_callback(vue.regarder.bind(trajet[i] - trajet[i - 1]))
		tween_marche.tween_property(vue, "position", grille.cellule_vers_position(trajet[i]), 0.25)
	tween_marche.tween_callback(_fin_marche.bind(marche))

func _fin_marche(e: Entite) -> void:
	animations.en_mouvement = false
	animations.placer(e)
	animations.actualiser_repos()
	controleur.actualiser_survol(true)


func _process(delta):
	if etat == null:
		return
	_avancer_fx(delta)
	socles.suivre(noeuds)
	marqueurs_prets.actualiser(etat, camera, noeuds, delta)
	var restant := maxf(0.0, float(echeance_locale - Time.get_ticks_msec()) / 1000.0)
	if etat.phase == EtatCombat.Phase.PLACEMENT:
		bouton_fin_tour.mettre_a_jour_placement(restant, 30.0, etat.est_pret(joueur_local))
	elif etat.phase == EtatCombat.Phase.COMBAT and etat.entite_active() != null:
		bouton_fin_tour.mettre_a_jour(restant, DUREE_TOUR, tour_du_joueur(), etat.entite_active().nom)
	else:
		bouton_fin_tour.mettre_a_jour(0.0, DUREE_TOUR, false, "")
	if info != null and not connexion_perdue and Time.get_ticks_msec() >= fin_info:
		info.text = ""
	controleur.actualiser_survol()


func envoyer_action(type: String, cellule := Vector2i.ZERO, index := -1) -> void:
	if connexion_perdue or (etat.phase == EtatCombat.Phase.COMBAT and Time.get_ticks_msec() < action_locale):
		return
	Reseau.envoyer_action_combat(id_combat, type, cellule, index)


func deplacer_entite_active(destination: Vector2i) -> void:
	if tour_du_joueur() and not animations.en_mouvement:
		envoyer_action("deplacer", destination)


func _on_fin_de_tour():
	if etat.phase == EtatCombat.Phase.PLACEMENT:
		envoyer_action("pret")
	elif tour_du_joueur() and not animations.en_mouvement:
		envoyer_action("tour")


func demarrer_combat(_forcer: bool = false) -> void:
	pass


func jouer_tours_ia() -> void:
	pass


func actualiser_apres_action() -> void:
	pass


func afficher_resultats_combat() -> void:
	if not file_fx.is_empty():
		fin_differee = true
		return
	if is_instance_valid(resultats_combat):
		return
	var gagnant := -1 if etat.entites.is_empty() else etat.entites[0].equipe
	for e in etat.entites:
		if noeuds.has(e) and e.equipe == gagnant:
			noeuds[e].jouer_action(noeuds[e].anim_victoire,2.0)
		elif noeuds.has(e) and noeuds[e].rig:
			noeuds[e].jouer_action("defeat",2.0)
	var gagne := gagnant==joueur_local.equipe
	Preferences.contexte("victoire" if gagne else "defaite")
	var bilan := preload("res://ui/commun/bilan.gd").new()
	resultats_combat = bilan
	add_child(bilan)
	# Le bilan ne montre que les participants, pas les invocations.
	var participants_bilan := entites_reseau.values().filter(func(e): return e.invocateur == null)
	bilan.afficher(carte.nom,etat.numero_tour,int(duree_reseau),gagnant,joueur_local,
		participants_bilan,definitions_participants,func(): Reseau.envoyer("retour"))

func rafraichir():
	timeline.deconnectes = deconnectes
	super.rafraichir()
	compteur_tours.hide()

## Uniquement depuis l'écran de résultats : le serveur refuse pendant le combat.
func terminer_combat() -> void:
	Reseau.envoyer("quitter")

func _presenter(lancement: Dictionary,coups: Array[Coup]) -> void:
	if not lancement.is_empty():
		var e: Entite = entites_reseau.get(lancement.acteur)
		if e != null and noeuds.has(e):
			var sort: Sort = e.sorts[lancement.sort]
			var v: EntiteVue = noeuds[e]
			v.regarder(lancement.cellule-e.cellule)
			v.lancer_sort(sort.animation_lanceur,sort.duree_visuelle)
			son(sort.son_lancement,v.position)
			var pos := grille.cellule_vers_position(lancement.cellule)
			fx(sort.effet_lancement,v.position)
			fx(sort.effet_impact,pos)
			son(sort.son_impact,pos)
			if sort.projectile != null:
				var projectile := sort.projectile.instantiate()
				if projectile is Node3D:
					add_child(projectile)
					projectile.position = v.position + Vector3.UP
					var t := create_tween()
					t.tween_property(projectile,"position",pos+Vector3.UP*0.5,maxf(0.1,sort.duree_visuelle))
					t.tween_callback(projectile.queue_free)
				else:
					projectile.free()
	var animation_cible := ""
	if not lancement.is_empty() and entites_reseau.has(lancement.acteur):
		animation_cible = entites_reseau[lancement.acteur].sorts[lancement.sort].animation_cible
	_reactions(coups,animation_cible,null)

func _reactions(coups: Array[Coup], animation_cible: String, lanceur: Entite) -> void:
	for c in coups:
		if c.soin and c.cible != lanceur and noeuds.has(c.cible):
			var allie: EntiteVue = noeuds[c.cible]
			if allie.rig and allie.lecteur.has_animation("heal") and not animations.en_mouvement:
				allie.jouer_action("heal",0.6)
		if noeuds.has(c.cible) and c.nature == Coup.Nature.PV and not c.soin and c.valeur > 0 and not c.gain:
			var v: EntiteVue = noeuds[c.cible]
			v.jouer_action(animation_cible if not animation_cible.is_empty() else v.anim_degats,0.35)
			son(v.son_degats if v.son_degats else Preferences.BANQUE.degats,v.position)

func fx(scene_fx: PackedScene,pos: Vector3) -> void:
	if scene_fx == null:
		return
	var n := scene_fx.instantiate()
	if n is Node3D:
		add_child(n)
		n.position = pos
		get_tree().create_timer(4.0).timeout.connect(func(): if is_instance_valid(n): n.queue_free())
	else:
		n.free()

func son(stream: AudioStream,pos: Vector3) -> void:
	Preferences.jouer(stream)
