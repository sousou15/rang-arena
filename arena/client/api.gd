extends Node
# Client HTTP de l'API Rang Arena (comptes, personnages, historique, tickets).
# Une seule session par compte côté API : une connexion ailleurs révoque celle-ci
# (réponse 401 au prochain appel, retour à l'écran de connexion).
#
# Le formulaire de connexion est provisoire. Le futur lanceur fournira la session
# à la place de connexion() ; le reste du jeu ne dépend que de connecte(),
# requete() et ticket().

signal etat_change

enum Etat { HORS_LIGNE, CONNEXION, CONNECTE }

const DELAI_S := 10.0
const URL_DEFAUT := "http://127.0.0.1:8000"

## false avec --sans-compte (développement) et sur le serveur.
var actif := true
var url := URL_DEFAUT
var etat: int = Etat.HORS_LIGNE
## Réponse de GET /accounts/me.
var compte := {}
var _acces := ""
var _rafraichissement := ""
var _souvenir := false
var _renouvellement := false

signal _renouvele(ok: bool)


func _ready() -> void:
	actif = not Reseau.serveur and "--sans-compte" not in OS.get_cmdline_user_args()
	if not actif:
		return
	url = str(Preferences.options.get("api", URL_DEFAUT)).trim_suffix("/")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--api="):
			url = arg.substr(6).trim_suffix("/")
	var sauvegarde := Reseau.session_locale.lire()
	if sauvegarde.get("rafraichissement") is String and sauvegarde.rafraichissement:
		_rafraichissement = sauvegarde.rafraichissement
		_souvenir = true
		reprendre()


func connecte() -> bool:
	return etat == Etat.CONNECTE


func nom_public() -> String:
	return "%s#%04d" % [compte.get("username", ""), int(compte.get("discriminator", 0))] if compte else ""


## Attend la fin d'une connexion en cours ; vrai si le compte est connecté.
func attendre_connexion() -> bool:
	if etat == Etat.CONNEXION:
		await etat_change
	return connecte()


## Formulaire de connexion. Renvoie "" ou un message d'erreur en français.
func connexion(email: String, mot_de_passe: String, souvenir: bool) -> String:
	_passer(Etat.CONNEXION)
	var r := await _http(HTTPClient.METHOD_POST, "/auth/login",
		{"email": email.strip_edges(), "password": mot_de_passe, "remember_me": souvenir}, "")
	if not r.ok:
		_passer(Etat.HORS_LIGNE)
		return message(r, "connexion")
	_souvenir = souvenir
	_stocker(r.data)
	return "" if await _charger_compte() else "Connexion impossible."


## Mot de passe oublié : POST /auth/forgot-password. L'API répond
## toujours 202 avec le même message, que le compte existe ou non.
func mot_de_passe_oublie(email: String) -> Dictionary:
	return await _http(HTTPClient.METHOD_POST, "/auth/forgot-password", {"email": email.strip_edges()}, "")


## Reprise de la session enregistrée (« Se souvenir de moi »).
func reprendre() -> void:
	_passer(Etat.CONNEXION)
	if not await renouveler() or not await _charger_compte():
		_passer(Etat.HORS_LIGNE)


func deconnexion() -> void:
	if _acces:
		await _http(HTTPClient.METHOD_POST, "/auth/logout", null, _acces)
	_oublier()


## Nouvelle adresse de l'API (Paramètres) : la session actuelle n'y est pas valable.
func changer_url(nouvelle: String) -> void:
	if nouvelle.trim_suffix("/") != url:
		_oublier()
		url = nouvelle.trim_suffix("/")


# --- Appels -------------------------------------------------------------------

## {code, data, ok}. Renouvelle la session une fois sur une réponse 401.
func requete(methode: int, chemin: String, corps: Variant = null) -> Dictionary:
	var r := await _http(methode, chemin, corps, _acces)
	if r.code == 401 and _rafraichissement and await renouveler():
		r = await _http(methode, chemin, corps, _acces)
	if r.code == 401:
		_oublier()
	return r


func personnages() -> Dictionary:
	return await requete(HTTPClient.METHOD_GET, "/characters")


func creer_personnage(nom: String, classe: String, couleurs: Dictionary) -> Dictionary:
	return await requete(HTTPClient.METHOD_POST, "/characters",
		{"name": nom.strip_edges(), "class_id": classe, "colors": couleurs})


func modifier_personnage(id: String, modifications: Dictionary) -> Dictionary:
	return await requete(HTTPClient.METHOD_PATCH, "/characters/" + id, modifications)


func selectionner_personnage(id: String) -> Dictionary:
	return await requete(HTTPClient.METHOD_POST, "/characters/%s/select" % id)


func supprimer_personnage(id: String) -> Dictionary:
	return await requete(HTTPClient.METHOD_DELETE, "/characters/%s?confirm=true" % id)


func historique(decalage: int, limite: int) -> Dictionary:
	return await requete(HTTPClient.METHOD_GET, "/matches?offset=%d&limit=%d" % [decalage, limite])


func statistiques(personnage := "") -> Dictionary:
	return await requete(HTTPClient.METHOD_GET,
		"/statistics/characters/" + personnage if personnage else "/statistics/me")


## Statistiques par classe du compte (API 0.6.6) : liste de
## {class_id, games, wins, losses, draws, win_rate, …}, la plus jouée d'abord.
func statistiques_classes() -> Dictionary:
	return await requete(HTTPClient.METHOD_GET, "/statistics/me/classes")


## Amis (v0.6.3) : {friends, incoming, outgoing}.
func amis() -> Dictionary:
	return await requete(HTTPClient.METHOD_GET, "/friends")


func demander_ami(tag: String) -> Dictionary:
	return await requete(HTTPClient.METHOD_POST, "/friends/requests", {"tag": tag.strip_edges()})


func accepter_ami(compte_id: String) -> Dictionary:
	return await requete(HTTPClient.METHOD_POST, "/friends/%s/accept" % compte_id)


func refuser_ami(compte_id: String) -> Dictionary:
	return await requete(HTTPClient.METHOD_POST, "/friends/%s/decline" % compte_id)


func retirer_ami(compte_id: String) -> Dictionary:
	return await requete(HTTPClient.METHOD_DELETE, "/friends/" + compte_id)


## Ticket de connexion au serveur de jeu ("" en cas d'échec).
func ticket() -> String:
	if not connecte():
		return ""
	var r := await requete(HTTPClient.METHOD_POST, "/game/tickets")
	return str(r.data.get("ticket", "")) if r.ok and r.data is Dictionary else ""


## Message français pour une réponse en erreur.
static func message(r: Dictionary, contexte := "") -> String:
	var detail := str(r.data.get("detail", "")) if r.data is Dictionary else ""
	if contexte == "ami":
		match int(r.code):
			404:
				return "Joueur introuvable."
			409:
				return "Déjà dans tes amis."
			422:
				return "Tu ne peux pas t’ajouter toi-même." if detail.contains("yourself") \
					else "Format attendu : Nom#0042."
	match int(r.code):
		0:
			return "Service des comptes injoignable."
		401:
			return "Email ou mot de passe incorrect." if contexte == "connexion" else "Session expirée : reconnecte-toi."
		403:
			return "Adresse email non vérifiée : ouvre le lien reçu par email."
		404:
			return "Élément introuvable."
		409:
			if detail.contains("limit"):
				return "Nombre maximal de personnages atteint."
			return "Ce nom est déjà utilisé."
		422:
			if contexte == "nom":
				return "Nom : 3 à 20 lettres, chiffres, - ou _, en commençant par une lettre."
			return "Données refusées par le serveur."
		429:
			return "Trop de tentatives : réessaie plus tard."
		503:
			return "Base de données indisponible."
	return "Erreur du service des comptes (%d)." % int(r.code)


# --- Session ------------------------------------------------------------------

## Un seul renouvellement à la fois : l'API refuse deux refresh simultanés.
func renouveler() -> bool:
	if _renouvellement:
		return await _renouvele
	if not _rafraichissement:
		return false
	_renouvellement = true
	var r := await _http(HTTPClient.METHOD_POST, "/auth/refresh", {"refresh_token": _rafraichissement}, "")
	var ok: bool = r.ok and r.data is Dictionary
	if ok:
		_stocker(r.data)
	elif r.code == 401:
		_oublier()
	_renouvellement = false
	_renouvele.emit(ok)
	return ok


func _charger_compte() -> bool:
	var r := await requete(HTTPClient.METHOD_GET, "/accounts/me")
	if not r.ok or not r.data is Dictionary:
		return false
	var precedent: Variant = Reseau.session_locale.lire().get("compte")
	compte = r.data
	if precedent != null and precedent != compte.get("id"):
		# Autre compte sur cet emplacement : la partie de l'ancien n'est pas la sienne.
		Reseau.oublier_session_jeu()
	Reseau.session_locale.ecrire({"compte": compte.get("id")})
	_passer(Etat.CONNECTE)
	return true


func _stocker(paire: Dictionary) -> void:
	_acces = str(paire.get("access_token", ""))
	_rafraichissement = str(paire.get("refresh_token", ""))
	Reseau.session_locale.ecrire({"rafraichissement": _rafraichissement if _souvenir else null})


func _oublier() -> void:
	_acces = ""
	_rafraichissement = ""
	compte = {}
	Reseau.session_locale.ecrire({"rafraichissement": null})
	_passer(Etat.HORS_LIGNE)


func _passer(nouvel: int) -> void:
	if etat != nouvel:
		etat = nouvel
		etat_change.emit()


func _http(methode: int, chemin: String, corps: Variant, acces: String) -> Dictionary:
	var requete_http := HTTPRequest.new()
	requete_http.timeout = DELAI_S
	add_child(requete_http)
	var entetes := PackedStringArray(["Content-Type: application/json", "Accept: application/json"])
	if acces:
		entetes.append("Authorization: Bearer " + acces)
	var texte := JSON.stringify(corps) if corps != null else ""
	if requete_http.request(url + "/api/v1" + chemin, entetes, methode, texte) != OK:
		requete_http.queue_free()
		return {"code": 0, "data": {}, "ok": false}
	var reponse: Array = await requete_http.request_completed
	requete_http.queue_free()
	var code: int = reponse[1] if reponse[0] == HTTPRequest.RESULT_SUCCESS else 0
	var donnees: Variant = JSON.parse_string(reponse[3].get_string_from_utf8()) if reponse[3].size() > 0 else {}
	return {"code": code, "data": donnees if donnees != null else {}, "ok": code >= 200 and code < 300}
