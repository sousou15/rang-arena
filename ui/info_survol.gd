class_name InfoSurvol
extends VBoxContainer

const COULEURS := InfobulleSort.COULEURS
const COULEUR_BOUCLIER := Color("#db91ef")
const COULEUR_FATAL := Color("#ff7777")
const COULEUR_VULNERABILITE := Color("#ff9999")

var cadre := PanelContainer.new()
var etiquette := Label.new()
var estimations := VBoxContainer.new()


func _ready() -> void:
	hide()

	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 2)
	z_index = 20

	# Cadre habituel : nom, PV et bouclier.
	cadre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cadre.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	var fond := StyleBoxFlat.new()
	fond.bg_color = Color(0.12, 0.12, 0.14, 0.92)
	fond.set_corner_radius_all(4)
	fond.set_content_margin_all(8)

	cadre.add_theme_stylebox_override("panel", fond)

	add_child(cadre)

	etiquette.mouse_filter = Control.MOUSE_FILTER_IGNORE

	etiquette.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)

	etiquette.add_theme_font_size_override("font_size", 16)

	cadre.add_child(etiquette)

	# Chiffres sans arrière-plan.
	estimations.mouse_filter = Control.MOUSE_FILTER_IGNORE
	estimations.add_theme_constant_override("separation", 0)

	add_child(estimations)


func afficher(
	entite: Entite,
	point_ecran: Vector2,
	apercu: Dictionary = {}
) -> void:
	var texte := "%s\n%d / %d PV" % [
		entite.nom,
		entite.pv,
		entite.pv_max
	]

	var bouclier := entite.total_bouclier()

	if bouclier > 0:
		texte += "\n%d Bouclier" % bouclier

	etiquette.text = texte

	for enfant in estimations.get_children():
		estimations.remove_child(enfant)
		enfant.queue_free()

	estimations.visible = not apercu.is_empty()

	if not apercu.is_empty():
		afficher_estimations(apercu)

	show()

	reset_size()
	size = get_combined_minimum_size()

	var pos := point_ecran - Vector2(
		size.x / 2.0,
		size.y + 6.0
	)

	var ecran := get_viewport_rect().size

	pos.x = clampf(
		pos.x,
		0.0,
		maxf(0.0, ecran.x - size.x)
	)

	pos.y = clampf(
		pos.y,
		0.0,
		maxf(0.0, ecran.y - size.y)
	)

	position = pos


func afficher_estimations(apercu: Dictionary) -> void:
	if apercu.get("critique", false):
		ajouter_ligne(
			"✦ Critique",
			Color("#f2d85f"),
			13
		)

	var lignes: Array = apercu["lignes"]

	for ligne in lignes:
		var couleur: Color = COULEURS[
			clampi(int(ligne["couleur"]), 0, 4)
		]

		var minimum: int = ligne["minimum"]
		var maximum: int = ligne["maximum"]

		ajouter_ligne(
			formater_intervalle(minimum, maximum),
			couleur,
			22
		)

		var vulnerabilite: int = ligne["vulnerabilite"]

		if vulnerabilite > 0:
			ajouter_ligne(
				"↑ Vulnérabilité +%d %%" % vulnerabilite,
				COULEUR_VULNERABILITE,
				12
			)

	var absorption_min: int = apercu["bouclier_min"]
	var absorption_max: int = apercu["bouclier_max"]

	if absorption_max > 0:
		ajouter_ligne(
			formater_intervalle(
				absorption_min,
				absorption_max
			),
			COULEUR_BOUCLIER,
			17,
			true
		)

	if apercu.get("fatal", false):
		var texte := "☠ Fatal"

		if apercu.get("critique_conditionnel", false):
			texte = "☠ Fatal si critique"

		ajouter_ligne(
			texte,
			COULEUR_FATAL,
			16
		)

	if apercu.get("approximatif", false):
		ajouter_ligne(
			"Estimation approximative",
			Color("#ddd0b5"),
			12
		)


func formater_intervalle(
	minimum: int,
	maximum: int
) -> String:
	if minimum == maximum:
		return "−%d" % minimum if minimum > 0 else "0"

	return "%s à −%d" % [
		"−%d" % minimum if minimum > 0 else "0",
		maximum
	]


func ajouter_ligne(
	texte: String,
	couleur: Color,
	taille: int,
	bouclier: bool = false
) -> void:
	var ligne := HBoxContainer.new()

	ligne.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ligne.alignment = BoxContainer.ALIGNMENT_CENTER
	ligne.add_theme_constant_override("separation", 4)

	estimations.add_child(ligne)

	if bouclier:
		var support := Control.new()
		support.custom_minimum_size = Vector2(22, 22)
		support.mouse_filter = Control.MOUSE_FILTER_IGNORE

		ligne.add_child(support)

		var embleme := Embleme.new(
			Embleme.Forme.BOUCLIER
		)

		embleme.teinte = couleur
		embleme.scale = Vector2.ONE * 0.043
		embleme.position = Vector2(11, 11)

		support.add_child(embleme)

	var label := Label.new()

	label.text = texte
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	label.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)

	label.add_theme_font_size_override(
		"font_size", taille
	)

	label.add_theme_color_override(
		"font_color", couleur
	)

	label.add_theme_color_override(
		"font_outline_color",
		Color(0.08, 0.04, 0.1, 0.95)
	)

	label.add_theme_constant_override(
		"outline_size", 5
	)

	ligne.add_child(label)


func masquer() -> void:
	hide()
