class_name EcranChargement
extends CanvasLayer
## Écran de chargement plein écran, réutilisable (v0.6.5) : fond noir, fiole
## blanche animée et une ligne de texte.
##
##     var ecran := EcranChargement.ouvrir(self, "Connexion au salon…")
##     ecran.texte("Partie trouvée")   # le texte peut changer en cours de route
##     ecran.fermer()
##
## Il bloque les clics dès l'ouverture, mais n'apparaît qu'après `delai`
## secondes : un chargement rapide reste invisible (pas de clignotement).

const COUCHE := 40

var _fond: ColorRect
var _libelle: Label
var _contenu: Control
var _ferme := false

static func ouvrir(parent: Node, texte_initial: String, delai := 0.3) -> EcranChargement:
	var ecran := EcranChargement.new()
	ecran._construire(texte_initial)
	parent.add_child(ecran)
	ecran._apparaitre(delai)
	return ecran

func _construire(texte_initial: String) -> void:
	layer = COUCHE
	name = "EcranChargement"
	_fond = ColorRect.new()
	_fond.color = Color(0.015, 0.008, 0.02)
	_fond.mouse_filter = Control.MOUSE_FILTER_STOP
	_fond.modulate.a = 0.0
	add_child(_fond)
	_fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_contenu = VBoxContainer.new()
	_contenu.alignment = BoxContainer.ALIGNMENT_CENTER
	_contenu.add_theme_constant_override("separation", 22)
	_fond.add_child(_contenu)
	_contenu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fiole := FioleChargement.new()
	fiole.custom_minimum_size = Vector2(120, 120)
	fiole.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_contenu.add_child(fiole)
	# Léger halo blanc derrière la fiole.
	var halo := TextureRect.new()
	var lueur := GradientTexture2D.new()
	lueur.fill = GradientTexture2D.FILL_RADIAL
	lueur.fill_from = Vector2(0.5, 0.5)
	lueur.fill_to = Vector2(0.5, 0.0)
	lueur.gradient = Gradient.new()
	lueur.gradient.set_color(0, Color(1, 1, 1, 0.12))
	lueur.gradient.set_color(1, Color(1, 1, 1, 0.0))
	halo.texture = lueur
	halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	halo.show_behind_parent = true
	fiole.add_child(halo)
	halo.position = Vector2(-90, -90)
	halo.size = Vector2(300, 300)
	_libelle = Label.new()
	_libelle.text = texte_initial
	_libelle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_libelle.add_theme_font_size_override("font_size", 22)
	_libelle.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	_contenu.add_child(_libelle)

func _apparaitre(delai: float) -> void:
	await get_tree().create_timer(delai).timeout
	if _ferme or not is_inside_tree():
		return
	create_tween().tween_property(_fond, "modulate:a", 1.0, 0.2)

## Change le texte affiché sous la fiole.
func texte(t: String) -> void:
	if is_instance_valid(_libelle):
		_libelle.text = t

func est_ouvert() -> bool:
	return not _ferme

## Ferme l'écran (fondu court) puis le libère. Sans effet s'il est déjà fermé.
func fermer() -> void:
	if _ferme:
		return
	_ferme = true
	_fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _fond.modulate.a <= 0.01 or not is_inside_tree():
		queue_free()
		return
	var fondu := create_tween()
	fondu.tween_property(_fond, "modulate:a", 0.0, 0.15)
	fondu.tween_callback(queue_free)
