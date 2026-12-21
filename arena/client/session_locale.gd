class_name SessionLocale
extends RefCounted
# Persistance locale de la session, par emplacement de client.
# Fichier : user://sessions/emplacement_N.cfg
#   jeu    : jeton de reprise, serveur, port, engagé dans un salon ou un combat
#   compte : adresse de l'API, compte, jeton de renouvellement si « Se souvenir de moi »
# Le jeton de renouvellement est en clair en attendant le lanceur, qui utilisera
# le coffre sécurisé du système (Windows Credential Manager, trousseau…).
#
# Plusieurs clients peuvent tourner sur le même ordinateur et partagent user://.
# Chaque client réserve donc un emplacement par un verrou renouvelé toutes les
# quelques secondes. Un verrou est libre si son processus n'existe plus
# (vérifié sous Linux) ou s'il n'a pas été renouvelé depuis BAIL_S. Deux clients ouverts ne partagent
# jamais un emplacement ; un client relancé reprend le premier libre, donc
# la session du client qui vient d'être fermé.
#
# Avec de vrais comptes, seul le contenu du fichier changera
# (jeton d'authentification au lieu du jeton anonyme).

const DOSSIER := "user://sessions"
const EMPLACEMENTS := 16
const BAIL_S := 12.0
const RENOUVELLEMENT_S := 3.0

## Dossier des emplacements (modifiable par les tests).
var dossier := DOSSIER
var emplacement := -1
var _signature := ""
var _cumul := 0.0


func reserver() -> bool:
	DirAccess.make_dir_recursive_absolute(dossier)
	_signature = "%d-%s" % [OS.get_process_id(), Protocole.nouveau_jeton().substr(0, 12)]
	for i in EMPLACEMENTS:
		if not _libre(i):
			continue
		_ecrire_verrou(i)
		# Relecture après une courte pause : si deux clients démarrent au même
		# instant, le dernier à écrire garde l'emplacement, l'autre continue.
		OS.delay_msec(150)
		if _lire_verrou(i).get("signature") == _signature:
			emplacement = i
			return true
	return false


## À appeler régulièrement (Reseau._process).
func entretenir(delta: float) -> void:
	if emplacement < 0:
		return
	_cumul += delta
	if _cumul < RENOUVELLEMENT_S:
		return
	_cumul = 0.0
	if _lire_verrou(emplacement).get("signature", _signature) != _signature:
		# Emplacement perdu (horloge modifiée, fichier supprimé…) : en prendre un autre
		# sans emporter la session de l'autre client.
		emplacement = -1
		reserver()
		return
	_ecrire_verrou(emplacement)


func liberer() -> void:
	if emplacement >= 0 and _lire_verrou(emplacement).get("signature") == _signature:
		DirAccess.remove_absolute(_chemin(emplacement, "verrou"))
	emplacement = -1


## Session de jeu à reprendre ; {} si aucune n'est valide.
func charger() -> Dictionary:
	var brut := lire()
	var d := {}
	for cle in ["jeton", "adresse", "port", "engage"]:
		d[cle] = brut.get(cle)
	if not Protocole.jeton_valide(d.jeton) or not d.adresse is String or not d.port is int:
		return {}
	d.engage = d.engage == true
	return d


func enregistrer(jeton: String, adresse: String, port: int, engage: bool) -> void:
	ecrire({"jeton": jeton, "adresse": adresse, "port": port, "engage": engage})


## Toutes les valeurs de l'emplacement.
func lire() -> Dictionary:
	var d := {}
	if emplacement < 0:
		return d
	var cfg := ConfigFile.new()
	if cfg.load(_chemin(emplacement, "cfg")) != OK:
		return d
	for cle in cfg.get_section_keys("session") if cfg.has_section("session") else []:
		d[cle] = cfg.get_value("session", cle)
	return d


## Met à jour certaines valeurs ; null efface la clé.
func ecrire(valeurs: Dictionary) -> void:
	if emplacement < 0:
		return
	var cfg := ConfigFile.new()
	cfg.load(_chemin(emplacement, "cfg"))
	for cle in valeurs:
		if valeurs[cle] == null:
			if cfg.has_section_key("session", cle):
				cfg.erase_section_key("session", cle)
		else:
			cfg.set_value("session", cle, valeurs[cle])
	cfg.save(_chemin(emplacement, "cfg"))


func effacer() -> void:
	if emplacement >= 0:
		DirAccess.remove_absolute(_chemin(emplacement, "cfg"))


func _libre(i: int) -> bool:
	var verrou := _lire_verrou(i)
	if verrou.is_empty():
		return true
	if Time.get_unix_time_from_system() - float(verrou.horodatage) > BAIL_S:
		return true
	var pid := int(verrou.pid)
	return pid != OS.get_process_id() and not _processus_existe(pid)


## OS.is_process_running ne voit que les processus enfants : on lit /proc
## sous Linux. Ailleurs, seule l'expiration du bail libère un verrou.
func _processus_existe(pid: int) -> bool:
	if OS.get_name() in ["Linux", "FreeBSD", "NetBSD", "OpenBSD", "BSD"] and DirAccess.dir_exists_absolute("/proc/self"):
		return DirAccess.dir_exists_absolute("/proc/%d" % pid)
	return true


func _ecrire_verrou(i: int) -> void:
	var f := FileAccess.open(_chemin(i, "verrou"), FileAccess.WRITE)
	if f != null:
		f.store_string("%d;%f;%s" % [OS.get_process_id(), Time.get_unix_time_from_system(), _signature])


func _lire_verrou(i: int) -> Dictionary:
	var chemin := _chemin(i, "verrou")
	if not FileAccess.file_exists(chemin):
		return {}
	var morceaux := FileAccess.get_file_as_string(chemin).split(";")
	if morceaux.size() != 3 or not morceaux[0].is_valid_int() or not morceaux[1].is_valid_float():
		return {}
	return {"pid": morceaux[0], "horodatage": morceaux[1], "signature": morceaux[2]}


func _chemin(i: int, extension: String) -> String:
	return "%s/emplacement_%d.%s" % [dossier, i, extension]
