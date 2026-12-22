class_name RegistreSessions
extends RefCounted
# Identités des joueurs côté serveur.
# Avec les comptes (v0.6), une session naît d'un ticket validé par l'API :
# une seule session par compte, retrouvée à chaque nouveau ticket.
# Le jeton de la session sert ensuite de jeton de reprise pour les
# reconnexions sans repasser par l'API.
# Sans compte (--sans-compte, développement), la session naît d'un jeton anonyme.

class Session:
	extends RefCounted
	var id := 0
	var jeton := ""
	var pair := 0
	var deconnexion_ms := -1
	## UUID du compte de l'API, vide en mode sans compte.
	var compte := ""
	var nom_compte := ""

	func connectee() -> bool:
		return pair > 0

var _par_id := {}
var _par_jeton := {}
var _par_pair := {}
var _par_compte := {}
var _prochain_id := 10


## Reprend une session connue par son jeton de reprise ; {} si le jeton est inconnu.
func reprendre(jeton: Variant, pair: int, maintenant: int) -> Dictionary:
	if not Protocole.jeton_valide(jeton) or not _par_jeton.has(jeton):
		return {}
	return ouvrir(jeton, pair, maintenant)


## Session du compte authentifié par un ticket : reprise si elle existe déjà
## (même identité, même salon, même combat), créée sinon.
func ouvrir_compte(compte: String, nom: String, pair: int, maintenant: int) -> Dictionary:
	var session: Session = _par_compte.get(compte)
	var r := ouvrir(session.jeton if session != null else "", pair, maintenant)
	r.session.compte = compte
	r.session.nom_compte = nom
	_par_compte[compte] = r.session
	return r


func nom_compte_de(id: int) -> String:
	var session: Session = _par_id.get(id)
	return session.nom_compte if session != null else ""


## Session (identifiant interne) d'un compte, 0 si aucune.
func id_de_compte(compte: String) -> int:
	var session: Session = _par_compte.get(compte)
	return session.id if session != null else 0


func compte_de(id: int) -> String:
	var session: Session = _par_id.get(id)
	return session.compte if session != null else ""


## Ouvre ou reprend une session pour le pair qui vient de se connecter.
## Renvoie {"session": Session, "reprise": bool, "remplace": ancien pair ou 0}.
## Une seule connexion par identité : la plus récente remplace l'ancienne.
func ouvrir(jeton: Variant, pair: int, maintenant: int) -> Dictionary:
	var session: Session = _par_jeton.get(jeton) if Protocole.jeton_valide(jeton) else null
	var reprise := session != null
	var remplace := 0
	if session == null:
		session = Session.new()
		session.id = _prochain_id
		_prochain_id += 1
		session.jeton = Protocole.nouveau_jeton()
		while _par_jeton.has(session.jeton):
			session.jeton = Protocole.nouveau_jeton()
		_par_id[session.id] = session
		_par_jeton[session.jeton] = session
	elif session.connectee() and session.pair != pair:
		remplace = session.pair
		_par_pair.erase(remplace)
	session.pair = pair
	session.deconnexion_ms = -1
	_par_pair[pair] = session
	return {"session": session, "reprise": reprise, "remplace": remplace}


## Identité associée à un pair ENet, 0 si inconnue.
func id_de_pair(pair: int) -> int:
	var session: Session = _par_pair.get(pair)
	return session.id if session != null else 0


func pair_de(id: int) -> int:
	var session: Session = _par_id.get(id)
	return session.pair if session != null else 0


func jeton_de(id: int) -> String:
	var session: Session = _par_id.get(id)
	return session.jeton if session != null else ""


func est_connecte(id: int) -> bool:
	return pair_de(id) > 0


func existe(id: int) -> bool:
	return _par_id.has(id)


## Le pair s'est déconnecté. Renvoie l'identité concernée (0 si le pair
## avait déjà été remplacé par une connexion plus récente).
func deconnecter(pair: int, maintenant: int) -> int:
	var session: Session = _par_pair.get(pair)
	if session == null:
		return 0
	_par_pair.erase(pair)
	session.pair = 0
	session.deconnexion_ms = maintenant
	return session.id


## Oublie définitivement une session et libère son jeton.
func fermer(id: int) -> void:
	var session: Session = _par_id.get(id)
	if session == null:
		return
	_par_id.erase(id)
	_par_jeton.erase(session.jeton)
	if session.compte:
		_par_compte.erase(session.compte)
	if session.pair > 0:
		_par_pair.erase(session.pair)


## Supprime les sessions déconnectées depuis plus de expiration_ms,
## sauf celles pour lesquelles engagee(id) renvoie true. Renvoie les ids fermés.
func expirer(maintenant: int, expiration_ms: int, engagee: Callable) -> Array[int]:
	var fermees: Array[int] = []
	for id in _par_id.keys():
		var session: Session = _par_id[id]
		if session.connectee() or session.deconnexion_ms < 0:
			continue
		if maintenant - session.deconnexion_ms < expiration_ms or engagee.call(id):
			continue
		fermees.append(id)
	for id in fermees:
		fermer(id)
	return fermees


func nombre() -> int:
	return _par_id.size()


func nombre_connectes() -> int:
	return _par_pair.size()
