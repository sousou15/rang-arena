class_name FenetreParametres
extends RefCounted
## Fenêtre des paramètres (v0.6.7), commune au menu et au combat : onglets à
## gauche, réglages à droite en sections, Annuler / Appliquer en bas avec la
## pastille « Modifications non enregistrées ».
##
## La fenêtre est construite par `construire(hote, parent, onglets)`. L'hôte
## (le menu ou les outils du combat) garde l'état et fournit :
##   - variables : brouillon (Dictionary), tab_options (int, indice dans
##     `onglets`), touche (int, -1 si aucune touche n'écoute),
##     parametres_modifs (Control), parametres_appliquer (BoutonJouer) ;
##   - méthodes : option_page(i) (reconstruit sur l'onglet i),
##     fermer_fenetre(), appliquer_options(), parametres_modifies() -> bool ;
##   - pour l'onglet "general" seulement : _parametres_general(contenu).
## Onglets possibles : "audio", "graphismes", "commandes", "general", "combat".

const LARGEUR := 1260.0
const HAUTEUR := 780.0
const X := 330.0
const Y := 150.0
const NOMS := {"audio": "Audio", "graphismes": "Graphismes", "commandes": "Commandes",
	"general": "Général", "combat": "Combat"}
const ACTIONS := ["Fin de tour", "Annuler", "Caractéristiques", "Grimoire"]


static func placer(n: Control, x: float, y: float, w: float, h: float) -> void:
	n.position = Vector2(x, y)
	n.size = Vector2(w, h)


## Construit la fenêtre dans `parent` et la rend. Le voile qui assombrit
## l'écran est un enfant de la fenêtre dessiné derrière elle : un clic à
## l'extérieur de la fenêtre reste détectable par son rectangle.
static func construire(h: Object, parent: Control, onglets: Array, sous_titre := "") -> Panel:
	var f := StyleModerne.panneau_jeu(parent, X, Y, LARGEUR, HAUTEUR)
	f.name = "Parametres"
	var voile := ColorRect.new()
	voile.name = "Voile"
	voile.color = Color(0.024, 0.008, 0.031, 0.72)
	voile.mouse_filter = Control.MOUSE_FILTER_STOP
	voile.show_behind_parent = true
	f.add_child(voile)
	f.move_child(voile, 0)
	placer(voile, -X, -Y, 1920, 1080)
	var nav := Panel.new()
	nav.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s_nav := StyleModerne.boite(Color(0, 0, 0, 0.22), Color(0, 0, 0, 0), 0, 0)
	s_nav.corner_radius_top_left = 21
	s_nav.corner_radius_bottom_left = 21
	nav.add_theme_stylebox_override("panel", s_nav)
	f.add_child(nav)
	placer(nav, 1, 1, 279, HAUTEUR - 2)
	_trait(f, 280, 0, 1, HAUTEUR, Color(0.94, 0.72, 0.35, 0.18))
	StyleModerne.libelle(f, "Paramètres", 28, 28, 240, 40, 26, StyleModerne.TEXTE, true)
	var y_onglets := 86.0
	if sous_titre:
		var pastille := PastilleEtat.new(PastilleEtat.Etat.EN_COURS)
		f.add_child(pastille)
		placer(pastille, 30, 76, 8, 8)
		StyleModerne.libelle(f, sous_titre, 46, 66, 220, 26, 13, Color("ffc66e"), true)
		y_onglets = 108.0
	for i in onglets.size():
		_onglet(h, f, i, onglets[i], 18, y_onglets + i * 60)
	StyleModerne.libelle(f, "Rang Arena " + Protocole.VERSION_JEU, 28, 736, 240, 24, 12, Color("8f7d8c"))
	var id: String = onglets[clampi(h.tab_options, 0, onglets.size() - 1)]
	StyleModerne.libelle(f, NOMS[id], 316, 22, 700, 40, 24, StyleModerne.TEXTE, true)
	var fermer := Button.new()
	fermer.name = "Fermer"
	f.add_child(fermer)
	placer(fermer, LARGEUR - 28 - 44, 19, 44, 44)
	StyleModerne.bouton_icone(fermer, "Fermer (Échap)", true)
	StyleModerne.libelle(fermer, "×", 0, -2, 44, 44, 26, Color("e6d6e1"), true, HORIZONTAL_ALIGNMENT_CENTER)
	fermer.pressed.connect(func(): h.fermer_fenetre())
	_trait(f, 281, 82, LARGEUR - 281, 1, Color(0.94, 0.72, 0.35, 0.14))
	var contenu := Control.new()
	contenu.name = "Contenu"
	contenu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.add_child(contenu)
	placer(contenu, 316, 106, 908, 580)
	match id:
		"audio": _audio(h, contenu)
		"graphismes": _graphismes(h, contenu)
		"commandes": _commandes(h, contenu)
		"general": h._parametres_general(contenu)
		"combat": _combat(h, contenu)
	_bas(h, f)
	maj_etat(h)
	return f


static func _trait(parent: Control, x: float, y: float, w: float, hauteur: float, c: Color) -> void:
	var t := ColorRect.new()
	t.color = c
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	placer(t, x, y, w, hauteur)


static func _bas(h: Object, f: Panel) -> void:
	var bas := Panel.new()
	bas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s_bas := StyleModerne.boite(Color(0, 0, 0, 0.18), Color(0, 0, 0, 0), 0, 0)
	s_bas.corner_radius_bottom_right = 21
	bas.add_theme_stylebox_override("panel", s_bas)
	f.add_child(bas)
	placer(bas, 281, 696, LARGEUR - 282, 83)
	_trait(f, 281, 696, LARGEUR - 281, 1, Color(0.94, 0.72, 0.35, 0.14))
	var reinit := Button.new()
	reinit.name = "Reinitialiser"
	reinit.text = "Réinitialiser"
	reinit.flat = true
	reinit.focus_mode = Control.FOCUS_NONE
	reinit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	reinit.tooltip_text = "Remettre les réglages par défaut (Appliquer pour enregistrer)"
	reinit.add_theme_font_size_override("font_size", 14)
	reinit.add_theme_color_override("font_color", Color("a8949f"))
	reinit.add_theme_color_override("font_hover_color", Color("ffd99a"))
	f.add_child(reinit)
	placer(reinit, 308, 718, 120, 40)
	reinit.pressed.connect(func():
		# Le réseau et l'API ne sont pas des réglages de confort : ils restent.
		var garde := {}
		for cle in ["adresse", "port", "api"]:
			if h.brouillon.has(cle):
				garde[cle] = h.brouillon[cle]
		h.brouillon = Preferences.DEFAUT.duplicate(true)
		for cle in garde:
			h.brouillon[cle] = garde[cle]
		Preferences.volume(h.brouillon)
		h.option_page(h.tab_options))
	h.parametres_modifs = pastille_modifs(f)
	h.parametres_modifs.position = Vector2(440, 725)
	var annuler := Button.new()
	annuler.name = "Annuler"
	annuler.text = "Annuler"
	f.add_child(annuler)
	StyleModerne.bouton(annuler, "secondaire")
	annuler.add_theme_font_override("font", StyleModerne.police_grasse())
	annuler.add_theme_font_size_override("font_size", 17)
	annuler.focus_mode = Control.FOCUS_NONE
	annuler.pressed.connect(func(): h.fermer_fenetre())
	annuler.custom_minimum_size = Vector2(130, 52)
	for etat in ["normal", "hover", "pressed", "focus", "disabled"]:
		var st := annuler.get_theme_stylebox(etat).duplicate() as StyleBoxFlat
		st.content_margin_top = 4
		st.content_margin_bottom = 4
		annuler.add_theme_stylebox_override(etat, st)
	placer(annuler, LARGEUR - 28 - 200 - 14 - 130, 712, 130, 52)
	var appliquer := BoutonJouer.new("Appliquer")
	appliquer.name = "Appliquer"
	appliquer.taille_texte = 18
	appliquer.espacement = 0.5
	appliquer.pressed.connect(func(): h.appliquer_options())
	f.add_child(appliquer)
	placer(appliquer, LARGEUR - 28 - 200, 712, 200, 52)
	h.parametres_appliquer = appliquer


static func _onglet(h: Object, f: Control, i: int, id: String, x: float, y: float) -> void:
	var actif: bool = h.tab_options == i
	var b := Button.new()
	b.name = "Onglet" + NOMS[id]
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var fond := StyleModerne.boite(Color(0.94, 0.72, 0.35, 0.14) if actif else Color(0, 0, 0, 0), Color(0, 0, 0, 0), 12, 0)
	for etat in ["normal", "focus", "disabled", "pressed"]:
		b.add_theme_stylebox_override(etat, fond)
	b.add_theme_stylebox_override("hover", StyleModerne.boite(Color(0.94, 0.72, 0.35, 0.18) if actif else Color(1, 1, 1, 0.05), Color(0, 0, 0, 0), 12, 0))
	f.add_child(b)
	placer(b, x, y, 244, 54)
	b.pressed.connect(func(): h.option_page(i))
	if actif:
		_trait(b, 0, 12, 3, 30, Color("f0b85a"))
	var couleur := Color("ffd28a") if actif else Color("a8949f")
	if id == "general":
		var img := TextureRect.new()
		img.texture = preload("res://ui/rang/reglages.png")
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		img.modulate = Color.WHITE if actif else Color(0.75, 0.68, 0.72)
		b.add_child(img)
		placer(img, 16, 16, 22, 22)
	else:
		var dessin := Control.new()
		dessin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(dessin)
		placer(dessin, 16, 16, 22, 22)
		dessin.draw.connect(_dessin_onglet.bind(dessin, id, couleur))
	StyleModerne.libelle(b, NOMS[id], 52, 0, 180, 54, 17, Color.WHITE if actif else Color("cbb8c7"), true)


## Icônes des onglets (traits, grille 24).
static func _dessin_onglet(d: Control, id: String, c: Color) -> void:
	var k := d.size.x / 24.0
	var ligne := func(points: Array):
		var p := PackedVector2Array()
		for v in points:
			p.append(v * k)
		d.draw_polyline(p, c, 2.0, true)
	match id:
		"audio":
			ligne.call([Vector2(4, 9), Vector2(8, 9), Vector2(13, 5), Vector2(13, 19), Vector2(8, 15), Vector2(4, 15), Vector2(4, 9)])
			d.draw_arc(Vector2(13, 12) * k, 4.5 * k, -0.9, 0.9, 12, c, 2.0, true)
			d.draw_arc(Vector2(13, 12) * k, 8 * k, -0.9, 0.9, 16, c, 2.0, true)
		"graphismes":
			ligne.call([Vector2(3, 5), Vector2(21, 5), Vector2(21, 16), Vector2(3, 16), Vector2(3, 5)])
			ligne.call([Vector2(8, 20), Vector2(16, 20)])
			ligne.call([Vector2(12, 16), Vector2(12, 20)])
		"commandes":
			ligne.call([Vector2(3, 7), Vector2(21, 7), Vector2(21, 17), Vector2(3, 17), Vector2(3, 7)])
			for x in [7, 11, 15]:
				d.draw_circle(Vector2(x, 11) * k, 1.1 * k, c)
			ligne.call([Vector2(7, 14), Vector2(17, 14)])
		"combat":
			# Deux épées croisées.
			ligne.call([Vector2(14.5, 17.5), Vector2(3, 6), Vector2(3, 3), Vector2(6, 3), Vector2(17.5, 14.5)])
			ligne.call([Vector2(13, 19), Vector2(19, 13)])
			ligne.call([Vector2(16, 16), Vector2(20, 20)])
			ligne.call([Vector2(9.5, 6.5), Vector2(21, 18), Vector2(21, 21), Vector2(18, 21), Vector2(6.5, 9.5)])
			ligne.call([Vector2(5, 14), Vector2(11, 20)])
			ligne.call([Vector2(8, 16), Vector2(4, 20)])


## Ligne de réglage : libellé à gauche, contrôle à droite (rend la ligne).
static func ligne_reglage(parent: Control, libelle_t: String, y: float) -> Panel:
	var l := Panel.new()
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	var vide := StyleModerne.boite(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 10, 0)
	l.add_theme_stylebox_override("panel", vide)
	parent.add_child(l)
	placer(l, 0, y, 908, 58)
	l.mouse_entered.connect(func(): l.add_theme_stylebox_override("panel", StyleModerne.boite(Color(1, 1, 1, 0.03), Color(0, 0, 0, 0), 10, 0)))
	l.mouse_exited.connect(func():
		if not l.get_global_rect().has_point(l.get_global_mouse_position()):
			l.add_theme_stylebox_override("panel", vide))
	StyleModerne.libelle(l, libelle_t, 12, 0, 380, 58, 17, Color("f1e2ea"), true)
	return l


## Curseur doré avec sa valeur en % ; `ecrire` reçoit la nouvelle valeur.
static func curseur(h: Object, parent: Control, nom: String, y: float, valeur: int, minimum: int, ecrire: Callable) -> HSlider:
	var l := ligne_reglage(parent, nom, y)
	var s := HSlider.new()
	s.name = "Curseur_" + nom
	s.min_value = minimum
	s.max_value = 100
	s.value = valeur
	StyleModerne.curseur(s)
	l.add_child(s)
	placer(s, 224, 19, 598, 20)
	var texte := StyleModerne.libelle(l, "%d %%" % int(s.value), 830, 0, 66, 58, 16, Color("ffd99a"), true, HORIZONTAL_ALIGNMENT_RIGHT)
	s.value_changed.connect(func(v):
		texte.text = "%d %%" % int(v)
		ecrire.call(int(v))
		maj_etat(h))
	return s


static func _audio(h: Object, c: Control) -> void:
	StyleModerne.surtitre(c, "Volume", 12, 0)
	var noms := ["Général", "Musique", "Ambiances", "Effets", "Interface"]
	for i in 5:
		var s := curseur(h, c, noms[i], 26 + i * 58, h.brouillon.volumes[i], 0, func(v):
			h.brouillon.volumes[i] = v
			Preferences.volume(h.brouillon))
		s.name = "Volume" + noms[i]
	StyleModerne.surtitre(c, "Son", 12, 334)
	interrupteur(h, c, "Couper le son", "muet", 360)


static func _graphismes(h: Object, c: Control) -> void:
	StyleModerne.surtitre(c, "Affichage", 12, 0)
	choix(h, c, "Résolution en fenêtre", "resolution", 26, ["1024 × 576", "1280 × 720", "1600 × 900", "1920 × 1080", "2560 × 1440"])
	interrupteur(h, c, "Plein écran", "plein", 84)
	interrupteur(h, c, "Synchronisation verticale", "vsync", 142)
	StyleModerne.surtitre(c, "Performances", 12, 218)
	choix(h, c, "Limite de FPS", "fps", 244, ["30", "60", "90", "120", "144", "Illimitée"], [30, 60, 90, 120, 144, 0])
	choix(h, c, "Qualité · Anticrénelage", "qualite", 302, ["Faible · Désactivé", "Moyenne · 2×", "Élevée · 4×"])


static func _commandes(h: Object, c: Control) -> void:
	StyleModerne.surtitre(c, "Sorts", 12, 0)
	for i in 10:
		var carte := Panel.new()
		carte.mouse_filter = Control.MOUSE_FILTER_IGNORE
		carte.add_theme_stylebox_override("panel", StyleModerne.boite(Color(1, 1, 1, 0.03), Color(1, 1, 1, 0.06), 12))
		c.add_child(carte)
		placer(carte, (i % 5) * 184.0, 28.0 + (i / 5) * 108.0, 172, 98)
		StyleModerne.libelle(carte, "Sort %d" % (i + 1), 0, 8, 172, 22, 13, Color("cbb8c7"), true, HORIZONTAL_ALIGNMENT_CENTER)
		var t := _touche_clavier(h, carte, i)
		t.position = Vector2((172 - t.size.x) / 2.0, 36)
	StyleModerne.surtitre(c, "Combat", 12, 258)
	for i in 4:
		var l := Panel.new()
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_theme_stylebox_override("panel", StyleModerne.boite(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 10, 0))
		c.add_child(l)
		placer(l, (i % 2) * 466.0, 284 + (i / 2) * 70.0, 442, 64)
		StyleModerne.libelle(l, ACTIONS[i], 12, 0, 260, 64, 17, Color("f1e2ea"), true)
		var t := _touche_clavier(h, l, 10 + i)
		t.position = Vector2(442 - 12 - t.size.x, 8)
	var aide := StyleModerne.libelle(c, "Clique sur une touche puis appuie sur la nouvelle. Si elle est déjà utilisée, les deux raccourcis sont échangés.", 12, 430, 880, 24, 14, Color("a8949f"))
	aide.name = "AideTouches"


## Onglet Combat (en combat seulement) : opacité du chat, affichage, sons.
static func _combat(h: Object, c: Control) -> void:
	StyleModerne.surtitre(c, "Discussion", 12, 0)
	curseur(h, c, "Opacité du chat", 26, h.brouillon.chat_opacite, 15, func(v): h.brouillon.chat_opacite = v)
	StyleModerne.surtitre(c, "Affichage en combat", 12, 102)
	interrupteur(h, c, "Effets actifs au-dessus des personnages", "effets", 128)
	interrupteur(h, c, "Durées des effets", "durees", 186)
	interrupteur(h, c, "Infobulles de sorts", "bulles", 244)
	StyleModerne.surtitre(c, "Sons du tour", 12, 320)
	interrupteur(h, c, "Son de début de tour", "son_tour", 346)
	interrupteur(h, c, "Alerte à 10 secondes", "son_fin", 404)
	StyleModerne.surtitre(c, "Barre de sorts", 12, 480)
	var l := ligne_reglage(c, "Position de la barre", 506)
	var b := Button.new()
	b.name = "ReinitialiserBarre"
	b.text = "En bas à droite"
	b.focus_mode = Control.FOCUS_NONE
	StyleModerne.bouton(b)
	l.add_child(b)
	placer(b, 908 - 12 - 220, 7, 220, 44)
	b.pressed.connect(func():
		h.brouillon.barre_position = Preferences.DEFAUT.barre_position
		maj_etat(h))


## Touche façon keycap ; au clic elle écoute la prochaine touche (« Appuie… »).
static func _touche_clavier(h: Object, parent: Control, i: int) -> Button:
	var ecoute: bool = h.touche == i
	var b := Button.new()
	b.name = "Touche%d" % i
	b.text = "Appuie…" if ecoute else nom_clavier(h.brouillon.touches[i])
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", StyleModerne.police_grasse())
	b.add_theme_font_size_override("font_size", 14 if ecoute else 20)
	var normal := StyleModerne.boite(Color("2c1433"), Color("ffd28a") if ecoute else Color(0.94, 0.72, 0.35, 0.4), 10, 2 if ecoute else 1)
	normal.border_width_bottom = 4
	normal.shadow_color = Color(0.94, 0.72, 0.35, 0.35) if ecoute else Color(0, 0, 0, 0.4)
	normal.shadow_size = 12 if ecoute else 2
	var survol := normal.duplicate() as StyleBoxFlat
	survol.border_color = Color("ffd28a")
	survol.shadow_color = Color(0.94, 0.72, 0.35, 0.35)
	survol.shadow_size = 12
	for etat in ["normal", "focus", "disabled"]:
		b.add_theme_stylebox_override(etat, normal)
	b.add_theme_stylebox_override("hover", survol)
	b.add_theme_stylebox_override("pressed", survol)
	for cle in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(cle, Color("ffd28a") if ecoute else Color("ffe6b0"))
	var largeur := maxf(64.0, StyleModerne.police_grasse().get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14 if ecoute else 20).x + 28)
	parent.add_child(b)
	b.size = Vector2(largeur, 50)
	b.pressed.connect(func():
		h.touche = -1 if h.touche == i else i
		h.option_page(h.tab_options))
	return b


## Interrupteur doré d'une option booléenne.
static func interrupteur(h: Object, parent: Control, nom: String, cle: String, y: float) -> CheckButton:
	var l := ligne_reglage(parent, nom, y)
	var b := CheckButton.new()
	b.name = "Interrupteur_" + cle
	StyleModerne.interrupteur(b)
	b.button_pressed = h.brouillon[cle]
	l.add_child(b)
	placer(b, 908 - 12 - 64, 10, 64, 38)
	b.toggled.connect(func(v):
		h.brouillon[cle] = v
		Preferences.volume(h.brouillon)
		maj_etat(h))
	return b


## Liste déroulante d'une option (valeurs facultatives à la place de l'indice).
static func choix(h: Object, parent: Control, nom: String, cle: String, y: float, items: Array, valeurs := []) -> OptionButton:
	var l := ligne_reglage(parent, nom, y)
	var b := OptionButton.new()
	b.name = "Choix_" + cle
	for item in items:
		b.add_item(item)
	StyleModerne.liste(b)
	l.add_child(b)
	placer(b, 596, 7, 300, 44)
	b.select(h.brouillon[cle] if valeurs.is_empty() else valeurs.find(h.brouillon[cle]))
	b.item_selected.connect(func(i):
		h.brouillon[cle] = i if valeurs.is_empty() else valeurs[i]
		maj_etat(h))
	return b


## Brouillon différent des réglages enregistrés (clés à ignorer exclues) ?
static func brouillon_modifie(brouillon: Dictionary, ignorer := []) -> bool:
	for cle in brouillon:
		if cle in ignorer:
			continue
		if Preferences.options.get(cle) != brouillon[cle]:
			return true
	return false


## Pastille « Modifications non enregistrées » et Appliquer allumé ou grisé.
static func maj_etat(h: Object) -> void:
	var modifie: bool = h.parametres_modifies()
	if is_instance_valid(h.parametres_modifs):
		h.parametres_modifs.visible = modifie
	if is_instance_valid(h.parametres_appliquer):
		h.parametres_appliquer.disabled = not modifie


## Pastille orange « Modifications non enregistrées ».
static func pastille_modifs(parent: Control) -> Panel:
	var p := StyleModerne.pastille(parent, "     Modifications non enregistrées", 0, 0, Color(1, 0.69, 0.23, 0.1),
		Color(1, 0.69, 0.23, 0.45), Color("ffd08a"), 13)
	p.name = "ModificationsNonEnregistrees"
	var point := PastilleEtat.new(PastilleEtat.Etat.EN_COURS)
	p.add_child(point)
	placer(point, 13, 10, 8, 8)
	point.set_process(false)
	return p


## Nom d'une touche en français (Échap, Espace, Entrée…).
static func nom_clavier(code: int) -> String:
	match code:
		KEY_ESCAPE: return "Échap"
		KEY_SPACE: return "Espace"
		KEY_ENTER, KEY_KP_ENTER: return "Entrée"
		KEY_BACKSPACE: return "Retour"
		KEY_DELETE: return "Suppr"
		KEY_SHIFT: return "Maj"
		KEY_CTRL: return "Ctrl"
		KEY_ALT: return "Alt"
		KEY_TAB: return "Tab"
		KEY_UP: return "Haut"
		KEY_DOWN: return "Bas"
		KEY_LEFT: return "Gauche"
		KEY_RIGHT: return "Droite"
	return OS.get_keycode_string(code)
