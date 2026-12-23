class_name ErreurChamp
extends RefCounted
## Message d'erreur collé sous un champ (v0.6.5), réutilisable :
##
##     ErreurChamp.afficher(nom_edit, "Ce nom est déjà pris.")
##
## Le champ prend un liseré rouge et un texte rouge apparaît juste dessous.
## Tout disparaît dès que le joueur modifie le champ, ou avec effacer().

const ROUGE := Color("ff8a8a")
const META := "_erreur_champ"

static func afficher(champ: Control, message: String) -> void:
	if not is_instance_valid(champ) or not champ.get_parent():
		return
	effacer(champ)
	var libelle := Label.new()
	libelle.name = "ErreurChamp"
	libelle.text = message
	libelle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	libelle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	libelle.add_theme_font_size_override("font_size", 19)
	libelle.add_theme_color_override("font_color", ROUGE)
	libelle.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	champ.get_parent().add_child(libelle)
	libelle.position = champ.position + Vector2(4, champ.size.y + 4)
	libelle.size = Vector2(champ.size.x, 28)
	var bord: StyleBox = null
	if champ is LineEdit:
		var actuel := champ.get_theme_stylebox("normal")
		bord = actuel.duplicate() if actuel else StyleBoxFlat.new()
		if bord is StyleBoxFlat:
			bord.border_color = ROUGE
			bord.set_border_width_all(2)
		champ.add_theme_stylebox_override("normal", bord)
		champ.add_theme_stylebox_override("focus", bord)
		champ.text_changed.connect(func(_t): effacer(champ), CONNECT_ONE_SHOT)
	champ.set_meta(META, {"libelle": libelle, "bord": bord != null})

static func effacer(champ: Control) -> void:
	if not is_instance_valid(champ) or not champ.has_meta(META):
		return
	var etat: Dictionary = champ.get_meta(META)
	champ.remove_meta(META)
	if is_instance_valid(etat.libelle):
		etat.libelle.queue_free()
	if etat.bord:
		champ.remove_theme_stylebox_override("normal")
		champ.remove_theme_stylebox_override("focus")

static func a_erreur(champ: Control) -> bool:
	return is_instance_valid(champ) and champ.has_meta(META)

static func texte(champ: Control) -> String:
	if not a_erreur(champ):
		return ""
	var etat: Dictionary = champ.get_meta(META)
	return etat.libelle.text if is_instance_valid(etat.libelle) else ""
