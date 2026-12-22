class_name PasserelleHttp
extends PasserelleBackend
# Appels HTTP du serveur de jeu vers l'API (FastAPI).
# La clé serveur vient de l'environnement (RANG_SERVER_KEY) : elle n'est jamais
# écrite dans le projet ni transmise aux clients.

const DELAI_S := 10.0

var _hote: Node
var _url: String
var _cle: String


func _init(hote: Node, url: String, cle: String) -> void:
	_hote = hote
	_url = url.trim_suffix("/")
	_cle = cle


func valider_ticket(ticket: String, rappel: Callable) -> void:
	_appel(HTTPClient.METHOD_POST, "/internal/game/tickets/redeem", {"ticket": ticket}, func(code: int, d: Variant):
		if code == 200 and d is Dictionary:
			rappel.call({"ok": true, "compte": str(d.get("account_id", "")), "nom": str(d.get("display_name", ""))})
		else:
			rappel.call({"ok": false, "indisponible": code == 0 or code >= 500}))


func lire_personnage(compte: String, personnage: String, rappel: Callable) -> void:
	if not Protocole.uuid_valide(compte) or not Protocole.uuid_valide(personnage):
		rappel.call({"ok": false, "indisponible": false})
		return
	_appel(HTTPClient.METHOD_GET, "/internal/characters/%s?account_id=%s" % [personnage, compte], null,
		func(code: int, d: Variant):
			if code == 200 and d is Dictionary:
				rappel.call({"ok": true, "personnage": d})
			else:
				rappel.call({"ok": false, "indisponible": code == 0 or code >= 500}))


func envoyer_resultat(resultat: Dictionary, rappel: Callable) -> void:
	_appel(HTTPClient.METHOD_POST, "/internal/matches", resultat, func(code: int, d: Variant):
		if code in [200, 201]:
			rappel.call({"ok": true})
		else:
			# 400/409/422 : refus définitif ; réseau, 429 et 5xx : nouvel essai.
			var definitif := code >= 400 and code < 500 and code != 429 and code != 401 and code != 403
			rappel.call({"ok": false, "definitif": definitif, "code": code, "detail": str(d)}))


func lire_amis(compte: String, rappel: Callable) -> void:
	if not Protocole.uuid_valide(compte):
		rappel.call({"ok": false, "indisponible": false})
		return
	_appel(HTTPClient.METHOD_GET, "/internal/accounts/%s/friends" % compte, null, func(code: int, d: Variant):
		if code == 200 and d is Dictionary and d.get("friends") is Array:
			rappel.call({"ok": true, "amis": d.friends.map(func(x): return str(x))})
		else:
			rappel.call({"ok": false, "indisponible": code == 0 or code >= 500}))


func lire_catalogue(rappel: Callable) -> void:
	_appel(HTTPClient.METHOD_GET, "/characters/catalogue", null, func(code: int, d: Variant):
		rappel.call({"ok": code == 200 and d is Dictionary, "catalogue": d if d is Dictionary else {},
			"indisponible": code == 0 or code >= 500}))


func _appel(methode: int, chemin: String, corps: Variant, fin: Callable) -> void:
	var requete := HTTPRequest.new()
	requete.timeout = DELAI_S
	_hote.add_child(requete)
	var entetes := PackedStringArray(["Content-Type: application/json", "X-Server-Key: " + _cle])
	var texte := JSON.stringify(corps) if corps != null else ""
	if requete.request(_url + "/api/v1" + chemin, entetes, methode, texte) != OK:
		requete.queue_free()
		fin.call(0, null)
		return
	var reponse: Array = await requete.request_completed
	requete.queue_free()
	var code: int = reponse[1] if reponse[0] == HTTPRequest.RESULT_SUCCESS else 0
	var donnees: Variant = JSON.parse_string(reponse[3].get_string_from_utf8()) if reponse[3].size() > 0 else null
	fin.call(code, donnees)
