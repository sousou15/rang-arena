extends "res://arena/menu.gd"
# Client de test ENet réel pour les reconnexions (piloté par tests/lancer_tests.sh).
# --mode=hote     crée le salon, joue ses tours en les passant, observe la présence.
# --mode=invite   rejoint le salon et joue ; le script le tue (kill -9) ou le gèle (SIGSTOP).
# --mode=reprise  relance après kill -9 : aucune action, attend la reprise automatique.
# --mode=coupure  comme invite, mais doit se reconnecter seul après un gel du processus.
# --dossier=/tmp/... échange du code de salon et des marqueurs entre processus.

var mode := ""
var dossier := "/tmp/rang_reconnexion"
var absent_vu := false
var premier_salon := true
var identite_initiale := 0
var reconnexions := 0


func _ready() -> void:
	super._ready()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mode="):
			mode = a.get_slice("=", 1)
		if a.begins_with("--dossier="):
			dossier = a.get_slice("=", 1)
	Reseau.etat_connexion.connect(func(etat, tentative):
		if etat == Reseau.Connexion.RECONNEXION:
			print("ETAT reconnexion tentative=", tentative, " bandeau=", bandeau.visible))
	get_tree().create_timer(150).timeout.connect(func(): push_error("TIMEOUT " + mode); get_tree().quit(1))
	if mode == "reprise":
		print("REPRISE en_reconnexion=", Reseau.en_reconnexion(), " engage=", Reseau.engage)
		return
	profil.nom = "Test" + mode
	profil.classe = "siphon" if mode == "hote" else "lieur"
	profil.communs = CatalogueArena.COMMUNS.slice(0, 4)
	await get_tree().process_frame
	if mode == "hote":
		lancer("creer")
	else:
		while not FileAccess.file_exists(dossier + "/code"):
			await get_tree().create_timer(0.2).timeout
		lancer("rejoindre", FileAccess.get_file_as_string(dossier + "/code").strip_edges())


func _marquer(nom: String) -> void:
	var f := FileAccess.open(dossier + "/" + nom, FileAccess.WRITE)
	f.store_string(str(Reseau.identite))


func _message(type: String, d: Dictionary) -> void:
	super._message(type, d)
	match type:
		"bonjour":
			if identite_initiale == 0:
				identite_initiale = d.id
			elif d.id == identite_initiale:
				reconnexions += 1
		"salon":
			if premier_salon and mode in ["hote", "invite", "coupure"]:
				premier_salon = false
				if mode == "hote":
					var f := FileAccess.open(dossier + "/code", FileAccess.WRITE)
					f.store_string(d.code)
				Reseau.envoyer("pret")
			if mode == "hote" and d.membres.size() == 2:
				var prets := true
				for f in d.membres.values():
					prets = prets and f.pret and f.connecte
				if prets:
					Reseau.envoyer("demarrer")
		"presence":
			if mode == "hote":
				if not d.absents.is_empty() and not absent_vu:
					absent_vu = true
					print("PASS ABSENT_VU ", d.absents)
				elif d.absents.is_empty() and absent_vu:
					print("PASS RETOUR_VU")
					_marquer("retour_vu")
		"combat":
			_combat(d)


func _combat(d: Dictionary) -> void:
	if d.phase == EtatCombat.Phase.PLACEMENT and Reseau.identite not in d.prets:
		Reseau.envoyer_action_combat(d.id, "pret", Vector2i.ZERO, -1)
	if d.phase == EtatCombat.Phase.COMBAT and mode in ["invite", "coupure"]:
		_marquer("combat_" + mode)
	if mode == "reprise":
		var ids := []
		for p in d.participants:
			ids.append(p.id)
		if Reseau.identite in ids and is_instance_valid(combat) and combat.joueur_local != null:
			print("PASS REPRISE id=%d tour=%d restant_ms=%d" % [Reseau.identite, d.numero_tour, d.restant_ms])
			_marquer("reprise_ok")
			get_tree().quit(0)
		return
	if mode == "coupure" and reconnexions > 0 and is_instance_valid(combat):
		print("PASS RECONNEXION id=%d tentatives=%d" % [Reseau.identite, Reseau.tentative])
		_marquer("coupure_ok")
		get_tree().quit(0)
		return
	if d.phase == EtatCombat.Phase.COMBAT and is_instance_valid(combat) and combat.tour_du_joueur():
		await get_tree().create_timer(maxf(0.2, float(d.action_ms) / 1000.0 + 0.1)).timeout
		if is_instance_valid(combat) and combat.revision == d.revision and combat.tour_du_joueur():
			Reseau.envoyer_action_combat(d.id, "tour", Vector2i.ZERO, -1)
