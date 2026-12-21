class_name ConfigServeur
extends Resource
# Délais du cycle de vie des sessions, salons et combats.
# Valeurs par défaut dans res://donnees/config_serveur.tres.

## Durée accordée à un joueur déconnecté quand son tour commence
## (ou quand il se déconnecte pendant son tour) avant que le serveur
## ne passe ce tour. 0 = passage immédiat. Ne dépasse jamais la durée du tour.
@export_range(0, 60000, 500, "suffix:ms") var grace_tour_absent_ms := 10000

## Cas exceptionnel : aucun humain connecté dans un salon ou un combat.
## Le combat est gelé. Si personne ne revient avant ce délai,
## le combat est clos sans vainqueur et le salon libéré.
@export_range(10000, 3600000, 1000, "suffix:ms") var delai_tous_absents_ms := 600000

## Une session déconnectée et engagée nulle part est oubliée après ce délai.
## Une session membre d'un salon ou d'un combat n'expire jamais.
@export_range(10000, 86400000, 1000, "suffix:ms") var expiration_session_ms := 600000

## Détection des coupures ENet (voir ENetPacketPeer.set_timeout).
@export var enet_timeout_limite := 32
@export var enet_timeout_min_ms := 3000
@export var enet_timeout_max_ms := 8000


static func charger() -> ConfigServeur:
	var config := load("res://donnees/config_serveur.tres") as ConfigServeur
	return config if config != null else ConfigServeur.new()
