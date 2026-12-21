class_name ChiffreFlottant
extends Control
# Un seul chiffre : éclaboussure, "pop", montée, effacement.

# Même ordre que l'enum : Rouge, Bleu, Jaune, Vert, Mauve
const COULEURS: Array[Color] = [
	Color(0.85, 0.2, 0.2), Color(0.2, 0.45, 0.9), Color(0.95, 0.75, 0.1),
	Color(0.25, 0.7, 0.3), Color(0.6, 0.3, 0.8),
]
const COULEUR_DEGATS := Color(1.0, 0.9, 0.25)
const COULEUR_SOIN := Color(0.45, 1.0, 0.45)
const COULEUR_PM := Color(0.45, 1.0, 0.45)
const COULEUR_PA := Color(0.35, 0.65, 1.0)
const COULEUR_BOUCLIER := Color(0.75, 0.5, 1.0)
const COULEUR_CONTOUR := Color(0.1, 0.06, 0.12)
const DUREE := 0.9
const DUREE_TACHE := 0.6
const FONDU := 0.3
const MONTEE := 50.0
const TAILLE_TEXTE := Vector2(120, 50)

var coup: Coup
var delai: float


func _init(p_coup: Coup, p_position: Vector2, p_delai: float):
	coup = p_coup
	position = p_position
	delai = p_delai
	# La souris traverse le chiffre : on peut cliquer la case derrière
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready():
	var tache: Control = null

	if coup.nature == Coup.Nature.PV:
		tache = creer_tache()
		add_child(tache)

	add_child(creer_texte())

	hide()
	animer(tache)


func creer_tache() -> Control:
	var tache := Control.new()
	tache.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var couleur := COULEURS[coup.couleur].darkened(0.35)
	# Un rond central et des gouttes autour, tirées au hasard
	var gouttes: Array[Vector3] = [Vector3(0, 0, 22)]  # x, y, rayon
	for i in 9:
		var angle := TAU * i / 9.0 + randf_range(-0.3, 0.3)
		var centre := Vector2.from_angle(angle) * randf_range(18, 32)
		gouttes.append(Vector3(centre.x, centre.y, randf_range(4, 10)))
	# _draw par signal : on dessine nous-mêmes, sans image
	tache.draw.connect(func():
		for goutte in gouttes:
			tache.draw_circle(Vector2(goutte.x, goutte.y), goutte.z, couleur)
	)
	# Transparence appliquée au groupe : les ronds ne s'additionnent pas
	var groupe := CanvasGroup.new()
	groupe.self_modulate.a = 0.8
	groupe.add_child(tache)
	var support := Control.new()
	support.mouse_filter = Control.MOUSE_FILTER_IGNORE
	support.add_child(groupe)
	return support


func creer_texte() -> Label:
	var texte := Label.new()
	var couleur := COULEUR_DEGATS
	var taille := 46 if coup.critique else 32

	match coup.nature:
		Coup.Nature.PV:
			texte.text = (
				"+%d" if coup.soin else "%d"
			) % coup.valeur

			if coup.soin:
				couleur = COULEUR_SOIN

		Coup.Nature.PA:
			couleur = COULEUR_PA

		Coup.Nature.PM:
			couleur = COULEUR_PM

		Coup.Nature.BOUCLIER:
			couleur = COULEUR_BOUCLIER

	if coup.nature != Coup.Nature.PV:
		texte.text = (
			"+%d" if coup.gain else "-%d"
		) % coup.valeur

	# Retrait partiellement ou totalement résisté.
	if coup.points_resistes > 0:
		taille = 24

		if coup.valeur == 0:
			texte.text = "%d résisté(s)" % coup.points_resistes
			couleur = Color(0.85, 0.85, 0.85)
		else:
			texte.text = "-%d | %d résisté(s)" % [
				coup.valeur,
				coup.points_resistes
			]

	texte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texte.size = TAILLE_TEXTE
	texte.position = -TAILLE_TEXTE / 2.0
	texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texte.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	texte.add_theme_font_size_override("font_size", taille)
	texte.add_theme_color_override("font_color", couleur)
	texte.add_theme_color_override(
		"font_outline_color", COULEUR_CONTOUR
	)
	texte.add_theme_constant_override("outline_size", 10)

	if coup.nature != Coup.Nature.PV:
		ajouter_embleme(texte, couleur, taille)

	return texte


func ajouter_embleme(
	texte: Label,
	couleur: Color,
	taille: int
) -> void:
	var forme := Embleme.Forme.ETOILE

	match coup.nature:
		Coup.Nature.PM:
			forme = Embleme.Forme.BOTTE
		Coup.Nature.BOUCLIER:
			forme = Embleme.Forme.BOUCLIER

	var embleme := Embleme.new(forme)
	embleme.teinte = couleur
	embleme.scale = Vector2.ONE * 0.065

	var police := texte.get_theme_font("font")
	var largeur := police.get_string_size(
		texte.text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		taille
	).x

	texte.size = Vector2(largeur + 4.0, TAILLE_TEXTE.y)
	texte.position = Vector2(
		-(texte.size.x + 36.0) / 2.0,
		-TAILLE_TEXTE.y / 2.0
	)

	embleme.position = Vector2(
		texte.size.x + 21.0,
		TAILLE_TEXTE.y / 2.0
	)

	texte.add_child(embleme)
	
	
# Un Tween anime une propriété dans le temps ; ici trois en parallèle
func animer(tache: Control):
	var force_pop := 1.65 if coup.critique else 1.3

	if coup.critique and tache != null:
		tache.scale = Vector2.ONE * 1.3

	var pop := create_tween()
	pop.tween_interval(delai)
	pop.tween_callback(show)

	pop.tween_property(
		self, "scale", Vector2.ONE * force_pop, 0.1
	).from(Vector2.ONE * 0.3)

	pop.tween_property(
		self, "scale", Vector2.ONE, 0.1
	)

	var montee := create_tween()
	montee.tween_property(
		self, "position:y", position.y - MONTEE, DUREE
	).set_delay(delai)

	if tache != null:
		create_tween().tween_property(
			tache, "modulate:a", 0.0, FONDU
		).set_delay(delai + DUREE_TACHE - FONDU)

	var fin := create_tween()
	fin.tween_property(
		self, "modulate:a", 0.0, FONDU
	).set_delay(delai + DUREE - FONDU)

	fin.tween_callback(queue_free)
