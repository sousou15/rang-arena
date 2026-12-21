@tool
extends VBoxContainer

var zone: ZoneEffet
var annulation: EditorUndoRedoManager

var apercu := ApercuZone.new()

var etiquette := Label.new()
var aide := Label.new()
var taille_grille := SpinBox.new()

var bouton_convertir := Button.new()
var bouton_effacer := Button.new()


func _init(
	p_zone: ZoneEffet,
	p_annulation: EditorUndoRedoManager
):
	zone = p_zone
	annulation = p_annulation


func _ready() -> void:
	add_theme_constant_override("separation", 6)

	var titre := Label.new()
	titre.text = "Éditeur de zone — Rang"

	titre.add_theme_font_size_override(
		"font_size", 17
	)

	add_child(titre)

	add_child(etiquette)

	apercu.custom_minimum_size = Vector2(0, 270)
	apercu.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	add_child(apercu)

	apercu.case_cliquee.connect(modifier_case)

	var ligne_taille := HBoxContainer.new()
	add_child(ligne_taille)

	var label_taille := Label.new()
	label_taille.text = "Étendue de la grille"
	label_taille.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ligne_taille.add_child(label_taille)

	taille_grille.min_value = 2
	taille_grille.max_value = 24
	taille_grille.step = 1
	taille_grille.value = 5

	ligne_taille.add_child(taille_grille)

	taille_grille.value_changed.connect(
		func(_valeur: float): actualiser()
	)

	bouton_convertir.text = (
		"Convertir en zone personnalisée"
	)

	bouton_convertir.pressed.connect(convertir)

	add_child(bouton_convertir)

	bouton_effacer.text = "Effacer la zone"

	bouton_effacer.pressed.connect(effacer)

	add_child(bouton_effacer)

	aide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	add_child(aide)

	add_child(HSeparator.new())

	zone.changed.connect(actualiser)

	actualiser()


func actualiser() -> void:
	var personnalisee := (
		zone.forme == ZoneEffet.Forme.PERSONNALISEE
	)

	var cases := zone.decalages()

	etiquette.text = "%s — %d case(s)" % [
		zone.nom_forme(),
		cases.size()
	]

	apercu.configurer(
		cases,
		int(taille_grille.value),
		personnalisee
	)

	bouton_convertir.disabled = personnalisee
	bouton_effacer.disabled = not personnalisee

	if personnalisee:
		aide.text = (
			"Clique sur une case pour l'ajouter "
			+ "ou la retirer."
		)
	else:
		aide.text = (
			"Modifie les paramètres ci-dessous "
			+ "pour redimensionner la forme. "
			+ "Convertis-la pour dessiner librement."
		)


func modifier_case(cellule: Vector2i) -> void:
	if zone.forme != ZoneEffet.Forme.PERSONNALISEE:
		return

	var anciennes: Array[Vector2i] = (
		zone.cases_personnalisees.duplicate()
	)

	var nouvelles: Array[Vector2i] = (
		anciennes.duplicate()
	)

	if cellule in nouvelles:
		nouvelles.erase(cellule)
	else:
		nouvelles.append(cellule)

	enregistrer_cases(anciennes, nouvelles)


func enregistrer_cases(
	anciennes: Array[Vector2i],
	nouvelles: Array[Vector2i]
) -> void:
	annulation.create_action(
		"Modifier la zone d'effet",
		UndoRedo.MERGE_DISABLE,
		zone
	)

	annulation.add_do_property(
		zone,
		"cases_personnalisees",
		nouvelles
	)

	annulation.add_undo_property(
		zone,
		"cases_personnalisees",
		anciennes
	)

	annulation.commit_action()


func convertir() -> void:
	if zone.forme == ZoneEffet.Forme.PERSONNALISEE:
		return

	var anciennes: Array[Vector2i] = (
		zone.cases_personnalisees.duplicate()
	)

	var nouvelles := zone.decalages()

	var ancienne_forme := zone.forme

	annulation.create_action(
		"Personnaliser la zone d'effet",
		UndoRedo.MERGE_DISABLE,
		zone
	)

	annulation.add_do_property(
		zone,
		"cases_personnalisees",
		nouvelles
	)

	annulation.add_do_property(
		zone,
		"forme",
		ZoneEffet.Forme.PERSONNALISEE
	)

	annulation.add_undo_property(
		zone,
		"cases_personnalisees",
		anciennes
	)

	annulation.add_undo_property(
		zone,
		"forme",
		ancienne_forme
	)

	annulation.commit_action()


func effacer() -> void:
	if zone.forme != ZoneEffet.Forme.PERSONNALISEE:
		return

	var anciennes: Array[Vector2i] = (
		zone.cases_personnalisees.duplicate()
	)

	var nouvelles: Array[Vector2i] = []

	enregistrer_cases(anciennes, nouvelles)
