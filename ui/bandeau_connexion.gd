class_name BandeauConnexion
extends CanvasLayer
# Avis de reconnexion affiché au-dessus du menu, du salon et du combat.
# Mauve, cuivre et or, fioles de part et d'autre : identité de Rang Arena.

signal menu_demande

const OR := Color("#eac18a")
const FOND := Color("#251a30")
const CUIVRE := Color("#a56b43")
const TEXTE := Color("#f7e4d7")
const POLICE := preload("res://ui/rang/LiberationSerif-Bold.ttf")

var _titre: Label
var _detail: Label
var _tentative: Label
var _etat: Label
var _bouton: Button


func _ready() -> void:
	layer = 50
	var racine := Control.new()
	racine.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	racine.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(racine)
	var voile := ColorRect.new()
	voile.color = Color(0.06, 0.03, 0.08, 0.62)
	voile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	racine.add_child(voile)
	var cadre := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = FOND
	style.border_color = CUIVRE
	style.set_border_width_all(3)
	style.set_corner_radius_all(14)
	style.shadow_color = Color(0.55, 0.25, 0.65, 0.35)
	style.shadow_size = 18
	cadre.add_theme_stylebox_override("panel", style)
	cadre.position = Vector2(560, 360)
	cadre.size = Vector2(800, 360)
	racine.add_child(cadre)
	_titre = _ligne(cadre, "Connexion perdue", 30, 54, OR)
	_detail = _ligne(cadre, "Tentative de reconnexion…", 110, 32, TEXTE)
	_tentative = _ligne(cadre, "", 170, 26, OR)
	_etat = _ligne(cadre, "", 218, 24, Color("#c9a6d6"))
	_bouton = Button.new()
	_bouton.text = "Menu principal"
	_bouton.position = Vector2(255, 282)
	_bouton.size = Vector2(290, 56)
	_bouton.add_theme_font_size_override("font_size", 24)
	var bouton_style := StyleBoxFlat.new()
	bouton_style.bg_color = Color("#392740")
	bouton_style.border_color = CUIVRE
	bouton_style.set_border_width_all(2)
	bouton_style.set_corner_radius_all(8)
	for mode in ["normal", "hover", "pressed", "focus"]:
		_bouton.add_theme_stylebox_override(mode, bouton_style)
	_bouton.add_theme_color_override("font_color", TEXTE)
	_bouton.add_theme_color_override("font_hover_color", OR)
	_bouton.tooltip_text = "Ta place est conservée : tu la retrouveras à ta prochaine connexion."
	_bouton.pressed.connect(func(): menu_demande.emit())
	cadre.add_child(_bouton)
	Fiole.ornement(racine, 470, 430, 170)
	Fiole.ornement(racine, 1380, 430, 170)
	hide()


func _ligne(parent: Control, texte: String, y: float, taille: int, couleur: Color) -> Label:
	var l := Label.new()
	l.text = texte
	l.add_theme_font_override("font", POLICE)
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	l.add_theme_color_override("font_shadow_color", Color.BLACK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(20, y)
	l.size = Vector2(760, taille + 18)
	parent.add_child(l)
	return l


## etat : valeur de Reseau.Connexion. menu : propose de revenir au menu
## (hors combat uniquement, sans quitter la partie côté serveur).
func actualiser(etat: int, tentative: int, menu: bool) -> void:
	# Hors salon et combat (connexion permanente du menu), la reconnexion est
	# discrète : seule la barre d'état l'indique.
	if etat != Reseau.Connexion.RECONNEXION or not (Reseau.engage or Reseau.reprise_initiale):
		hide()
		return
	_titre.text = "Reprise de session" if Reseau.reprise_initiale else "Connexion perdue"
	_detail.text = "Recherche du salon ou du combat…" if Reseau.reprise_initiale else "Tentative de reconnexion…"
	_tentative.text = "Tentative n° %d" % maxi(1, tentative)
	_etat.text = "État : serveur injoignable, nouvel essai dans 3 s" \
		if tentative > 0 and Reseau.attente_reconnexion() else "État : connexion au serveur en cours"
	_bouton.visible = menu
	show()
