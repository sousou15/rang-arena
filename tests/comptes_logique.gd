extends "res://tests/reseau_logique.gd"
# Serveur avec comptes (v0.6) en mémoire : API simulée, horloge simulée,
# file de résultats dans un dossier temporaire.
# Lancement : godot --headless --path . res://tests/comptes_logique.tscn

const DOSSIER := "user://test_comptes"
const SCENARIOS_COMPTES := [
	"ticket_identite", "sans_ticket_refuse", "api_indisponible", "meme_compte_deux_clients",
	"personnage_officiel", "verification_au_lancement", "reprise_sans_api", "resultat_officiel",
	"resultat_api_coupee", "annulation_dissolution", "redemarrage_serveur", "entrainement_officiel",
	"refus_definitif", "controle_catalogue", "amis_presence", "amis_invitation", "amis_mise_a_jour",
	"amis_api_indisponible",
]

var api: PasserelleBackend
var numero := 0


func liste_scenarios() -> Array:
	return SCENARIOS_COMPTES


func titre_rapport() -> String:
	return "COMPTES"


func _reinitialiser() -> void:
	super._reinitialiser()
	numero += 1
	api = preload("res://tests/passerelle_factice.gd").new()
	var dossier := DOSSIER.path_join(str(numero))
	_vider(dossier)
	srv = ServeurArena.new(config, _envoyer, _expulser, api, FileResultats.new(dossier, api))
	srv.horloge = func() -> int: return t
	srv.horloge_unix = func() -> float: return 1767225600.0 + t / 1000.0


func _vider(dossier: String) -> void:
	for sous in ["journal", "attente", "rejetes"]:
		var d := dossier.path_join(sous)
		if not DirAccess.dir_exists_absolute(d):
			continue
		for f in DirAccess.get_files_at(d):
			DirAccess.remove_absolute(d.path_join(f))


func connecter_compte(pair: int, compte: String, nom := "Joueur#0001") -> int:
	var d := bonjour()
	d.ticket = api.ticket(compte, nom)
	srv.recevoir(pair, "bonjour", d, t)
	return dernier(pair, "bonjour").get("id", 0)


## Salon de joueurs authentifiés : g.comptes et g.persos en plus de salon().
func salon(classes: Array) -> Dictionary:
	var g := {"pairs": [], "ids": [], "code": "", "comptes": [], "persos": []}
	for i in classes.size():
		var pair := 2 + i
		var compte: String = api.nouveau_compte("J%d" % i)
		var perso: String = api.personnage(compte, classes[i], "Perso%d" % i)
		g.comptes.append(compte)
		g.persos.append(perso)
		g.ids.append(connecter_compte(pair, compte))
		g.pairs.append(pair)
		var d := {"personnage": perso, "code": g.code}
		envoyer(pair, "creer" if i == 0 else "rejoindre", d)
		if i == 0:
			g.code = dernier(pair, "salon").get("code", "")
	return g


func attente() -> int:
	return srv.file.en_attente()


# --- Scénarios ----------------------------------------------------------------

func ticket_identite() -> void:
	var compte: String = api.nouveau_compte("A")
	var ticket: String = api.ticket(compte, "Youssef#0042")
	var d := bonjour()
	d.ticket = ticket
	srv.recevoir(2, "bonjour", d, t)
	var b := dernier(2, "bonjour")
	verifie(b.get("comptes") == true and b.get("compte") == "Youssef#0042", "identité du compte")
	verifie(srv.sessions.compte_de(b.id) == compte, "session liée au compte")
	srv.recevoir(3, "bonjour", d, t)
	verifie(dernier(3, "refus").get("raison") == "ticket" and 3 in expulses, "ticket rejoué refusé")


func sans_ticket_refuse() -> void:
	srv.recevoir(2, "bonjour", bonjour(), t)
	verifie(dernier(2, "refus").get("raison") == "authentification" and 2 in expulses, "sans ticket : refus")
	srv.recevoir(3, "bonjour", bonjour(Protocole.nouveau_jeton()), t)
	verifie(dernier(3, "refus").get("raison") == "session", "jeton inconnu : session expirée")
	verifie(srv.sessions.nombre() == 0, "aucune session anonyme en mode comptes")


func api_indisponible() -> void:
	var compte: String = api.nouveau_compte("A")
	var d := bonjour()
	d.ticket = api.ticket(compte, "A")
	api.en_panne = true
	srv.recevoir(2, "bonjour", d, t)
	verifie(dernier(2, "refus").get("raison") == "indisponible", "API coupée : refus explicite")


func meme_compte_deux_clients() -> void:
	var g := salon(["flambeur", "lieur"])
	var a: int = g.ids[0]
	var id := connecter_compte(9, g.comptes[0])
	verifie(id == a, "même compte, même identité")
	verifie(2 in expulses and not dernier(2, "remplace").is_empty(), "l'ancien client est remplacé")
	verifie(not dernier(9, "salon").is_empty(), "le salon suit le compte")
	envoyer(9, "creer", {"personnage": g.persos[0]})
	verifie(str(dernier(9, "refus").get("message")).contains("Quitte"), "pas de seconde partie pour le compte")
	verifie(srv.salons.size() == 1, "une seule partie")


func personnage_officiel() -> void:
	var compte: String = api.nouveau_compte("A")
	var autre: String = api.nouveau_compte("B")
	var perso: String = api.personnage(compte, "siphon", "Ezzy", ["bandage", "tir", "pas", "vigilance"])
	var etranger: String = api.personnage(autre, "farba", "Autre")
	connecter_compte(2, compte)
	var faux := {"nom": "Triche", "classe": "flambeur", "communs": ["rondache", "pas", "souffle", "bandage"],
		"teinte": Color.RED}
	envoyer(2, "creer", {"personnage": etranger, "fiche": faux})
	verifie(srv.salons.is_empty() and str(dernier(2, "refus").get("message")).contains("introuvable"),
		"personnage d'un autre compte refusé")
	envoyer(2, "creer", {"personnage": "../../characters", "fiche": faux})
	verifie(srv.salons.is_empty(), "identifiant invalide refusé")
	envoyer(2, "creer", {"personnage": perso, "fiche": faux})
	var m: Dictionary = dernier(2, "salon").get("membres", {}).values()[0]
	verifie(m.nom == "Ezzy" and m.classe == "siphon", "nom et classe de l'API, pas du client")
	verifie(m.communs == ["bandage", "tir", "pas", "vigilance"], "sorts de l'API")
	verifie(m.teinte == Color("#A72F48"), "couleur 1 comme teinte")
	verifie(not m.has("compte"), "identifiant de compte non diffusé")


func verification_au_lancement() -> void:
	var g := salon(["flambeur", "lieur"])
	api.personnages[g.persos[1]].spells = api.personnages[g.persos[1]].spells.slice(0, 6) + ["tir", "pas", "souffle", "bandage"]
	lancer(g)
	var c := instance(g)
	verifie(c != null, "combat lancé après vérification")
	var noms: Array = c.entites[g.ids[1]].sorts.slice(6).map(func(s): return s.identifiant)
	verifie(noms == ["tir", "pas", "souffle", "bandage"], "modification des sorts prise en compte au lancement")
	verifie(c.personnages[g.ids[0]] == g.persos[0], "personnage de l'API dans le combat")
	_reinitialiser()
	g = salon(["farba", "siphon"])
	api.personnages[g.persos[1]].supprime = true
	lancer(g)
	verifie(instance(g) == null, "personnage supprimé : lancement refusé")
	verifie(str(dernier(g.pairs[0], "refus").get("message")).contains("plus disponible"), "message à l'hôte")


func reprise_sans_api() -> void:
	var g := salon(["lumpen", "farba"])
	var c := combat(g)
	var b: int = g.ids[1]
	var jeton_b := jeton(g.pairs[1])
	srv.connexion_perdue(g.pairs[1], t)
	api.en_panne = true
	srv.recevoir(20, "bonjour", bonjour(jeton_b), t)
	verifie(dernier(20, "bonjour").get("id") == b, "reconnexion par jeton malgré l'API coupée")
	verifie(not dernier(20, "combat").is_empty() and not c.est_absent(b), "combat repris")


func resultat_officiel() -> void:
	var g := salon(["flambeur", "siphon"])
	var c := combat(g)
	affaiblir(c, 1500)
	aligner(c, [g.ids[0], g.ids[1]])
	verifie(attente() == 0 and api.resultats.is_empty(), "rien avant la fin")
	verifie(jouer_jusqua_fin(g), "combat terminé")
	avancer(PAS_MS)
	var r: Dictionary = api.resultats.get(c.uuid, {})
	verifie(not r.is_empty() and attente() == 0, "résultat envoyé")
	if r.is_empty():
		return
	var vainqueur: int = c.etat.entites[0].equipe
	verifie(r.mode == "private" and r.status == "completed" and r.winner_team == vainqueur, "statut et vainqueur")
	verifie(r.map_id == "grand_theatre" and r.turns == c.etat.numero_tour, "carte et tours")
	verifie(Protocole.uuid_valide(r.id) and r.started_at <= r.ended_at and r.ended_at.ends_with("Z"), "UUID et dates UTC")
	var persos := {}
	for p in r.participants:
		persos[p.character_id] = p
	verifie(persos.size() == 2 and persos.has(g.persos[0]) and persos.has(g.persos[1]), "personnages de l'API")
	var e: Entite = c.entites[g.ids[0]]
	var p0: Dictionary = persos[g.persos[0]]
	verifie(p0.damage_dealt == e.bilan[0] and p0.damage_taken == e.bilan[2] and p0.team == e.equipe, "statistiques du combat")
	verifie(DirAccess.get_files_at(DOSSIER.path_join(str(numero)).path_join("journal")).is_empty(), "journal fermé")


func resultat_api_coupee() -> void:
	var g := salon(["lieur", "farba"])
	var c := combat(g)
	affaiblir(c, 1500)
	aligner(c, [g.ids[0], g.ids[1]])
	api.en_panne = true
	jouer_jusqua_fin(g)
	avancer(20000)
	verifie(api.resultats.is_empty() and attente() == 1, "résultat conservé pendant la coupure")
	var essais: int = api.envois
	verifie(essais >= 2 and essais <= 6, "nouveaux essais espacés (%d)" % essais)
	api.en_panne = false
	avancer(70000)
	verifie(api.resultats.has(c.uuid) and attente() == 0, "envoyé au retour de l'API")
	var fichier := DOSSIER.path_join(str(numero)).path_join("attente").path_join(c.uuid + ".json")
	verifie(not FileAccess.file_exists(fichier), "fichier d'attente supprimé")


func annulation_dissolution() -> void:
	var g := salon(["siphon", "lumpen"])
	var c := combat(g)
	srv.connexion_perdue(g.pairs[0], t)
	srv.connexion_perdue(g.pairs[1], t)
	avancer(config.delai_tous_absents_ms + 2000)
	var r: Dictionary = api.resultats.get(c.uuid, {})
	verifie(r.get("status") == "cancelled" and r.get("winner_team") == null, "combat abandonné : annulation")


func redemarrage_serveur() -> void:
	var g := salon(["flambeur", "farba"])
	var c := combat(g)
	var dossier := DOSSIER.path_join(str(numero))
	verifie(FileAccess.file_exists(dossier.path_join("journal").path_join(c.uuid + ".json")), "combat au journal")
	# Arrêt brutal : nouveau serveur sur les mêmes fichiers.
	var file := FileResultats.new(dossier, api)
	verifie(file.recuperer(1767230000.0) == 1, "combat interrompu repris")
	srv = ServeurArena.new(config, _envoyer, _expulser, api, file)
	srv.horloge = func() -> int: return t
	avancer(PAS_MS)
	var r: Dictionary = api.resultats.get(c.uuid, {})
	verifie(r.get("status") == "cancelled" and not r.has("_debut_unix"), "annulation déposée au redémarrage")


func entrainement_officiel() -> void:
	var compte: String = api.nouveau_compte("A")
	var perso: String = api.personnage(compte, "lumpen", "Solo")
	var id := connecter_compte(2, compte)
	envoyer(2, "entrainement", {"personnage": perso, "classe_ennemie": "farba"})
	var c: InstanceCombatMMO = srv.salon_de(id).combat
	verifie(c != null, "entraînement lancé")
	action(2, "pret")
	c.entites[ServeurArena.ID_IA].pv = 1
	c.entites[id].pv = mini(c.entites[id].pv, 20000)
	aligner(c, [id, ServeurArena.ID_IA], 3)
	for k in 300:
		if srv.salon_de(id).combat == null:
			break
		if id_actif(c) == id:
			var g := {"pairs": [2], "ids": [id]}
			if not frapper(g, c, id, ServeurArena.ID_IA):
				t += 500
				action(2, "tour")
		avancer(PAS_MS)
	avancer(PAS_MS)
	var r: Dictionary = api.resultats.get(c.uuid, {})
	verifie(r.get("mode") == "training" and r.participants.size() == 2, "entraînement enregistré")
	var bots: Array = r.get("participants", []).filter(func(p): return p.has("bot_class"))
	verifie(bots.size() == 1 and bots[0].bot_class == "farba", "adversaire IA identifié par sa classe")


func refus_definitif() -> void:
	var g := salon(["siphon", "lieur"])
	var c := combat(g)
	api.refuser_resultats = true
	srv.connexion_perdue(g.pairs[0], t)
	srv.connexion_perdue(g.pairs[1], t)
	avancer(config.delai_tous_absents_ms + 2000)
	var rejete := DOSSIER.path_join(str(numero)).path_join("rejetes").path_join(c.uuid + ".json")
	verifie(FileAccess.file_exists(rejete) and attente() == 0, "refus définitif mis de côté, sans boucle")


func controle_catalogue() -> void:
	var recu := {}
	api.lire_catalogue(func(r): recu.merge(r))
	var catalogue: Dictionary = recu.catalogue
	verifie(PasserelleBackend.ecarts_catalogue(catalogue).is_empty(), "catalogue identique accepté")
	catalogue.classes[0].spells = ["inconnu"]
	catalogue.common_spells = []
	verifie(PasserelleBackend.ecarts_catalogue(catalogue).size() == 2, "écarts détectés")



# --- Amis (v0.6.3) ----------------------------------------------------------------

func _derniere_presence(pair: int, compte: String) -> String:
	var liste: Array = boites.get(pair, [])
	for i in range(liste.size() - 1, -1, -1):
		var m: Array = liste[i]
		if m[0] == "ami" and m[1].compte == compte:
			return m[1].etat
		if m[0] == "amis" and m[1].presences.has(compte):
			return m[1].presences[compte]
	return ""


func amis_presence() -> void:
	var a: String = api.nouveau_compte("A")
	var b: String = api.nouveau_compte("B")
	var c: String = api.nouveau_compte("C")
	api.rendre_amis(a, b)
	connecter_compte(2, a, "Ana#0001")
	verifie(_derniere_presence(2, b) == "hors_ligne", "ami hors ligne à la connexion")
	connecter_compte(3, b, "Bob#0002")
	verifie(_derniere_presence(2, b) == "en_ligne", "ami connecté : en ligne")
	verifie(_derniere_presence(3, a) == "en_ligne", "liste reçue par le nouvel arrivant")
	connecter_compte(4, c, "Cleo#0003")
	verifie(_derniere_presence(2, c) == "", "présence des non-amis jamais envoyée")
	envoyer(3, "creer", {"personnage": api.personnage(b, "flambeur", "PB")})
	verifie(_derniere_presence(2, b) == "en_salon", "en salon")
	var code: String = dernier(3, "salon").code
	envoyer(4, "rejoindre", {"personnage": api.personnage(c, "lieur", "PC"), "code": code})
	envoyer(3, "pret")
	envoyer(4, "pret")
	envoyer(3, "demarrer")
	verifie(_derniere_presence(2, b) == "en_combat", "en combat")
	var nb := compter(2, "ami")
	envoyer(3, "pret")
	verifie(compter(2, "ami") == nb, "pas d'envoi sans changement d'état")
	srv.connexion_perdue(3, t)
	verifie(_derniere_presence(2, b) == "hors_ligne", "déconnecté : hors ligne")


## v0.6.7.1 : API indisponible quand le joueur arrive → nouvel essai toutes
## les 5 s, au plus 3 fois.
func amis_api_indisponible() -> void:
	var a: String = api.nouveau_compte("A")
	var b: String = api.nouveau_compte("B")
	api.rendre_amis(a, b)
	connecter_compte(3, b, "Bob#0002")
	api.amis_en_panne = true
	connecter_compte(2, a, "Ana#0001")
	verifie(compter(2, "amis") == 0, "API indisponible : pas encore de liste")
	avancer(4000)
	verifie(compter(2, "amis") == 0, "pas de nouvel essai avant 5 s")
	api.amis_en_panne = false
	avancer(1500)
	verifie(_derniere_presence(2, b) == "en_ligne", "nouvel essai : ami en ligne")
	verifie(_derniere_presence(3, a) == "en_ligne", "et l'ami est prévenu")
	# Panne durable : 3 essais puis abandon.
	var c: String = api.nouveau_compte("C")
	api.amis_en_panne = true
	var avant: int = api.lectures_amis
	connecter_compte(4, c, "Cleo#0003")
	for i in 6:
		avancer(5500)
	verifie(api.lectures_amis - avant == 4, "1 lecture + 3 essais, puis abandon")


func amis_invitation() -> void:
	var a: String = api.nouveau_compte("A")
	var b: String = api.nouveau_compte("B")
	var c: String = api.nouveau_compte("C")
	api.rendre_amis(a, b)
	connecter_compte(2, a, "Ana#0001")
	connecter_compte(3, b, "Bob#0002")
	connecter_compte(4, c, "Cleo#0003")
	envoyer(2, "inviter", {"compte": b})
	verifie(str(dernier(2, "refus").get("message")).contains("salon"), "il faut un salon pour inviter")
	envoyer(2, "creer", {"personnage": api.personnage(a, "siphon", "PA")})
	t += 3000
	envoyer(2, "inviter", {"compte": c})
	verifie(str(dernier(2, "refus").get("message")).contains("amis"), "seulement les amis")
	verifie(dernier(4, "invitation").is_empty(), "rien envoyé au non-ami")
	t += 3000
	envoyer(2, "inviter", {"compte": b})
	var inv := dernier(3, "invitation")
	verifie(inv.get("de") == "Ana#0001" and inv.get("code") == dernier(2, "salon").code, "invitation reçue avec le code")
	verifie(inv.get("duree_ms") == 60000 and not dernier(2, "invitation_envoyee").is_empty(), "durée et accusé")
	envoyer(2, "inviter", {"compte": b})
	verifie(compter(3, "invitation") == 1, "pas de rafale d'invitations")
	envoyer(3, "rejoindre", {"personnage": api.personnage(b, "farba", "PB"), "code": inv.code})
	verifie(dernier(2, "salon").membres.size() == 2, "l'ami rejoint le salon")
	t += 3000
	envoyer(2, "inviter", {"compte": b})
	verifie(str(dernier(2, "refus").get("message")).contains("déjà"), "ami déjà dans un salon")


func amis_mise_a_jour() -> void:
	var a: String = api.nouveau_compte("A")
	var b: String = api.nouveau_compte("B")
	connecter_compte(2, a, "Ana#0001")
	connecter_compte(3, b, "Bob#0002")
	verifie(not dernier(2, "amis").presences.has(b), "pas encore amis")
	api.rendre_amis(a, b)
	envoyer(2, "amis_maj", {"compte": b})
	verifie(compter(3, "amis_maj") == 1, "l'autre compte est prévenu (cloche)")
	verifie(dernier(2, "amis").presences.get(b) == "en_ligne", "présence du nouvel ami")
	verifie(dernier(3, "amis").presences.get(a) == "en_ligne", "et réciproquement")
	envoyer(2, "amis_maj", {"compte": "../x"})
	verifie(compter(3, "amis_maj") == 1, "anti-rafale et identifiant invalide ignorés")
