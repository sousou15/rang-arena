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
static func filet_lumineux(parent: Control, largeur: float, x := 0.0, couleur := Color(1, 0.88, 0.63, 0.9)) -> TextureRect:
	var ligne := TextureRect.new()
	var eclat := GradientTexture2D.new()
	eclat.gradient = Gradient.new()
	eclat.gradient.set_color(0, Color(couleur, 0))
	eclat.gradient.add_point(0.5, couleur)
	eclat.gradient.set_color(eclat.gradient.get_point_count() - 1, Color(couleur, 0))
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

# --- v0.6.6 : écrans refaits (personnages, grimoire, salons, historique…) ---

## Couleur d'accent de chaque classe (liserés, étiquettes, cadres de sorts).
const ACCENTS := {
	"flambeur": Color("ff9a4a"),
	"lieur": Color("ffd36e"),
	"siphon": Color("ff7cc4"),
	"lumpen": Color("a8ef74"),
	"farba": Color("cfa6ff"),
	"zoeth": Color("20d9cf"),
}
const VICTOIRE := Color("4aa3ff")
const DEFAITE := Color("ff5a6a")
const ANNULEE := Color("8f8597")
const AZUR := Color("5aa8ff")
const CARMIN := Color("ff5a72")

## Classe sans accent déclaré (ajoutée plus tard) : sa teinte, sinon l'or.
static func accent(classe: String) -> Color:
	if ACCENTS.has(classe):
		return ACCENTS[classe]
	var fiche := CatalogueArena.classe(classe)
	return fiche.teinte.lightened(0.2) if fiche != null else OR

## Panneau des écrans de jeu : fond mauve dégradé vers le noir, bordure dorée
## fine, filet lumineux en haut, ombre. Rend le panneau (les enfants peuvent
## s'y placer en coordonnées locales).
static func panneau_jeu(parent: Control, x: float, y: float, w: float, h: float, rayon := 22,
		bord := Color(0.94, 0.72, 0.35, 0.45), haut := Color(0.19, 0.07, 0.19, 0.95),
		filet := Color(1, 0.88, 0.63, 0.9)) -> Panel:
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	var s := boite(Color(0.07, 0.03, 0.08, 0.95), bord, rayon)
	s.shadow_color = Color(0, 0, 0, 0.5)
	s.shadow_size = 22
	s.shadow_offset = Vector2(0, 10)
	p.add_theme_stylebox_override("panel", s)
	parent.add_child(p)
	p.position = Vector2(x, y)
	p.size = Vector2(w, h)
	# Lueur mauve en haut du panneau, découpée par ses coins arrondis.
	var fond := Panel.new()
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fond.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	var masque := boite(Color.WHITE, Color(0, 0, 0, 0), rayon - 1, 0)
	fond.add_theme_stylebox_override("panel", masque)
	p.add_child(fond)
	fond.position = Vector2(1, 1)
	fond.size = Vector2(w - 2, h - 2)
	var lueur := TextureRect.new()
	var degrade := GradientTexture2D.new()
	degrade.gradient = Gradient.new()
	degrade.gradient.set_color(0, haut)
	degrade.gradient.set_color(1, Color(0.07, 0.03, 0.08, 0.0))
	degrade.fill_from = Vector2(0, 0)
	degrade.fill_to = Vector2(0, 1)
	lueur.texture = degrade
	lueur.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lueur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fond.add_child(lueur)
	lueur.position = Vector2.ZERO
	lueur.size = Vector2(w - 2, minf(h * 0.45, 360.0))
	filet_lumineux(p, w - 100, 50, filet)
	return p

## Libellé simple (police grasse au besoin) placé dans un parent.
static func libelle(parent: Control, t: String, x: float, y: float, w: float, h: float, taille: int,
		couleur := TEXTE, gras := false, alignement := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	if gras:
		l.add_theme_font_override("font", police_grasse())
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.horizontal_alignment = alignement
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	l.position = Vector2(x, y)
	l.size = Vector2(w, h)
	return l

## Petit titre de section en capitales espacées (VOLUME, SORTS DE CLASSE…).
static func surtitre(parent: Control, t: String, x: float, y: float, w := 400.0) -> Label:
	var l := libelle(parent, " ".join(t.to_upper().split("")).replace("   ", "  "), x, y, w, 20, 12,
		Color("f0c27a"), true)
	return l

## Pastille arrondie (rôles, PV, badges).
static func pastille(parent: Control, t: String, x: float, y: float, fond := Color(1, 1, 1, 0.07),
		bord := Color(1, 1, 1, 0.14), couleur := Color("f1dfe9"), taille := 14) -> Panel:
	var largeur := police_grasse().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x + 26
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", boite(fond, bord, 999, 1))
	parent.add_child(p)
	p.position = Vector2(x, y)
	p.size = Vector2(largeur, taille + 16)
	libelle(p, t, 0, 0, largeur, taille + 16, taille, couleur, true, HORIZONTAL_ALIGNMENT_CENTER)
	return p

## Bouton carré à icône (corbeille, couleurs, grimoire…) avec infobulle.
static func bouton_icone(b: Button, aide: String, danger := false) -> void:
	b.tooltip_text = aide
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var bord := Color(1, 0.55, 0.55, 0.28) if danger else Color(0.94, 0.72, 0.35, 0.35)
	var fond := Color(0.16, 0.05, 0.09, 0.9) if danger else Color(0.16, 0.07, 0.18, 0.9)
	for etat in ["normal", "focus", "disabled"]:
		b.add_theme_stylebox_override(etat, boite(fond, bord, 14))
	var survol := boite(fond.lightened(0.12), Color(1, 0.45, 0.45, 0.85) if danger else Color(1, 0.84, 0.55, 0.85), 14)
	survol.shadow_color = Color(1, 0.35, 0.35, 0.35) if danger else Color(0.94, 0.72, 0.35, 0.35)
	survol.shadow_size = 14
	b.add_theme_stylebox_override("hover", survol)
	b.add_theme_stylebox_override("pressed", survol)

## Interrupteur on/off doré (CheckButton restylé).
static func interrupteur(b: CheckButton) -> void:
	b.text = ""
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for etat in ["normal", "hover", "pressed", "focus", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(etat, StyleBoxEmpty.new())
	b.add_theme_icon_override("checked", _icone_interrupteur(true))
	b.add_theme_icon_override("unchecked", _icone_interrupteur(false))
	b.add_theme_icon_override("checked_disabled", _icone_interrupteur(true))
	b.add_theme_icon_override("unchecked_disabled", _icone_interrupteur(false))

static var _interrupteurs := {}

static func _icone_interrupteur(actif: bool) -> Texture2D:
	if _interrupteurs.has(actif):
		return _interrupteurs[actif]
	var w := 56
	var h := 30
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var piste_a := Color("f6c873") if actif else Color(1, 1, 1, 0.08)
	var piste_b := Color("d08a3a") if actif else Color(1, 1, 1, 0.08)
	var bord := Color(1, 0.84, 0.55, 0.9) if actif else Color(1, 1, 1, 0.2)
	var bouton_c := Color("2a1206") if actif else Color("cbb8c7")
	var cx := 41.0 if actif else 15.0
	for y in h:
		for x in w:
			var px := Vector2(x + 0.5, y + 0.5)
			# Piste arrondie.
			var q := Vector2(clampf(px.x, 15, w - 15), 15)
			var d := px.distance_to(q) - 14.5
			var c := Color(0, 0, 0, 0)
			if d < 0.5:
				var interieur := piste_a.lerp(piste_b, px.y / h)
				c = bord if d > -1.0 else interieur
				c.a *= clampf(0.5 - d, 0, 1)
			var db := px.distance_to(Vector2(cx, 15)) - 11
			if db < 0.5:
				var a := clampf(0.5 - db, 0, 1)
				c = c.lerp(Color(bouton_c, 1), a) if c.a > 0 else Color(bouton_c, a)
			img.set_pixel(x, y, c)
	var t := ImageTexture.create_from_image(img)
	_interrupteurs[actif] = t
	return t

## Curseur fin à remplissage doré (HSlider restylé).
static func curseur(s: HSlider) -> void:
	var piste := boite(Color(1, 1, 1, 0.1), Color(0, 0, 0, 0), 3, 0)
	piste.content_margin_top = 3
	piste.content_margin_bottom = 3
	s.add_theme_stylebox_override("slider", piste)
	var rempli := boite(Color("f0b85a"), Color(0, 0, 0, 0), 3, 0)
	rempli.content_margin_top = 3
	rempli.content_margin_bottom = 3
	s.add_theme_stylebox_override("grabber_area", rempli)
	s.add_theme_stylebox_override("grabber_area_highlight", rempli)
	s.add_theme_icon_override("grabber", _poignee())
	s.add_theme_icon_override("grabber_highlight", _poignee())
	s.focus_mode = Control.FOCUS_NONE
	s.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

static var _poignee_tex: Texture2D

static func _poignee() -> Texture2D:
	if _poignee_tex:
		return _poignee_tex
	var n := 22
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var p := Vector2(x + 0.5, y + 0.5)
			var d := p.distance_to(Vector2(11, 11))
			var c := Color(0, 0, 0, 0)
			if d < 10.5:
				var k := clampf(p.distance_to(Vector2(9, 8)) / 11.0, 0, 1)
				c = Color("fff4d6").lerp(Color("f0b85a"), clampf(k * 1.6, 0, 1)).lerp(Color("a8662a"), clampf(k * 1.6 - 1, 0, 1))
				if d > 8.6:
					c = Color("2a1206")
				c.a = clampf(10.5 - d, 0, 1)
			img.set_pixel(x, y, c)
	_poignee_tex = ImageTexture.create_from_image(img)
	return _poignee_tex

## Liste déroulante sombre à bordure dorée (OptionButton restylé).
static func liste(b: OptionButton) -> void:
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", police_grasse())
	b.add_theme_font_size_override("font_size", 16)
	for etat in ["normal", "focus", "disabled"]:
		var s := boite(Color("1a0b1e"), Color(0.94, 0.72, 0.35, 0.4), 10)
		s.content_margin_left = 14
		b.add_theme_stylebox_override(etat, s)
	var survol := boite(Color("241028"), Color(1, 0.84, 0.55, 0.8), 10)
	survol.content_margin_left = 14
	b.add_theme_stylebox_override("hover", survol)
	b.add_theme_stylebox_override("pressed", survol)
	for cle in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(cle, Color("ffe6b0"))
	var popup := b.get_popup()
	popup.add_theme_stylebox_override("panel", boite(Color("1a0b1ef8"), Color(0.94, 0.72, 0.35, 0.45), 10))
	popup.add_theme_stylebox_override("hover", boite(Color(0.94, 0.72, 0.35, 0.18), Color(0, 0, 0, 0), 6, 0))
	popup.add_theme_color_override("font_color", TEXTE)
	popup.add_theme_color_override("font_hover_color", Color.WHITE)
	popup.add_theme_font_size_override("font_size", 16)

## Champ de saisie sombre (LineEdit restylé).
static func champ(e: LineEdit) -> void:
	for etat in ["normal", "read_only"]:
		var s := boite(Color(0.04, 0.016, 0.05, 0.7), Color(1, 1, 1, 0.16), 10)
		s.content_margin_left = 14
		e.add_theme_stylebox_override(etat, s)
	var f := boite(Color(0.04, 0.016, 0.05, 0.8), Color(0.94, 0.72, 0.35, 0.8), 10)
	f.content_margin_left = 14
	e.add_theme_stylebox_override("focus", f)
	e.add_theme_font_size_override("font_size", 16)
	e.add_theme_color_override("font_color", TEXTE)
	e.add_theme_color_override("font_placeholder_color", Color("8f7d8c"))

## Style des infobulles natives (tooltip_text) de tout un thème.
static func infobulles(theme: Theme) -> void:
	var s := boite(Color("1b0c1ff5"), Color(0.94, 0.72, 0.35, 0.45), 8)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 7
	s.content_margin_bottom = 7
	theme.set_stylebox("panel", "TooltipPanel", s)
	theme.set_color("font_color", "TooltipLabel", Color("ffe2b0"))
	theme.set_font_size("font_size", "TooltipLabel", 15)
	theme.set_font("font", "TooltipLabel", police_grasse())
