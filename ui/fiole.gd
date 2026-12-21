class_name Fiole
extends Control

const TEXTURE := preload("res://ui/fiole_vide.png")
const SHADER := preload("res://ui/liquide.gdshader")
# Zone utile de l'image (sans les marges transparentes)
const REGION := Rect2(350, 20, 820, 931)
const ECHELLE := 0.15
const ECHELLE_PETITE := 0.11
# Tailles affichées à l'écran
const LARGEUR := 820 * ECHELLE
const HAUTEUR := 931 * ECHELLE
const LARGEUR_PETITE := 820 * ECHELLE_PETITE
const DUREE_ANIMATION := 0.5
# Centre du verre dans l'image recadrée, et taille du chiffre
const CENTRE_TEXTE := Vector2(403, 565)
const TAILLE_TEXTE := 24
const TAILLE_TEXTE_PETITE := 21
# Couleurs par défaut : celles de la fiole de vie
const LIQUIDE_VIE := Color(0.8, 0.15, 0.9)
const CLAIR_VIE := Color(0.95, 0.45, 1.0)

var materiau := ShaderMaterial.new()
var niveau := 1.0
var tween: Tween
var label_valeur := Label.new()
var echelle := ECHELLE
var taille_texte := TAILLE_TEXTE
var couleur_liquide := LIQUIDE_VIE
var couleur_clair := CLAIR_VIE
var embleme: Embleme = null


# Petite fiole colorée avec un symbole au fond du verre (PA, PM)
static func petite(liquide: Color, clair: Color, forme: Embleme.Forme) -> Fiole:
	var fiole := Fiole.new()
	fiole.echelle = ECHELLE_PETITE
	fiole.taille_texte = TAILLE_TEXTE_PETITE
	fiole.couleur_liquide = liquide
	fiole.couleur_clair = clair
	fiole.embleme = Embleme.new(forme)
	return fiole


func _ready():
	size = REGION.size * echelle
	custom_minimum_size = size
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bruit := FastNoiseLite.new()
	bruit.frequency = 0.02
	var texture_bruit := NoiseTexture2D.new()
	texture_bruit.noise = bruit
	texture_bruit.seamless = true
	texture_bruit.width = 256
	texture_bruit.height = 256
	materiau.shader = SHADER
	materiau.set_shader_parameter("bruit", texture_bruit)
	materiau.set_shader_parameter("niveau", niveau)
	materiau.set_shader_parameter("couleur_liquide", couleur_liquide)
	materiau.set_shader_parameter("couleur_clair", couleur_clair)

	# Calque du dessous : le liquide
	var liquide := ColorRect.new()
	liquide.size = size
	liquide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	liquide.material = materiau
	add_child(liquide)

	# Symbole éventuel : devant le liquide, derrière le verre
	if embleme != null:
		embleme.position = CENTRE_TEXTE * echelle
		embleme.scale = Vector2(echelle, echelle)
		add_child(embleme)

	# Calque du milieu : la fiole vide (verre transparent)
	var atlas := AtlasTexture.new()
	atlas.atlas = TEXTURE
	atlas.region = REGION
	var cadre := TextureRect.new()
	cadre.texture = atlas
	cadre.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cadre.stretch_mode = TextureRect.STRETCH_SCALE
	cadre.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	cadre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cadre.size = size
	add_child(cadre)

	# Calque du dessus : la valeur en chiffre blanc gras
	var police := FontVariation.new()
	police.base_font = ThemeDB.fallback_font
	police.variation_embolden = 0.8
	label_valeur.add_theme_font_override("font", police)
	label_valeur.add_theme_font_size_override("font_size", taille_texte)
	label_valeur.add_theme_color_override("font_color", Color.WHITE)
	label_valeur.add_theme_color_override(
		"font_outline_color", Color(0.15, 0.0, 0.2, 0.9)
	)
	label_valeur.add_theme_constant_override("outline_size", 5)
	label_valeur.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_valeur.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label_valeur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label_valeur.size = Vector2(120, 50)
	label_valeur.position = CENTRE_TEXTE * echelle - label_valeur.size / 2.0
	add_child(label_valeur)


func afficher(valeur: int, maximum: int):
	label_valeur.text = str(valeur)
	var cible := clampf(float(valeur) / maxf(float(maximum), 1.0), 0.0, 1.0)
	if tween != null and tween.is_valid():
		tween.kill()
	tween = create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.tween_method(appliquer_niveau, niveau, cible, DUREE_ANIMATION)


func appliquer_niveau(valeur: float):
	niveau = valeur
	materiau.set_shader_parameter("niveau", valeur)

static func ornement(parent: Node, x: float, y: float, hauteur: float, teinte := LIQUIDE_VIE):
	var flacon := Fiole.new()
	flacon.echelle = hauteur / REGION.size.y
	flacon.couleur_liquide = teinte
	flacon.couleur_clair = teinte.lightened(0.42)
	flacon.niveau = 0.72
	flacon.position = Vector2(x, y)
	parent.add_child(flacon)
