class_name Protocole
extends RefCounted
# Version unique du jeu et du protocole réseau.
# Le serveur et le client comparent VERSION_PROTOCOLE lors du bonjour.
# Un futur lanceur pourra lire VERSION_JEU et "version_serveur" dans le refus
# pour savoir quelle mise à jour télécharger.
#
# Important : le transport n'expose que deux RPC (Reseau.commande et
# Reseau.recevoir). Godot 4 numérote les RPC d'après la liste des méthodes
# @rpc : en ajouter une décalerait les identifiants entre deux versions et
# empêcherait même d'envoyer le refus de version. Toute nouveauté passe donc
# par un nouveau type de message, jamais par une nouvelle RPC.

const VERSION_JEU := "0.6.1.5"
const VERSION_PROTOCOLE := 6
const MESSAGE_INCOMPATIBLE := "Version incompatible. Veuillez mettre votre jeu à jour."
const LONGUEUR_JETON := 48


static func descripteur() -> Dictionary:
	return {"protocole": VERSION_PROTOCOLE, "version": VERSION_JEU}


static func compatible(d: Dictionary) -> bool:
	var protocole: Variant = d.get("protocole")
	return protocole is int and protocole == VERSION_PROTOCOLE


static func nouveau_jeton() -> String:
	return Crypto.new().generate_random_bytes(LONGUEUR_JETON / 2).hex_encode()


## UUID textuel (comptes, personnages, combats) : seul format accepté avant
## de construire une URL de l'API.
static func uuid_valide(valeur: Variant) -> bool:
	if not valeur is String:
		return false
	var motif := RegEx.create_from_string("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$")
	return motif.search(valeur) != null


## UUID v4 aléatoire (identifiant durable d'un combat).
static func nouvel_uuid() -> String:
	var o := Crypto.new().generate_random_bytes(16)
	o[6] = (o[6] & 0x0f) | 0x40
	o[8] = (o[8] & 0x3f) | 0x80
	var h := o.hex_encode()
	return "%s-%s-%s-%s-%s" % [h.substr(0, 8), h.substr(8, 4), h.substr(12, 4), h.substr(16, 4), h.substr(20, 12)]


## Date UTC ISO 8601 attendue par l'API.
static func date_utc(unix: float) -> String:
	return Time.get_datetime_string_from_unix_time(int(unix), false) + "Z"


static func jeton_valide(jeton: Variant) -> bool:
	return jeton is String and jeton.length() == LONGUEUR_JETON and jeton.is_valid_hex_number()
