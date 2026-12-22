class_name PasserelleBackend
extends RefCounted
# Ce dont le serveur de jeu a besoin de l'API des comptes.
# Chaque appel répond plus tard par un Callable recevant un Dictionary :
#   ok            : la demande a abouti
#   indisponible  : l'API n'a pas répondu (réseau, 5xx) ; réessayer plus tard
# Implémentations : PasserelleHttp (réelle) et une fausse dans les tests.


## Vérifie un ticket de connexion. Réponse : {ok, compte, nom} ou {ok: false, indisponible}.
func valider_ticket(_ticket: String, rappel: Callable) -> void:
	rappel.call({"ok": false, "indisponible": true})


## Lit la configuration officielle d'un personnage du compte.
## Réponse : {ok, personnage: {id, account_id, name, class_id, colors, spells}}.
func lire_personnage(_compte: String, _personnage: String, rappel: Callable) -> void:
	rappel.call({"ok": false, "indisponible": true})


## Dépose un résultat. Réponse : {ok} ou {ok: false, definitif} (refus, ne pas réessayer).
func envoyer_resultat(_resultat: Dictionary, rappel: Callable) -> void:
	rappel.call({"ok": false, "definitif": false})


## Amis (amitiés acceptées) d'un compte. Réponse : {ok, amis: [uuid…]}.
func lire_amis(_compte: String, rappel: Callable) -> void:
	rappel.call({"ok": false, "indisponible": true})


## Catalogue des classes et sorts de l'API. Réponse : {ok, catalogue}.
func lire_catalogue(rappel: Callable) -> void:
	rappel.call({"ok": false, "indisponible": true})


## Transforme une fiche de l'API en fiche de combat. Vide si elle ne correspond
## pas au catalogue du jeu (versions désynchronisées).
static func fiche_depuis_api(p: Dictionary) -> Dictionary:
	var sorts: Variant = p.get("spells")
	var classe := CatalogueArena.classe(str(p.get("class_id", "")))
	if classe == null or not sorts is Array or sorts.size() != 10:
		return {}
	for i in 6:
		if classe.sorts[i].identifiant != sorts[i]:
			return {}
	var couleurs: Dictionary = p.get("colors", {}) if p.get("colors") is Dictionary else {}
	var fiche := {"nom": str(p.get("name", "")), "classe": p.class_id,
		"communs": sorts.slice(6), "teinte": Color.from_string(str(couleurs.get("color_1", "#FFFFFF")), Color.WHITE),
		"couleurs": couleurs, "personnage": str(p.get("id", ""))}
	return fiche if CatalogueArena.fiche_valide(fiche) else {}


## Différences entre le catalogue de l'API et celui du jeu (vide = identiques).
static func ecarts_catalogue(catalogue: Dictionary) -> Array[String]:
	var ecarts: Array[String] = []
	var api := {}
	for c in catalogue.get("classes", []):
		api[c.get("id")] = c.get("spells", [])
	for id in CatalogueArena.CLASSES:
		var attendus: Array = CatalogueArena.classe(id).sorts.map(func(s): return s.identifiant)
		if not api.has(id):
			ecarts.append("classe %s absente de l'API" % id)
		elif Array(api[id]) != attendus:
			ecarts.append("sorts de %s différents" % id)
	for id in api:
		if id not in CatalogueArena.CLASSES:
			ecarts.append("classe %s inconnue du jeu" % id)
	if Array(catalogue.get("common_spells", [])) != CatalogueArena.COMMUNS:
		ecarts.append("sorts communs différents")
	return ecarts
