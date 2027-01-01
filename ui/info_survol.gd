class_name InfoSurvol
extends VBoxContainer

const COULEURS := InfobulleSort.COULEURS
const COULEUR_BOUCLIER := Color("#db91ef")
const COULEUR_FATAL := Color("#ff7777")
const COULEUR_VULNERABILITE := Color("#ff9999")

const COULEUR_SOIN := InfobulleSort.COULEUR_SOIN
const COULEUR_NOM := Color("ffe3a3")
const COULEUR_PV := Color("ff9fb0")
const COULEUR_BARRE := Color("e0456a")
const COULEUR_PERTE := Color(1.0, 0.35, 0.42, 0.55)
const COULEUR_FOND_BARRE := Color("1a1024")
const POLICE := preload("res://ui/rang/LiberationSerif-Bold.ttf")
const TAILLE_BARRE := Vector2(132, 8)

var cadre := PanelContainer.new()
var contenu := VBoxContainer.new()
var nom := Label.new()
var ligne_pv := HBoxContainer.new()
var valeur_pv := Label.new()
var ligne_bouclier := HBoxContainer.new()
var valeur_bouclier := Label.new()
var barre := Control.new()
var estimations := VBoxContainer.new()

# Ce que la barre de PV dessine : PV actuels, perte et soin prévus.
var pv := 0
var pv_max := 1
var perte_prevue := 0
var soin_prevu := 0


func _ready() -> void:
	hide()

	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 2)
	z_index = 20

	# Cadre du nouveau style (comme le compteur du tour) : nom, PV, bouclier.
	cadre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cadre.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	var fond := StyleBoxFlat.new()
	fond.bg_color = Color(0.17, 0.12, 0.23, 0.96)
	fond.border_color = Color("c9953f")
	fond.set_border_width_all(2)
	fond.set_corner_radius_all(10)
	fond.shadow_color = Color(0, 0, 0, 0.45)
	fond.shadow_size = 6
	fond.shadow_offset = Vector2(0, 3)
	fond.content_margin_left = 12
	fond.content_margin_right = 12
	fond.content_margin_top = 5
	fond.content_margin_bottom = 7

	cadre.add_theme_stylebox_override("panel", fond)
	add_child(cadre)

	contenu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	contenu.add_theme_constant_override("separation", 2)
	cadre.add_child(contenu)

	nom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nom.add_theme_font_override("font", POLICE)
	nom.add_theme_font_size_override("font_size", 17)
	nom.add_theme_color_override("font_color", COULEUR_NOM)
	nom.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	contenu.add_child(nom)

	for ligne in [ligne_pv, ligne_bouclier]:
		ligne.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ligne.alignment = BoxContainer.ALIGNMENT_CENTER
		ligne.add_theme_constant_override("separation", 5)
		contenu.add_child(ligne)
	ajouter_embleme(ligne_pv, Embleme.Forme.COEUR, COULEUR_PV)
	preparer_valeur(valeur_pv, COULEUR_PV)
	ligne_pv.add_child(valeur_pv)
	ajouter_embleme(ligne_bouclier, Embleme.Forme.BOUCLIER, COULEUR_BOUCLIER)
	preparer_valeur(valeur_bouclier, COULEUR_BOUCLIER)
	ligne_bouclier.add_child(valeur_bouclier)

	barre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barre.custom_minimum_size = TAILLE_BARRE
	barre.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	barre.draw.connect(dessiner_barre)
	contenu.add_child(barre)

	# Chiffres sans arrière-plan.
	estimations.mouse_filter = Control.MOUSE_FILTER_IGNORE
	estimations.add_theme_constant_override("separation", 0)

	add_child(estimations)


func preparer_valeur(label: Label, couleur: Color) -> void:
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", StyleModerne.police_grasse())
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", couleur)


func ajouter_embleme(parent: Control, forme: Embleme.Forme, couleur: Color) -> void:
	var support := Control.new()
	support.custom_minimum_size = Vector2(16, 16)
	support.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(support)
	var embleme := Embleme.new(forme)
	embleme.teinte = couleur
	embleme.scale = Vector2.ONE * 0.032
	embleme.position = Vector2(8, 8)
	support.add_child(embleme)


func afficher(
	entite: Entite,
	point_ecran: Vector2,
	apercu: Dictionary = {}
) -> void:
	nom.text = entite.nom
	valeur_pv.text = "%d / %d" % [entite.pv, entite.pv_max]

	var bouclier := entite.total_bouclier()
	ligne_bouclier.visible = bouclier > 0
	valeur_bouclier.text = "%d bouclier" % bouclier

	pv = entite.pv
	pv_max = maxi(1, entite.pv_max)
	perte_prevue = int(apercu.get("total_max", 0))
	soin_prevu = int(apercu.get("soin_max", 0))
	barre.queue_redraw()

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


## Barre de PV : rose jusqu'aux PV restants, rouge pâle pour la perte prévue,
## vert pour le soin prévu (vol de vie, soins).
func dessiner_barre() -> void:
	var w := TAILLE_BARRE.x
	var h := TAILLE_BARRE.y
	var fond := StyleBoxFlat.new()
	fond.bg_color = COULEUR_FOND_BARRE
	fond.border_color = Color(0.79, 0.58, 0.25, 0.5)
	fond.set_border_width_all(1)
	fond.set_corner_radius_all(4)
	barre.draw_style_box(fond, Rect2(0, 0, w, h))
	var interieur := Rect2(1, 1, w - 2, h - 2)
	var ratio := func(v: int) -> float: return clampf(float(v) / pv_max, 0.0, 1.0) * interieur.size.x
	var apres := maxi(0, pv - perte_prevue)
	barre.draw_rect(Rect2(interieur.position, Vector2(ratio.call(apres), interieur.size.y)), COULEUR_BARRE)
	if perte_prevue > 0:
		barre.draw_rect(Rect2(interieur.position + Vector2(ratio.call(apres), 0), Vector2(ratio.call(pv) - ratio.call(apres), interieur.size.y)), COULEUR_PERTE)
	if soin_prevu > 0:
		var debut: float = ratio.call(apres)
		barre.draw_rect(Rect2(interieur.position + Vector2(debut, 0), Vector2(ratio.call(apres + soin_prevu) - debut, interieur.size.y)), COULEUR_SOIN)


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

	var soin_min: int = apercu.get("soin_min", 0)
	var soin_max: int = apercu.get("soin_max", 0)

	if soin_max > 0:
		ajouter_ligne(
			formater_soin(soin_min, soin_max),
			COULEUR_SOIN,
			20
		)
		if apercu.get("vol_vie", false):
			ajouter_ligne("Vol de vie", COULEUR_SOIN, 12)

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


func formater_soin(minimum: int, maximum: int) -> String:
	if minimum == maximum:
		return "+%d" % minimum
	return "+%d à +%d" % [minimum, maximum]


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
