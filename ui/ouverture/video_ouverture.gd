class_name VideoOuverture
extends Control
## Vidéo d'ouverture, jouée une fois par lancement juste après la connexion
## (et la cinématique du Lieur), avant l'Accueil. Totalement indépendante des
## « animations de connexion » de l'écran de connexion.
##
## Chaque vidéo a son identifiant. « Ne plus afficher » (Échap › fenêtre)
## retient cet identifiant dans les préférences du client (videos_masquees) :
## une autre vidéo, ou une nouvelle version de celle-ci, s'affiche quand même.
##
## Remplacer la vidéo d'ouverture : écraser ui/ouverture/ouverture.ogv (Ogg
## Theora, sous LFS) et changer l'identifiant ci-dessous (ouverture_v9…). Les
## joueurs qui avaient masqué l'ancienne voient la nouvelle une fois. Garder le
## même identifiant (simple correction) : ceux qui l'avaient masquée ne la
## revoient pas.

const ACTUELLE := {"id": "ouverture_v8", "fichier": "res://ui/ouverture/ouverture.ogv"}

signal finie

var id := ""
var lecteur: VideoStreamPlayer
var fin := false


## Préférences du client (autoload lu dynamiquement : ce script reste
## utilisable par les tests de règles, lancés sans autoloads).
static func preferences() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Preferences")


## Identifiants masqués par le joueur (préférences du client).
static func masquees() -> Array:
	var p := preferences()
	return p.options.get("videos_masquees", []) if p else []


static func est_masquee(identifiant: String) -> bool:
	return identifiant in masquees()


## Vrai si la vidéo doit être jouée : fichier présent, non masquée, écran réel.
static func a_montrer(video: Dictionary = ACTUELLE) -> bool:
	return DisplayServer.get_name() != "headless" and not est_masquee(video.id) \
		and ResourceLoader.exists(video.fichier)


## Liste des identifiants masqués après avoir masqué (ou réaffiché) une vidéo.
static func liste_apres(liste: Array, identifiant: String, masquer_video: bool) -> Array:
	var resultat := liste.duplicate()
	resultat.erase(identifiant)
	if masquer_video:
		resultat.append(identifiant)
	return resultat


## Masque ou réaffiche une vidéo, puis enregistre les préférences.
static func masquer(identifiant: String, masquer_video := true) -> void:
	var p := preferences()
	if p == null:
		return
	p.options.videos_masquees = liste_apres(masquees(), identifiant, masquer_video)
	p.enregistrer()


## Plein écran noir, la vidéo par-dessus ; le son passe par le bus général.
func demarrer(video: Dictionary = ACTUELLE) -> bool:
	id = video.id
	name = "VideoOuverture"
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fond := ColorRect.new()
	fond.color = Color.BLACK
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fond)
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var flux := load(video.fichier) as VideoStream
	if flux == null:
		fin = true
		return false
	lecteur = VideoStreamPlayer.new()
	lecteur.name = "Lecteur"
	lecteur.stream = flux
	lecteur.expand = true
	lecteur.bus = "Master"
	lecteur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lecteur)
	lecteur.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lecteur.finished.connect(terminer)
	lecteur.play()
	return true


func mettre_en_pause(oui: bool) -> void:
	if is_instance_valid(lecteur) and not fin:
		lecteur.paused = oui


func en_pause() -> bool:
	return is_instance_valid(lecteur) and lecteur.paused


func terminer() -> void:
	if fin:
		return
	fin = true
	if is_instance_valid(lecteur):
		lecteur.stop()
	finie.emit()
