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
var bouton_quitter: Button
var confirmation: ConfirmationDialog
var info: Label
var fin_info := 0
var connexion_perdue := false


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
	bouton_quitter = Button.new()
	bouton_quitter.text = "Abandonner"
	bouton_quitter.custom_minimum_size = Vector2(128, 40)
	bouton_quitter.size = bouton_quitter.custom_minimum_size
	bouton_quitter.pressed.connect(_confirmer_sortie)
	$CanvasLayer.add_child(bouton_quitter)
	bouton_quitter.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_KEEP_SIZE, 18)
	confirmation = ConfirmationDialog.new()
	confirmation.title = "Quitter le combat"
	confirmation.confirmed.connect(terminer_combat)
	add_child(confirmation)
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
	rafraichir()


func _confirmer_sortie() -> void:
	confirmation.dialog_text = "Quitter la préparation ?" if etat.phase == EtatCombat.Phase.PLACEMENT \
		else "Abandonner ce combat et retourner au menu ?"
	confirmation.popup_centered()


func signaler_deconnexion() -> void:
	connexion_perdue = true
	if info != null:
		info.text = "Serveur déconnecté. Relance le client."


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
			var definition := CatalogueArena.classe(fiche["reference"])
			if definition == null:
				push_error("Définition combat inconnue : " + fiche["reference"])
				return false
			var e := definition.creer_entite(fiche["cellule"], fiche["equipe"])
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
			vue.teinter(fiche.get("teinte",Color.WHITE))
		CODEC.appliquer(entites_reseau[id], fiche)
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
		z.lanceur = entites_reseau[ligne["lanceur"]]
		etat.zones_persistantes.append(z)
	etat.mettre_a_jour_obstacles()
	revision = d["revision"]
	echeance_locale = Time.get_ticks_msec() + int(d["restant_ms"])
	duree_reseau = d["duree_combat"]
	action_locale = Time.get_ticks_msec() + int(d.get("action_ms", 0))


func appliquer_instantane(d: Dictionary) -> void:
	if d["id"] != id_combat or d["revision"] <= revision or etat == null:
		return
	if tween_marche != null and tween_marche.is_valid():
		tween_marche.kill()
	animations.en_mouvement = false
	for e in etat.entites:
		grille.bloquer(e.cellule, false)
	if not _lire_participants(d):
		return
	_lire_etat(d)
	var liste: Array[Coup] = []
	for ligne: Dictionary in d["coups"]:
		var e: Entite = entites_reseau.get(ligne["cible"])
		if e != null:
			var coup := Coup.new(e, ligne["valeur"], ligne["couleur"])
			CODEC.ecrire(coup, ligne, CODEC.COUP)
			liste.append(coup)
	if not liste.is_empty():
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
			animations.placer(e)
	if marche != null and noeuds.has(marche) and d["chemin"].size() >= 2:
		var vue: EntiteVue = noeuds[marche]
		var trajet: Array = d["chemin"]
		vue.position = grille.cellule_vers_position(trajet[0])
		animations.en_mouvement = true
		vue.jouer_marche()
		tween_marche = vue.create_tween().set_trans(Tween.TRANS_LINEAR)
		for i in range(1, trajet.size()):
			tween_marche.tween_callback(vue.regarder.bind(trajet[i] - trajet[i - 1]))
			tween_marche.tween_property(vue, "position", grille.cellule_vers_position(trajet[i]), 0.25)
		tween_marche.tween_callback(_fin_marche.bind(marche))
	if not tour_du_joueur():
		controleur.sort_selectionne = null
	rafraichir()
	_presenter(d.get("lancement",{}),liste)
	animations.retirer_morts(etat.entites)


func _fin_marche(e: Entite) -> void:
	animations.en_mouvement = false
	animations.placer(e)
	animations.actualiser_repos()
	controleur.actualiser_survol(true)


func _process(delta):
	if etat == null:
		return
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
	if is_instance_valid(resultats_combat):
		return
	if is_instance_valid(bouton_quitter):
		bouton_quitter.hide()
	var gagnant := -1 if etat.entites.is_empty() else etat.entites[0].equipe
	for e in etat.entites:
		if noeuds.has(e) and e.equipe == gagnant:
			noeuds[e].jouer_action(noeuds[e].anim_victoire,2.0)
	resultats_combat = CanvasLayer.new()
	resultats_combat.layer = 10
	add_child(resultats_combat)
	var fond := ColorRect.new()
	fond.color = Color(0.09,0.04,0.13,0.85)
	resultats_combat.add_child(fond)
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centre := CenterContainer.new()
	fond.add_child(centre)
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation",24)
	centre.add_child(v)
	var titre := Label.new()
	titre.text = "Victoire" if gagnant == joueur_local.equipe else ("Match nul" if gagnant == -1 else "Défaite")
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.add_theme_font_size_override("font_size",64)
	titre.add_theme_color_override("font_color",Color("#f4c38b"))
	v.add_child(titre)
	var bilan := Label.new()
	bilan.text = "%s  ·  %d tours  ·  %d s" % [carte.nom,etat.numero_tour,int(duree_reseau)]
	bilan.add_theme_font_size_override("font_size",24)
	v.add_child(bilan)
	for choix in ["Revanche — retour au salon","Quitter le combat"]:
		var btn := Button.new()
		btn.text = choix
		btn.custom_minimum_size = Vector2(480,64)
		btn.add_theme_font_size_override("font_size",24)
		btn.pressed.connect(func(): Reseau.envoyer("retour" if choix.begins_with("Revanche") else "quitter"))
		v.add_child(btn)

func terminer_combat() -> void:
	Reseau.envoyer("quitter")

func _presenter(lancement: Dictionary,coups: Array[Coup]) -> void:
	if not lancement.is_empty():
		var e: Entite = entites_reseau.get(lancement.acteur)
		if e != null and noeuds.has(e):
			var sort: Sort = e.sorts[lancement.sort]
			var v: EntiteVue = noeuds[e]
			v.regarder(lancement.cellule-e.cellule)
			v.jouer_action(sort.animation_lanceur if not sort.animation_lanceur.is_empty() else v.anim_lancer,sort.duree_visuelle)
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
	for c in coups:
		if noeuds.has(c.cible) and c.nature == Coup.Nature.PV and not c.soin and c.valeur > 0 and not c.gain:
			var v: EntiteVue = noeuds[c.cible]
			v.jouer_action(animation_cible if not animation_cible.is_empty() else v.anim_degats,0.35)
			son(v.son_degats,v.position)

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
	if stream == null:
		return
	var audio := AudioStreamPlayer3D.new()
	audio.stream = stream
	add_child(audio)
	audio.position = pos
	audio.finished.connect(audio.queue_free)
	audio.play()
