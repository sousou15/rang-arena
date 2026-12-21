class_name BoutonFinTour
extends Control
# Cadran de fin de tour : anneau du chrono pendant ton tour,
# sablier pendant le tour adverse. Clic pour finir le tour.

signal fin_demandee

const DIAMETRE := 72.0
const RAYON_LUNETTE := DIAMETRE / 2.0 - 4.0
const EPAISSEUR_LUNETTE := 6.0
const RAYON_ANNEAU := 23.0
const EPAISSEUR_ANNEAU := 7.0
const TAILLE_CHIFFRES := 18
const SEUIL_ALERTE := 15.0
# Sablier : demi-largeur et demi-hauteur du verre, temps d'écoulement
const SABLIER_L := 8.0
const SABLIER_H := 12.0
const DUREE_SABLIER := 3.0
const DUREE_RETOURNEMENT := 0.4

const COULEUR_NORMALE := Color(0.72, 0.85, 0.45)
const COULEUR_ALERTE := Color(0.62, 0.42, 0.85)
const COULEUR_PISTE := Color(0.29, 0.24, 0.28)
const COULEUR_ATTENTE := Color(0.38, 0.35, 0.4)
const COULEUR_FOND := Color(0.14, 0.1, 0.17)
const COULEUR_SURVOL := Color(1, 1, 1, 0.08)
const COULEUR_SABLE := Color(1.0, 0.85, 0.3)
const COULEUR_VERRE := Color(0.85, 0.8, 0.92, 0.25)
const COULEUR_BORD_VERRE := Color(1.0, 0.96, 0.85, 0.6)
const COULEUR_FOND_INFOBULLE := Color(0.2, 0.14, 0.26, 0.96)
const COULEUR_TEXTE_INFOBULLE := Color(0.95, 0.82, 0.55)

var restant := 0.0
var total := 1.0
var actif := true
var survol := false
# 0 = tout le sable en haut, 1 = tout en bas
var sable := 0.0
# Avancement du retournement (0 à 1), -1 quand le sablier ne tourne pas
var retournement := -1.0
var police := FontVariation.new()
var texte_placement := ""

func _ready():
	custom_minimum_size = Vector2(DIAMETRE, DIAMETRE)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(changer_survol.bind(true))
	mouse_exited.connect(changer_survol.bind(false))
	police.base_font = ThemeDB.fallback_font
	police.variation_embolden = 0.8
	preparer_infobulle()


# L'infobulle prend le style de la barre de sorts : violet sombre et cuivre
func preparer_infobulle():
	var style := StyleBoxFlat.new()
	style.bg_color = COULEUR_FOND_INFOBULLE
	style.border_color = Tube.CUIVRE
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(6)
	style.content_margin_left = 10
	style.content_margin_right = 10
	var habillage := Theme.new()
	habillage.set_stylebox("panel", "TooltipPanel", style)
	habillage.set_color("font_color", "TooltipLabel", COULEUR_TEXTE_INFOBULLE)
	habillage.set_font_size("font_size", "TooltipLabel", 14)
	theme = habillage
	tooltip_text = "Fin de tour"


func changer_survol(valeur: bool):
	survol = valeur
	queue_redraw()


func _gui_input(event):
	if event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT and actif:
		fin_demandee.emit()
		accept_event()


func mettre_a_jour(
	p_restant: float,
	p_total: float,
	p_actif: bool,
	nom_actif: String
):
	texte_placement = ""

	restant = p_restant
	total = maxf(p_total, 0.001)
	actif = p_actif

	if actif:
		tooltip_text = "Fin de tour (%s)" % OS.get_keycode_string(Preferences.options.touches[10])
	else:
		tooltip_text = "Tour de %s" % nom_actif

	queue_redraw()


func _process(delta):
	if actif:
		sable = 0.0
		retournement = -1.0
		return
	if retournement >= 0.0:
		retournement += delta / DUREE_RETOURNEMENT
		if retournement >= 1.0:
			retournement = -1.0
			sable = 0.0
	else:
		sable += delta / DUREE_SABLIER
		if sable >= 1.0:
			sable = 1.0
			retournement = 0.0


func _draw():
	var centre := size / 2.0
	draw_circle(centre, RAYON_LUNETTE, COULEUR_FOND)
	if survol and actif:
		draw_circle(centre, RAYON_LUNETTE, COULEUR_SURVOL)
	if actif:
		dessiner_chrono(centre)
	else:
		dessiner_sablier(centre)
	dessiner_lunette(centre)


# Anneau de cuivre, avec un reflet en haut à gauche et un contour sombre
func dessiner_lunette(centre: Vector2):
	var bord_ext := RAYON_LUNETTE + EPAISSEUR_LUNETTE / 2.0
	var bord_int := RAYON_LUNETTE - EPAISSEUR_LUNETTE / 2.0
	draw_arc(centre, RAYON_LUNETTE, 0.0, TAU, 64, Tube.CUIVRE, EPAISSEUR_LUNETTE, true)
	draw_arc(
		centre, RAYON_LUNETTE + 1.0, PI * 1.05, PI * 1.45, 16,
		Tube.CUIVRE_CLAIR, 2.0, true
	)
	draw_arc(centre, bord_ext, 0.0, TAU, 64, Tube.CUIVRE_SOMBRE, 1.0, true)
	draw_arc(centre, bord_int, 0.0, TAU, 64, Tube.CUIVRE_SOMBRE, 1.0, true)


func dessiner_chrono(centre: Vector2):
	draw_arc(
		centre,
		RAYON_ANNEAU,
		0.0,
		TAU,
		64,
		COULEUR_PISTE,
		EPAISSEUR_ANNEAU,
		true
	)

	var part := clampf(
		restant / total,
		0.0,
		1.0
	)

	if part > 0.0:
		var couleur := (
			COULEUR_ALERTE
			if restant <= SEUIL_ALERTE
			else COULEUR_NORMALE
		)

		draw_arc(
			centre,
			RAYON_ANNEAU,
			-PI / 2.0,
			-PI / 2.0 + TAU * part,
			64,
			couleur,
			EPAISSEUR_ANNEAU,
			true
		)

	var texte := str(ceili(restant))

	var largeur := police.get_string_size(
		texte,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		TAILLE_CHIFFRES
	).x

	var ligne_base := centre.y + (
		police.get_ascent(TAILLE_CHIFFRES)
		- police.get_descent(TAILLE_CHIFFRES)
	) / 2.0

	if not texte_placement.is_empty():
		ligne_base -= 6.0

	var position_texte := Vector2(
		centre.x - largeur / 2.0,
		ligne_base
	)

	draw_string_outline(
		police,
		position_texte,
		texte,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		TAILLE_CHIFFRES,
		4,
		Color(0.15, 0.0, 0.2, 0.9)
	)

	draw_string(
		police,
		position_texte,
		texte,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		TAILLE_CHIFFRES,
		Color.WHITE
	)

	if not texte_placement.is_empty():
		var taille := 9

		var largeur_placement := police.get_string_size(
			texte_placement,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			taille
		).x

		draw_string(
			police,
			Vector2(
				centre.x - largeur_placement / 2.0,
				centre.y + 13.0
			),
			texte_placement,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			taille,
			COULEUR_TEXTE_INFOBULLE
		)


func dessiner_sablier(centre: Vector2):
	draw_arc(centre, RAYON_ANNEAU, 0.0, TAU, 64, COULEUR_ATTENTE, EPAISSEUR_ANNEAU, true)

	# Pendant le retournement, tout le sablier tourne d'un demi-tour
	var angle := 0.0
	if retournement >= 0.0:
		angle = PI * ease(retournement, -2.0)
	draw_set_transform(centre, angle, Vector2.ONE)

	var l := SABLIER_L
	var h := SABLIER_H
	var bulbe_haut := PackedVector2Array([Vector2(-l, -h), Vector2(l, -h), Vector2.ZERO])
	var bulbe_bas := PackedVector2Array([Vector2(-l, h), Vector2(l, h), Vector2.ZERO])
	draw_colored_polygon(bulbe_haut, COULEUR_VERRE)
	draw_colored_polygon(bulbe_bas, COULEUR_VERRE)

	# Sable du haut : un triangle qui rétrécit vers le goulot
	var reste_haut := sqrt(1.0 - sable)
	if reste_haut > 0.05:
		draw_colored_polygon(PackedVector2Array([
			Vector2(-l * reste_haut, -h * reste_haut),
			Vector2(l * reste_haut, -h * reste_haut),
			Vector2.ZERO,
		]), COULEUR_SABLE)
	# Sable du bas : un tas qui monte depuis le fond
	var monte := 1.0 - sqrt(1.0 - sable)
	if monte > 0.05:
		var haut_tas := h * (1.0 - monte)
		draw_colored_polygon(PackedVector2Array([
			Vector2(-l, h), Vector2(l, h),
			Vector2(l * (1.0 - monte), haut_tas),
			Vector2(-l * (1.0 - monte), haut_tas),
		]), COULEUR_SABLE)
	# Le filet de sable qui tombe
	if sable > 0.0 and sable < 1.0 and retournement < 0.0:
		draw_line(Vector2.ZERO, Vector2(0, h * (1.0 - monte)), COULEUR_SABLE, 1.2)

	draw_polyline(_ferme(bulbe_haut), COULEUR_BORD_VERRE, 1.0, true)
	draw_polyline(_ferme(bulbe_bas), COULEUR_BORD_VERRE, 1.0, true)

	# Montants et plaques en cuivre
	for cote in [-1.0, 1.0]:
		draw_line(
			Vector2(cote * (l + 2.0), -h), Vector2(cote * (l + 2.0), h),
			Tube.CUIVRE, 2.0
		)
	for y in [-h - 3.0, h - 0.5]:
		var plaque := Rect2(-l - 4.0, y, l * 2.0 + 8.0, 3.5)
		draw_rect(plaque, Tube.CUIVRE)
		draw_rect(Rect2(plaque.position, Vector2(plaque.size.x, 1.0)), Tube.CUIVRE_CLAIR)
		draw_rect(plaque, Tube.CUIVRE_SOMBRE, false, 1.0)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _ferme(points: PackedVector2Array) -> PackedVector2Array:
	var resultat := points.duplicate()
	resultat.append(points[0])
	return resultat


func mettre_a_jour_placement(
	p_restant: float,
	p_total: float,
	p_pret: bool
) -> void:
	mettre_a_jour(
		p_restant,
		p_total,
		true,
		""
	)

	if p_pret:
		texte_placement = "PRÊT"
		tooltip_text = "Annuler la préparation (%s)" % OS.get_keycode_string(Preferences.options.touches[10])
	else:
		texte_placement = "%s : PRÊT" % OS.get_keycode_string(Preferences.options.touches[10])
		tooltip_text = "Se déclarer prêt (%s)" % OS.get_keycode_string(Preferences.options.touches[10])

	queue_redraw()
