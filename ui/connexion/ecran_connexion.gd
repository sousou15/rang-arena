class_name EcranConnexion
extends Control
## Écran de connexion animé (maquette A), plein écran : le Lieur dans
## l'arène à gauche, le formulaire flottant à droite sur une ombre progressive.
##
## Médias (res://ui/connexion/) : lieur.png (image fixe, toujours derrière),
## attente.ogv (boucle de 6 s, sans son), jugement.ogv (cinématique de 5,1 s,
## avec son). Quand les animations sont coupées (bouton pause, préférence
## « animations_connexion »), aucun lecteur vidéo n'est créé.
##
## Le menu garde toute la logique : il relie email_edit, mdp_edit, bouton,
## valide la saisie, appelle l'API et pilote la cinématique avec
## commencer_cinematique(), lancer_film(), lueur() et liberer().

signal quitter
signal mot_de_passe_oublie
signal creer_compte
signal souvenir_change(actif: bool)

const MEDIA := "res://ui/connexion/"
const TRAIT := Color("f4cd94")
const CUIVRE := Color("c1967c")
const FOND_CHAMP := Color(0.141, 0.098, 0.141, 0.8)
const TEXTE_CHAMP := Color("f4eaf0")
const DUREE_FONDU := 0.5

var email_edit: LineEdit
var mdp_edit: LineEdit
var bouton: BoutonJouer
var case_souvenir: Button
var formulaire: Control
var icones: Control
var image: TextureRect
var voile: TextureRect
var attente: VideoStreamPlayer
var film: VideoStreamPlayer
var lueur_chaude: ColorRect
var attente_chargement: Label
var en_cinematique := false
var passe := false
var _bouton_son: Button
var _bouton_animations: Button
var _oeil: Button


func construire(email := "", souvenir := true) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	image = TextureRect.new()
	image.name = "Lieur"
	image.texture = load(MEDIA + "lieur.png")
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(image)
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if Preferences.options.get("animations_connexion", true):
		demarrer_attente()
	# Ombre progressive à droite, sous le formulaire ; elle part avec lui.
	voile = TextureRect.new()
	voile.name = "Voile"
	var degrade := GradientTexture2D.new()
	degrade.gradient = Gradient.new()
	degrade.gradient.offsets = PackedFloat32Array([0.0, 0.5, 0.73, 1.0])
	degrade.gradient.colors = PackedColorArray([Color(0.043, 0.031, 0.067, 0.0), Color(0.043, 0.031, 0.067, 0.0),
		Color(0.043, 0.031, 0.067, 0.55), Color(0.035, 0.024, 0.059, 0.9)])
	voile.texture = degrade
	voile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(voile)
	voile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_construire_formulaire(email, souvenir)
	_construire_icones()


# --- Médias ----------------------------------------------------------------

func _lecteur(fichier: String, boucle: bool) -> VideoStreamPlayer:
	var chemin := MEDIA + fichier
	if not ResourceLoader.exists(chemin):
		return null
	var flux := load(chemin) as VideoStream
	if flux == null:
		return null
	var lecteur := VideoStreamPlayer.new()
	lecteur.stream = flux
	lecteur.expand = true
	lecteur.loop = boucle
	lecteur.bus = "Effets"
	lecteur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lecteur)
	move_child(lecteur, image.get_index() + 1)
	lecteur.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return lecteur


## Boucle d'attente : le Lieur respire. L'image fixe reste derrière tant que
## la première image n'est pas prête.
func demarrer_attente() -> void:
	if is_instance_valid(attente):
		return
	attente = _lecteur("attente.ogv", true)
	if attente:
		attente.name = "Attente"
		attente.play()


## Arrête et libère la boucle (pas seulement la cacher : plus aucun décodage).
func arreter_attente() -> void:
	if is_instance_valid(attente):
		attente.stop()
		attente.stream = null
		remove_child(attente)
		attente.queue_free()
	attente = null


# --- Formulaire --------------------------------------------------------------

func _theme_formulaire() -> Theme:
	var t := Theme.new()
	var normal := StyleBoxFlat.new()
	normal.bg_color = FOND_CHAMP
	normal.border_color = CUIVRE
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(7)
	normal.content_margin_left = 64
	normal.content_margin_right = 20
	var focus := normal.duplicate()
	focus.border_color = Color("f0c27a")
	focus.set_border_width_all(2)
	focus.shadow_color = Color(0.94, 0.72, 0.35, 0.25)
	focus.shadow_size = 8
	t.set_stylebox("normal", "LineEdit", normal)
	t.set_stylebox("focus", "LineEdit", focus)
	t.set_stylebox("read_only", "LineEdit", normal)
	t.set_type_variation("LineEditMotDePasse", "LineEdit")
	for etat in ["normal", "focus", "read_only"]:
		var avec_oeil: StyleBoxFlat = (focus if etat == "focus" else normal).duplicate()
		avec_oeil.content_margin_right = 64
		t.set_stylebox(etat, "LineEditMotDePasse", avec_oeil)
	t.set_font_size("font_size", "LineEdit", 25)
	t.set_color("font_color", "LineEdit", TEXTE_CHAMP)
	t.set_color("font_placeholder_color", "LineEdit", Color(0.94, 0.89, 0.92, 0.88))
	t.set_color("caret_color", "LineEdit", Color("ffd28a"))
	t.set_color("selection_color", "LineEdit", Color(0.94, 0.72, 0.35, 0.35))
	StyleModerne.infobulles(t)
	return t


func _champ(nom: String, indication: String, icone: String, y: float) -> LineEdit:
	var champ := LineEdit.new()
	champ.name = nom
	champ.placeholder_text = indication
	formulaire.add_child(champ)
	champ.position = Vector2(1399, y)
	champ.size = Vector2(480, 64)
	var dessin := IconeVectorielle.creer(icone, TRAIT, Vector2(30, 30), 1.8)
	champ.add_child(dessin)
	dessin.position = Vector2(18, 17)
	return champ


func _construire_formulaire(email: String, souvenir: bool) -> void:
	formulaire = Control.new()
	formulaire.name = "Formulaire"
	formulaire.mouse_filter = Control.MOUSE_FILTER_IGNORE
	formulaire.theme = _theme_formulaire()
	add_child(formulaire)
	formulaire.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Logo officiel, ratio conservé.
	var logo := TextureRect.new()
	logo.name = "Logo"
	logo.texture = preload("res://ui/rang/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	formulaire.add_child(logo)
	logo.position = Vector2(1398, 180)
	logo.size = Vector2(482, 210)
	email_edit = _champ("Email", "Adresse e-mail", "enveloppe", 427)
	email_edit.text = email
	mdp_edit = _champ("MotDePasse", "Mot de passe", "cadenas", 523)
	mdp_edit.secret = true
	# Variante de thème : marge à droite pour l'œil (ErreurChamp la respecte).
	mdp_edit.theme_type_variation = "LineEditMotDePasse"
	_oeil = Button.new()
	_oeil.name = "Oeil"
	_oeil.flat = true
	_oeil.focus_mode = Control.FOCUS_ALL
	_oeil.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var vide := StyleBoxEmpty.new()
	for etat in ["normal", "hover", "pressed", "disabled"]:
		_oeil.add_theme_stylebox_override(etat, vide)
	var focus_oeil := StyleBoxFlat.new()
	focus_oeil.bg_color = Color(0, 0, 0, 0)
	focus_oeil.border_color = Color("f0c27a")
	focus_oeil.set_border_width_all(1)
	focus_oeil.set_corner_radius_all(6)
	_oeil.add_theme_stylebox_override("focus", focus_oeil)
	mdp_edit.add_child(_oeil)
	_oeil.position = Vector2(480 - 54, 8)
	_oeil.size = Vector2(46, 48)
	var dessin_oeil := IconeVectorielle.creer("oeil", TRAIT, Vector2(30, 30), 1.8)
	dessin_oeil.name = "Dessin"
	_oeil.add_child(dessin_oeil)
	dessin_oeil.position = Vector2(8, 9)
	_oeil.tooltip_text = "Afficher le mot de passe"
	_oeil.pressed.connect(_basculer_secret)
	# Rester connecté.
	case_souvenir = Button.new()
	case_souvenir.name = "Souvenir"
	case_souvenir.toggle_mode = true
	case_souvenir.button_pressed = souvenir
	case_souvenir.flat = true
	case_souvenir.focus_mode = Control.FOCUS_ALL
	case_souvenir.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for etat in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		case_souvenir.add_theme_stylebox_override(etat, vide)
	case_souvenir.add_theme_stylebox_override("focus", focus_oeil)
	formulaire.add_child(case_souvenir)
	case_souvenir.position = Vector2(1408, 620)
	case_souvenir.size = Vector2(250, 44)
	var boite := Control.new()
	boite.name = "Case"
	boite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	case_souvenir.add_child(boite)
	boite.position = Vector2(8, 9)
	boite.size = Vector2(26, 26)
	boite.draw.connect(func():
		var r := Rect2(Vector2(0.5, 0.5), Vector2(25, 25))
		boite.draw_rect(r, Color(0.141, 0.098, 0.141, 0.75), true)
		boite.draw_rect(r, CUIVRE, false, 1.5)
		if case_souvenir.button_pressed:
			boite.draw_polyline(PackedVector2Array([Vector2(6, 13), Vector2(11, 18), Vector2(20, 7)]),
				Color("ffd28a"), 2.6, true))
	case_souvenir.toggled.connect(func(actif: bool):
		boite.queue_redraw()
		souvenir_change.emit(actif))
	var libelle := StyleModerne.libelle(case_souvenir, "Rester connecté", 48, 0, 220, 44, 22, TEXTE_CHAMP)
	libelle.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	libelle.add_theme_constant_override("shadow_offset_y", 1)
	# Se connecter : bouton natif du jeu, triangle à droite, teinte cramoisie.
	bouton = BoutonJouer.new("Se connecter", true)
	bouton.name = "SeConnecter"
	bouton.triangle_a_droite = true
	bouton.espacement = 0.0
	bouton.taille_texte = 36
	bouton.haut = Color("e2196f")
	bouton.milieu = Color("a40b52")
	bouton.bas = Color("5c0838")
	formulaire.add_child(bouton)
	bouton.position = Vector2(1411, 688)
	bouton.size = Vector2(468, 92)
	# Liens sur une ligne, séparés par un filet vertical.
	var oublie := _lien("MotDePasseOublie", "Mot de passe oublié ?")
	var creer := _lien("CreerCompte", "Créer un compte")
	# Les deux liens et leur filet, centrés ensemble sous le bouton.
	var centre := 1645.0 - (creer.size.x - oublie.size.x) / 2.0
	oublie.position = Vector2(centre - 24 - oublie.size.x, 806)
	oublie.pressed.connect(func(): mot_de_passe_oublie.emit())
	var filet := ColorRect.new()
	filet.color = Color("b3927a")
	filet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	formulaire.add_child(filet)
	filet.position = Vector2(centre, 815)
	filet.size = Vector2(1, 26)
	creer.position = Vector2(centre + 24, 806)
	creer.pressed.connect(func(): creer_compte.emit())
	attente_chargement = StyleModerne.libelle(self, "Chargement…", 1399, 1000, 480, 32, 18, Color(1, 0.92, 0.78, 0.85),
		false, HORIZONTAL_ALIGNMENT_CENTER)
	attente_chargement.name = "AttenteChargement"
	attente_chargement.hide()


func _lien(nom: String, texte: String) -> Button:
	var b := Button.new()
	b.name = nom
	b.text = texte
	b.flat = true
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", 21)
	b.add_theme_color_override("font_color", Color("ece0e8"))
	b.add_theme_color_override("font_hover_color", Color("ffd28a"))
	b.add_theme_color_override("font_focus_color", Color("ffd28a"))
	b.add_theme_color_override("font_pressed_color", Color("ffe9c4"))
	b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	b.add_theme_constant_override("outline_size", 3)
	var vide := StyleBoxEmpty.new()
	for etat in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(etat, vide)
	formulaire.add_child(b)
	b.size = b.get_combined_minimum_size()
	b.size.y = 40
	return b


func _basculer_secret() -> void:
	mdp_edit.secret = not mdp_edit.secret
	var dessin: IconeVectorielle = _oeil.get_node("Dessin")
	dessin.forme = "oeil" if mdp_edit.secret else "oeil_barre"
	dessin.queue_redraw()
	_oeil.tooltip_text = "Afficher le mot de passe" if mdp_edit.secret else "Masquer le mot de passe"


# --- Icônes en haut à droite --------------------------------------------------

func _icone(nom: String, forme: String, aide: String, centre_x: float) -> Button:
	var b := Button.new()
	b.name = nom
	b.flat = true
	b.focus_mode = Control.FOCUS_ALL
	b.tooltip_text = aide
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var vide := StyleBoxEmpty.new()
	for etat in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(etat, vide)
	var focus := StyleBoxFlat.new()
	focus.bg_color = Color(0, 0, 0, 0)
	focus.border_color = Color("f0c27a")
	focus.set_border_width_all(1)
	focus.set_corner_radius_all(9)
	b.add_theme_stylebox_override("focus", focus)
	icones.add_child(b)
	b.position = Vector2(centre_x - 26, 32)
	b.size = Vector2(52, 52)
	# Survol doré discret, 150 ms.
	var halo := Panel.new()
	halo.name = "Halo"
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1, 0.8, 0.41, 0.15)
	style.set_corner_radius_all(9)
	style.shadow_color = Color(0.95, 0.73, 0.43, 0.19)
	style.shadow_size = 10
	halo.add_theme_stylebox_override("panel", style)
	halo.modulate.a = 0.0
	b.add_child(halo)
	halo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.mouse_entered.connect(func(): b.create_tween().tween_property(halo, "modulate:a", 1.0, 0.15))
	b.mouse_exited.connect(func(): b.create_tween().tween_property(halo, "modulate:a", 0.0, 0.15))
	var dessin := IconeVectorielle.creer(forme, TRAIT, Vector2(36, 36), 1.8)
	dessin.name = "Dessin"
	b.add_child(dessin)
	dessin.position = Vector2(8, 8)
	return b


func _construire_icones() -> void:
	icones = Control.new()
	icones.name = "Icones"
	icones.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := Theme.new()
	StyleModerne.infobulles(t)
	icones.theme = t
	add_child(icones)
	icones.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bouton_son = _icone("Son", "son", "", 1690)
	_bouton_son.pressed.connect(_basculer_son)
	_bouton_animations = _icone("Animations", "pause", "", 1760)
	_bouton_animations.pressed.connect(_basculer_animations)
	var fermer := _icone("Fermer", "croix", "Quitter Rang Arena", 1830)
	fermer.pressed.connect(func(): quitter.emit())
	_actualiser_icones()


func _actualiser_icones() -> void:
	var muet: bool = Preferences.options.muet
	var son: IconeVectorielle = _bouton_son.get_node("Dessin")
	son.forme = "son_coupe" if muet else "son"
	son.queue_redraw()
	_bouton_son.tooltip_text = "Activer le son" if muet else "Couper le son"
	var anime: bool = Preferences.options.get("animations_connexion", true)
	var anim: IconeVectorielle = _bouton_animations.get_node("Dessin")
	anim.forme = "pause" if anime else "lecture"
	anim.queue_redraw()
	_bouton_animations.tooltip_text = "Désactiver les animations" if anime else "Activer les animations"


func _basculer_son() -> void:
	Preferences.options.muet = not Preferences.options.muet
	Preferences.volume(Preferences.options)
	Preferences.enregistrer()
	_actualiser_icones()


func _basculer_animations() -> void:
	var anime: bool = not Preferences.options.get("animations_connexion", true)
	Preferences.options.animations_connexion = anime
	Preferences.enregistrer()
	if anime:
		demarrer_attente()
	else:
		arreter_attente()
	_actualiser_icones()


# --- Cinématique (pilotée par le menu) ---------------------------------------

## Efface logo, champs, icônes et ombre (0,5 s) et prépare le film si les
## animations sont actives et le flux disponible. Rend true si le film sera lu.
func commencer_cinematique() -> bool:
	en_cinematique = true
	passe = false
	var focus := get_viewport().gui_get_focus_owner()
	if focus:
		focus.release_focus()
	var bloqueur := Control.new()
	bloqueur.name = "Bloqueur"
	bloqueur.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bloqueur)
	bloqueur.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var t := create_tween().set_parallel()
	for n in [formulaire, icones, voile]:
		t.tween_property(n, "modulate:a", 0.0, DUREE_FONDU)
	t.tween_property(formulaire, "position:y", -8.0, DUREE_FONDU).set_ease(Tween.EASE_OUT)
	if not Preferences.options.get("animations_connexion", true):
		return false
	film = _lecteur("jugement.ogv", false)
	if film == null:
		return false
	film.name = "Jugement"
	film.modulate.a = 0.0
	move_child(film, (attente.get_index() + 1) if is_instance_valid(attente) else image.get_index() + 1)
	return true


## Démarre le film et le fond depuis la boucle (0,3 s), puis libère la boucle.
func lancer_film() -> void:
	if not is_instance_valid(film):
		return
	film.play()
	var t := create_tween()
	t.tween_property(film, "modulate:a", 1.0, 0.3)
	t.tween_callback(arreter_attente)


func film_en_cours() -> bool:
	return is_instance_valid(film) and film.is_playing()


## Vrai dans les dernières `secondes` du film (rayon doré final).
func fin_proche(secondes: float) -> bool:
	if not is_instance_valid(film):
		return true
	var duree := film.get_stream_length()
	return duree > 0.0 and film.stream_position >= duree - secondes


## Lueur chaude par-dessus l'image, avant le fondu vers l'accueil.
func lueur(duree: float, force := 0.94) -> void:
	if not is_instance_valid(lueur_chaude):
		lueur_chaude = ColorRect.new()
		lueur_chaude.name = "Lueur"
		lueur_chaude.color = Color("ffefce")
		lueur_chaude.modulate.a = 0.0
		lueur_chaude.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(lueur_chaude)
		lueur_chaude.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if lueur_chaude.modulate.a < force:
		create_tween().tween_property(lueur_chaude, "modulate:a", force, duree)


func passer() -> void:
	passe = true


func montrer_attente() -> void:
	attente_chargement.show()
	move_child(attente_chargement, -1)
	var t := attente_chargement.create_tween().set_loops()
	t.tween_property(attente_chargement, "modulate:a", 0.45, 0.7)
	t.tween_property(attente_chargement, "modulate:a", 1.0, 0.7)


## Arrête et libère tous les lecteurs (fin, annulation, changement de page).
func liberer() -> void:
	arreter_attente()
	if is_instance_valid(film):
		film.stop()
		film.stream = null
		remove_child(film)
		film.queue_free()
	film = null
	en_cinematique = false


func _exit_tree() -> void:
	liberer()
