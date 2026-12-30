class_name PanneauAmis
extends CanvasLayer
# Menu Amis (v0.6.3), à droite de l'écran, au-dessus des pages du menu.
#   liste     : en ligne / hors ligne, présence, « Inviter », « ⋯ » (retirer)
#   ajout     : « + », demande par Nom#0042
#   demandes  : cloche, demandes reçues (Accepter / Refuser)
# Les amitiés viennent de l'API (elles restent visibles si le serveur de jeu ne
# répond pas) ; la présence et les invitations passent par le serveur de jeu.

signal inviter(compte: String)
## Liste ou présences modifiées (pastille « amis en ligne » des Salons).
signal amis_changes

const OR := Color("#eac18a")
const TEXTE := Color("#f7e4d7")
const CUIVRE := Color("#a56b43")
const FOND := Color("#170d1d")
const VERT := Color("#41eb79")
const GRIS := Color("#bdaec4")
const CORAIL := Color("ff796d")
const SURVOL := preload("res://ui/amis/survol.gd")
const PORTRAITS := preload("res://ui/portraits/portraits.gd")
var replie := {}
const LIBELLES := {"en_ligne": "En ligne", "en_salon": "En salon", "en_combat": "En combat",
	"hors_ligne": "Hors ligne"}

var menu: Control
var ouvert := false
var vue := "liste"
var donnees := {"friends": [], "incoming": [], "outgoing": []}
var presences := {}
var message := ""
var saisie := ""
var _cadre: Panel
var _revision := 0


func _init(p_menu: Control) -> void:
	menu = p_menu
	layer = 5


func _ready() -> void:
	var racine := Control.new()
	racine.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	racine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	racine.theme = menu.theme
	add_child(racine)
	_cadre = Panel.new()
	_cadre.position = Vector2(1385, 92)
	_cadre.size = Vector2(525, 922)
	var style := StyleBoxFlat.new()
	style.bg_color = FOND
	style.border_color = CUIVRE
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.shadow_color = Color(0, 0, 0, 0.5)
	style.shadow_size = 14
	_cadre.add_theme_stylebox_override("panel", style)
	racine.add_child(_cadre)
	hide()


func _process(_delta: float) -> void:
	# Jamais par-dessus un combat ni l'écran de connexion.
	visible = ouvert and not is_instance_valid(menu.combat) and menu.onglet != "Connexion"


func basculer() -> void:
	ouvert = not ouvert
	if ouvert:
		vue = "liste"
		message = ""
		rafraichir()


func fermer() -> void:
	ouvert = false


func demandes_recues() -> int:
	return donnees.get("incoming", []).size()


## Relit les amitiés dans l'API (ouverture, « amis_maj » du serveur, après une action).
func rafraichir() -> void:
	_revision += 1
	var revision := _revision
	var r: Dictionary = await Api.amis()
	if revision != _revision:
		return
	if r.ok and r.data is Dictionary:
		donnees = r.data
	reconstruire()


func appliquer_presences(d: Dictionary) -> void:
	presences = d.get("presences", {}).duplicate()
	reconstruire()


func appliquer_presence(d: Dictionary) -> void:
	presences[str(d.get("compte", ""))] = str(d.get("etat", "hors_ligne"))
	reconstruire()


func vider() -> void:
	donnees = {"friends": [], "incoming": [], "outgoing": []}
	presences.clear()
	ouvert = false


func presence(compte: String) -> String:
	return presences.get(compte, "hors_ligne")


## Amis actuellement connectés au serveur de jeu (vide si le statut est
## indisponible).
func amis_en_ligne() -> Array:
	if not Reseau.connecte():
		return []
	return donnees.get("friends", []).filter(func(a): return presence(str(a.account_id)) != "hors_ligne")


# --- Construction --------------------------------------------------------------

func reconstruire() -> void:
	amis_changes.emit()
	if not is_instance_valid(_cadre):
		return
	for enfant in _cadre.get_children():
		enfant.queue_free()
	_entete()
	match vue:
		"ajout": _vue_ajout()
		"demandes": _vue_demandes()
		_:
			if vue.begins_with("retirer:"):
				_vue_retirer(vue.substr(8))
			else:
				_vue_liste()


func _entete() -> void:
	_libelle("Amis", 26, 14, 200, 64, 40, TEXTE, HORIZONTAL_ALIGNMENT_LEFT)
	var ajout := _bouton_icone(IconeAmis.Forme.AJOUT, 300, 18, "Ajouter un ami")
	ajout.pressed.connect(func(): _aller("liste" if vue == "ajout" else "ajout"))
	var cloche := _bouton_icone(IconeAmis.Forme.CLOCHE, 372, 18, "Demandes d’amis")
	cloche.pressed.connect(func(): _aller("liste" if vue == "demandes" else "demandes"))
	var n := demandes_recues()
	if n > 0:
		var pastille := Panel.new()
		var s := StyleBoxFlat.new()
		s.bg_color = Color("#b0207a")
		s.set_corner_radius_all(12)
		s.border_color = OR
		s.set_border_width_all(1)
		pastille.add_theme_stylebox_override("panel", s)
		pastille.position = Vector2(402, 14)
		pastille.size = Vector2(26, 26)
		pastille.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cadre.add_child(pastille)
		var chiffre := _libelle(str(mini(n, 99)), 0, 0, 26, 26, 17, Color.WHITE)
		chiffre.reparent(pastille, false)
	var fermer_b := _bouton_icone(IconeAmis.Forme.FERMER, 444, 18, "Fermer")
	fermer_b.pressed.connect(fermer)
	var separateur := ColorRect.new()
	separateur.color = CUIVRE
	separateur.position = Vector2(24, 86)
	separateur.size = Vector2(477, 2)
	_cadre.add_child(separateur)


func _vue_liste() -> void:
	var defile := ScrollContainer.new()
	defile.position = Vector2(14, 100)
	defile.size = Vector2(497, 808)
	defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_cadre.add_child(defile)
	var liste := VBoxContainer.new()
	liste.custom_minimum_size.x = 482
	liste.add_theme_constant_override("separation", 8)
	defile.add_child(liste)
	var amis: Array = donnees.get("friends", [])
	var serveur := Reseau.connecte()
	if amis.is_empty():
		var vide := _libelle("Aucun ami pour l’instant.\nUtilise ✚ pour en ajouter.", 0, 0, 482, 120, 24, TEXTE)
		vide.reparent(liste, false)
		vide.custom_minimum_size = Vector2(482, 120)
		return
	var en_ligne := amis.filter(func(a): return presence(a.account_id) != "hors_ligne")
	var hors_ligne := amis.filter(func(a): return presence(a.account_id) == "hors_ligne")
	if not serveur:
		_groupe(liste, "Statut indisponible", amis, GRIS, false)
		return
	_groupe(liste, "En ligne", en_ligne, VERT, true)
	_groupe(liste, "Hors ligne", hors_ligne, CORAIL, true)


func _voyant(parent: Control, teinte: Color, pos: Vector2) -> void:
	var lampe := Panel.new()
	lampe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleModerne.boite(teinte, FOND, 10, 2)
	style.shadow_color = Color(teinte, 0.42)
	style.shadow_size = 7
	lampe.add_theme_stylebox_override("panel", style)
	parent.add_child(lampe)
	lampe.position = pos
	lampe.size = Vector2(20,20)


func _groupe(parent: Control, titre: String, membres: Array, couleur: Color, serveur: bool) -> void:
	var b := Button.new()
	b.flat = true
	b.custom_minimum_size = Vector2(482,52)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = titre
	parent.add_child(b)
	_voyant(b, couleur, Vector2(12,16))
	var l := StyleModerne.libelle(b, titre, 44,0,320,52,24,TEXTE,true)
	var largeur := l.get_theme_font("font").get_string_size(titre, HORIZONTAL_ALIGNMENT_LEFT,-1,24).x
	StyleModerne.pastille(b, str(membres.size()), 56+largeur,9,Color("41263b"),Color.TRANSPARENT,TEXTE,18)
	var fleche := IconeVectorielle.creer("chevron_d", OR, Vector2(26,26), 3)
	fleche.pivot_offset = Vector2(13,13)
	fleche.position = Vector2(438,13)
	b.add_child(fleche)
	var groupe := VBoxContainer.new()
	groupe.add_theme_constant_override("separation", 6)
	parent.add_child(groupe)
	for a in membres:
		_ligne(groupe, a, presence(a.account_id) if serveur else "", serveur)
	groupe.visible = not replie.get(titre,false) and not membres.is_empty()
	fleche.rotation = PI/2 if groupe.visible else 0.0
	b.disabled = membres.is_empty()
	b.pressed.connect(func():
		groupe.visible = not groupe.visible
		replie[titre] = not groupe.visible
		fleche.rotation = PI/2 if groupe.visible else 0.0)


func _ligne(parent: Control, ami: Dictionary, etat: String, serveur: bool) -> void:
	var compte := str(ami.account_id)
	var ligne := Panel.new()
	ligne.custom_minimum_size = Vector2(482, 84)
	var s := StyleBoxFlat.new()
	s.bg_color = Color("#2f2138") if etat != "hors_ligne" else Color("#241a2b")
	s.border_color = Color(CUIVRE, 0.23)
	s.set_border_width_all(1)
	s.set_corner_radius_all(10)
	ligne.add_theme_stylebox_override("panel", s)
	parent.add_child(ligne)
	SURVOL.new().installer(ligne, true)
	var classe := CatalogueArena.classe(str(ami.get("class_id", ""))) if ami.get("class_id") else null
	var cadre_portrait := Panel.new()
	var sp := StyleBoxFlat.new()
	sp.bg_color = Color("#1b1426")
	sp.border_color = OR if etat != "hors_ligne" else GRIS
	sp.set_border_width_all(2)
	sp.set_corner_radius_all(32)
	cadre_portrait.add_theme_stylebox_override("panel", sp)
	cadre_portrait.position = Vector2(10, 9)
	cadre_portrait.size = Vector2(66, 66)
	cadre_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cadre_portrait.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	ligne.add_child(cadre_portrait)
	if classe != null and classe.portrait != null:
		var img := TextureRect.new()
		img.texture = PORTRAITS.pour(str(ami.class_id), classe.portrait)
		img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		img.position = Vector2(3, 3)
		img.size = Vector2(60, 60)
		img.modulate = Color.WHITE if etat != "hors_ligne" else Color(0.82, 0.78, 0.84)
		cadre_portrait.add_child(img)
	else:
		var silhouette := IconeAmis.creer(IconeAmis.Forme.PERSONNE, GRIS, Vector2(50, 50))
		silhouette.position = Vector2(8, 8)
		cadre_portrait.add_child(silhouette)
	var nom := _libelle(str(ami.display_name), 90, 6 if etat else 22, 214 if etat == "en_ligne" else 330, 40, 23, TEXTE if etat != "hors_ligne" else GRIS,
		HORIZONTAL_ALIGNMENT_LEFT)
	nom.reparent(ligne, false)
	if etat:
		_voyant(ligne, CORAIL if etat == "hors_ligne" else VERT, Vector2(55,54))
		var statut := _libelle(LIBELLES.get(etat, etat), 90, 42, 212, 34, 19, GRIS, HORIZONTAL_ALIGNMENT_LEFT)
		statut.add_theme_font_override("font", ThemeDB.fallback_font)
		statut.reparent(ligne, false)
		ligne.tooltip_text = LIBELLES.get(etat, etat)
	if etat == "en_ligne" and serveur:
		var b := Button.new()
		b.text = "Inviter"
		b.position = Vector2(310, 20)
		b.size = Vector2(110, 44)
		b.add_theme_font_size_override("font_size", 21)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("#8e1f78")
		sb.border_color = OR
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(10)
		for mode in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(mode, sb)
		StyleModerne.bouton(b,"principal")
		b.add_theme_font_size_override("font_size", 20)
		b.tooltip_text = "Inviter dans mon salon"
		b.pressed.connect(func(): inviter.emit(compte))
		ligne.add_child(b)
	var plus := _bouton_icone(IconeAmis.Forme.POINTS, 428, 20, "Options")
	plus.reparent(ligne, false)
	plus.size = Vector2(50,44)
	plus.position = Vector2(424, 20)
	plus.get_child(-1).position = Vector2(7,4)
	plus.pressed.connect(func(): _aller("retirer:" + compte))


func _vue_ajout() -> void:
	_retour()
	_libelle("Ajouter un ami", 24, 150, 477, 50, 32, OR)
	var champ := LineEdit.new()
	champ.placeholder_text = "Nom#0042"
	champ.text = saisie
	champ.max_length = 25
	champ.position = Vector2(44, 220)
	champ.size = Vector2(437, 64)
	champ.text_changed.connect(func(t): saisie = t; message = "")
	_cadre.add_child(champ)
	var b := Button.new()
	b.text = "Envoyer"
	b.position = Vector2(140, 324)
	b.size = Vector2(245, 64)
	_cadre.add_child(b)
	var envoyer := func(): _envoyer_demande(champ, b)
	champ.text_submitted.connect(func(_t): envoyer.call())
	b.pressed.connect(envoyer)
	if message:
		# Erreur de la dernière demande (v0.6.5) : sous le champ du tag.
		ErreurChamp.afficher(champ, message)
	_libelle("Le nom et le numéro sont visibles dans la barre\nen bas de l’écran de ton ami.", 24, 820, 477, 70, 19, GRIS)
	champ.grab_focus.call_deferred()


func _vue_demandes() -> void:
	_retour()
	var recues: Array = donnees.get("incoming", [])
	_libelle("Demandes reçues  •  %d" % recues.size(), 24, 150, 477, 50, 30, OR)
	if recues.is_empty():
		_libelle("Aucune demande.", 24, 230, 477, 50, 24, GRIS)
	for i in recues.size():
		var d: Dictionary = recues[i]
		var y := 215 + i * 96
		if y > 820:
			break
		var fond := Panel.new()
		var s := StyleBoxFlat.new()
		s.bg_color = Color("#2f2138")
		s.border_color = Color(CUIVRE, 0.6)
		s.set_border_width_all(1)
		s.set_corner_radius_all(10)
		fond.add_theme_stylebox_override("panel", s)
		fond.position = Vector2(20, y)
		fond.size = Vector2(485, 86)
		_cadre.add_child(fond)
		_libelle(str(d.display_name), 34, y + 4, 460, 36, 25, TEXTE, HORIZONTAL_ALIGNMENT_LEFT)
		var compte := str(d.account_id)
		var oui := Button.new()
		oui.text = "Accepter"
		oui.position = Vector2(34, y + 42)
		oui.size = Vector2(200, 38)
		oui.add_theme_font_size_override("font_size", 20)
		oui.pressed.connect(func(): _repondre(compte, true))
		_cadre.add_child(oui)
		var non := Button.new()
		non.text = "Refuser"
		non.position = Vector2(250, y + 42)
		non.size = Vector2(200, 38)
		non.add_theme_font_size_override("font_size", 20)
		non.pressed.connect(func(): _repondre(compte, false))
		_cadre.add_child(non)
	if message:
		_libelle(message, 24, 840, 477, 50, 21, OR)


func _vue_retirer(compte: String) -> void:
	var nom := compte
	for a in donnees.get("friends", []):
		if str(a.account_id) == compte:
			nom = a.display_name
	_retour()
	_libelle("Retirer %s de tes amis ?" % nom, 24, 260, 477, 100, 28, TEXTE)
	var annuler := Button.new()
	annuler.text = "Annuler"
	annuler.position = Vector2(40, 400)
	annuler.size = Vector2(210, 64)
	annuler.pressed.connect(func(): _aller("liste"))
	_cadre.add_child(annuler)
	var ok := Button.new()
	ok.text = "Retirer"
	ok.position = Vector2(275, 400)
	ok.size = Vector2(210, 64)
	ok.pressed.connect(func(): _retirer(compte))
	_cadre.add_child(ok)


# --- Actions (API puis « amis_maj » au serveur de jeu) --------------------------

func _envoyer_demande(champ: LineEdit, b: Button) -> void:
	if IndicateurChargement.en_cours(b):
		return
	var tag := champ.text.strip_edges()
	if tag.is_empty() or not "#" in tag:
		ErreurChamp.afficher(champ, "Format attendu : Nom#0042.")
		return
	IndicateurChargement.demarrer(b, "Envoi…")
	var r: Dictionary = await Api.demander_ami(tag)
	IndicateurChargement.arreter(b)
	if r.ok:
		saisie = ""
		message = ""
		menu.notifier("Vous êtes maintenant amis !" if r.data.get("status") == "accepted" else "Demande envoyée.",
			Notifications.Genre.SUCCES)
		_prevenir(str(r.data.get("account_id", "")))
	else:
		message = Api.message(r, "ami")
	await rafraichir()


func _repondre(compte: String, accepter: bool) -> void:
	var r: Dictionary
	if accepter:
		r = await Api.accepter_ami(compte)
	else:
		r = await Api.refuser_ami(compte)
	message = ""
	if r.ok:
		_prevenir(compte)
	else:
		menu.notifier(Api.message(r, "ami"), Notifications.Genre.ERREUR)
	await rafraichir()


func _retirer(compte: String) -> void:
	var r: Dictionary = await Api.retirer_ami(compte)
	vue = "liste"
	if r.ok:
		presences.erase(compte)
		_prevenir(compte)
	else:
		menu.notifier(Api.message(r, "ami"), Notifications.Genre.ERREUR)
	await rafraichir()


## Le serveur de jeu relit les listes d'amis et prévient l'autre joueur.
func _prevenir(compte: String) -> void:
	if Reseau.connecte() and compte:
		Reseau.envoyer("amis_maj", {"compte": compte})


func _aller(nouvelle: String) -> void:
	vue = nouvelle
	message = ""
	reconstruire()


# --- Outils --------------------------------------------------------------------

func _retour() -> void:
	var b := Button.new()
	b.text = "‹ Retour"
	b.flat = true
	b.position = Vector2(20, 96)
	b.size = Vector2(150, 44)
	b.add_theme_font_size_override("font_size", 21)
	b.pressed.connect(func(): _aller("liste"))
	_cadre.add_child(b)


func _libelle(texte: String, x: float, y: float, w: float, h: float, taille: int,
		couleur := TEXTE, aligne := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = texte
	l.add_theme_font_override("font", StyleModerne.police_grasse())
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	l.add_theme_color_override("font_shadow_color", Color.BLACK)
	l.horizontal_alignment = aligne
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if "\n" in texte or texte.length() > 36 else TextServer.AUTOWRAP_OFF
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.position = Vector2(x, y)
	l.size = Vector2(w, h)
	_cadre.add_child(l)
	return l


func _bouton_icone(forme: IconeAmis.Forme, x: float, y: float, aide: String) -> Button:
	var b := Button.new()
	b.flat = true
	b.position = Vector2(x, y)
	b.size = Vector2(56, 56)
	b.tooltip_text = aide
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for mode in ["normal","hover","pressed","hover_pressed"]:
		b.add_theme_stylebox_override(mode,StyleBoxEmpty.new())
	SURVOL.new().installer(b)
	var icone := IconeAmis.creer(forme, OR, Vector2(36, 36))
	icone.position = Vector2(10, 10)
	b.add_child(icone)
	_cadre.add_child(b)
	return b
