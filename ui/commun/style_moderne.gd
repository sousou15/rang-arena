class_name StyleModerne
extends RefCounted
## Style « interface moderne » partagé (v0.6.5.1) : panneaux sombres
## translucides à bordure dorée fine, boutons plats. Sans dépendance au menu,
## pour que les fenêtres, le menu Amis ou un futur lanceur aient le même rendu.

const OR := Color("f0b85a")
const TEXTE := Color("f4eaf2")
const TEXTE_DOUX := Color("e2d3de")

static var _police_grasse: FontVariation

## Police par défaut, en gras.
static func police_grasse() -> Font:
	if _police_grasse == null:
		_police_grasse = FontVariation.new()
		_police_grasse.base_font = ThemeDB.fallback_font
		_police_grasse.variation_embolden = 0.7
	return _police_grasse

static func boite(fond: Color, bord: Color, rayon := 12, epaisseur := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fond
	s.border_color = bord
	s.set_border_width_all(epaisseur)
	s.set_corner_radius_all(rayon)
	s.set_content_margin_all(10)
	return s

## Fond d'une fenêtre : sombre, bordure dorée discrète, ombre douce.
static func panneau_fenetre() -> StyleBoxFlat:
	var s := boite(Color("170c1bf7"), Color(0.94, 0.72, 0.35, 0.38), 20)
	s.shadow_color = Color(0, 0, 0, 0.55)
	s.shadow_size = 30
	s.shadow_offset = Vector2(0, 8)
	return s

## Filet lumineux doré à poser en haut d'un panneau.
static func filet_lumineux(parent: Control, largeur: float, x := 0.0) -> TextureRect:
	var ligne := TextureRect.new()
	var eclat := GradientTexture2D.new()
	eclat.gradient = Gradient.new()
	eclat.gradient.set_color(0, Color(1, 0.84, 0.55, 0))
	eclat.gradient.add_point(0.5, Color(1, 0.88, 0.63, 0.9))
	eclat.gradient.set_color(eclat.gradient.get_point_count() - 1, Color(1, 0.84, 0.55, 0))
	ligne.texture = eclat
	ligne.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ligne.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(ligne)
	ligne.position = Vector2(x, 0)
	ligne.size = Vector2(largeur, 2)
	return ligne

## Habille un bouton : principal (magenta plat), secondaire, danger (rouge
## discret) ou pointille.
static func bouton(b: Button, genre := "secondaire") -> void:
	b.add_theme_font_size_override("font_size", 26 if genre == "principal" else 21)
	var fonds := {
		"principal": [Color("c42f9c"), Color("dd4bb6"), Color("e98ad0")],
		"secondaire": [Color("1c0f20e6"), Color("2c1a31f0"), Color(1, 1, 1, 0.2)],
		"danger": [Color("1c0f20e6"), Color("3a141cf0"), Color(1, 0.47, 0.47, 0.4)],
		"pointille": [Color(0, 0, 0, 0), Color(0.94, 0.72, 0.35, 0.1), Color(0.94, 0.72, 0.35, 0.6)],
	}
	var f: Array = fonds[genre]
	for etat in ["normal", "hover", "pressed", "focus", "disabled"]:
		var s := boite(f[1] if etat in ["hover", "pressed"] else f[0], f[2], 14, 2 if genre == "pointille" else 1)
		if etat == "focus":
			s.border_color = OR
		if etat == "disabled":
			s.bg_color = Color(f[0], 0.4)
		b.add_theme_stylebox_override(etat, s)
	var couleur := TEXTE
	if genre == "danger":
		couleur = Color("ffaaaa")
	elif genre == "pointille":
		couleur = Color("f0b85a")
	elif genre == "principal":
		couleur = Color.WHITE
	for cle in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(cle, couleur)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
