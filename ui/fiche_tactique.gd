class_name FicheTactique
extends PanelContainer

const LARGEUR := 512.0

const FOND := InfobulleSort.FOND
const CUIVRE := InfobulleSort.CUIVRE
const DORE := InfobulleSort.DORE
const TEXTE := InfobulleSort.TEXTE
const SECONDAIRE := InfobulleSort.SECONDAIRE
const COULEURS := InfobulleSort.COULEURS

const COULEUR_PV := Color("#ff7777")
const COULEUR_PA := InfobulleSort.COULEUR_PA
const COULEUR_PM := InfobulleSort.COULEUR_PM
const COULEUR_BOUCLIER := Color("#db91ef")
const COULEUR_ENTRAVE := Color("#79c96a")

var cadre_reference: Control

var titre: Label
var portrait: TextureRect

var valeur_pv: Label
var valeur_bouclier: Label

var valeur_pa: Label
var valeur_pm: Label
var valeur_emprise: Label
var valeur_entrave: Label
var valeur_tenacite: Label

var valeurs_densites: Array[Label] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 25

	custom_minimum_size.x = LARGEUR

	var style := StyleBoxFlat.new()

	style.bg_color = FOND
	style.border_color = CUIVRE

	style.set_border_width_all(2)
	style.set_corner_radius_all(7)
	style.set_content_margin_all(12)

	style.shadow_color = Color(0, 0, 0, 0.4)
	style.shadow_size = 5
	style.shadow_offset = Vector2(0, 3)

	var cadre := StyleBoxTexture.new()
	cadre.texture=preload("res://ui/rang/cadre.png")
	cadre.set_texture_margin_all(70)
	cadre.set_content_margin_all(25)
	add_theme_stylebox_override("panel",cadre)

	var contenu := VBoxContainer.new()
	contenu.add_theme_constant_override("separation", 7)

	add_child(contenu)

	creer_entete(contenu)
	ajouter_separateur(contenu)

	creer_caracteristiques(contenu)
	ajouter_separateur(contenu)

	creer_densites(contenu)

	# Aucun élément de la fiche ne bloque la souris.
	ignorer_souris(self)

	hide()
	set_process(false)


func creer_entete(parent: VBoxContainer) -> void:
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 10)

	parent.add_child(ligne)

	portrait = TextureRect.new()

	portrait.custom_minimum_size = Vector2(62, 62)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

	ligne.add_child(portrait)

	var informations := VBoxContainer.new()

	informations.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	informations.add_theme_constant_override("separation", 3)

	ligne.add_child(informations)

	titre = ajouter_texte(
		informations,
		"",
		DORE,
		19
	)

	var points := HBoxContainer.new()
	points.alignment = BoxContainer.ALIGNMENT_CENTER
	points.add_theme_constant_override("separation", 7)

	informations.add_child(points)

	ajouter_embleme(
		points,
		Embleme.Forme.COEUR,
		COULEUR_PV,
		24.0
	)

	valeur_pv = ajouter_texte(
		points,
		"",
		COULEUR_PV,
		16
	)

	var espace := Control.new()
	espace.custom_minimum_size.x = 8.0

	points.add_child(espace)

	ajouter_embleme(
		points,
		Embleme.Forme.BOUCLIER,
		COULEUR_BOUCLIER,
		24.0
	)

	valeur_bouclier = ajouter_texte(
		points,
		"0",
		COULEUR_BOUCLIER,
		16
	)


func creer_caracteristiques(
	parent: VBoxContainer
) -> void:
	var ligne := HBoxContainer.new()

	ligne.add_theme_constant_override("separation", 4)

	parent.add_child(ligne)

	valeur_pa = creer_statistique(
		ligne,
		"PA",
		Embleme.Forme.ETOILE,
		COULEUR_PA
	)

	valeur_pm = creer_statistique(
		ligne,
		"PM",
		Embleme.Forme.BOTTE,
		COULEUR_PM
	)

	valeur_emprise = creer_statistique(
		ligne,
		"Emprise",
		Embleme.Forme.ANCRE,
		DORE
	)

	valeur_entrave = creer_statistique(
		ligne,
		"Entrave",
		Embleme.Forme.ENTRAVE,
		COULEUR_ENTRAVE
	)

	valeur_tenacite = creer_statistique(
		ligne,
		"Ténacité",
		Embleme.Forme.TENACITE,
		DORE
	)


func creer_densites(parent: VBoxContainer) -> void:
	valeurs_densites.append(ajouter_texte(parent,"",DORE,16))

func creer_statistique(
	parent: HBoxContainer,
	nom: String,
	forme: Embleme.Forme,
	couleur: Color
) -> Label:
	var colonne := VBoxContainer.new()

	colonne.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colonne.alignment = BoxContainer.ALIGNMENT_CENTER
	colonne.add_theme_constant_override("separation", 2)

	parent.add_child(colonne)

	var ligne_icone := HBoxContainer.new()

	ligne_icone.alignment = BoxContainer.ALIGNMENT_CENTER

	colonne.add_child(ligne_icone)

	ajouter_embleme(
		ligne_icone,
		forme,
		couleur,
		29.0
	)

	var valeur := ajouter_texte(
		colonne,
		"0",
		couleur,
		18
	)

	if not nom.is_empty():
		ajouter_texte(
			colonne,
			nom,
			SECONDAIRE,
			12
		)

	return valeur


func ajouter_embleme(
	parent: Container,
	forme: Embleme.Forme,
	couleur: Color,
	taille: float
) -> void:
	var support := Control.new()

	support.custom_minimum_size = Vector2(taille, taille)
	support.mouse_filter = Control.MOUSE_FILTER_IGNORE

	parent.add_child(support)

	var embleme := Embleme.new(forme)

	embleme.teinte = couleur

	embleme.position = Vector2(
		taille / 2.0,
		taille / 2.0
	)

	# Les emblèmes sont dessinés dans un espace
	# d'environ 480 pixels.
	embleme.scale = Vector2.ONE * (taille / 480.0)

	support.add_child(embleme)


func ajouter_texte(
	parent: Container,
	contenu: String,
	couleur: Color,
	taille: int
) -> Label:
	var label := Label.new()

	label.text = contenu

	label.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)

	label.vertical_alignment = (
		VERTICAL_ALIGNMENT_CENTER
	)

	label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	label.add_theme_font_size_override(
		"font_size",
		taille
	)

	label.add_theme_color_override(
		"font_color",
		couleur
	)

	parent.add_child(label)

	return label


func ajouter_separateur(parent: Container) -> void:
	var separation := HSeparator.new()

	var style := StyleBoxLine.new()

	style.color = CUIVRE.darkened(0.25)
	style.thickness = 1

	separation.add_theme_stylebox_override(
		"separator",
		style
	)

	parent.add_child(separation)


func afficher(
	entite: Entite,
	definition: DefinitionCombattant,
	cadre: Control
) -> void:
	if entite == null or entite.pv <= 0:
		masquer()
		return

	cadre_reference = cadre

	titre.text = entite.nom+(" · "+definition.nom if definition else "")

	# Afficher le portrait lorsqu'il existe.
	portrait.texture = (
		definition.portrait
		if definition != null
		else null
	)

	portrait.visible = portrait.texture != null

	valeur_pv.text = "%d / %d PV" % [
		entite.pv,
		entite.pv_max
	]

	valeur_bouclier.text = str(
		entite.total_bouclier()
	)

	valeur_pa.text = "%d/%d" % [
		entite.pa,
		entite.pa_max
	]

	valeur_pm.text = "%d/%d" % [
		entite.pm,
		entite.pm_max
	]

	var carac := entite.caracteristiques

	valeur_emprise.text = str(carac.emprise)
	valeur_entrave.text = str(carac.entrave)
	valeur_tenacite.text = str(carac.tenacite)

	valeurs_densites[0].text = "Résistances : %s" % str(carac.densite_generale)

	show()

	reset_size()
	size = get_combined_minimum_size()

	positionner()

	set_process(true)


## Place fixe, hors du plateau : en haut à droite, sous le compteur du tour.
## Si la barre de combat a été déplacée à cet endroit, la fiche passe en haut
## à gauche, sous la frise des portraits.
const POSITION_DROITE_Y := 84.0
const POSITION_GAUCHE_Y := 112.0
const MARGE_ECRAN := 14.0


func positionner() -> void:
	var ecran := get_viewport_rect().size
	var place := Rect2(Vector2(ecran.x - size.x - MARGE_ECRAN, POSITION_DROITE_Y), size)
	if is_instance_valid(cadre_reference) and cadre_reference.visible \
			and cadre_reference.get_global_rect().intersects(place):
		place.position = Vector2(MARGE_ECRAN, POSITION_GAUCHE_Y)
	global_position = place.position.clamp(Vector2.ZERO, (ecran - size).max(Vector2.ZERO))


func _process(_delta: float) -> void:
	positionner()


func masquer() -> void:
	hide()
	set_process(false)


func ignorer_souris(noeud: Node) -> void:
	if noeud is Control:
		(noeud as Control).mouse_filter = (
			Control.MOUSE_FILTER_IGNORE
		)

	for enfant in noeud.get_children():
		ignorer_souris(enfant)
