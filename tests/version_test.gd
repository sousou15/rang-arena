extends Node
# Simule un client 0.3 (bonjour sans version) face au serveur actuel :
# le refus doit arriver avant la déconnexion et passer Reseau en INCOMPATIBLE.

var message := ""


func _ready() -> void:
	Reseau.statut.connect(func(t): message = t)
	multiplayer.connected_to_server.disconnect(Reseau._connecte)
	multiplayer.connected_to_server.connect(func():
		Reseau.commande.rpc_id(1, "bonjour", {"jeton": Protocole.nouveau_jeton()}))
	Reseau.rejoindre("127.0.0.1")
	var limite := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < limite:
		await get_tree().create_timer(0.1).timeout
		if Reseau.etat == Reseau.Connexion.INCOMPATIBLE:
			break
	var ok := Reseau.etat == Reseau.Connexion.INCOMPATIBLE and message == Protocole.MESSAGE_INCOMPATIBLE
	print("PASS VERSION « %s »" % message if ok else "FAIL VERSION etat=%d message=%s" % [Reseau.etat, message])
	get_tree().quit(0 if ok else 1)
