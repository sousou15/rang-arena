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

const VERSION_JEU := "0.4.0"
const VERSION_PROTOCOLE := 4
const MESSAGE_INCOMPATIBLE := "Version incompatible. Veuillez mettre votre jeu à jour."
const LONGUEUR_JETON := 48


static func descripteur() -> Dictionary:
	return {"protocole": VERSION_PROTOCOLE, "version": VERSION_JEU}


static func compatible(d: Dictionary) -> bool:
	var protocole: Variant = d.get("protocole")
	return protocole is int and protocole == VERSION_PROTOCOLE


static func nouveau_jeton() -> String:
	return Crypto.new().generate_random_bytes(LONGUEUR_JETON / 2).hex_encode()


static func jeton_valide(jeton: Variant) -> bool:
	return jeton is String and jeton.length() == LONGUEUR_JETON and jeton.is_valid_hex_number()
