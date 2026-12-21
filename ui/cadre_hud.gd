class_name CadreHud
extends Control
# Cadre unique en cuivre au pied de l'écran. Il porte le cadran, les fioles
# et la grille de sorts. Sa barre du bas passe sous le bord de l'écran.

const TEXTURE := preload("res://ui/cadre_sorts.png")
const ECHELLE := 0.45

# Repères mesurés dans cadre_sorts.png, en pixels de l'image
const IMG_HAUT := 93.0  # sommet du cadre
const IMG_DESSOUS_BARRE_HAUT := 185.0
const IMG_BORD_ECRAN := 479.0  # haut de la barre du bas : posé sur le bord
const IMG_CENTRE_ENGRENAGE := 362.0
# Morceaux de l'image : embouts (engrenages), motif répété, plaque centrale
const IMG_EMBOUT_GAUCHE := Rect2(16, 0, 321, 724)
const IMG_EMBOUT_DROIT := Rect2(1835, 0, 321, 724)
const IMG_MOTIF := Rect2(337, 0, 310, 724)
const IMG_PLAQUE := Rect2(1010, 0, 152, 724)
# Largeur occupée par l'engrenage, depuis le bord extérieur de l'embout
const IMG_EPAISSEUR_COTE := 174.0
# Le fond violet commence sous la courbe de l'embout
const IMG_DEBUT_FOND := 90.0

const MARGE_INTERIEURE := 10.0
const ECART := 18.0
# Espace entre le pied des fioles et le bord de l'écran
const MARGE_BAS_FIOLES := 6.0
const OMBRE_DECALAGES: Array[Vector2] = [Vector2(0, 5), Vector2(0, -2)]
const COULEUR_OMBRE := Color(0, 0, 0, 0.4)
const COULEUR_FOND := Color(0.2, 0.14, 0.26, 0.96)

var elements: Array = []
var texture: ImageTexture
var style_fond := StyleBoxFlat.new()


func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Versions réduites de l'image : le cuivre reste net une fois rétréci
	var image := TEXTURE.get_image()
	image.generate_mipmaps()
	texture = ImageTexture.create_from_image(image)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	var rayon := roundi((IMG_CENTRE_ENGRENAGE - IMG_DESSOUS_BARRE_HAUT) * ECHELLE)
	style_fond.bg_color = COULEUR_FOND
	style_fond.corner_radius_top_left = rayon
	style_fond.corner_radius_top_right = rayon


# Range les éléments de gauche à droite dans le cadre
func ranger(p_elements: Array):
	elements = p_elements
	for element: Control in elements:
		element.reparent(self, false)
		element.set_anchors_preset(Control.PRESET_TOP_LEFT)
		# Les éléments gardent leur propre filtrage d'image
		element.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	disposer()


func disposer():
	var bord := IMG_EPAISSEUR_COTE * ECHELLE + MARGE_INTERIEURE
	var largeur := bord * 2.0 + ECART * (elements.size() - 1)
	for element: Control in elements:
		largeur += element.get_combined_minimum_size().x
	var hauteur := (IMG_BORD_ECRAN - IMG_HAUT) * ECHELLE

	# Centré en bas de l'écran
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = -largeur / 2.0
	offset_right = largeur / 2.0
	offset_top = -hauteur
	offset_bottom = 0.0

	# Axe commun : la hauteur du centre du verre de la vie
	var pied_fioles := hauteur - MARGE_BAS_FIOLES
	var axe := pied_fioles - (
		Fiole.HAUTEUR - Fiole.CENTRE_TEXTE.y * Fiole.ECHELLE
	)
	var x := bord
	for element: Control in elements:
		var taille := element.get_combined_minimum_size()
		element.size = taille
		if element is Hud:
			element.position = Vector2(x, pied_fioles - taille.y)
		else:
			element.position = Vector2(x, axe - taille.y / 2.0)
		x += taille.x + ECART
	queue_redraw()


func _draw():
	var haut_fond := (
		(IMG_DESSOUS_BARRE_HAUT + 150.0) / 2.0 - IMG_HAUT
	) * ECHELLE
	var marge_fond := (IMG_DEBUT_FOND - IMG_EMBOUT_GAUCHE.position.x) * ECHELLE
	draw_style_box(style_fond, Rect2(
		marge_fond, haut_fond, size.x - marge_fond * 2.0, size.y - haut_fond
	))
	# La silhouette du cadre, assombrie et décalée, donne la profondeur
	for decalage in OMBRE_DECALAGES:
		dessiner_cadre(decalage, COULEUR_OMBRE)
	dessiner_cadre(Vector2.ZERO, Color.WHITE)


func dessiner_cadre(decalage: Vector2, teinte: Color):
	var y := -IMG_HAUT * ECHELLE + decalage.y
	var hauteur := IMG_MOTIF.size.y * ECHELLE
	var largeur_embout := IMG_EMBOUT_GAUCHE.size.x * ECHELLE

	# Le motif du milieu, répété autant que nécessaire
	var debut := largeur_embout
	var fin := size.x - largeur_embout
	var x := debut
	while x < fin - 0.5:
		var longueur := minf(IMG_MOTIF.size.x * ECHELLE, fin - x)
		var source := Rect2(
			IMG_MOTIF.position, Vector2(longueur / ECHELLE, IMG_MOTIF.size.y)
		)
		draw_texture_rect_region(
			texture, Rect2(x + decalage.x, y, longueur, hauteur), source, teinte
		)
		x += longueur

	draw_texture_rect_region(
		texture, Rect2(decalage.x, y, largeur_embout, hauteur),
		IMG_EMBOUT_GAUCHE, teinte
	)
	draw_texture_rect_region(
		texture, Rect2(fin + decalage.x, y, largeur_embout, hauteur),
		IMG_EMBOUT_DROIT, teinte
	)
	var largeur_plaque := IMG_PLAQUE.size.x * ECHELLE
	draw_texture_rect_region(
		texture,
		Rect2(size.x / 2.0 - largeur_plaque / 2.0 + decalage.x, y, largeur_plaque, hauteur),
		IMG_PLAQUE, teinte
	)
