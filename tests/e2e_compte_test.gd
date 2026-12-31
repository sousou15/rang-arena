extends "res://arena/menu.gd"
# Client de bout en bout avec un vrai compte (API FastAPI + PostgreSQL réels).
# Piloté par tests/e2e_comptes.sh, avec les comptes de démonstration du seed.
#   --mode=hote | invite | entrainement | reprise
#   --email=joueurN@rang.test  --dossier=/tmp/...
#   --classe=zoeth : joue un personnage de cette classe (créé par l'API s'il manque)
#   --ennemi=zoeth : classe de l'adversaire d'entraînement (Farba par défaut)

const MOT_DE_PASSE := "RangTest123!"

var mode := ""
var email := ""
var dossier := "/tmp/rang_e2e"
var premier := true
var demarre := false
var joue := false
var fini := false
var total_avant := -1
var communs_voulus := ["bandage", "tir", "pas", "vigilance"]
var classe_voulue := ""
var ennemi := "farba"


func _ready() -> void:
	super._ready()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mode="):
			mode = a.get_slice("=", 1)
		if a.begins_with("--email="):
			email = a.get_slice("=", 1)
		if a.begins_with("--dossier="):
			dossier = a.substr(a.find("=") + 1)
		if a.begins_with("--classe="):
			classe_voulue = a.get_slice("=", 1)
		if a.begins_with("--ennemi="):
			ennemi = a.get_slice("=", 1)
	get_tree().create_timer(420).timeout.connect(func(): push_error("TIMEOUT " + mode); get_tree().quit(1))
	if mode == "reprise":
		# Relance après kill -9 : session du compte et partie reprises sans saisie.
		print("REPRISE compte=", Api.etat, " reseau=", Reseau.etat)
		await Api.attendre_connexion()
		print("REPRISE compte connecté : ", Api.nom_public())
		return
	var erreur: String = await Api.connexion(email, MOT_DE_PASSE, true)
	if erreur:
		push_error("CONNEXION " + erreur)
		get_tree().quit(1)
		return
	while not profil.get("id", ""):
		await get_tree().create_timer(0.2).timeout
	if not classe_voulue.is_empty():
		if profil.classe != classe_voulue:
			await _jouer_classe(classe_voulue)
		else:
			print("PASS CLASSE ", classe_voulue, " ", profil.nom)
	print("PASS CONNEXION ", Api.nom_public(), " personnage=", profil.nom, " (", profil.classe, ")")
	var h: Dictionary = await Api.historique(0, 1)
	total_avant = h.data.get("total", 0)
	if mode == "hote":
		# Personnalisation par l'API : le serveur doit utiliser ces sorts et cette couleur.
		var r: Dictionary = await Api.modifier_personnage(profil.id,
			{"spells": CatalogueArena.classe(profil.classe).sorts.map(func(s): return s.identifiant) + communs_voulus,
			"colors": {"color_1": "#A72F48"}})
		_remplacer_profil(r.data)
		print("PASS PERSONNALISATION ", r.ok)
		lancer("creer")
	elif mode == "entrainement":
		lancer("entrainement", "", {"classe_ennemie": ennemi})
	else:
		while not FileAccess.file_exists(dossier.path_join("code")):
			await get_tree().create_timer(0.2).timeout
		lancer("rejoindre", FileAccess.get_file_as_string(dossier.path_join("code")).strip_edges())


## Personnage de la classe demandée : repris s'il existe, sinon créé, puis
## sélectionné (le ticket de jeu suit le personnage sélectionné).
func _jouer_classe(classe: String) -> void:
	var liste: Dictionary = await Api.personnages()
	var choisi := {}
	for p in liste.data.get("characters", []):
		if p.class_id == classe:
			choisi = p
	if choisi.is_empty():
		var nom := classe.capitalize() + "".join(PackedStringArray(range(4).map(func(_i): return "abcdefghjkmnpqrstuvwxyz"[randi() % 23])))
		var cree: Dictionary = await Api.creer_personnage(nom, classe, {"color_1": "#20D9CF"})
		print(("PASS CREATION " if cree.ok else "FAIL CREATION ") + classe + " " + str(cree.get("code", "")))
		choisi = cree.data
	await Api.selectionner_personnage(choisi.id)
	_remplacer_profil(choisi)
	print("PASS CLASSE ", classe, " ", profil.nom)


func _marquer(nom: String) -> void:
	FileAccess.open(dossier.path_join(nom), FileAccess.WRITE).store_string(str(Reseau.identite))


func _message(type: String, d: Dictionary) -> void:
	super._message(type, d)
	match type:
		"refus":
			print("REFUS ", d.get("message"))
		"salon":
			if premier and mode in ["hote", "invite"]:
				premier = false
				if mode == "hote":
					FileAccess.open(dossier.path_join("code"), FileAccess.WRITE).store_string(d.code)
					var moi: Dictionary = d.membres[Reseau.identite]
					print("PASS FICHE_SERVEUR " if moi.communs == communs_voulus and moi.teinte == Color("#A72F48")
						else "FAIL FICHE_SERVEUR ", moi.communs)
				Reseau.envoyer("pret")
			if mode == "hote" and d.membres.size() == 2 and not demarre:
				var prets := true
				for f in d.membres.values():
					prets = prets and f.pret
				if prets:
					demarre = true
					Reseau.envoyer("demarrer")
		"combat":
			_combat(d)


func _combat(d: Dictionary) -> void:
	if d.phase == EtatCombat.Phase.PLACEMENT and Reseau.identite not in d.prets:
		Reseau.envoyer_action_combat(d.id, "pret", Vector2i.ZERO, -1)
	if d.phase == EtatCombat.Phase.COMBAT and mode == "invite":
		_marquer("combat_invite")
	if mode == "reprise" and not FileAccess.file_exists(dossier.path_join("reprise_ok")):
		print("PASS REPRISE id=%d tour=%d" % [Reseau.identite, d.numero_tour])
		_marquer("reprise_ok")
		var h: Dictionary = await Api.historique(0, 1)
		total_avant = h.data.get("total", 0)
	if d.phase == EtatCombat.Phase.TERMINE and not fini:
		fini = true
		_verifier_historique(d)
		return
	if d.phase != EtatCombat.Phase.COMBAT or not is_instance_valid(combat) or not combat.tour_du_joueur():
		return
	await get_tree().create_timer(maxf(0.15, float(d.action_ms) / 1000.0 + 0.12)).timeout
	if not is_instance_valid(combat) or combat.revision != d.revision or not combat.tour_du_joueur():
		return
	var actif := combat.joueur_local
	var c := combat.etat
	var ennemis := c.entites.filter(func(e): return e.equipe != actif.equipe)
	for i in actif.sorts.size():
		var s := actif.sorts[i]
		if c.peut_lancer(actif, s):
			for ennemi in ennemis:
				if ennemi.cellule in c.cellules_ciblables(s):
					Reseau.envoyer_action_combat(d.id, "sort", ennemi.cellule, i)
					return
	if not joue and not ennemis.is_empty():
		var meilleure := actif.cellule
		for x in c.accessibles():
			if c.grille.distance(x, ennemis[0].cellule) < c.grille.distance(meilleure, ennemis[0].cellule):
				meilleure = x
		if meilleure != actif.cellule:
			joue = true
			Reseau.envoyer_action_combat(d.id, "deplacer", meilleure, -1)
			return
	joue = false
	Reseau.envoyer_action_combat(d.id, "tour", Vector2i.ZERO, -1)


## Le résultat officiel doit apparaître dans l'historique du compte.
func _verifier_historique(d: Dictionary) -> void:
	var equipe_gagnante := -1
	for p in d.participants:
		if p.id in d.ordre:
			equipe_gagnante = p.equipe
	print("FIN combat, équipe gagnante %d" % equipe_gagnante)
	for essai in 40:
		await get_tree().create_timer(0.5).timeout
		var h: Dictionary = await Api.historique(0, 1)
		if h.ok and h.data.total > total_avant:
			var m: Dictionary = h.data.matches[0]
			var moi: Dictionary = m.participants.filter(func(p): return p.character_id == m.own_character_id)[0]
			var attendu := "training" if mode == "entrainement" else "private"
			var ok: bool = m.mode == attendu and m.status == "completed" and m.winner_team == equipe_gagnante \
				and moi.character_id == profil.id
			print(("PASS HISTORIQUE " if ok else "FAIL HISTORIQUE ") + JSON.stringify({"mode": m.mode,
				"vainqueur": m.winner_team, "moi": moi.name, "tours": m.turns}))
			var s: Dictionary = await Api.statistiques(profil.id)
			print("STATS ", JSON.stringify(s.data))
			_marquer("fin_" + mode)
			get_tree().quit(0 if ok else 1)
			return
	print("FAIL HISTORIQUE : résultat absent de l'API")
	get_tree().quit(1)
