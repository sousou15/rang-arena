class_name FileResultats
extends RefCounted
# Résultats officiels en attente d'envoi à l'API, conservés sur disque.
#   journal/<uuid>.json    combat en cours : résultat « cancelled » de secours
#   attente/<uuid>.json    résultat à envoyer (même UUID et même contenu à chaque essai)
#   rejetes/<uuid>.json    refus définitif de l'API (à examiner, jamais renvoyé)
# Au redémarrage du serveur, tout combat encore au journal est déclaré annulé.

const DELAI_MIN_MS := 2000
const DELAI_MAX_MS := 60000

var dossier: String
var passerelle: PasserelleBackend
var _en_vol := {}
var _prochain := {}
var _delai := {}
var envoyes := 0
var rejetes := 0


func _init(p_dossier: String, p_passerelle: PasserelleBackend) -> void:
	dossier = p_dossier
	passerelle = p_passerelle
	for sous in ["journal", "attente", "rejetes"]:
		DirAccess.make_dir_recursive_absolute(dossier.path_join(sous))


## Au démarrage : les combats interrompus par un arrêt du serveur deviennent
## des annulations, puis tout ce qui attend est renvoyé.
func recuperer(maintenant_unix: float) -> int:
	var repris := 0
	for nom in DirAccess.get_files_at(dossier.path_join("journal")):
		var resultat := _lire(dossier.path_join("journal").path_join(nom))
		DirAccess.remove_absolute(dossier.path_join("journal").path_join(nom))
		if resultat.is_empty():
			continue
		resultat.ended_at = Protocole.date_utc(maxf(maintenant_unix, float(resultat.get("_debut_unix", 0))))
		ajouter(resultat)
		repris += 1
	for nom in DirAccess.get_files_at(dossier.path_join("attente")):
		_prochain[nom.get_basename()] = 0
	return repris


## Combat commencé : on prépare son annulation au cas où le serveur s'arrêterait.
func ouvrir_journal(annulation: Dictionary) -> void:
	_ecrire(dossier.path_join("journal").path_join(annulation.id + ".json"), annulation)


func ajouter(resultat: Dictionary) -> void:
	resultat.erase("_debut_unix")
	_ecrire(dossier.path_join("attente").path_join(resultat.id + ".json"), resultat)
	DirAccess.remove_absolute(dossier.path_join("journal").path_join(resultat.id + ".json"))
	_prochain[resultat.id] = 0
	_delai.erase(resultat.id)


func en_attente() -> int:
	return _prochain.size()


func actualiser(maintenant: int) -> void:
	for id in _prochain.keys():
		if _en_vol.has(id) or maintenant < _prochain[id]:
			continue
		var resultat := _lire(dossier.path_join("attente").path_join(id + ".json"))
		if resultat.is_empty():
			_prochain.erase(id)
			continue
		_en_vol[id] = true
		passerelle.envoyer_resultat(resultat, _reponse.bind(id, maintenant))


func _reponse(r: Dictionary, id: String, maintenant: int) -> void:
	_en_vol.erase(id)
	var chemin := dossier.path_join("attente").path_join(id + ".json")
	if r.get("ok", false):
		DirAccess.remove_absolute(chemin)
		_prochain.erase(id)
		envoyes += 1
	elif r.get("definitif", false):
		DirAccess.rename_absolute(chemin, dossier.path_join("rejetes").path_join(id + ".json"))
		_prochain.erase(id)
		rejetes += 1
		push_warning("Résultat %s refusé par l'API (%s) : conservé dans rejetes/." % [id, r.get("code", "?")])
	else:
		var delai: int = mini(DELAI_MAX_MS, _delai.get(id, DELAI_MIN_MS / 2) * 2)
		_delai[id] = delai
		_prochain[id] = maintenant + delai


func _ecrire(chemin: String, d: Dictionary) -> void:
	var f := FileAccess.open(chemin + ".tmp", FileAccess.WRITE)
	if f == null:
		push_error("Écriture impossible : " + chemin)
		return
	f.store_string(JSON.stringify(d))
	f.close()
	DirAccess.rename_absolute(chemin + ".tmp", chemin)


func _lire(chemin: String) -> Dictionary:
	if not FileAccess.file_exists(chemin):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(chemin))
	return d if d is Dictionary else {}
