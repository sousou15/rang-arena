class_name Notifications
extends CanvasLayer
## Petites notifications en haut à droite (v0.6.5), réutilisables.
##
##     notifications.afficher("Couleurs enregistrées.", Notifications.Genre.SUCCES)
##
## Elles disparaissent seules (plus longtemps pour une erreur) ; au plus
## MAXIMUM à l'écran, les plus anciennes partent d'abord.

enum Genre { INFO, SUCCES, ERREUR }

const COUCHE := 30
const MAXIMUM := 4
const LARGEUR := 440.0

var _pile: VBoxContainer

func _init() -> void:
	layer = COUCHE
	name = "Notifications"
	_pile = VBoxContainer.new()
	_pile.add_theme_constant_override("separation", 10)
	_pile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# En haut à droite, sous l'en-tête : zone libre sur toutes les pages (les
	# boutons d'action sont en bas). La plus récente est en haut.
	add_child(_pile)
	_pile.position = Vector2(1920 - LARGEUR - 36, 100)
	_pile.size = Vector2(LARGEUR, 0)

func nombre() -> int:
	return _pile.get_child_count()

func dernier_texte() -> String:
	if _pile.get_child_count() == 0:
		return ""
	return str(_pile.get_child(0).get_meta("texte", ""))

func afficher(texte: String, genre := Genre.INFO) -> void:
	if texte.strip_edges().is_empty():
		return
	while _pile.get_child_count() >= MAXIMUM:
		var ancienne := _pile.get_child(_pile.get_child_count() - 1)
		_pile.remove_child(ancienne)
		ancienne.queue_free()
	var accent: Color = [Color("e9dbe6"), Color("7ee0a1"), Color("ff8a8a")][genre]
	var carte := PanelContainer.new()
	carte.set_meta("texte", texte)
	carte.custom_minimum_size.x = LARGEUR
	carte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fond := StyleBoxFlat.new()
	fond.bg_color = Color("1a0d1ef2")
	fond.border_color = Color(accent, 0.45)
	fond.set_border_width_all(1)
	fond.set_corner_radius_all(14)
	fond.set_content_margin_all(14)
	fond.shadow_color = Color(0, 0, 0, 0.45)
	fond.shadow_size = 12
	carte.add_theme_stylebox_override("panel", fond)
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 12)
	carte.add_child(ligne)
	var pastille := Label.new()
	pastille.text = ["i", "✓", "!"][genre]
	pastille.custom_minimum_size = Vector2(28, 28)
	pastille.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pastille.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pastille.add_theme_font_size_override("font_size", 18)
	pastille.add_theme_color_override("font_color", accent)
	ligne.add_child(pastille)
	var libelle := Label.new()
	libelle.text = texte
	libelle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	libelle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	libelle.add_theme_font_size_override("font_size", 19)
	libelle.add_theme_color_override("font_color", Color("f4eaf2"))
	ligne.add_child(libelle)
	carte.modulate.a = 0.0
	_pile.add_child(carte)
	_pile.move_child(carte, 0)
	var apparition := create_tween()
	apparition.tween_property(carte, "modulate:a", 1.0, 0.18)
	var duree := 5.0 if genre == Genre.ERREUR else 3.5
	get_tree().create_timer(duree).timeout.connect(_retirer.bind(carte))

func _retirer(carte: Variant) -> void:
	# Liée au minuteur : la carte a pu être libérée entre-temps (pile pleine).
	if not is_instance_valid(carte):
		return
	var fondu := create_tween()
	fondu.tween_property(carte, "modulate:a", 0.0, 0.25)
	fondu.tween_callback(carte.queue_free)
