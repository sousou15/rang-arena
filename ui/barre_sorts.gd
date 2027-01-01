class_name BarreSorts
extends HBoxContainer

signal sort_clique(sort: Sort)

const COLONNES := 10
const RANGEES := 1

# --- Grille des cases ---
const TAILLE_CASE := 52
const ESPACE_CASES_H := 5
const ESPACE_CASES_V := 5
const LARGEUR_GRILLE := COLONNES * TAILLE_CASE + (COLONNES - 1) * ESPACE_CASES_H
const HAUTEUR_GRILLE := RANGEES * TAILLE_CASE + (RANGEES - 1) * ESPACE_CASES_V

const COULEUR_CUIVRE_CLAIR := Color(0.95, 0.82, 0.55)
const COULEUR_CASE := Color(0.12, 0.08, 0.17)
const COULEUR_CASE_SURVOL := Color(0.26, 0.18, 0.34)
const COULEUR_BORD_CASE := Color("b9784a")
const COULEUR_BORD_VIDE := Color(0.3, 0.23, 0.38)
const COULEUR_SELECTION := Color(1.0, 0.82, 0.3)
const DELAI_INFOBULLE := 0.25

var infobulle: InfobulleSort
var etat_infobulle: EtatCombat
var lanceur_infobulle: Entite
var sort_survole: Sort = null

var temps_survol := 0.0
var dernier_alt := false
var actualiser_infobulle := true

var boutons := {}
var grille_cases := GridContainer.new()

var style_normal := creer_style_case(COULEUR_CASE, COULEUR_BORD_CASE, 2)
var style_survol := creer_style_case(COULEUR_CASE_SURVOL, COULEUR_CUIVRE_CLAIR, 2)
var style_choisi := creer_style_case(COULEUR_CASE_SURVOL, COULEUR_SELECTION, 3)
var style_vide := creer_style_case(COULEUR_CASE, COULEUR_BORD_VIDE, 1)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	grille_cases.columns = COLONNES
	grille_cases.add_theme_constant_override("h_separation", ESPACE_CASES_H)
	grille_cases.add_theme_constant_override("v_separation", ESPACE_CASES_V)
	add_child(grille_cases)


func afficher_sorts(sorts: Array[Sort]) -> void:
	for enfant in grille_cases.get_children():
		grille_cases.remove_child(enfant)
		enfant.queue_free()

	boutons.clear()

	for i in COLONNES * RANGEES:
		if i < sorts.size() and sorts[i] != null:
			var bouton := creer_case_sort(sorts[i])
			boutons[sorts[i]] = bouton
			grille_cases.add_child(bouton)
		else:
			grille_cases.add_child(creer_case_vide())

		if i < COLONNES:
			ajouter_touche(
				grille_cases.get_child(i),
				OS.get_keycode_string(Preferences.options.touches[i])
			)


func creer_case_sort(sort: Sort) -> Button:
	var bouton := Button.new()

	bouton.custom_minimum_size = Vector2(
		TAILLE_CASE, TAILLE_CASE
	)

	bouton.focus_mode = Control.FOCUS_NONE
	bouton.clip_text = true
	bouton.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	bouton.tooltip_text = ""

	bouton.add_theme_font_size_override(
		"font_size", 13
	)

	appliquer_style(
		bouton, style_normal, style_survol
	)

	bouton.add_theme_stylebox_override(
		"disabled", style_vide
	)

	if sort.icone != null:
		ajouter_icone(bouton, sort.icone)
		ajouter_relance(bouton)
	else:
		bouton.text = sort.nom

	bouton.pressed.connect(
		func(): sort_clique.emit(sort)
	)

	return bouton


func ajouter_icone(bouton: Button, texture: Texture2D) -> void:
	var icone := TextureRect.new()
	icone.name = "Icone"
	icone.texture = texture
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icone.mouse_filter = Control.MOUSE_FILTER_IGNORE

	bouton.add_child(icone)
	icone.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Laisser le contour de la case visible
	icone.offset_left = 3
	icone.offset_top = 3
	icone.offset_right = -3
	icone.offset_bottom = -3


func ajouter_relance(bouton: Button) -> void:
	var label := Label.new()
	label.name = "Relance"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 5)

	bouton.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.hide()


func creer_case_vide() -> Panel:
	var case_vide := Panel.new()
	case_vide.custom_minimum_size = Vector2(TAILLE_CASE, TAILLE_CASE)
	case_vide.add_theme_stylebox_override("panel", style_vide)
	return case_vide


func ajouter_touche(case_barre: Control, texte: String) -> void:
	var touche := Label.new()
	touche.text = texte
	touche.position = Vector2(4, 0)
	touche.mouse_filter = Control.MOUSE_FILTER_IGNORE

	touche.add_theme_font_size_override("font_size", 13)
	touche.add_theme_color_override("font_color", COULEUR_CUIVRE_CLAIR)
	touche.add_theme_color_override("font_outline_color", Color.BLACK)
	touche.add_theme_constant_override("outline_size", 3)

	case_barre.add_child(touche)


func creer_style_case(fond: Color, bord: Color, epaisseur: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fond
	style.border_color = bord
	style.set_border_width_all(epaisseur)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(1)
	return style


func appliquer_style(bouton: Button, normal: StyleBox, survol: StyleBox) -> void:
	bouton.add_theme_stylebox_override("normal", normal)
	bouton.add_theme_stylebox_override("hover", survol)
	bouton.add_theme_stylebox_override("pressed", survol)


func mettre_a_jour(
		etat: EtatCombat,
		lanceur: Entite,
		selectionne: Sort
	) -> void:
	etat_infobulle = etat
	lanceur_infobulle = lanceur
	actualiser_infobulle = true

	for sort in boutons:
		var bouton: Button = boutons[sort]

		bouton.disabled = not etat.peut_lancer(
			lanceur, sort
		)

		var tours: int = lanceur.relances.get(sort, 0)

		var icone := bouton.get_node_or_null(
			"Icone"
		) as TextureRect

		var label_relance := bouton.get_node_or_null(
			"Relance"
		) as Label

		if icone != null:
			if bouton.disabled:
				icone.modulate = Color(0.35, 0.35, 0.35)
			else:
				icone.modulate = Color.WHITE

			label_relance.visible = tours > 0
			label_relance.text = str(tours)

		else:
			if tours > 0:
				bouton.text = str(tours)
			else:
				bouton.text = sort.nom

		if sort == selectionne:
			appliquer_style(
				bouton, style_choisi, style_choisi
			)
		else:
			appliquer_style(
				bouton, style_normal, style_survol
			)


func initialiser_infobulle(parent: Node) -> void:
	if infobulle != null:
		return

	infobulle = InfobulleSort.new()
	parent.add_child(infobulle)
	

func _process(delta: float) -> void:
	if not Preferences.options.bulles:
		masquer_infobulle()
		return
	if infobulle == null:
		return

	if etat_infobulle == null or lanceur_infobulle == null:
		return

	if not is_visible_in_tree():
		masquer_infobulle()
		return

	var souris := get_global_mouse_position()

	var survole: Sort = null
	var bouton_survole: Button = null

	for sort in boutons:
		var bouton: Button = boutons[sort]

		if bouton.get_global_rect().has_point(souris):
			survole = sort
			bouton_survole = bouton
			break

	if survole == null:
		masquer_infobulle()
		return

	if survole != sort_survole:
		sort_survole = survole
		temps_survol = 0.0
		actualiser_infobulle = true
		infobulle.hide()

	temps_survol += delta

	if temps_survol < DELAI_INFOBULLE:
		return

	var alt := Input.is_key_pressed(KEY_ALT)

	if (
		actualiser_infobulle
		or alt != dernier_alt
		or not infobulle.visible
	):
		infobulle.afficher(
			sort_survole,
			lanceur_infobulle,
			etat_infobulle,
			alt
		)

		dernier_alt = alt
		actualiser_infobulle = false

	positionner_infobulle(bouton_survole)
	

func masquer_infobulle() -> void:
	sort_survole = null
	temps_survol = 0.0

	if infobulle != null:
		infobulle.hide()


func positionner_infobulle(bouton: Button) -> void:
	var rectangle := bouton.get_global_rect()
	var ecran := get_viewport_rect().size

	var x := (
		rectangle.position.x
		+ rectangle.size.x / 2.0
		- infobulle.size.x / 2.0
	)

	var y := (
		rectangle.position.y
		- infobulle.size.y
		- 10.0
	)

	x = clampf(
		x,
		8.0,
		maxf(8.0, ecran.x - infobulle.size.x - 8.0)
	)

	# Barre déplacée en haut de l'écran : l'infobulle passe sous le cadre.
	if y < 8.0:
		var bas := rectangle.end.y
		if get_parent() is Control:
			bas = maxf(bas, (get_parent() as Control).get_global_rect().end.y)
		y = minf(bas + 10.0, ecran.y - infobulle.size.y - 8.0)

	infobulle.position = Vector2(x, y)
