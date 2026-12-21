class_name ServeurArena
extends RefCounted
# Logique serveur indépendante du transport : sessions, salons et combats.
# Reseau fournit deux Callable (envoyer à un pair, expulser un pair) et
# relaie les commandes reçues. Les tests l'utilisent sans réseau.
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


func _init(p_config: ConfigServeur, envoyer: Callable, expulser: Callable) -> void:
	config = p_config if p_config != null else ConfigServeur.new()
	_envoyer_pair = envoyer
	_expulser_pair = expulser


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
	var s := salon_de(id)
	if s.is_empty():
		return
	var membre: Dictionary = s.membres[id]
	var combat: InstanceCombatMMO = s.combat
	match type:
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
	var id := sessions.deconnecter(pair, maintenant)
	if id != 0:
		_presence(id, false, maintenant)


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
	if maintenant >= _prochain_menage:
		_prochain_menage = maintenant + INTERVALLE_MENAGE_MS
		sessions.expirer(maintenant, config.expiration_session_ms,
			func(id: int) -> bool: return salon_par_joueur.has(id))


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
	var r := sessions.ouvrir(d.get("jeton"), pair, maintenant)
	if r.remplace > 0:
		_envoyer_pair.call(r.remplace, "remplace",
			{"message": "Session reprise depuis un autre client."})
		_expulser_pair.call(r.remplace)
	_accueillir(r.session.id, maintenant)


func _accueillir(id: int, maintenant: int) -> void:
	var engage := salon_par_joueur.has(id)
	var d := {"id": id, "jeton": sessions.jeton_de(id), "engage": engage}
	d.merge(Protocole.descripteur())
	_envoyer(id, "bonjour", d)
	if engage:
		_presence(id, true, maintenant)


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
			_envoyer(id, "combat", combat.instantane(maintenant, false))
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
	if salon_par_joueur.has(id):
		_refus(id, "Quitte d’abord ton salon.")
		return
	if not d.get("fiche") is Dictionary or not CatalogueArena.fiche_valide(d.fiche):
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
	var fiche: Dictionary = d.fiche.duplicate(true)
	fiche.nom = fiche.nom.strip_edges()
	fiche.equipe = equipe
	fiche.pret = false
	fiche.connecte = true
	fiche.etape = ETAPE_SALON
	s.membres[id] = fiche
	salon_par_joueur[id] = s.code
	_maj_absence(s, maintenant)
	if type == "entrainement":
		s.membres[ID_IA] = {"nom": "Entraînement", "classe": classe_ia,
			"communs": CatalogueArena.COMMUNS.slice(0, 4), "equipe": 1, "pret": true,
			"connecte": true, "etape": ETAPE_SALON}
		_demarrer(s, maintenant)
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


func _demarrer(s: Dictionary, maintenant: int) -> void:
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
	var c := InstanceCombatMMO.new()
	c.id = num_combat
	c.grace_absent_ms = config.grace_tour_absent_ms
	num_combat += 1
	if not c.initialiser(s.membres, maintenant):
		_refus(s.hote, "Placement invalide.")
		return
	s.resultats = {}
	s.combat = c
	for id in _humains(s):
		s.membres[id].etape = ETAPE_COMBAT
	_diffuser_combat(s, maintenant)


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
	for id in _humains(s):
		s.membres[id].etape = ETAPE_RESULTATS
		s.membres[id].pret = false
	_verifier_hote(s)
	_maj_absence(s, maintenant)


func _diffuser_combat(s: Dictionary, maintenant: int) -> void:
	var d: Dictionary = s.combat.instantane(maintenant)
	for id in _membres_a_l_etape(s, ETAPE_COMBAT):
		_envoyer(id, "combat", d)


func _diffuser_presence(s: Dictionary, sauf: int) -> void:
	var combat: InstanceCombatMMO = s.combat
	var d := {"id": combat.id, "absents": combat.absents.keys(),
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
