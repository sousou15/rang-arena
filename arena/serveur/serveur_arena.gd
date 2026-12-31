class_name ServeurArena
extends RefCounted
# Logique serveur indépendante du transport : sessions, salons et combats.
# Reseau fournit deux Callable (envoyer à un pair, expulser un pair) et
# relaie les commandes reçues. Les tests l'utilisent sans réseau.
#
# Comptes (v0.6) : avec une PasserelleBackend, l'identité vient d'un ticket validé
# par l'API et chaque personnage est lu dans l'API, jamais dans la fiche du client.
# Les résultats officiels partent par la FileResultats. Sans passerelle
# (--sans-compte), le comportement anonyme de la v0.4 est conservé.
#
# Règles de présence : un joueur n'est jamais retiré d'un salon ni d'un combat
# parce qu'il s'est déconnecté. Il ne quitte un salon que volontairement, et
# jamais pendant un combat. Seul le cas où plus aucun humain n'est connecté
# déclenche un gel puis une dissolution (voir ConfigServeur).

const ID_IA := -1
const ETAPE_SALON := "salon"
const ETAPE_COMBAT := "combat"
const ETAPE_RESULTATS := "resultats"
const MAX_MEMBRES := 10
const MAX_EQUIPE := 5
const INTERVALLE_MENAGE_MS := 1000

var config: ConfigServeur
var sessions := RegistreSessions.new()
## code -> salon (Dictionary : code, hote, membres, combat, resultats,
## entrainement, absents_depuis).
var salons := {}
var salon_par_joueur := {}
var num_combat := 1
var _envoyer_pair: Callable
var _expulser_pair: Callable
var _prochain_menage := 0
## null = mode sans compte (développement).
var passerelle: PasserelleBackend
var file: FileResultats
## Horloges injectables (les tests simulent le temps).
var horloge: Callable = Time.get_ticks_msec
var horloge_unix: Callable = Time.get_unix_time_from_system
var _tickets_en_cours := {}
## Amis connus de chaque session : id -> {compte: true}. Lus dans l'API à la
## connexion puis à chaque « amis_maj » du client (ajout, retrait d'ami).
var _amis := {}
## Relectures des amis prévues après une API indisponible (v0.6.7.1) :
## id -> {"essai": n, "a": instant}. Au plus RELECTURES_AMIS essais.
var _amis_a_relire := {}
const RELECTURES_AMIS := 3
const DELAI_RELECTURE_AMIS_MS := 5000
## Dernier état de présence diffusé par compte (évite les envois en double).
var _presence_diffusee := {}
## Anti-spam : id -> prochain instant autorisé, par commande.
var _attente_commande := {}
var _entrees_en_cours := {}


func _init(p_config: ConfigServeur, envoyer: Callable, expulser: Callable,
		p_passerelle: PasserelleBackend = null, p_file: FileResultats = null) -> void:
	config = p_config if p_config != null else ConfigServeur.new()
	_envoyer_pair = envoyer
	_expulser_pair = expulser
	passerelle = p_passerelle
	file = p_file


func avec_comptes() -> bool:
	return passerelle != null


# --- Entrées du transport -------------------------------------------------

func recevoir(pair: int, type: String, d: Dictionary, maintenant: int) -> void:
	if type == "bonjour":
		_bonjour(pair, d, maintenant)
		return
	var id := sessions.id_de_pair(pair)
	if id == 0:
		return
	if type in ["creer", "rejoindre", "entrainement"]:
		_entrer(id, type, d, maintenant)
		return
	if type in ["amis_maj", "inviter"]:
		var cle := "%d:%s" % [id, type]
		if avec_comptes() and maintenant >= _attente_commande.get(cle, 0):
			_attente_commande[cle] = maintenant + (1000 if type == "amis_maj" else 2000)
			if type == "amis_maj":
				_amis_modifies(id, str(d.get("compte", "")))
			else:
				_inviter(id, str(d.get("compte", "")))
		return
	var s := salon_de(id)
	if s.is_empty():
		return
	var membre: Dictionary = s.membres[id]
	var combat: InstanceCombatMMO = s.combat
	match type:
		"discussion":
			if combat == null or membre.etape != ETAPE_COMBAT or d.get("id") != combat.id:
				return
			if not d.get("texte") is String or d.get("canal") not in [0,1]:
				return
			var texte: String = d.texte.strip_edges().replace("\n"," ").replace("\r"," ").replace("\t"," ")
			if texte.is_empty() or texte.length() > 160 or maintenant < combat.prochain_message.get(id,0):
				return
			combat.prochain_message[id] = maintenant + 600
			for j in s.membres:
				if j > 0 and (d.canal == 0 or s.membres[j].equipe == membre.equipe):
					_envoyer(j,"discussion",{"id":combat.id,"canal":d.canal,"a":id,"texte":texte})
		"quitter":
			if combat != null:
				_refus(id, "Impossible de quitter un combat en cours.")
				return
			_quitter(id, s, maintenant)
		"action":
			if combat == null or not d.get("cellule") is Vector2i or not d.get("index") is int \
					or not d.get("action") is String:
				return
			if combat.action(id, d.action, d.cellule, d.index, maintenant):
				_diffuser_combat(s, maintenant)
				_verifier_fin(s, maintenant)
			else:
				_refus(id, "Action indisponible.")
		"retour":
			_retour(id, s)
		"equipe", "pret", "demarrer", "chat":
			if combat != null or membre.etape != ETAPE_SALON:
				return
			_commande_salon(id, s, type, d, maintenant)


func connexion_perdue(pair: int, maintenant: int) -> void:
	_tickets_en_cours.erase(pair)
	var id := sessions.deconnecter(pair, maintenant)
	if id != 0:
		_presence(id, false, maintenant)
		_notifier_presence(id)


func actualiser(maintenant: int) -> void:
	for code in salons.keys():
		if not salons.has(code):
			continue
		var s: Dictionary = salons[code]
		if s.absents_depuis >= 0 and maintenant - s.absents_depuis >= config.delai_tous_absents_ms:
			_dissoudre(s)
			continue
		if s.combat != null and s.combat.actualiser(maintenant):
			_diffuser_combat(s, maintenant)
			_verifier_fin(s, maintenant)
	if file != null:
		file.actualiser(maintenant)
	for id in _amis_a_relire.keys():
		var relecture: Dictionary = _amis_a_relire[id]
		if maintenant < relecture.a:
			continue
		_amis_a_relire.erase(id)
		if sessions.existe(id) and sessions.est_connecte(id):
			_charger_amis(id, relecture.essai)
	if maintenant >= _prochain_menage:
		_prochain_menage = maintenant + INTERVALLE_MENAGE_MS
		for id in sessions.expirer(maintenant, config.expiration_session_ms,
				func(id: int) -> bool: return salon_par_joueur.has(id)):
			_amis.erase(id)
			_amis_a_relire.erase(id)
			_attente_commande.erase("%d:amis_maj" % id)
			_attente_commande.erase("%d:inviter" % id)


func salon_de(id: int) -> Dictionary:
	var code: String = salon_par_joueur.get(id, "")
	return salons.get(code, {})


# --- Sessions -------------------------------------------------------------

func _bonjour(pair: int, d: Dictionary, maintenant: int) -> void:
	if not Protocole.compatible(d):
		var refus := {"message": Protocole.MESSAGE_INCOMPATIBLE, "raison": "version",
			"version_serveur": Protocole.VERSION_JEU}
		refus.merge(Protocole.descripteur())
		_envoyer_pair.call(pair, "refus", refus)
		_expulser_pair.call(pair)
		return
	var deja := sessions.id_de_pair(pair)
	if deja != 0:
		_accueillir(deja, maintenant)
		return
	# Reprise par le jeton de session : reconnexion sans repasser par l'API.
	var r := sessions.reprendre(d.get("jeton"), pair, maintenant)
	if r.is_empty() and not avec_comptes():
		r = sessions.ouvrir(d.get("jeton"), pair, maintenant)
	if not r.is_empty():
		_ouvrir(r, maintenant)
		return
	var ticket: Variant = d.get("ticket")
	if not ticket is String or ticket.length() < 40 or ticket.length() > 128:
		var raison := "session" if Protocole.jeton_valide(d.get("jeton")) else "authentification"
		_refuser_pair(pair, raison, "Session expirée : reconnecte-toi." if raison == "session"
			else "Connecte-toi avec ton compte Rang Arena.")
		return
	if _tickets_en_cours.has(pair):
		return
	_tickets_en_cours[pair] = true
	passerelle.valider_ticket(ticket, _ticket_valide.bind(pair))


func _ticket_valide(reponse: Dictionary, pair: int) -> void:
	if not _tickets_en_cours.has(pair):
		return
	_tickets_en_cours.erase(pair)
	if not reponse.get("ok", false):
		if reponse.get("indisponible", false):
			_refuser_pair(pair, "indisponible", "Service des comptes indisponible : réessaie dans un instant.")
		else:
			_refuser_pair(pair, "ticket", "Ticket de connexion invalide ou expiré.")
		return
	var maintenant: int = horloge.call()
	_ouvrir(sessions.ouvrir_compte(reponse.compte, reponse.get("nom", ""), pair, maintenant), maintenant)


func _ouvrir(r: Dictionary, maintenant: int) -> void:
	if r.remplace > 0:
		_envoyer_pair.call(r.remplace, "remplace",
			{"message": "Session reprise depuis un autre client."})
		_expulser_pair.call(r.remplace)
	_accueillir(r.session.id, maintenant)


func _refuser_pair(pair: int, raison: String, message: String) -> void:
	_envoyer_pair.call(pair, "refus", {"raison": raison, "message": message})
	_expulser_pair.call(pair)


func _accueillir(id: int, maintenant: int) -> void:
	var engage := salon_par_joueur.has(id)
	var d := {"id": id, "jeton": sessions.jeton_de(id), "engage": engage,
		"comptes": avec_comptes(), "compte": sessions.nom_compte_de(id)}
	d.merge(Protocole.descripteur())
	_envoyer(id, "bonjour", d)
	if engage:
		_presence(id, true, maintenant)
	if avec_comptes():
		_charger_amis(id)


## Met à jour la présence d'un membre et prévient les autres.
func _presence(id: int, connecte: bool, maintenant: int) -> void:
	var s := salon_de(id)
	if s.is_empty() or not s.membres.has(id):
		return
	var membre: Dictionary = s.membres[id]
	membre.connecte = connecte
	var combat: InstanceCombatMMO = s.combat
	if combat != null:
		combat.definir_connexion(id, connecte, maintenant)
	_maj_absence(s, maintenant)
	_verifier_hote(s)
	if combat != null:
		if connecte:
			# Resynchronisation complète du seul joueur qui revient : PV, PA, PM,
			# effets, relances, ordre, tour et temps restant. Les événements
			# en attente restent pour la diffusion commune.
			_envoyer(id, "combat", combat.pour_joueur(combat.instantane(maintenant, false), id))
		_diffuser_presence(s, id)
	elif connecte and membre.etape == ETAPE_RESULTATS and not s.resultats.is_empty():
		_envoyer(id, "combat", s.resultats)
		_diffuser_salon(s)
	else:
		_diffuser_salon(s)
		if connecte and membre.etape != ETAPE_SALON:
			_envoyer(id, "salon", _donnees_salon(s))


func _maj_absence(s: Dictionary, maintenant: int) -> void:
	var connectes := 0
	for id in _humains(s):
		connectes += int(sessions.est_connecte(id))
	var combat: InstanceCombatMMO = s.combat
	if connectes == 0:
		if s.absents_depuis < 0:
			s.absents_depuis = maintenant
		if combat != null:
			combat.suspendre(maintenant)
	else:
		s.absents_depuis = -1
		if combat != null:
			combat.reprendre(maintenant)


## L'hôte déconnecté garde sa place ; seul le droit de lancer passe
## au premier joueur connecté.
func _verifier_hote(s: Dictionary) -> void:
	if sessions.est_connecte(s.hote) and s.membres.has(s.hote):
		return
	for id in _humains(s):
		if sessions.est_connecte(id):
			s.hote = id
			return
	if not s.membres.has(s.hote):
		var humains := _humains(s)
		if not humains.is_empty():
			s.hote = humains[0]


# --- Salons ---------------------------------------------------------------

func _entrer(id: int, type: String, d: Dictionary, maintenant: int) -> void:
	if salon_par_joueur.has(id) or _entrees_en_cours.has(id):
		_refus(id, "Quitte d’abord ton salon.")
		return
	if not avec_comptes():
		_entrer_avec_fiche(id, type, d, d.get("fiche"), maintenant)
		return
	# Le personnage vient de l'API : le client ne désigne que son identifiant.
	_entrees_en_cours[id] = true
	passerelle.lire_personnage(sessions.compte_de(id), str(d.get("personnage", "")),
		func(r: Dictionary):
			_entrees_en_cours.erase(id)
			if not sessions.existe(id):
				return
			var fiche := PasserelleBackend.fiche_depuis_api(r.get("personnage", {})) if r.get("ok", false) else {}
			if r.get("indisponible", false):
				_refus(id, "Service des comptes indisponible : réessaie dans un instant.")
			elif fiche.is_empty():
				_refus(id, "Personnage introuvable ou invalide.")
			else:
				_entrer_avec_fiche(id, type, d, fiche, horloge.call()))


func _entrer_avec_fiche(id: int, type: String, d: Dictionary, fiche_recue: Variant, maintenant: int) -> void:
	if salon_par_joueur.has(id):
		_refus(id, "Quitte d’abord ton salon.")
		return
	if not fiche_recue is Dictionary or not CatalogueArena.fiche_valide(fiche_recue):
		_refus(id, "Personnage ou sorts invalides.")
		return
	var classe_ia := ""
	if type == "entrainement":
		classe_ia = str(d.get("classe_ennemie", "flambeur"))
		if classe_ia == "aleatoire" and not CatalogueArena.CLASSES.is_empty():
			classe_ia = CatalogueArena.CLASSES.pick_random()
		if classe_ia not in CatalogueArena.CLASSES:
			_refus(id, "Classe adverse inconnue.")
			return
	var s: Dictionary
	if type == "rejoindre":
		var code := str(d.get("code", "")).strip_edges().to_upper()
		if not salons.has(code):
			_refus(id, "Salon introuvable.")
			return
		s = salons[code]
		if s.combat != null or s.membres.size() >= MAX_MEMBRES or s.entrainement:
			_refus(id, "Salon complet ou combat en cours.")
			return
	else:
		var code := "%06X" % (randi() % 16777216)
		while salons.has(code):
			code = "%06X" % (randi() % 16777216)
		s = {"code": code, "hote": id, "membres": {}, "combat": null, "resultats": {},
			"entrainement": type == "entrainement", "absents_depuis": -1}
	var equipe := 0 if _effectif(s, 0) <= _effectif(s, 1) else 1
	if _effectif(s, equipe) >= MAX_EQUIPE:
		_refus(id, "Équipes complètes.")
		return
	salons[s.code] = s
	var fiche: Dictionary = fiche_recue.duplicate(true)
	fiche.nom = fiche.nom.strip_edges()
	fiche.equipe = equipe
	fiche.pret = false
	fiche.connecte = true
	fiche.etape = ETAPE_SALON
	s.membres[id] = fiche
	salon_par_joueur[id] = s.code
	_maj_absence(s, maintenant)
	_notifier_presence(id)
	if type == "entrainement":
		s.membres[ID_IA] = {"nom": "Entraînement", "classe": classe_ia,
			"communs": CatalogueArena.COMMUNS.slice(0, 4), "equipe": 1, "pret": true,
			"connecte": true, "etape": ETAPE_SALON}
		# Fiche lue à l'instant dans l'API : pas de seconde vérification.
		_demarrer(s, maintenant, true)
	else:
		_diffuser_salon(s)


func _commande_salon(id: int, s: Dictionary, type: String, d: Dictionary, maintenant: int) -> void:
	var membre: Dictionary = s.membres[id]
	match type:
		"equipe":
			var equipe: int = 1 - membre.equipe
			if _effectif(s, equipe) < MAX_EQUIPE:
				membre.equipe = equipe
				membre.pret = false
		"pret":
			membre.pret = not membre.pret
		"demarrer":
			if id == s.hote:
				_demarrer(s, maintenant)
			return
		"chat":
			var message := str(d.get("message", "")).strip_edges().substr(0, 160)
			if not message.is_empty():
				for j in _membres_a_l_etape(s, ETAPE_SALON):
					_envoyer(j, "chat", {"message": membre.nom + " : " + message})
			return
	_diffuser_salon(s)


func _demarrer(s: Dictionary, maintenant: int, verifie := false) -> void:
	if _effectif(s, 0) != _effectif(s, 1) or _effectif(s, 0) == 0:
		_refus(s.hote, "Il faut deux équipes de même taille.")
		return
	for id in _humains(s):
		var membre: Dictionary = s.membres[id]
		if not sessions.est_connecte(id):
			_refus(s.hote, "Un joueur est déconnecté : attends son retour.")
			return
		if membre.etape != ETAPE_SALON:
			_refus(s.hote, "Un joueur consulte encore ses résultats.")
			return
		if not membre.pret:
			if s.entrainement:
				membre.pret = true
			else:
				_refus(s.hote, "Tous les joueurs doivent être prêts.")
				return
	if avec_comptes() and not verifie:
		_verifier_personnages(s)
		return
	var c := InstanceCombatMMO.new()
	c.id = num_combat
	c.grace_absent_ms = config.grace_tour_absent_ms
	num_combat += 1
	if not c.initialiser(s.membres, maintenant):
		_refus(s.hote, "Placement invalide.")
		return
	c.debut_unix = horloge_unix.call()
	s.resultats = {}
	s.combat = c
	for id in _humains(s):
		s.membres[id].etape = ETAPE_COMBAT
	if file != null:
		file.ouvrir_journal(ResultatCombat.construire(c, "cancelled", c.debut_unix))
	_diffuser_combat(s, maintenant)
	for id in _humains(s):
		_notifier_presence(id)


## Au lancement, chaque personnage est relu dans l'API : une modification
## (sorts, couleurs) faite entre-temps est prise en compte, un personnage
## supprimé bloque le lancement. La fiche est ensuite figée pour le combat.
func _verifier_personnages(s: Dictionary) -> void:
	if s.get("verification", false):
		return
	s.verification = true
	var restants := {"n": _humains(s).size(), "erreur": ""}
	for id in _humains(s):
		var membre: Dictionary = s.membres[id]
		passerelle.lire_personnage(sessions.compte_de(id), str(membre.get("personnage", "")),
			func(r: Dictionary):
				var fiche := PasserelleBackend.fiche_depuis_api(r.get("personnage", {})) if r.get("ok", false) else {}
				if fiche.is_empty() and restants.erreur.is_empty():
					restants.erreur = "Service des comptes indisponible." if r.get("indisponible", false) \
						else "Le personnage de %s n’est plus disponible." % membre.nom
				elif not fiche.is_empty():
					for cle in ["nom", "classe", "communs", "teinte", "couleurs"]:
						membre[cle] = fiche[cle]
				restants.n -= 1
				if restants.n == 0:
					_fin_verification(s, restants.erreur))


func _fin_verification(s: Dictionary, erreur: String) -> void:
	s.verification = false
	if not salons.has(s.code) or s.combat != null:
		return
	if erreur:
		_refus(s.hote, erreur)
		_diffuser_salon(s)
		return
	_demarrer(s, horloge.call(), true)


func _retour(id: int, s: Dictionary) -> void:
	var membre: Dictionary = s.membres[id]
	if membre.etape == ETAPE_RESULTATS:
		membre.etape = ETAPE_SALON
		membre.pret = false
		if _membres_a_l_etape(s, ETAPE_RESULTATS).is_empty():
			s.resultats = {}
		_diffuser_salon(s)
	elif membre.etape == ETAPE_SALON and s.combat == null:
		_envoyer(id, "salon", _donnees_salon(s))


func _quitter(id: int, s: Dictionary, maintenant: int) -> void:
	salon_par_joueur.erase(id)
	s.membres.erase(id)
	_notifier_presence(id)
	_envoyer(id, "sortie", {})
	if _humains(s).is_empty():
		_supprimer(s)
		return
	if _membres_a_l_etape(s, ETAPE_RESULTATS).is_empty():
		s.resultats = {}
	_verifier_hote(s)
	_maj_absence(s, maintenant)
	_diffuser_salon(s)


## Cas exceptionnel : personne n'est revenu pendant delai_tous_absents_ms.
func _dissoudre(s: Dictionary) -> void:
	if s.combat != null and file != null:
		file.ajouter(ResultatCombat.construire(s.combat, "cancelled", horloge_unix.call()))
	for id in _humains(s):
		salon_par_joueur.erase(id)
	_supprimer(s)


func _supprimer(s: Dictionary) -> void:
	s.combat = null
	s.resultats = {}
	salons.erase(s.code)


# --- Combats --------------------------------------------------------------

func _verifier_fin(s: Dictionary, maintenant: int) -> void:
	var combat: InstanceCombatMMO = s.combat
	if combat == null or not combat.termine():
		return
	# Les résultats ne sont que des valeurs : l'instance est libérée,
	# chaque joueur consulte ses statistiques aussi longtemps qu'il veut.
	s.resultats = combat.instantane(maintenant, false)
	s.combat = null
	if file != null:
		file.ajouter(ResultatCombat.construire(combat, "completed", horloge_unix.call()))
	for id in _humains(s):
		s.membres[id].etape = ETAPE_RESULTATS
		_notifier_presence(id)
		s.membres[id].pret = false
	_verifier_hote(s)
	_maj_absence(s, maintenant)


func _diffuser_combat(s: Dictionary, maintenant: int) -> void:
	var d: Dictionary = s.combat.instantane(maintenant)
	for id in _membres_a_l_etape(s, ETAPE_COMBAT):
		_envoyer(id, "combat", s.combat.pour_joueur(d, id))


func _diffuser_presence(s: Dictionary, sauf: int) -> void:
	var combat: InstanceCombatMMO = s.combat
	var d := {"id": combat.id, "journal":combat.journal.diffusion(), "absents": combat.absents.keys(),
		"suspendu": combat.suspendu_depuis >= 0}
	for id in _membres_a_l_etape(s, ETAPE_COMBAT):
		if id != sauf:
			_envoyer(id, "presence", d)


func _donnees_salon(s: Dictionary) -> Dictionary:
	return {"code": s.code, "hote": s.hote, "membres": s.membres,
		"entrainement": s.entrainement}


func _diffuser_salon(s: Dictionary) -> void:
	if s.combat != null:
		return
	var d := _donnees_salon(s)
	for id in _membres_a_l_etape(s, ETAPE_SALON):
		_envoyer(id, "salon", d)


# --- Outils ---------------------------------------------------------------

func _humains(s: Dictionary) -> Array[int]:
	var ids: Array[int] = []
	for id in s.membres:
		if id > 0:
			ids.append(id)
	return ids


func _membres_a_l_etape(s: Dictionary, etape: String) -> Array[int]:
	var ids: Array[int] = []
	for id in _humains(s):
		if s.membres[id].etape == etape:
			ids.append(id)
	return ids


func _effectif(s: Dictionary, equipe: int) -> int:
	var n := 0
	for f in s.membres.values():
		n += int(f.equipe == equipe)
	return n


func _envoyer(id: int, type: String, d: Dictionary) -> void:
	var pair := sessions.pair_de(id)
	if pair > 0:
		_envoyer_pair.call(pair, type, d)


func _refus(id: int, message: String) -> void:
	_envoyer(id, "refus", {"message": message})


# --- Amis, présence et invitations (v0.6.3) --------------------------------------
# Les amitiés vivent dans l'API ; le serveur ne fait que lire la liste d'amis
# de chaque session connectée pour lui envoyer la présence de ses amis et
# n'autoriser que les invitations entre amis.

const PRESENCE_HORS_LIGNE := "hors_ligne"
const PRESENCE_EN_LIGNE := "en_ligne"
const PRESENCE_SALON := "en_salon"
const PRESENCE_COMBAT := "en_combat"
const DUREE_INVITATION_MS := 60000


func presence_de(compte: String) -> String:
	var id := sessions.id_de_compte(compte)
	if id == 0 or not sessions.est_connecte(id):
		return PRESENCE_HORS_LIGNE
	var s := salon_de(id)
	if s.is_empty():
		return PRESENCE_EN_LIGNE
	return PRESENCE_COMBAT if s.membres[id].etape == ETAPE_COMBAT else PRESENCE_SALON


## Lit les amis du compte dans l'API, puis envoie leur présence au joueur et
## prévient ses amis. Si l'API est momentanément indisponible, nouvel essai
## toutes les 5 s (3 au plus) : sans cela, le joueur ne verrait aucun ami en
## ligne jusqu'à sa prochaine connexion.
func _charger_amis(id: int, essai := 0) -> void:
	var compte := sessions.compte_de(id)
	passerelle.lire_amis(compte, func(r: Dictionary):
		if not sessions.existe(id):
			return
		if not r.get("ok", false):
			if r.get("indisponible", false) and essai < RELECTURES_AMIS:
				_amis_a_relire[id] = {"essai": essai + 1, "a": horloge.call() + DELAI_RELECTURE_AMIS_MS}
			return
		_amis_a_relire.erase(id)
		var amis := {}
		for ami in r.amis:
			amis[ami] = true
		_amis[id] = amis
		var presences := {}
		for ami in amis:
			presences[ami] = presence_de(ami)
		_envoyer(id, "amis", {"presences": presences})
		_presence_diffusee.erase(compte)
		_notifier_presence(id))


## Prévient les amis connectés quand l'état d'un compte change.
func _notifier_presence(id: int) -> void:
	var compte := sessions.compte_de(id)
	if compte.is_empty():
		return
	var etat := presence_de(compte)
	if _presence_diffusee.get(compte) == etat:
		return
	_presence_diffusee[compte] = etat
	for autre in _amis:
		if autre != id and _amis[autre].has(compte) and sessions.est_connecte(autre):
			_envoyer(autre, "ami", {"compte": compte, "etat": etat})


## Le client a changé une amitié dans l'API (demande, acceptation, retrait) :
## relecture de sa liste et de celle de l'autre compte s'il est connecté,
## qui reçoit « amis_maj » pour rafraîchir son menu Amis (cloche comprise).
func _amis_modifies(id: int, autre_compte: String) -> void:
	_charger_amis(id)
	var autre := sessions.id_de_compte(autre_compte) if Protocole.uuid_valide(autre_compte) else 0
	if autre != 0 and autre != id and sessions.est_connecte(autre):
		_charger_amis(autre)
		_envoyer(autre, "amis_maj", {})


func _inviter(id: int, compte_invite: String) -> void:
	var s := salon_de(id)
	if s.is_empty() or s.entrainement or s.combat != null or s.membres[id].etape != ETAPE_SALON:
		_refus(id, "Crée d’abord un salon pour inviter.")
		return
	if not _amis.get(id, {}).has(compte_invite):
		_refus(id, "Tu ne peux inviter que tes amis.")
		return
	var invite := sessions.id_de_compte(compte_invite)
	if invite == 0 or not sessions.est_connecte(invite):
		_refus(id, "Ton ami n’est pas connecté.")
		return
	if salon_par_joueur.has(invite):
		_refus(id, "Ton ami est déjà dans un salon.")
		return
	_envoyer(invite, "invitation", {"de": sessions.nom_compte_de(id), "compte": sessions.compte_de(id),
		"code": s.code, "duree_ms": DUREE_INVITATION_MS})
	_envoyer(id, "invitation_envoyee", {"compte": compte_invite})
