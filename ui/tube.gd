class_name Tube
extends Control
# Tube en verre cerclé de cuivre qui relie une petite fiole à la grande.
# Il est dessiné par le code, à la hauteur du centre des petites fioles.

const EPAISSEUR := 9.0
const LARGEUR_BAGUE := 4.0
const HAUTEUR_BAGUE := EPAISSEUR + 5.0
# Longueur cachée sous chaque fiole, pour que le tube s'y emboîte
const ENFONCEMENT := 3.0
# Hauteur de l'axe du tube au-dessus du bas du HUD
const HAUTEUR_AXE := (931.0 - Fiole.CENTRE_TEXTE.y) * Fiole.ECHELLE_PETITE
const CUIVRE := Color(0.78, 0.55, 0.25)
const CUIVRE_CLAIR := Color(0.98, 0.82, 0.5)
const CUIVRE_SOMBRE := Color(0.3, 0.17, 0.07)

var liquide: Color
var clair: Color
var debord_gauche: float
var debord_droit: float


# largeur : place occupée entre les deux fioles
# marge_gauche / marge_droite : vide transparent de la fiole voisine à combler
func _init(
	p_liquide: Color,
	p_clair: Color,
	largeur: float,
	marge_gauche: float,
	marge_droite: float,
):
	liquide = p_liquide
	clair = p_clair
	debord_gauche = marge_gauche + ENFONCEMENT
	debord_droit = marge_droite + ENFONCEMENT
	custom_minimum_size = Vector2(maxf(largeur, 0.0), Fiole.HAUTEUR)


func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_END


func _draw():
	var y := size.y - HAUTEUR_AXE
	var debut := -debord_gauche
	var fin := size.x + debord_droit
	var longueur := fin - debut
	var haut := y - EPAISSEUR / 2.0

	# Le verre, le liquide, puis un reflet clair
	draw_rect(Rect2(debut, haut, longueur, EPAISSEUR), CUIVRE_SOMBRE)
	draw_rect(Rect2(debut, haut + 1.5, longueur, EPAISSEUR - 3.0), liquide)
	draw_rect(Rect2(debut, haut + 2.0, longueur, 1.5), clair)

	# Un embout à chaque bout, une bague au milieu
	dessiner_bague(debut, y)
	dessiner_bague(fin - LARGEUR_BAGUE, y)
	dessiner_bague((debut + fin - LARGEUR_BAGUE) / 2.0, y)


func dessiner_bague(x: float, y: float):
	var zone := Rect2(x, y - HAUTEUR_BAGUE / 2.0, LARGEUR_BAGUE, HAUTEUR_BAGUE)
	draw_rect(zone, CUIVRE)
	draw_rect(Rect2(zone.position, Vector2(LARGEUR_BAGUE, 1.5)), CUIVRE_CLAIR)
	draw_rect(zone, CUIVRE_SOMBRE, false, 1.0)
