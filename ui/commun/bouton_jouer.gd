class_name BoutonJouer
extends Button
## Grand bouton d'action (v0.6.6) : coins haut gauche et bas droite coupés,
## dégradé magenta, liseré doré, reflet lumineux qui le traverse au survol.
## Sert pour JOUER, LANCER LE COMBAT, Appliquer, Enregistrer…
## Désactivé, il devient sombre et sans halo. Le texte est celui du bouton
## (`text`), dessiné par ce script : IndicateurChargement fonctionne tel quel.

const COUPE := 15.0
const HAUT := Color("ea56c0")
const MILIEU := Color("b72893")
const BAS := Color("8e1a72")
const OR_CLAIR := Color("ffe2a6")
const OR_FONCE := Color("c98a3a")

## Petit triangle « lecture » avant le texte (JOUER).
var triangle := false
## Triangle après le texte au lieu d'avant (écran de connexion).
var triangle_a_droite := false
## Dégradé du fond, modifiable pour un seul bouton (écran de connexion).
var haut := HAUT
var milieu := MILIEU
var bas := BAS
var taille_texte := 26
## Espace ajouté entre les lettres, en pixels.
var espacement := 3.0
var _reflet := -1.0
var _survol := false


func _init(intitule := "", lecture := false) -> void:
	text = intitule
	triangle = lecture
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var vide := StyleBoxEmpty.new()
	for etat in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(etat, vide)
	# Le texte natif reste invisible : _draw le dessine avec l'espacement.
	for cle in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color",
			"font_disabled_color", "font_hover_pressed_color"]:
		add_theme_color_override(cle, Color(0, 0, 0, 0))
	add_theme_font_override("font", StyleModerne.police_grasse())


func _ready() -> void:
	add_theme_font_size_override("font_size", taille_texte)
	mouse_entered.connect(_entrer)
	mouse_exited.connect(func(): _survol = false; queue_redraw())


func _entrer() -> void:
	_survol = true
	queue_redraw()
	if disabled:
		return
	var t := create_tween()
	t.tween_method(func(v: float): _reflet = v; queue_redraw(), -0.4, 1.4, 0.75).set_ease(Tween.EASE_OUT)


func _forme(marge: float) -> PackedVector2Array:
	var w := size.x - marge
	var h := size.y - marge
	var c := COUPE - marge * 0.4
	return PackedVector2Array([
		Vector2(marge + c, marge), Vector2(w, marge), Vector2(w, h - c),
		Vector2(w - c, h), Vector2(marge, h), Vector2(marge, marge + c)])


func _draw() -> void:
	var exterieur := _forme(0)
	var interieur := _forme(2)
	var actif := not disabled
	var eclat := 1.12 if (_survol and actif) else 1.0
	if actif:
		for i in 4:
			var halo := PackedVector2Array()
			for p in exterieur:
				halo.append(p + Vector2(0, 7) + (p - size / 2).normalized() * (5 + i * 5))
			draw_colored_polygon(halo, Color(0.84, 0.19, 0.62, 0.06))
		draw_polygon(exterieur, PackedColorArray([OR_CLAIR, OR_CLAIR, OR_FONCE, OR_FONCE, OR_FONCE, OR_CLAIR]))
		var couleurs := PackedColorArray()
		for p in interieur:
			var k := p.y / size.y
			var c := haut.lerp(milieu, k * 2.0) if k < 0.5 else milieu.lerp(bas, (k - 0.5) * 2.0)
			couleurs.append(Color(c.r * eclat, c.g * eclat, c.b * eclat))
		draw_polygon(interieur, couleurs)
		if _reflet > -0.4 and _reflet < 1.4:
			var x := _reflet * size.x
			var bande := PackedVector2Array()
			for p in [Vector2(x, 2), Vector2(x + size.x * 0.14, 2),
					Vector2(x + size.x * 0.14 - size.y * 0.3, size.y - 2), Vector2(x - size.y * 0.3, size.y - 2)]:
				bande.append(Vector2(clampf(p.x, 3, size.x - 3), p.y))
			draw_colored_polygon(bande, Color(1, 0.96, 0.86, 0.26))
	else:
		draw_colored_polygon(exterieur, Color(1, 1, 1, 0.16))
		draw_colored_polygon(interieur, Color("281430f2"))
	_dessiner_texte(Color.WHITE if actif else Color("8f7d8c"), actif)


func _dessiner_texte(couleur: Color, ombre: bool) -> void:
	var police := StyleModerne.police_grasse()
	var t := taille_texte
	var largeur := 0.0
	for i in text.length():
		largeur += police.get_string_size(text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, t).x
	largeur += espacement * maxf(0, text.length() - 1)
	var largeur_triangle := 30.0 if triangle else 0.0
	var x := (size.x - largeur - largeur_triangle) / 2.0
	var y := (size.y + police.get_ascent(t) - police.get_descent(t)) / 2.0
	var cy := size.y / 2.0
	if triangle and not triangle_a_droite:
		draw_colored_polygon(PackedVector2Array([
			Vector2(x, cy - 10), Vector2(x + 18, cy), Vector2(x, cy + 10)]), couleur)
		x += largeur_triangle
	for i in text.length():
		if ombre:
			draw_char(police, Vector2(x, y + 2), text[i], t, Color(0, 0, 0, 0.3))
		draw_char(police, Vector2(x, y), text[i], t, couleur)
		x += police.get_string_size(text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, t).x + espacement
	if triangle and triangle_a_droite:
		x += 12.0 - espacement
		draw_colored_polygon(PackedVector2Array([
			Vector2(x, cy - 10), Vector2(x + 18, cy), Vector2(x, cy + 10)]), couleur)
