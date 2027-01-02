extends Control
const OR = Color("#eac18a")
const FOND = Color("#251a30")
const CUIVRE = Color("#a56b43")
const TEXTE = Color("#f7e4d7")
const SAUVEGARDE := "user://personnages.json"
var interface: Control
var page: VBoxContainer
var statut_label: Label
## Barre du bas (v0.6.6) : pastille + texte pour le compte et pour le serveur.
var statut_jeu_label: Label
var statut_extra_label: Label
var pastille_compte: PastilleEtat
var pastille_jeu: PastilleEtat
var profil := {"nom":"", "classe":"flambeur","communs":CatalogueArena.COMMUNS.slice(0,4),"teinte":Color.WHITE}
var profils: Array = []
var salon := {}
var messages: Array[String] = []
var combat: SceneCombatMMO
var connecte := false
var adresse := "127.0.0.1"
var port := 7777
var statut := ""
var _revision_compte := 0
var onglet := "Accueil"
var nom_edit: LineEdit
var code_edit: LineEdit
var choix_sorts: Label
var pending := ""
var pending_data := {}
var bandeau: BandeauConnexion
## Menu Amis et invitations reçues (v0.6.3, comptes uniquement).
var amis_panneau: PanneauAmis
var invitations_amis: InvitationAmis
## Ami à inviter dès que le salon créé pour lui arrive.
var invitation_en_attente := ""
## Interactions (v0.6.5) : notifications, écran de chargement, fenêtre ouverte
## (Échap la ferme), sorts communs à l'entrée de la page Sorts.
var notifications: Notifications
var ecran_chargement: EcranChargement
var fenetre_ouverte: Control
var sorts_initiaux: Array = []
var creation_bouton: Button
var sorts_bouton: Button
var connexion_bouton: Button
var reseau_edits := {}

func _ready() -> void:
	if Reseau.serveur:
		hide()
		return
	adresse=Preferences.options.adresse
	port=Preferences.options.port
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--port="):
			port=Reseau.port
	if not Reseau.en_reconnexion():
		# Pendant une reprise automatique, Reseau garde le serveur de la session.
		Reseau.port=port
	Reseau.message_recu.connect(_message)
	Reseau.statut.connect(_statut)
	bandeau = BandeauConnexion.new()
	add_child(bandeau)
	bandeau.menu_demande.connect(_menu_hors_ligne)
	Reseau.etat_connexion.connect(_etat_connexion)
	if Api.actif:
		# Les personnages viennent du compte : les profils locaux ne sont plus lus.
		Api.etat_change.connect(_compte_change)
	else:
		lire_profils()
	theme = Theme.new()
	theme.default_font_size = 24
	for type in ["Button","LineEdit","PanelContainer","CheckBox","ColorPickerButton"]:
		theme.set_color("font_color",type,TEXTE)
		theme.set_color("font_hover_color",type,OR)
		theme.set_color("font_pressed_color",type,OR)
	for mode in ["normal","hover","pressed","disabled","focus"]:
		var c := Color("#392740")
		if mode in ["hover","pressed"]:
			c = Color("#60405f")
		if mode == "disabled":
			c = Color("#251e29")
		theme.set_stylebox(mode,"Button",style(c,8))
	theme.set_stylebox("normal","LineEdit",style(Color("#1b1426"),8))
	theme.set_stylebox("panel","PanelContainer",style(FOND,12))
	StyleModerne.infobulles(theme)
	notifications = Notifications.new()
	add_child(notifications)
	if Api.actif:
		# Créés après le thème : leurs boutons reprennent le style du menu.
		amis_panneau = PanneauAmis.new(self)
		add_child(amis_panneau)
		amis_panneau.inviter.connect(inviter_ami)
		invitations_amis = InvitationAmis.new(self)
		add_child(invitations_amis)
		invitations_amis.rejoindre.connect(rejoindre_invitation)
	afficher("Accueil")
	_etat_connexion(Reseau.etat,Reseau.tentative)
	if Api.actif and Api.connecte():
		_compte_change()

func style(c: Color,r: int = 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.border_color = CUIVRE
	s.set_border_width_all(2)
	s.set_corner_radius_all(r)
	s.set_content_margin_all(15)
	s.shadow_color = Color(0,0,0,0.35)
	s.shadow_size = 5
	s.shadow_offset = Vector2(0,3)
	return s

## Change de page. Si la page quittée a des modifications non enregistrées
## (création, couleurs, sorts communs), demande d'abord confirmation, sauf avec
## force (navigation imposée par le réseau ou après un enregistrement réussi).
func afficher(nom: String,force := false) -> void:
	# La sortie réseau libère ces écrans avant de rendre la navigation au menu.
	if is_instance_valid(combat) or (not salon.is_empty() and nom != "Salon"):
		return
	if nom == "Paramètres":
		# Fenêtre par-dessus la page courante (v0.6.6), sans changer de page.
		ouvrir_parametres()
		return
	if not force and nom != onglet and modifications_non_enregistrees():
		confirmer("Quitter sans enregistrer ?\nTes modifications seront perdues.",func():
			abandonner_modifications()
			afficher(nom,true),"Quitter","","Rester","danger")
		return
	if nom == "Sorts" and onglet != "Sorts":
		sorts_initiaux = profil.get("communs",[]).duplicate()
		grimoire_cible = -1
	fenetre_ouverte = null
	if Api.actif and not Api.connecte() and nom not in ["Connexion","Paramètres","Salon"]:
		nom = "Connexion"
	if nom == "Historique" and onglet != nom:
		hist_cache = false
		hist_stats_chargees = false
		hist_decalage = 0
	if nom != "Création":
		creation = {}
	if nom == "Personnages" and profils.is_empty() and not (Api.actif and not Api.connecte()):
		# Aucun personnage : on passe directement à la création, comme Dofus.
		preparer_creation("nouveau")
		nom = "Création"
	if nom == "Création" and creation.is_empty():
		preparer_creation("nouveau")
	onglet = nom
	if is_instance_valid(interface):
		remove_child(interface)
		interface.queue_free()
	interface = Control.new()
	add_child(interface)
	interface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if nom == "Connexion":
		# Écran de connexion animé : plein écran, sans fond de théâtre,
		# sans en-tête ni barre d'état.
		touche=-1
		brouillon={}
		Preferences.volume(Preferences.options)
		Preferences.contexte("menu")
		connexion_page()
		return
	var bg := TextureRect.new()
	bg.texture = preload("res://assets/theatre.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interface.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.texture=preload("res://ui/rang/theatre.png")
	if nom in ["Personnages","Création"]:
		# Rideau fermé et plancher : la scène de l'îlot se dessine par-dessus.
		bg.texture=preload("res://ui/rang/scene/rideau.webp")
	elif nom!="Accueil":
		bg.modulate=Color(0.65,0.55,0.7)
	touche=-1
	brouillon={}
	Preferences.volume(Preferences.options)
	Preferences.contexte("selection" if nom in ["Personnages","Création"] else "menu")
	entete()
	match nom:
		"Accueil": accueil()
		"Personnages": personnages()
		"Création": creation_page()
		"Sorts": sorts_page()
		"Salons": guichet()
		"Salon": salle()
		"Connexion": connexion_page()
		"Historique": historique_page()
	# La barre d'état reste au-dessus des dégradés de la page.
	var barre_etat := interface.get_node_or_null("BarreEtat")
	if barre_etat:
		interface.move_child(barre_etat,-1)

func texte(parent: Node, contenu: String, taille := 24,couleur := TEXTE) -> Label:
	var l := Label.new()
	l.text = contenu
	l.add_theme_font_size_override("font_size",taille)
	l.add_theme_color_override("font_color",couleur)
	parent.add_child(l)
	return l

func bouton(parent: Node,nom: String, cb: Callable,w := 200,h := 56) -> Button:
	var b := Button.new()
	b.text = nom
	b.custom_minimum_size = Vector2(w,h)
	parent.add_child(b)
	b.pressed.connect(cb)
	return b

func panneau(parent: Node) -> VBoxContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation",14)
	p.add_child(v)
	return v

func entree(parent: Node,placeholder: String,val: String,w := 420) -> LineEdit:
	var e := LineEdit.new()
	e.text = val
	e.placeholder_text = placeholder
	e.custom_minimum_size = Vector2(w,60)
	parent.add_child(e)
	return e

func illustration(parent: Node,texture: Texture2D,h := 500) -> TextureRect:
	var img := TextureRect.new()
	img.texture = texture
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.custom_minimum_size.y = h
	img.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(img)
	return img

const POLICE = preload("res://ui/rang/LiberationSerif-Bold.ttf")

func placer(n: Control,x: float,y: float,w: float,h: float) -> void:
	n.position = Vector2(x,y)
	n.size = Vector2(w,h)

func decor(nom: String, marge: int) -> StyleBoxTexture:
	var fond := StyleBoxTexture.new()
	fond.texture = load("res://ui/rang/"+nom+".png")
	fond.set_texture_margin_all(marge)
	fond.set_content_margin_all(4)
	return fond

func plaque(x,y,w,h, cadre := false) -> Panel:
	var n := Panel.new()
	interface.add_child(n)
	placer(n,x,y,w,h)
	n.add_theme_stylebox_override("panel",decor("cadre",70) if cadre else style(Color("200f23f7")))
	return n

func titre(t:String,x,y,w,h,taille:int,couleur:=TEXTE) -> Label:
	var n := texte(interface,t,taille,couleur)
	n.add_theme_font_override("font",POLICE)
	n.add_theme_color_override("font_shadow_color",Color.BLACK)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	n.clip_text = true
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	placer(n,x,y,w,h)
	return n

func image_ui(texture:Texture2D,x,y,w,h) -> TextureRect:
	var n := illustration(interface,texture,0)
	placer(n,x,y,w,h)
	return n

func action(t:String,cb:Callable,x,y,w,h,principal:=false,icone:="") -> Button:
	var n := bouton(interface,t,cb,w,h)
	placer(n,x,y,w,h)
	n.add_theme_font_size_override("font_size",26 if h<85 else 34)
	for etat in ["normal","hover","pressed","focus"]:
		var fond := decor("primaire" if principal else "secondaire",38 if principal else 29)
		if etat == "hover":
			fond.modulate_color = Color(1.3,1.22,1.3)
		if etat == "pressed":
			fond.modulate_color = Color(0.8,0.75,0.8)
		n.add_theme_stylebox_override(etat,fond)
	if icone:
		image_ui(load("res://ui/rang/"+icone+".png"),x+54,y+(h-60)/2,66,60)
		n.text = "      "+t
	return n

## En-tête commun (v0.6.5) : logo, onglets à icônes dorées soulignés en or,
## Amis, Paramètres puis Quitter (avec confirmation).
func entete() -> void:
	var fond := TextureRect.new()
	var degrade := GradientTexture2D.new()
	degrade.gradient = Gradient.new()
	degrade.gradient.set_color(0,Color(0.047,0.024,0.055,0.92))
	degrade.gradient.set_color(1,Color(0.047,0.024,0.055,0.62))
	degrade.fill_from = Vector2(0,0)
	degrade.fill_to = Vector2(0,1)
	fond.texture = degrade
	fond.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interface.add_child(fond)
	placer(fond,0,0,1920,84)
	var filet := ColorRect.new()
	filet.color = Color(1,1,1,0.07)
	filet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interface.add_child(filet)
	placer(filet,0,84,1920,1)
	# Logo doré « Rang Arena » (v0.8.4), 337 × 144 affiché en 168 × 72.
	var logo := image_ui(preload("res://ui/rang/logo.png"),26,6,168,72)
	logo.name = "Logo"
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var tabs := ["Accueil","Personnages","Sorts","Salons"]
	var icones := ["accueil","persos","sorts","salons"]
	var x := 196.0
	for i in tabs.size():
		var tab: String = tabs[i]
		var actif: bool = tab == onglet or (tab=="Salons" and onglet=="Salon") or (tab=="Personnages" and onglet=="Création")
		var largeur := 20+30+10+police_grasse().get_string_size(tab,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+20
		var b := bouton(interface,"",afficher.bind(tab),int(largeur),84)
		placer(b,x,0,largeur,84)
		b.name = "Onglet"+tab
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = tab
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.disabled = onglet in ["Salon","Connexion"]
		var icone := TextureRect.new()
		icone.texture = load("res://ui/rang/"+icones[i]+".png")
		icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(icone)
		placer(icone,20,27,30,30)
		var l := Label.new()
		l.text = tab
		l.add_theme_font_override("font",police_grasse())
		l.add_theme_font_size_override("font_size",18)
		l.add_theme_color_override("font_color",Color.WHITE if actif else Color("cdbcc9"))
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)
		placer(l,60,0,largeur-60,84)
		if b.disabled:
			b.modulate = Color(1,1,1,0.45)
		else:
			b.mouse_entered.connect(func(): l.add_theme_color_override("font_color",Color.WHITE))
			b.mouse_exited.connect(func(): l.add_theme_color_override("font_color",Color.WHITE if actif else Color("cdbcc9")))
		if actif:
			var souligne := Panel.new()
			souligne.mouse_filter = Control.MOUSE_FILTER_IGNORE
			souligne.add_theme_stylebox_override("panel",style_moderne(Color("f0b85a"),Color("f0b85a"),2,0))
			b.add_child(souligne)
			placer(souligne,20,81,largeur-40,3)
		x += largeur
	if Api.actif and Api.connecte():
		# Menu Amis : silhouette façon MSN, à gauche des Paramètres.
		var amis_b := _bouton_entete("Amis",func(): amis_panneau.basculer(),1710)
		amis_b.disabled = onglet == "Connexion"
		var silhouette := IconeAmis.creer(IconeAmis.Forme.PERSONNE,Color("f0b85a"),Vector2(30,30))
		silhouette.position = Vector2(9,9)
		amis_b.add_child(silhouette)
	var reglages := _bouton_entete("Paramètres",afficher.bind("Paramètres"),1768)
	reglages.disabled = onglet == "Salon"
	_icone_entete(reglages,"reglages")
	var separation := ColorRect.new()
	separation.color = Color(1,1,1,0.15)
	separation.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interface.add_child(separation)
	placer(separation,1826,27,1,30)
	var quitter := _bouton_entete("Quitter le jeu",confirmer_quitter,1836,true)
	_icone_entete(quitter,"sortie")
	_barre_etat()
	_actualiser_statut()

## Barre d'état du bas : compte et serveur de jeu, chacun avec sa pastille.
func _barre_etat() -> void:
	var barre := HBoxContainer.new()
	barre.name = "BarreEtat"
	barre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barre.add_theme_constant_override("separation",10)
	interface.add_child(barre)
	placer(barre,36,1046,1850,24)
	pastille_compte = PastilleEtat.new()
	statut_label = _texte_etat(barre)
	var espace := Control.new()
	espace.custom_minimum_size.x = 16
	barre.add_child(espace)
	barre.add_child(pastille_compte)
	barre.move_child(pastille_compte,0)
	pastille_jeu = PastilleEtat.new()
	barre.add_child(pastille_jeu)
	statut_jeu_label = _texte_etat(barre)
	statut_extra_label = _texte_etat(barre)
	statut_extra_label.add_theme_color_override("font_color",Color("ffd08a"))
	for p in [pastille_compte,pastille_jeu]:
		p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		p.custom_minimum_size = Vector2(9,9)

func _texte_etat(parent: Control) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size",14)
	l.add_theme_color_override("font_color",Color("cdbcc9"))
	l.add_theme_color_override("font_shadow_color",Color(0,0,0,0.75))
	l.add_theme_constant_override("shadow_offset_y",2)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

## Texte complet de la barre d'état (tests, journal).
func texte_statut() -> String:
	if not is_instance_valid(statut_label):
		return ""
	var t := statut_label.text + "    |    " + statut_jeu_label.text
	if statut_extra_label.text:
		t += "    |    " + statut_extra_label.text
	return t

func _bouton_entete(aide: String,cb: Callable,x: float,danger := false) -> Button:
	var b := bouton(interface,"",cb,48,48)
	placer(b,x,18,48,48)
	b.name = aide.replace(" ","")
	b.tooltip_text = aide
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var bord := Color(1,0.47,0.47,0.25) if danger else Color(1,1,1,0.12)
	for etat in ["normal","hover","pressed","disabled"]:
		var s := style_moderne(Color(1,1,1,0.08 if etat in ["hover","pressed"] else 0.04),bord,12)
		if etat == "hover":
			s.border_color = Color(1,0.55,0.55,0.6) if danger else Color(0.94,0.72,0.35,0.7)
		b.add_theme_stylebox_override(etat,s)
	if danger:
		b.mouse_entered.connect(func(): b.modulate = Color(1.15,1.05,1.05))
		b.mouse_exited.connect(func(): b.modulate = Color.WHITE)
	return b

func _icone_entete(b: Button,nom: String) -> void:
	var icone := TextureRect.new()
	icone.texture = load("res://ui/rang/"+nom+".png")
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(icone)
	placer(icone,10,10,28,28)
	if b.disabled:
		b.modulate = Color(1,1,1,0.45)

func confirmer_quitter() -> void:
	confirmer("Quitter Rang Arena ?",get_tree().quit,"Quitter","","Annuler","danger")

## Police par défaut, en gras (l'en-tête et l'accueil modernes).
func police_grasse() -> Font:
	return StyleModerne.police_grasse()

## Nouveautés montrées sur l'accueil (v0.6.7), la version en cours d'abord ;
## « Voir tout » ouvre la liste complète.
const NOUVEAUTES := [
	["0.8.6",["Infobulles des sorts à la création"]],
	["0.8.5",["Nouveau bilan de fin de combat","Places libres du salon : inviter un ami",
		"Sélecteur de couleurs et menu amis revus"]],
	["0.8.4",["Nouveau logo doré Rang Arena"]],
	["0.8.3",["Zoom à la molette en combat","Infobulles sur les caractéristiques",
		"Historique bien plus rapide"]],
	["0.8.2",["Quatre classes en 3D, avec animations","Effets visuels pour tous leurs sorts",
		"Cinq zones de couleur par personnage"]],
	["0.6.7",["Accueil : dernière partie et compte","Fiche de caractéristiques en tuiles",
		"Mêmes paramètres au menu et en combat"]],
	["0.6.6",["Mes personnages redessiné, avec la barre du bas","Salle d’attente face à face",
		"Historique façon LoL et stats par classe","Grimoire et salons modernisés"]],
	["0.6.5",["Nouvel en-tête et nouvel accueil","Fenêtres, notifications et chargements modernes"]],
]
## Cartes « Dernière partie » et « Ton compte » : dernières données reçues de
## l'API (/matches, /statistics/me, /statistics/me/classes) et heure du
## dernier chargement (pas plus d'un toutes les 20 s).
var accueil_donnees := {}
var accueil_charge_a := -100000

## Accueil (v0.6.7, option A) : personnage sur son podium sous un faisceau
## de lumière, barre du personnage en bas à gauche, nouveautés en haut à
## gauche ; à droite, les amis en ligne, le panneau « Jouer », la dernière
## partie et le compte. Sans compte (mode local) : Jouer et Nouveautés.
func accueil() -> void:
	var c := CatalogueArena.classe(profil.classe)
	var accent := StyleModerne.accent(str(profil.classe))
	var faisceau := Control.new()
	faisceau.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interface.add_child(faisceau)
	placer(faisceau,240,84,640,790)
	faisceau.draw.connect(func():
		var w := faisceau.size.x
		var h := faisceau.size.y
		faisceau.draw_polygon(PackedVector2Array([Vector2(w*0.4,0),Vector2(w*0.6,0),Vector2(w,h),Vector2(0,h)]),
			PackedColorArray([Color(1,0.93,0.75,0.30),Color(1,0.93,0.75,0.30),Color(1,0.82,0.59,0.0),Color(1,0.82,0.59,0.0)])))
	var poussieres := Poussieres.new()
	poussieres.name = "Poussieres"
	interface.add_child(poussieres)
	placer(poussieres,410,220,320,420)
	var halo := TextureRect.new()
	halo.name = "Halo"
	var lueur := GradientTexture2D.new()
	lueur.fill = GradientTexture2D.FILL_RADIAL
	lueur.fill_from = Vector2(0.5,0.5)
	lueur.fill_to = Vector2(0.5,0.0)
	lueur.gradient = Gradient.new()
	lueur.gradient.set_color(0,Color(accent,0.5))
	lueur.gradient.set_color(1,Color(accent,0.0))
	lueur.gradient.add_point(0.5,Color(accent,0.14))
	halo.texture = lueur
	halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interface.add_child(halo)
	placer(halo,200,710,720,240)
	var socle := preload("res://ui/rang/podium.gd").new()
	interface.add_child(socle)
	placer(socle,101,81,918,821)
	if socle.installer(c,accent,couleurs_de(profil)):
		# Respiration discrète du personnage (le socle ne bouge pas).
		var souffle := socle.create_tween().set_loops()
		souffle.tween_property(socle.pivot,"scale",Vector3(1.006,1.012,1.006),2.0).set_trans(Tween.TRANS_SINE)
		souffle.tween_property(socle.pivot,"scale",Vector3.ONE,2.0).set_trans(Tween.TRANS_SINE)
	else:
		var image := image_ui(c.illustration,215,110,689,657)
		image.name = "Illustration"
		image.pivot_offset = Vector2(344,657)
		var souffle := image.create_tween().set_loops()
		souffle.tween_property(image,"scale",Vector2(1.006,1.012),2.0).set_trans(Tween.TRANS_SINE)
		souffle.tween_property(image,"scale",Vector2.ONE,2.0).set_trans(Tween.TRANS_SINE)
	_nouveautes_accueil()
	_barre_personnage_accueil(c,accent)
	_jouer_accueil()
	if Api.actif:
		_amis_accueil()
		_cartes_accueil()
		if Time.get_ticks_msec()-accueil_charge_a > 20000:
			_charger_accueil()

## Encadré « Nouveautés » en haut à gauche.
func _nouveautes_accueil() -> void:
	var lignes: Array = NOUVEAUTES[0][1]
	var boite := StyleModerne.panneau_jeu(interface,40,108,340,58+lignes.size()*30,18,Color(0.94,0.72,0.35,0.3),
		Color(0.06,0.03,0.08,0.9),Color(0,0,0,0))
	boite.name = "Nouveautes"
	StyleModerne.surtitre(boite,"Nouveautés "+str(NOUVEAUTES[0][0]),20,18,220)
	var tout := Button.new()
	tout.name = "VoirTout"
	tout.text = "Voir tout ›"
	tout.flat = true
	tout.focus_mode = Control.FOCUS_NONE
	tout.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tout.add_theme_font_override("font",police_grasse())
	tout.add_theme_font_size_override("font_size",13)
	tout.add_theme_color_override("font_color",Color("ffd28a"))
	tout.add_theme_color_override("font_hover_color",Color("fff0d0"))
	tout.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	boite.add_child(tout)
	placer(tout,200,3,124,34)
	tout.pressed.connect(ouvrir_nouveautes)
	for i in lignes.size():
		_puce_losange(boite,20,51+i*30)
		StyleModerne.libelle(boite,lignes[i],37,42+i*30,290,26,14,Color("e6d6e1"))

func _puce_losange(parent: Control,x: float,y: float) -> void:
	var puce := ColorRect.new()
	puce.color = Color("f0b85a")
	puce.mouse_filter = Control.MOUSE_FILTER_IGNORE
	puce.pivot_offset = Vector2(3.5,3.5)
	puce.rotation = PI/4
	parent.add_child(puce)
	placer(puce,x,y,7,7)

## Toutes les nouveautés, version par version.
func ouvrir_nouveautes() -> void:
	_dans_fenetre(func():
		var hauteur := 150+90
		for v in NOUVEAUTES:
			hauteur += 40+v[1].size()*30
		var o := fenetre(640,hauteur,"Nouveautés")
		interface.get_child(interface.get_child_count()-1).name = "TitreNouveautes"
		var y := o.y+104
		for v in NOUVEAUTES:
			StyleModerne.surtitre(interface,"Version "+str(v[0]),o.x+48,y,400)
			y += 30
			for ligne in v[1]:
				_puce_losange(interface,o.x+48,y+9)
				StyleModerne.libelle(interface,ligne,o.x+66,y,520,26,16,Color("e6d6e1"))
				y += 30
			y += 10
		bouton_moderne("Fermer",fermer_fenetre,o.x+185,o.y+hauteur-90,270,60).name = "Fermer")

## Barre du personnage en bas à gauche, comme dans Mes personnages : liseré
## de la couleur de la classe, nom, classe, rôles, PV, et deux boutons
## icônes (Caractéristiques, Changer de personnage).
func _barre_personnage_accueil(c: ClassePersonnage,accent: Color) -> void:
	var barre := StyleModerne.panneau_jeu(interface,40,926,900,108,18)
	barre.name = "BarrePersonnage"
	var liseret := Panel.new()
	liseret.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s_liseret := StyleModerne.boite(accent,Color(0,0,0,0),3,0)
	s_liseret.shadow_color = Color(accent,0.6)
	s_liseret.shadow_size = 10
	liseret.add_theme_stylebox_override("panel",s_liseret)
	barre.add_child(liseret)
	placer(liseret,-1,20,5,68)
	var nom_txt: String = profil.nom if profil.nom else c.nom
	var nom := StyleModerne.libelle(barre,nom_txt,30,10,560,50,38,Color("ffe1a6"),true)
	nom.name = "NomPersonnage"
	nom.add_theme_color_override("font_shadow_color",Color("7a4316"))
	nom.add_theme_constant_override("shadow_offset_x",0)
	nom.add_theme_constant_override("shadow_offset_y",2)
	nom.clip_text = true
	var largeur_nom := minf(560.0,police_grasse().get_string_size(nom_txt,HORIZONTAL_ALIGNMENT_LEFT,-1,38).x)
	var classe_txt: String = c.nom.to_upper() if profil.nom else "PERSONNAGE À CRÉER"
	StyleModerne.libelle(barre," ".join(classe_txt.split("")).replace("   ","  "),30+largeur_nom+14,26,300,26,13,accent,true)
	var x := 30.0
	for role in c.role.split(" · ",false):
		var pill := StyleModerne.pastille(barre,role,x,62,Color(1,1,1,0.07),Color(1,1,1,0.14),Color("f1dfe9"),13)
		x += pill.size.x+8
	var e := c.creer_entite(Vector2i.ZERO,0)
	var pv := StyleModerne.pastille(barre,"     "+_milliers(e.pv_max)+" PV",x,62,Color(1,0.35,0.47,0.08),
		Color(1,0.47,0.55,0.35),Color("ffd0d8"),13)
	pv.name = "PV"
	var coeur := IconeVectorielle.creer("coeur",Color("ff6f8a"),Vector2(13,13))
	pv.add_child(coeur)
	coeur.position = Vector2(12,8)
	for i in 2:
		var b := Button.new()
		b.name = ["Caracteristiques","ChangerPersonnage"][i]
		barre.add_child(b)
		placer(b,900-22-64-(1-i)*86,22,64,64)
		StyleModerne.bouton_icone(b,["Caractéristiques","Changer de personnage"][i])
		var icone := IconeVectorielle.creer(["stats","echange"][i],Color("f0c27a"),Vector2(28,28),2.2)
		b.add_child(icone)
		icone.position = Vector2(18,18)
		b.pressed.connect(fiche_complete if i == 0 else afficher.bind("Personnages"))

## Panneau « Jouer » : Salon entre amis (grand bouton), Entraînement contre
## l'IA, puis Préparer mes sorts et Historique.
func _jouer_accueil() -> void:
	var hauteur := 26+20+12+116+16+84+16+56+26
	var panneau := StyleModerne.panneau_jeu(interface,1000,164,880,hauteur)
	panneau.name = "PanneauJouer"
	StyleModerne.surtitre(panneau,"Jouer",26,26,300)
	var salon_b := BoutonJouer.new("")
	salon_b.name = "SalonAmis"
	salon_b.tooltip_text = "Salon entre amis"
	panneau.add_child(salon_b)
	placer(salon_b,26,58,828,116)
	salon_b.pressed.connect(afficher.bind("Salons"))
	var icone := TextureRect.new()
	icone.texture = load("res://ui/rang/amis.png")
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	salon_b.add_child(icone)
	placer(icone,30,26,64,64)
	var titre := StyleModerne.libelle(salon_b,"Salon entre amis",118,20,600,42,30,Color.WHITE,true)
	titre.add_theme_color_override("font_shadow_color",Color(0,0,0,0.25))
	titre.add_theme_constant_override("shadow_offset_x",0)
	titre.add_theme_constant_override("shadow_offset_y",2)
	StyleModerne.libelle(salon_b,"Crée un salon ou rejoins celui d’un ami · 1v1 à 5v5",118,64,600,26,15,Color("ffe0f2"),true)
	var lecture := Control.new()
	lecture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	salon_b.add_child(lecture)
	placer(lecture,828-30-44,36,44,44)
	lecture.draw.connect(func():
		lecture.draw_circle(Vector2(22,22),21,Color(1,1,1,0.16))
		lecture.draw_arc(Vector2(22,22),21,0,TAU,48,Color(1,1,1,0.45),1.5,true)
		lecture.draw_colored_polygon(PackedVector2Array([Vector2(17,13),Vector2(31,22),Vector2(17,31)]),Color.WHITE))
	_choix_accueil("Entraînement contre l’IA","Choisis la classe de ton adversaire","ia",
		choisir_adversaire,1026,164+190,828,84).name = "Entrainement"
	var y := 164+290
	var largeur := 408 if Api.actif else 828
	_choix_accueil("Préparer mes sorts","","livre",afficher.bind("Sorts"),1026,y,largeur,56).name = "PreparerSorts"
	if Api.actif:
		_choix_accueil("Historique","","historique",afficher.bind("Historique"),1446,y,408,56).name = "Historique"

## Pastille « N amis en ligne » au-dessus du panneau Jouer : ouvre la liste
## d'amis ; elle se met à jour quand la présence des amis change.
func _amis_accueil() -> void:
	var b := Button.new()
	b.name = "AmisEnLigne"
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = "Ouvrir la liste d’amis"
	var normal := StyleModerne.boite(Color(0.06,0.02,0.08,0.9),Color(0.94,0.72,0.35,0.4),22)
	var survol := StyleModerne.boite(Color(0.1,0.04,0.12,0.94),Color(1,0.84,0.55,0.75),22)
	for etat in ["normal","focus","disabled"]:
		b.add_theme_stylebox_override(etat,normal)
	b.add_theme_stylebox_override("hover",survol)
	b.add_theme_stylebox_override("pressed",survol)
	interface.add_child(b)
	b.pressed.connect(func(): amis_panneau.basculer())
	var point := PastilleEtat.new()
	point.name = "Point"
	b.add_child(point)
	var texte_l := StyleModerne.libelle(b,"",0,0,10,44,15,Color("f4e2ec"),true)
	texte_l.name = "Texte"
	var fleche := StyleModerne.libelle(b,"›",0,-2,14,44,20,Color("f0c27a"),true)
	fleche.name = "Fleche"
	if amis_panneau and not amis_panneau.amis_changes.is_connected(_maj_amis_accueil):
		amis_panneau.amis_changes.connect(_maj_amis_accueil)
	_maj_amis_accueil()

func _maj_amis_accueil() -> void:
	var b: Button = interface.get_node_or_null("AmisEnLigne") if is_instance_valid(interface) else null
	if b == null:
		return
	var n: int = amis_panneau.amis_en_ligne().size() if amis_panneau else 0
	var t := "Aucun ami en ligne" if n == 0 else ("1 ami en ligne" if n == 1 else "%d amis en ligne" % n)
	var texte_l: Label = b.get_node("Texte")
	texte_l.text = t
	var largeur := police_grasse().get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
	var w := 16+10+12+largeur+12+12+16
	placer(b,1880-w,104,w,44)
	var point: PastilleEtat = b.get_node("Point")
	point.etat = PastilleEtat.Etat.CONNECTE if n > 0 else PastilleEtat.Etat.NEUTRE
	placer(point,16,17,10,10)
	placer(texte_l,38,0,largeur+4,44)
	placer(b.get_node("Fleche"),38+largeur+12,-2,14,44)

## Charge les données des deux cartes, puis les redessine si l'accueil est
## toujours affiché.
func _charger_accueil() -> void:
	accueil_charge_a = Time.get_ticks_msec()
	var revision := _revision_compte
	var r := await en_parallele([func(): return await Api.historique(0,1),
		func(): return await Api.statistiques(), func(): return await Api.statistiques_classes()] as Array[Callable])
	var page: Dictionary = r[0]
	var stats: Dictionary = r[1]
	var classes: Dictionary = r[2]
	if revision != _revision_compte:
		return
	if not page.ok or not stats.ok:
		accueil_donnees = {"erreur": true}
	else:
		var matchs: Array = page.data.get("matches",[])
		accueil_donnees = {
			"derniere": matchs[0] if not matchs.is_empty() else {},
			"stats": stats.data,
			"classes": classes.data if classes.ok and classes.data is Array else [],
		}
	if onglet == "Accueil" and is_instance_valid(interface) and interface.has_node("PanneauJouer"):
		_cartes_accueil()

## Cartes « Dernière partie » et « Ton compte » sous le panneau Jouer.
func _cartes_accueil() -> void:
	for nom in ["DernierePartie","TonCompte"]:
		var ancien := interface.get_node_or_null(nom)
		if ancien:
			interface.remove_child(ancien)
			ancien.queue_free()
	var y := 164+372+20
	_carte_derniere_partie(1000,y)
	_carte_compte(1448,y)
	var barre_etat := interface.get_node_or_null("BarreEtat")
	if barre_etat:
		interface.move_child(barre_etat,-1)

func _carte_derniere_partie(x: float,y: float) -> void:
	var m: Dictionary = accueil_donnees.get("derniere",{})
	var moi := _participant_moi(m) if not m.is_empty() else {}
	var resultat := "Annulée"
	var couleur := StyleModerne.ANNULEE
	var couleur_texte := Color("b6aabb")
	if not m.is_empty() and m.get("status") == "completed":
		if m.get("winner_team") == null:
			resultat = "Égalité"
			couleur = Color("c9a6d6")
			couleur_texte = Color("dcc4e6")
		elif not moi.is_empty() and int(m.winner_team) == int(moi.team):
			resultat = "Victoire"
			couleur = StyleModerne.VICTOIRE
			couleur_texte = Color("7fc0ff")
		else:
			resultat = "Défaite"
			couleur = StyleModerne.DEFAITE
			couleur_texte = Color("ff8a96")
	var carte := Button.new()
	carte.name = "DernierePartie"
	carte.focus_mode = Control.FOCUS_NONE
	carte.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	carte.tooltip_text = "Ouvrir l’historique"
	var bord := Color(couleur,0.35) if not m.is_empty() else Color(1,1,1,0.1)
	var normal := StyleModerne.boite(Color(0.06,0.03,0.08,0.92),bord,18)
	var survol := StyleModerne.boite(Color(0.08,0.04,0.1,0.94),Color(1,0.84,0.55,0.75),18)
	survol.shadow_color = Color(0,0,0,0.35)
	survol.shadow_size = 18
	for etat in ["normal","focus","disabled"]:
		carte.add_theme_stylebox_override(etat,normal)
	carte.add_theme_stylebox_override("hover",survol)
	carte.add_theme_stylebox_override("pressed",survol)
	interface.add_child(carte)
	placer(carte,x,y,432,218)
	carte.pressed.connect(afficher.bind("Historique"))
	carte.mouse_entered.connect(func(): carte.create_tween().tween_property(carte,"position:y",y-2,0.18))
	carte.mouse_exited.connect(func(): carte.create_tween().tween_property(carte,"position:y",y,0.18))
	StyleModerne.surtitre(carte,"Dernière partie",22,20,260)
	if m.is_empty():
		var vide := "Impossible de charger tes parties." if accueil_donnees.get("erreur",false) else (
			"Chargement…" if accueil_donnees.is_empty() else "Aucune partie pour l’instant.\nLance un salon ou un entraînement !")
		var l := StyleModerne.libelle(carte,vide,22,60,388,120,16,Color("cdbcc9"),true)
		l.name = "Vide"
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		return
	var masque := Panel.new()
	masque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	masque.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	masque.add_theme_stylebox_override("panel",StyleModerne.boite(Color.WHITE,Color(0,0,0,0),17,0))
	carte.add_child(masque)
	carte.move_child(masque,0)
	placer(masque,1,1,430,216)
	var teinte := TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.set_color(0,Color(couleur,0.16))
	g.gradient.set_color(1,Color(couleur,0.0))
	teinte.texture = g
	teinte.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	teinte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	masque.add_child(teinte)
	placer(teinte,0,0,260,216)
	var bande := ColorRect.new()
	bande.name = "Bande"
	bande.color = couleur
	bande.mouse_filter = Control.MOUSE_FILTER_IGNORE
	masque.add_child(bande)
	placer(bande,0,0,6,216)
	var date := StyleModerne.libelle(carte,_date_relative(str(m.ended_at)),200,18,210,22,13,Color("a8949f"),false,HORIZONTAL_ALIGNMENT_RIGHT)
	date.name = "Date"
	date.mouse_filter = Control.MOUSE_FILTER_STOP
	date.tooltip_text = _date_exacte(str(m.ended_at))
	date.mouse_default_cursor_shape = Control.CURSOR_HELP
	var cle := str(moi.get("class_id",""))
	var classe := CatalogueArena.classe(cle) if cle else null
	var rond := Panel.new()
	rond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rond.add_theme_stylebox_override("panel",StyleModerne.boite(StyleModerne.accent(cle),Color(0,0,0,0),32,0))
	carte.add_child(rond)
	placer(rond,22,56,64,64)
	if classe:
		var tete := TextureRect.new()
		tete.texture = classe.portrait
		tete.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tete.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tete.material = masque_rond()
		tete.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rond.add_child(tete)
		placer(tete,3,3,58,58)
	StyleModerne.libelle(carte,resultat,102,58,200,30,22,couleur_texte,true).name = "Resultat"
	var mode := "Entraînement"
	if m.get("mode") != "training":
		var n := int(m.get("team_size",1))
		mode = "Duel · 1v1" if n <= 1 else "Équipes · %dv%d" % [n,n]
	var tours := int(m.get("turns",0))
	StyleModerne.libelle(carte,"%s · %d tour%s" % [mode,tours,"s" if tours > 1 else ""],102,90,210,22,14,Color("e6d6e1"),true)
	var equipes := [[],[]]
	var degats_max := 1
	for part in m.get("participants",[]):
		equipes[clampi(int(part.get("team",0)),0,1)].append(part)
		degats_max = maxi(degats_max,int(part.get("damage_dealt",0)))
	for eq in 2:
		var liste: Array = equipes[eq]
		var n := mini(liste.size(),3)
		for i in n:
			var part: Dictionary = liste[i]
			var cp := CatalogueArena.classe(str(part.get("class_id","")))
			var mini := Panel.new()
			mini.mouse_filter = Control.MOUSE_FILTER_STOP
			mini.tooltip_text = "%s · %s" % [str(part.get("name","")),cp.nom if cp else ""]
			mini.add_theme_stylebox_override("panel",StyleModerne.boite(StyleModerne.VICTOIRE if eq == 0 else StyleModerne.DEFAITE,Color(0,0,0,0),15,0))
			carte.add_child(mini)
			placer(mini,432-22-(n-i)*34,54+eq*36,30,30)
			if cp:
				var tete := TextureRect.new()
				tete.texture = cp.portrait
				tete.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tete.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
				tete.material = masque_rond()
				tete.mouse_filter = Control.MOUSE_FILTER_IGNORE
				mini.add_child(tete)
				placer(tete,2,2,26,26)
	var degats := int(moi.get("damage_dealt",0))
	StyleModerne.libelle(carte,"Dégâts",22,154,70,26,13,Color("a8949f"),true)
	var valeur := StyleModerne.libelle(carte,_milliers(degats),86,150,110,30,19,Color("ffd0a0"),true)
	valeur.name = "Degats"
	var piste := Panel.new()
	piste.mouse_filter = Control.MOUSE_FILTER_IGNORE
	piste.add_theme_stylebox_override("panel",StyleModerne.boite(Color(1,1,1,0.08),Color(0,0,0,0),3,0))
	carte.add_child(piste)
	var x_piste := 86+police_grasse().get_string_size(valeur.text,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+14
	placer(piste,x_piste,163,410-x_piste,5)
	if degats > 0:
		var barre := TextureRect.new()
		var gb := GradientTexture2D.new()
		gb.gradient = Gradient.new()
		gb.gradient.set_color(0,Color("ff9a4a"))
		gb.gradient.set_color(1,Color("ffd27a"))
		barre.texture = gb
		barre.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		barre.mouse_filter = Control.MOUSE_FILTER_IGNORE
		piste.add_child(barre)
		placer(barre,0,0,maxf(3.0,(410-x_piste)*float(degats)/degats_max),5)

func _carte_compte(x: float,y: float) -> void:
	var carte := StyleModerne.panneau_jeu(interface,x,y,432,218,18,Color(1,1,1,0.1),Color(0.06,0.03,0.08,0.92),Color(0,0,0,0))
	carte.name = "TonCompte"
	StyleModerne.surtitre(carte,"Ton compte",22,20,260)
	var d: Dictionary = accueil_donnees.get("stats",{})
	if d.is_empty():
		var vide := "Impossible de charger tes statistiques." if accueil_donnees.get("erreur",false) else "Chargement…"
		StyleModerne.libelle(carte,vide,22,60,388,120,16,Color("cdbcc9"),true).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		return
	var victoires := int(d.get("wins",0))
	var defaites := int(d.get("losses",0))
	var nuls := int(d.get("draws",0))
	var anneau := Control.new()
	anneau.name = "Anneau"
	anneau.mouse_filter = Control.MOUSE_FILTER_IGNORE
	carte.add_child(anneau)
	placer(anneau,22,60,96,96)
	anneau.draw.connect(func():
		var centre := Vector2(48,48)
		var t := victoires+defaites
		if t == 0:
			anneau.draw_arc(centre,43,0,TAU,64,Color(1,1,1,0.12),10,true)
		else:
			var part := float(victoires)/t
			anneau.draw_arc(centre,43,-PI/2,-PI/2+TAU*part,64,StyleModerne.VICTOIRE,10,true)
			anneau.draw_arc(centre,43,-PI/2+TAU*part,-PI/2+TAU,64,StyleModerne.DEFAITE,10,true))
	var taux := float(d.get("win_rate",0))
	var taux_l := StyleModerne.libelle(anneau,"%d %%" % roundi(taux),0,24,96,32,24,Color.WHITE,true,HORIZONTAL_ALIGNMENT_CENTER)
	taux_l.name = "Taux"
	taux_l.mouse_filter = Control.MOUSE_FILTER_STOP
	taux_l.tooltip_text = "%.1f %% de victoires" % taux
	StyleModerne.libelle(anneau,"victoires",0,54,96,18,11,Color("a8949f"),true,HORIZONTAL_ALIGNMENT_CENTER)
	var parties := RichTextLabel.new()
	parties.name = "Parties"
	parties.bbcode_enabled = true
	parties.scroll_active = false
	parties.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parties.add_theme_font_override("bold_font",police_grasse())
	parties.add_theme_font_size_override("normal_font_size",15)
	parties.add_theme_font_size_override("bold_font_size",24)
	parties.add_theme_color_override("default_color",Color("cbb8c7"))
	var n := int(d.get("games",0))
	parties.text = "[b][color=#ffffff]%d[/color][/b] partie%s" % [n,"s" if n > 1 else ""]
	carte.add_child(parties)
	placer(parties,140,60,270,36)
	var vdn := RichTextLabel.new()
	vdn.bbcode_enabled = true
	vdn.scroll_active = false
	vdn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vdn.add_theme_font_override("normal_font",police_grasse())
	vdn.add_theme_font_size_override("normal_font_size",15)
	vdn.text = "[color=#7fc0ff]%dV[/color]   [color=#ff8a96]%dD[/color]   [color=#b6aabb]%dN[/color]" % [victoires,defaites,nuls]
	carte.add_child(vdn)
	placer(vdn,140,100,270,24)
	var classes: Array = accueil_donnees.get("classes",[])
	if not classes.is_empty() and int(classes[0].get("games",0)) > 0:
		var cle := str(classes[0].get("class_id",""))
		var cp := CatalogueArena.classe(cle)
		var rond := Panel.new()
		rond.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rond.add_theme_stylebox_override("panel",StyleModerne.boite(StyleModerne.accent(cle),Color(0,0,0,0),13,0))
		carte.add_child(rond)
		placer(rond,140,134,26,26)
		if cp:
			var tete := TextureRect.new()
			tete.texture = cp.portrait
			tete.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tete.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			tete.material = masque_rond()
			tete.mouse_filter = Control.MOUSE_FILTER_IGNORE
			rond.add_child(tete)
			placer(tete,2,2,22,22)
		StyleModerne.libelle(carte,"%s, ta classe la plus jouée" % (cp.nom if cp else cle),174,134,240,26,13,Color("cbb8c7")).name = "ClassePreferee"
	elif n == 0:
		StyleModerne.libelle(carte,"Ta première partie t’attend !",140,134,270,26,13,Color("cbb8c7"))

## Bouton du panneau « Jouer » : fond dégradé arrondi (shader), icône dorée,
## titre et sous-titre ; au survol il s'éclaircit, son halo grandit et un
## reflet lumineux le traverse.
func _choix_accueil(intitule: String,detail: String,icone: String,cb: Callable,x,y,w,h,principal := false) -> Button:
	var b := bouton(interface,"",cb,w,h)
	placer(b,x,y,w,h)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = intitule
	var rayon := 18 if h > 80 else 16
	var bord := Color(1,0.84,0.55,0.7) if principal else Color(0.94,0.72,0.35,0.3)
	var normal := style_moderne(Color(0,0,0,0),bord,rayon,2 if principal else 1)
	if principal:
		normal.shadow_color = Color(1,0.63,0.35,0.35)
		normal.shadow_size = 22
	var survol := normal.duplicate() as StyleBoxFlat
	survol.border_color = Color(1,0.86,0.59,0.95) if principal else Color(0.94,0.72,0.35,0.8)
	survol.shadow_color = Color(1,0.67,0.35,0.6) if principal else Color(0.94,0.72,0.35,0.3)
	survol.shadow_size = 38 if principal else 26
	for etat in ["normal","focus","disabled"]:
		b.add_theme_stylebox_override(etat,normal)
	b.add_theme_stylebox_override("hover",survol)
	b.add_theme_stylebox_override("pressed",survol)
	var fond := ColorRect.new()
	fond.name = "Fond"
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(fond)
	var marge := 2 if principal else 1
	placer(fond,marge,marge,w-2*marge,h-2*marge)
	var m := ShaderMaterial.new()
	m.shader = _shader_carte()
	if principal:
		m.set_shader_parameter("couleur_a",Color("e04bb4"))
		m.set_shader_parameter("couleur_b",Color("9a2385"))
	else:
		m.set_shader_parameter("couleur_a",Color(1,0.94,0.86,0.07))
		m.set_shader_parameter("couleur_b",Color(1,0.94,0.86,0.04))
	m.set_shader_parameter("rayon",float(rayon-marge))
	m.set_shader_parameter("taille",Vector2(w-2*marge,h-2*marge))
	m.set_shader_parameter("reflet",-1.0)
	m.set_shader_parameter("eclat",1.0)
	fond.material = m
	var cote := 58 if h > 80 else 38
	var pos_icone := Vector2(30 if h > 80 else 20,(h-cote)/2.0)
	if icone == "historique":
		_icone_trait(b,"historique",Rect2(pos_icone+Vector2(8,8),Vector2(22,22)))
	else:
		var image := TextureRect.new()
		image.texture = load("res://ui/rang/"+icone+".png")
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(image)
		placer(image,pos_icone.x,pos_icone.y,cote,cote)
	var tx := pos_icone.x+cote+(22 if h > 80 else 12)
	var titre_l := Label.new()
	titre_l.text = intitule
	titre_l.add_theme_font_override("font",police_grasse())
	titre_l.add_theme_font_size_override("font_size",28 if principal else (24 if h > 80 else 18))
	titre_l.add_theme_color_override("font_color",Color.WHITE if principal else Color("f4eaf2"))
	titre_l.add_theme_color_override("font_shadow_color",Color(0,0,0,0.35))
	titre_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	titre_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(titre_l)
	if detail:
		placer(titre_l,tx,h/2.0-38,w-tx-20,40)
		var detail_l := Label.new()
		detail_l.text = detail
		detail_l.add_theme_font_size_override("font_size",16)
		detail_l.add_theme_color_override("font_color",Color(1,1,1,0.88) if principal else Color("cdbcc9"))
		detail_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(detail_l)
		placer(detail_l,tx,h/2.0+4,w-tx-20,28)
	else:
		placer(titre_l,tx,0,w-tx-12,h)
	var y0: float = y
	b.mouse_entered.connect(func():
		var t := b.create_tween().set_parallel()
		t.tween_property(m,"shader_parameter/eclat",1.12,0.2)
		t.tween_property(b,"position:y",y0-2,0.2)
		m.set_shader_parameter("reflet",-0.6)
		t.tween_property(m,"shader_parameter/reflet",1.4,0.75).set_ease(Tween.EASE_OUT))
	b.mouse_exited.connect(func():
		var t := b.create_tween().set_parallel()
		t.tween_property(m,"shader_parameter/eclat",1.0,0.2)
		t.tween_property(b,"position:y",y0,0.2))
	return b

static var _carte: Shader

func _shader_carte() -> Shader:
	if _carte == null:
		_carte = Shader.new()
		_carte.code = """shader_type canvas_item;
uniform vec4 couleur_a : source_color;
uniform vec4 couleur_b : source_color;
uniform float rayon = 16.0;
uniform vec2 taille = vec2(100.0);
uniform float eclat = 1.0;
uniform float reflet = -1.0;
void fragment() {
	vec2 p = UV * taille;
	vec2 q = abs(p - taille * 0.5) - (taille * 0.5 - vec2(rayon));
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - rayon;
	float masque = 1.0 - smoothstep(-1.0, 0.5, d);
	vec4 c = mix(couleur_a, couleur_b, clamp((UV.x + UV.y) * 0.5, 0.0, 1.0));
	float bande = 1.0 - smoothstep(0.0, 0.1, abs(UV.x + (1.0 - UV.y) * 0.18 - reflet));
	c.rgb = c.rgb * eclat + bande * vec3(1.0, 0.94, 0.82) * 0.38;
	c.a = max(c.a, bande * 0.38);
	COLOR = vec4(c.rgb, c.a * masque);
}
"""
	return _carte

## Petites icônes dorées au trait (caractéristiques, historique).
func _icone_trait(parent: Control,forme: String,zone := Rect2(15,15,22,22)) -> void:
	var dessin := Control.new()
	dessin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(dessin)
	placer(dessin,zone.position.x,zone.position.y,zone.size.x,zone.size.y)
	var or_fin := Color("f0b85a")
	dessin.draw.connect(func():
		var k := dessin.size.x/24.0
		if forme == "stats":
			for seg in [[4,20,4,10],[10,20,10,4],[16,20,16,13],[22,20,2,20]]:
				dessin.draw_line(Vector2(seg[0],seg[1])*k,Vector2(seg[2],seg[3])*k,or_fin,2.0,true)
		else:
			dessin.draw_arc(Vector2(12,12)*k,9*k,deg_to_rad(-140),deg_to_rad(180),32,or_fin,2.0,true)
			dessin.draw_polyline(PackedVector2Array([Vector2(3,4)*k,Vector2(3,9)*k,Vector2(8,9)*k]),or_fin,2.0,true)
			dessin.draw_polyline(PackedVector2Array([Vector2(12,7)*k,Vector2(12,12)*k,Vector2(15,14)*k]),or_fin,2.0,true))

func personnages() -> void:
	personnages_page()

func lancer(type: String,code := "",extra := {}) -> void:
	if Api.actif and not profil.get("id",""):
		afficher("Personnages")
		notifier("Crée ou choisis un personnage de ton compte.",Notifications.Genre.ERREUR)
		return
	if not CatalogueArena.fiche_valide(profil):
		afficher("Personnages")
		notifier("Enregistre un nom et choisis exactement quatre sorts communs.",Notifications.Genre.ERREUR)
		return
	if type == "rejoindre" and not code.strip_edges():
		if onglet == "Salons" and is_instance_valid(code_edit):
			ErreurChamp.afficher(code_edit,"Entre le code du salon.")
		return
	sauver_profil()
	var attente := {"creer":"Création du salon…","rejoindre":"Connexion au salon…",
		"entrainement":"Préparation de l’entraînement…"}
	if type in attente:
		ouvrir_chargement(attente[type])
	# Avec un compte, le serveur ne lit que l'identifiant du personnage (fiche de l'API).
	var d := {"fiche":profil.duplicate(true),"code":code,"personnage":profil.get("id","")}
	d.merge(extra)
	if not connecte:
		pending = type
		pending_data = d
		Reseau.port=port
		if Api.actif:
			var ticket: String = await Api.ticket()
			if not pending or is_instance_valid(combat) or not salon.is_empty() or Reseau.en_reconnexion():
				return
			if not ticket:
				pending = ""
				fermer_chargement()
				notifier("Impossible d’obtenir un ticket de connexion au serveur de jeu.",Notifications.Genre.ERREUR)
				return
			Reseau.rejoindre_avec_ticket(adresse,ticket)
		else:
			Reseau.rejoindre(adresse)
	else:
		Reseau.envoyer(type,d)

func _message(type: String,d: Dictionary) -> void:
	match type:
		"bonjour":
			connecte = true
			if not d.get("engage",false) and (not salon.is_empty() or is_instance_valid(combat)):
				# La partie a été dissoute pendant l'absence (personne n'était connecté).
				salon.clear()
				messages.clear()
				retirer_combat()
				fermer_chargement()
				afficher("Accueil",true)
				notifier("Ta partie précédente n’existe plus.")
			else:
				_statut("")
				if _attente_reprise and not d.get("engage",false):
					_attente_reprise = false
					fermer_chargement()
			if not pending.is_empty():
				Reseau.envoyer(pending,pending_data)
				pending=""
		"salon":
			if d.membres.size()>salon.get("membres",{}).size():
				Preferences.signal_ui("notification")
			salon = d
			if has_node("Fiche"):
				get_node("Fiche").free()
			retirer_combat()
			_attente_reprise = false
			fermer_chargement()
			afficher("Salon",true)
			if invitation_en_attente:
				Reseau.envoyer("inviter",{"compte":invitation_en_attente})
				invitation_en_attente = ""
		"combat":
			if is_instance_valid(combat) and combat.id_combat != d.id:
				retirer_combat()
			if not is_instance_valid(combat):
				combat = preload("res://main.tscn").instantiate()
				combat.configurer(CatalogueArena.CARTE,d,Reseau.identite)
				add_child(combat)
			else:
				combat.connexion_perdue = false
				combat.appliquer_instantane(d)
			_attente_reprise = false
			fermer_chargement()
			fermer_fenetre()
			interface.hide()
			_etat_connexion(Reseau.etat,Reseau.tentative)
		"presence":
			if is_instance_valid(combat):
				combat.appliquer_presence(d)
		"amis":
			if amis_panneau:
				amis_panneau.appliquer_presences(d)
		"ami":
			if amis_panneau:
				amis_panneau.appliquer_presence(d)
		"amis_maj":
			if amis_panneau:
				amis_panneau.rafraichir()
		"invitation":
			if invitations_amis and salon.is_empty() and not is_instance_valid(combat):
				Preferences.signal_ui("notification")
				invitations_amis.afficher(d)
		"invitation_envoyee":
			notifier("Invitation envoyée.",Notifications.Genre.SUCCES)
		"sortie":
			salon.clear()
			messages.clear()
			discussion=""
			retirer_combat()
			fermer_chargement()
			afficher("Accueil",true)
		"discussion":
			if is_instance_valid(combat) and combat.id_combat == d.id and combat.outils:
				combat.outils.chat.message(d)
		"chat":
			messages.append(d.message)
			if messages.size()>80:
				messages.pop_front()
			if onglet == "Salon" and not is_instance_valid(combat):
				maj_chat()
		"refus":
			fermer_chargement()
			if is_instance_valid(combat):
				combat.afficher_refus(d.message)
			elif onglet == "Salons" and is_instance_valid(code_edit) and code_edit.text.strip_edges():
				# Code inconnu, salon complet… : l'erreur reste à côté du champ.
				ErreurChamp.afficher(code_edit,d.message)
			else:
				notifier(d.message,Notifications.Genre.ERREUR)

func retirer_combat() -> void:
	if is_instance_valid(combat):
		remove_child(combat)
		combat.queue_free()
		combat=null

func _actualiser_statut() -> void:
	if not is_instance_valid(statut_label):
		return
	var compte := "Mode local"
	var etat_compte := PastilleEtat.Etat.NEUTRE
	if Api.actif:
		compte = "Compte déconnecté"
		etat_compte = PastilleEtat.Etat.DECONNECTE
		if Api.connecte():
			compte = Api.nom_public() + " · Compte connecté"
			etat_compte = PastilleEtat.Etat.CONNECTE
		elif Api.etat == Api.Etat.CONNEXION:
			compte = "Connexion au compte…"
			etat_compte = PastilleEtat.Etat.EN_COURS
	var jeu := "Hors partie"
	var etat_jeu := PastilleEtat.Etat.NEUTRE
	match Reseau.etat:
		Reseau.Connexion.CONNECTE:
			jeu = "connecté"
			etat_jeu = PastilleEtat.Etat.CONNECTE
		Reseau.Connexion.CONNEXION:
			jeu = "connexion…"
			etat_jeu = PastilleEtat.Etat.EN_COURS
		Reseau.Connexion.RECONNEXION:
			jeu = "reprise…" if Reseau.reprise_initiale else "reconnexion… (tentative %d)" % maxi(1,Reseau.tentative)
			etat_jeu = PastilleEtat.Etat.EN_COURS
		Reseau.Connexion.INCOMPATIBLE, Reseau.Connexion.REMPLACEE:
			etat_jeu = PastilleEtat.Etat.DECONNECTE
	if statut.begins_with("Serveur déconnecté") or statut.begins_with("Connexion impossible") \
			or statut == Protocole.MESSAGE_INCOMPATIBLE:
		etat_jeu = PastilleEtat.Etat.DECONNECTE
	statut_label.text = compte
	statut_jeu_label.text = "Serveur de jeu · " + jeu
	statut_extra_label.text = statut
	pastille_compte.etat = etat_compte
	pastille_jeu.etat = etat_jeu

func _statut(t: String) -> void:
	statut=t
	if t.begins_with("Serveur déconnecté") or t.begins_with("Connexion impossible") \
			or t == Protocole.MESSAGE_INCOMPATIBLE:
		pending=""
		fermer_chargement()
	_actualiser_statut()

## Petite notification (confirmation, erreur sans champ associé). La barre du
## bas ne garde que l'état des connexions.
func notifier(t: String,genre := Notifications.Genre.INFO) -> void:
	if is_instance_valid(notifications):
		notifications.afficher(t,genre)

## Écran de chargement plein écran ; un second appel ne change que le texte.
func ouvrir_chargement(t: String) -> void:
	if is_instance_valid(ecran_chargement) and ecran_chargement.est_ouvert():
		ecran_chargement.texte(t)
		return
	ecran_chargement = EcranChargement.ouvrir(self,t)

func fermer_chargement() -> void:
	if is_instance_valid(ecran_chargement):
		ecran_chargement.fermer()
	ecran_chargement = null

func chargement_ouvert() -> bool:
	return is_instance_valid(ecran_chargement) and ecran_chargement.est_ouvert()

## Suit l'état de Reseau : bandeau de reconnexion, blocage des actions en combat.
func _etat_connexion(etat: int,tentative: int) -> void:
	connecte = etat == Reseau.Connexion.CONNECTE
	_actualiser_statut()
	if is_instance_valid(bandeau):
		bandeau.actualiser(etat,tentative,not is_instance_valid(combat))
	if etat == Reseau.Connexion.RECONNEXION and is_instance_valid(combat):
		combat.signaler_deconnexion()
	if etat == Reseau.Connexion.REMPLACEE:
		salon.clear()
		messages.clear()
		retirer_combat()
		fermer_chargement()
		afficher("Accueil",true)

## Bouton du bandeau hors combat : arrête les essais. Le serveur garde la place
## du joueur, qu'il retrouvera à sa prochaine connexion.
func _menu_hors_ligne() -> void:
	Reseau.interrompre_reconnexion()
	salon.clear()
	messages.clear()
	retirer_combat()
	fermer_chargement()
	afficher("Accueil",true)
	_statut("Hors ligne. Ta place est conservée sur le serveur.")

func choisir_adversaire() -> void:
	if not CatalogueArena.fiche_valide(profil):
		lancer("entrainement")
		return
	_dans_fenetre(_fenetre_adversaire)

func _fenetre_adversaire() -> void:
	var ids := CatalogueArena.CLASSES
	var par_ligne := mini(6,ids.size()+1)
	var lignes := ceili(float(ids.size()+1)/par_ligne)
	var largeur := 80+par_ligne*200+(par_ligne-1)*20
	var hauteur := 150+lignes*270+(lignes-1)*20+100
	var o := fenetre(largeur,hauteur,"Adversaire d’entraînement","Choisis la classe de ton adversaire")
	for i in ids.size()+1:
		var x: float = o.x+40+(i%par_ligne)*220
		var y: float = o.y+140+(i/par_ligne)*290
		var cle: String = ids[i] if i < ids.size() else "aleatoire"
		var c: ClassePersonnage = CatalogueArena.classe(ids[i]) if i < ids.size() else null
		_carte_adversaire(c,cle,x,y)
	bouton_moderne("Annuler",fermer_fenetre,o.x+largeur/2.0-135,o.y+hauteur-84,270,60).name = "Annuler"

## Carte de classe arrondie ; au survol elle s'éclaircit, se soulève et prend
## une bordure dorée.
func _carte_adversaire(c: ClassePersonnage,cle: String,x: float,y: float) -> void:
	var carte := Panel.new()
	carte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	carte.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	carte.add_theme_stylebox_override("panel",StyleModerne.boite(Color("24132a"),Color(0,0,0,0),16,0))
	interface.add_child(carte)
	placer(carte,x,y,200,270)
	if c:
		var portrait := TextureRect.new()
		portrait.texture = c.portrait_selection if c.portrait_selection else c.portrait
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		carte.add_child(portrait)
		placer(portrait,0,0,200,206)
	else:
		var point := Label.new()
		point.text = "?"
		point.add_theme_font_override("font",police_grasse())
		point.add_theme_font_size_override("font_size",110)
		point.add_theme_color_override("font_color",StyleModerne.OR)
		point.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		point.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		point.mouse_filter = Control.MOUSE_FILTER_IGNORE
		carte.add_child(point)
		placer(point,0,0,200,206)
	var nom := Label.new()
	nom.text = c.nom if c else "Aléatoire"
	nom.add_theme_font_override("font",police_grasse())
	nom.add_theme_font_size_override("font_size",22)
	nom.add_theme_color_override("font_color",StyleModerne.TEXTE)
	nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nom.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	carte.add_child(nom)
	placer(nom,0,206,200,64)
	var b := bouton(interface,"",func(): fermer_fenetre(); lancer("entrainement","",{"classe_ennemie":cle}),200,270)
	placer(b,x,y,200,270)
	b.name = "Adversaire_"+cle
	b.tooltip_text = (c.nom+" · "+c.role) if c else "Classe tirée au hasard"
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.focus_mode = Control.FOCUS_NONE
	var bord := StyleModerne.boite(Color(0,0,0,0),Color(1,1,1,0.14),16,1)
	var survol := StyleModerne.boite(Color(1,0.86,0.6,0.06),Color(0.94,0.72,0.35,0.85),16,2)
	survol.shadow_color = Color(0.94,0.72,0.35,0.3)
	survol.shadow_size = 22
	for etat in ["normal","focus","disabled"]:
		b.add_theme_stylebox_override(etat,bord)
	b.add_theme_stylebox_override("hover",survol)
	b.add_theme_stylebox_override("pressed",survol)
	b.mouse_entered.connect(func():
		var t := b.create_tween().set_parallel()
		t.tween_property(b,"position:y",y-4,0.18)
		t.tween_property(carte,"position:y",y-4,0.18)
		t.tween_property(carte,"modulate",Color(1.12,1.12,1.12),0.18))
	b.mouse_exited.connect(func():
		var t := b.create_tween().set_parallel()
		t.tween_property(b,"position:y",y,0.18)
		t.tween_property(carte,"position:y",y,0.18)
		t.tween_property(carte,"modulate",Color.WHITE,0.18))

func lire_profils() -> void:
	if FileAccess.file_exists(SAUVEGARDE):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAUVEGARDE))
		if d is Array:
			profils=d
			if not profils.is_empty():
				charger_profil(profils.back())

func charger_profil(f: Dictionary) -> void:
	profil=f.duplicate(true)
	profil.teinte=Color.from_string(str(f.get("teinte","ffffff")),Color.WHITE)
	if not CatalogueArena.fiche_valide(profil):
		profil={"nom":"","classe":"flambeur","communs":CatalogueArena.COMMUNS.slice(0,4),"teinte":Color.WHITE}

func sauver_profil() -> void:
	if Api.actif or not CatalogueArena.fiche_valide(profil):
		return
	var f := profil.duplicate(true)
	f.teinte = profil.teinte.to_html()
	for i in range(profils.size()-1,-1,-1):
		if profils[i].nom == f.nom and profils[i].classe == f.classe:
			profils.remove_at(i)
	profils.append(f)
	var fichier := FileAccess.open(SAUVEGARDE,FileAccess.WRITE)
	if fichier:
		fichier.store_string(JSON.stringify(profils))

var brouillon := {}
var touche := -1
var tab_options := 0
var discussion := ""

func art(id,x,y,w,h):
	return image_ui(load("res://ui/rang/art/"+id+".webp"),x,y,w,h)

func gauche(t,x,y,w,h,taille,c:=TEXTE) -> Label:
	var l := titre(t,x,y,w,h,taille,c)
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	l.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	return l

## Grimoire (v0.6.6, option B) : sorts de classe à gauche (toujours
## équipés), sorts communs en cartes à droite, et en bas la barre de sorts
## telle qu'en combat avec les 4 cases des sorts communs (touches 7 à 0).
## L'infobulle est celle du combat, calculée sur les caractéristiques de base
## de la classe.
var grimoire_cible := -1

func sorts_page():
	var fiche := CatalogueArena.classe(profil.classe)
	var accent := StyleModerne.accent(profil.classe)
	var acteur := fiche.creer_entite(Vector2i.ZERO,0)
	if profil.nom:
		acteur.nom = profil.nom
	var bulle := preload("res://ui/survol_sort.gd").new()
	bulle.name = "InfobulleSort"

	var anneau := Panel.new()
	anneau.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s_anneau := StyleModerne.boite(accent,Color("fff1cc"),36,2)
	s_anneau.shadow_color = Color(accent,0.55)
	s_anneau.shadow_size = 14
	anneau.add_theme_stylebox_override("panel",s_anneau)
	interface.add_child(anneau)
	placer(anneau,40,104,72,72)
	var tete := TextureRect.new()
	tete.texture = fiche.portrait
	tete.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tete.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tete.material = masque_rond()
	tete.mouse_filter = Control.MOUSE_FILTER_IGNORE
	anneau.add_child(tete)
	placer(tete,3,3,66,66)
	StyleModerne.surtitre(interface,"Grimoire",130,112,300)
	var nom_t: String = profil.nom if profil.nom else fiche.nom
	var nom := StyleModerne.libelle(interface,nom_t,130,132,700,42,34,Color("ffe1a6"),true)
	nom.add_theme_color_override("font_shadow_color",Color("7a4316"))
	nom.add_theme_constant_override("shadow_offset_y",2)
	var largeur_nom := minf(700.0,police_grasse().get_string_size(nom_t,HORIZONTAL_ALIGNMENT_LEFT,-1,34).x)
	StyleModerne.libelle(interface,"·  "+" ".join(fiche.nom.to_upper().split("")),130+largeur_nom+12,140,300,30,16,accent,true)

	# Sorts de classe.
	var gauche_p := StyleModerne.panneau_jeu(interface,40,200,900,624)
	gauche_p.name = "SortsClasse"
	StyleModerne.libelle(gauche_p,"Sorts de classe",24,18,400,36,24,StyleModerne.TEXTE,true)
	var verrou := StyleModerne.pastille(gauche_p,"      Toujours équipés · 6",0,20,Color(accent,0.1),Color(accent,0.35),accent.lightened(0.45),13)
	verrou.position.x = 876-verrou.size.x
	_icone_cadenas(verrou,accent.lightened(0.45))
	_filet_section(gauche_p,24,64,852)
	for i in fiche.sorts.size():
		var sort: Sort = fiche.sorts[i]
		var ligne := Panel.new()
		ligne.name = "Sort_"+sort.identifiant
		ligne.mouse_filter = Control.MOUSE_FILTER_STOP
		ligne.mouse_default_cursor_shape = Control.CURSOR_HELP
		ligne.add_theme_stylebox_override("panel",StyleModerne.boite(Color(1,1,1,0.03),Color(1,1,1,0.06),14))
		gauche_p.add_child(ligne)
		placer(ligne,24,78+i*88,852,80)
		ligne.mouse_entered.connect(func(): ligne.add_theme_stylebox_override("panel",StyleModerne.boite(Color(1,1,1,0.06),Color(0.94,0.72,0.35,0.45),14)))
		ligne.mouse_exited.connect(func(): ligne.add_theme_stylebox_override("panel",StyleModerne.boite(Color(1,1,1,0.03),Color(1,1,1,0.06),14)))
		_icone_sort(ligne,sort,14,10,60)
		StyleModerne.libelle(ligne,sort.nom,90,12,520,28,20,Color.WHITE,true)
		StyleModerne.libelle(ligne,_resume_sort(sort,acteur),90,40,520,26,15,Color("cbb8c7"))
		var pa := _pilule_cout(ligne,"%d PA" % sort.cout_pa,0,24,true)
		var po := _pilule_cout(ligne,_texte_portee(sort),0,24,false,108)
		po.position.x = 852-14-108
		pa.position.x = po.position.x-10-pa.size.x
		bulle.lier(ligne,sort,acteur)

	# Sorts communs.
	var droite_p := StyleModerne.panneau_jeu(interface,980,200,900,624)
	droite_p.name = "SortsCommuns"
	StyleModerne.libelle(droite_p,"Sorts communs",24,18,400,36,24,StyleModerne.TEXTE,true)
	var aide := RichTextLabel.new()
	aide.bbcode_enabled = true
	aide.fit_content = true
	aide.scroll_active = false
	aide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aide.add_theme_font_size_override("normal_font_size",14)
	aide.add_theme_font_size_override("bold_font_size",14)
	aide.add_theme_font_override("bold_font",police_grasse())
	aide.add_theme_color_override("default_color",Color("cdbcc9"))
	aide.text = "[right]Clique pour placer dans ta barre · [b][color=#ffd99a]%d[/color][/b] / 4[/right]" % profil.communs.size()
	droite_p.add_child(aide)
	placer(aide,420,26,456,24)
	_filet_section(droite_p,24,64,852)
	var complet: bool = profil.communs.size() >= 4
	for i in CatalogueArena.COMMUNS.size():
		var sort: Sort = CatalogueArena.sort_id(CatalogueArena.COMMUNS[i])
		var place: int = profil.communs.find(sort.identifiant)
		var carte := _carte_commun(sort,acteur,place,complet)
		droite_p.add_child(carte)
		placer(carte,24+(i%3)*288,78+(i/3)*266,274,254)
		bulle.lier(carte,sort,acteur)

	# Barre de sorts.
	var barre := StyleModerne.panneau_jeu(interface,40,852,1840,140,18)
	barre.name = "BarreSorts"
	StyleModerne.surtitre(barre,"Barre de sorts",30,34,180)
	var explication := StyleModerne.libelle(barre,"Telle qu’en combat. Clique un + pour le remplir.",30,54,180,66,14,Color("a8949f"))
	_texte_multiligne(explication)
	var x := 222.0
	for i in fiche.sorts.size():
		var case := Control.new()
		case.mouse_filter = Control.MOUSE_FILTER_STOP
		barre.add_child(case)
		placer(case,x,24,70,70)
		_icone_sort(case,fiche.sorts[i],0,0,70)
		bulle.lier(case,fiche.sorts[i],acteur)
		StyleModerne.libelle(barre,_nom_touche(i),x,98,70,22,14,Color("cdbcc9"),true,HORIZONTAL_ALIGNMENT_CENTER)
		x += 80
	var separation := ColorRect.new()
	separation.color = Color(0.94,0.72,0.35,0.3)
	separation.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barre.add_child(separation)
	placer(separation,x+6,28,1,84)
	x += 30
	StyleModerne.surtitre(barre,"Tes 4 sorts communs",x,12,300)
	for i in 4:
		var id: String = profil.communs[i] if i < profil.communs.size() else ""
		var case := _case_commune(id,i,acteur,bulle)
		barre.add_child(case)
		placer(case,x+i*86,34,76,76)
		StyleModerne.libelle(barre,_nom_touche(6+i),x+i*86,112,76,22,14,Color("cdbcc9"),true,HORIZONTAL_ALIGNMENT_CENTER)
	var manque: int = 4-profil.communs.size()
	sorts_bouton = BoutonJouer.new("Enregistrer" if manque <= 0 else "Choisis encore %d sort%s" % [manque,"s" if manque > 1 else ""])
	sorts_bouton.name = "Enregistrer"
	sorts_bouton.taille_texte = 21 if manque <= 0 else 18
	sorts_bouton.espacement = 1.0
	sorts_bouton.pressed.connect(valider_sorts)
	barre.add_child(sorts_bouton)
	placer(sorts_bouton,1840-26-260,62,260,64)
	sorts_bouton.disabled = manque > 0
	if modifications_non_enregistrees():
		var pill := _pastille_modifs(barre)
		pill.position = Vector2(1840-26-pill.size.x,18)
	interface.add_child(bulle)

## Libellé sur plusieurs lignes : retour à la ligne, sans coupure « … ».
static func _texte_multiligne(l: Label) -> void:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.clip_text = false
	l.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING

func _nom_touche(i: int) -> String:
	var touches: Array = Preferences.options.touches
	return nom_clavier(touches[i]) if i < touches.size() else ""

## Nom d'une touche en français (Échap, Espace, Entrée…).
static func nom_clavier(code: int) -> String:
	return FenetreParametres.nom_clavier(code)

## Résumé d'une ligne des effets d'un sort (dégâts, retraits…).
func _resume_sort(s: Sort,acteur: Entite) -> String:
	var effets := PackedStringArray()
	for e in s.effets:
		var t := str(e.infos_infobulle(acteur).get("texte","")).replace("\n"," · ")
		if t:
			effets.append(t)
	return " · ".join(effets)

func _texte_portee(s: Sort) -> String:
	if s.portee_min == s.portee_max:
		return "%d PO" % s.portee_min
	return "%d–%d PO" % [s.portee_min,s.portee_max]

## Pastille de coût : PA en bleu, PO en or.
func _pilule_cout(parent: Control,t: String,x: float,y: float,pa: bool,largeur := 0.0) -> Panel:
	var police := police_grasse()
	var w := largeur if largeur > 0 else police.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+24
	var fond := Color(0.35,0.63,1,0.14) if pa else Color(0.94,0.72,0.35,0.1)
	var bord := Color(0.43,0.69,1,0.4) if pa else Color(0.94,0.72,0.35,0.35)
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel",StyleModerne.boite(fond,bord,8))
	parent.add_child(p)
	placer(p,x,y,w,30)
	StyleModerne.libelle(p,t,0,0,w,30,15,Color("bcdcff") if pa else Color("ffdca0"),true,HORIZONTAL_ALIGNMENT_CENTER)
	return p

## Icône d'un sort à la taille voulue (le cadre est dans l'image).
func _icone_sort(parent: Control,s: Sort,x: float,y: float,cote: float) -> TextureRect:
	var i := TextureRect.new()
	i.texture = s.icone
	i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(i)
	placer(i,x,y,cote,cote)
	return i

func _filet_section(parent: Control,x: float,y: float,w: float) -> void:
	var f := ColorRect.new()
	f.color = Color(0.94,0.72,0.35,0.22)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(f)
	placer(f,x,y,w,1)

func _icone_cadenas(parent: Control,teinte: Color) -> void:
	var dessin := Control.new()
	dessin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(dessin)
	placer(dessin,12,8,13,13)
	dessin.draw.connect(func():
		dessin.draw_rect(Rect2(1.5,5.5,10,7),teinte,false,1.6)
		dessin.draw_arc(Vector2(6.5,5.5),3.2,PI,TAU,12,teinte,1.6,true))

## Pastille orange « Modifications non enregistrées ».
func _pastille_modifs(parent: Control) -> Panel:
	return FenetreParametres.pastille_modifs(parent)

## Carte d'un sort commun : grande icône, nom, effet, coûts et badge (✓ et
## sa touche s'il est placé, + sinon). Clic : placer ou retirer.
func _carte_commun(sort: Sort,acteur: Entite,place: int,complet: bool) -> Button:
	var pris := place >= 0
	var b := Button.new()
	b.name = "Commun_"+sort.identifiant
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var fond := Color(0.94,0.72,0.35,0.08) if pris else Color(1,1,1,0.03)
	var bord := Color(0.94,0.72,0.35,0.35) if pris else Color(1,1,1,0.06)
	for etat in ["normal","focus","disabled"]:
		b.add_theme_stylebox_override(etat,StyleModerne.boite(fond,bord,16))
	var survol := StyleModerne.boite(Color(1,1,1,0.06),Color(1,0.84,0.55,0.8),16)
	survol.shadow_color = Color(0.94,0.72,0.35,0.3)
	survol.shadow_size = 16
	b.add_theme_stylebox_override("hover",survol)
	b.add_theme_stylebox_override("pressed",survol)
	if complet and not pris:
		b.modulate = Color(1,1,1,0.5)
	elif pris:
		b.modulate = Color(1,1,1,0.85)
	b.pressed.connect(equip.bind(sort.identifiant))
	_icone_sort(b,sort,95,22,84)
	StyleModerne.libelle(b,sort.nom,10,112,254,26,19,Color.WHITE,true,HORIZONTAL_ALIGNMENT_CENTER)
	var effet := StyleModerne.libelle(b,_resume_sort(sort,acteur),16,138,242,42,14,Color("cbb8c7"),false,HORIZONTAL_ALIGNMENT_CENTER)
	_texte_multiligne(effet)
	effet.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	effet.max_lines_visible = 2
	var pa := _pilule_cout(b,"%d PA" % sort.cout_pa,0,196,true)
	var po := _pilule_cout(b,_texte_portee(sort),0,196,false)
	var total := pa.size.x+8+po.size.x
	pa.position.x = (274-total)/2.0
	po.position.x = pa.position.x+pa.size.x+8
	var badge := Panel.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var texte_badge := ("✓ "+_nom_touche(6+place)) if pris else "+"
	var w := maxf(28.0,police_grasse().get_string_size(texte_badge,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+16)
	badge.add_theme_stylebox_override("panel",StyleModerne.boite(Color("f0b85a") if pris else Color(1,1,1,0.06),
		Color("ffe0a0") if pris else Color(1,1,1,0.1),14,1))
	b.add_child(badge)
	placer(badge,274-12-w,12,w,28)
	StyleModerne.libelle(badge,texte_badge,0,0,w,28,14,Color("2a1206") if pris else Color("cdbcc9"),true,HORIZONTAL_ALIGNMENT_CENTER)
	return b

## Case des sorts communs dans la barre : pleine (clic = retirer, petite croix)
## ou « + » en pointillé (clic = la viser ; elle s'éclaire).
func _case_commune(id: String,i: int,acteur: Entite,bulle: Node) -> Button:
	var b := Button.new()
	b.name = "Case%d" % (i+1)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var vise := id == "" and grimoire_cible == i
	if id:
		var s: Sort = CatalogueArena.sort_id(id)
		b.tooltip_text = ""
		for etat in ["normal","focus","disabled","hover","pressed"]:
			b.add_theme_stylebox_override(etat,StyleModerne.boite(Color(0,0,0,0),Color(0,0,0,0),14,0))
		_icone_sort(b,s,0,0,76)
		var croix := Panel.new()
		croix.name = "Croix"
		croix.mouse_filter = Control.MOUSE_FILTER_IGNORE
		croix.add_theme_stylebox_override("panel",StyleModerne.boite(Color("3a1420"),Color(1,0.55,0.55,0.6),11,1))
		croix.visible = false
		b.add_child(croix)
		placer(croix,61,-7,22,22)
		StyleModerne.libelle(croix,"×",0,-2,22,24,16,Color("ffb0b0"),true,HORIZONTAL_ALIGNMENT_CENTER)
		b.mouse_entered.connect(func(): croix.visible = true)
		b.mouse_exited.connect(func(): croix.visible = false)
		b.pressed.connect(func(): grimoire_cible = -1; equip(id))
		bulle.lier(b,s,acteur)
	else:
		var bord := Color("ffd28a") if vise else Color(0.94,0.72,0.35,0.35)
		var normal := StyleModerne.boite(Color(0.94,0.72,0.35,0.12) if vise else Color(1,1,1,0.02),bord,14,2)
		if vise:
			normal.shadow_color = Color(0.94,0.72,0.35,0.45)
			normal.shadow_size = 18
		for etat in ["normal","focus","disabled"]:
			b.add_theme_stylebox_override(etat,normal)
		var survol := StyleModerne.boite(Color(0.94,0.72,0.35,0.1),Color("ffd28a"),14,2)
		b.add_theme_stylebox_override("hover",survol)
		b.add_theme_stylebox_override("pressed",survol)
		var plus := IconeVectorielle.creer("plus",Color("ffd28a") if vise else Color(0.94,0.72,0.35,0.6),Vector2(34,34),2.0)
		b.add_child(plus)
		plus.position = Vector2(21,21)
		b.tooltip_text = "Choisis un sort commun à droite"
		b.pressed.connect(func():
			grimoire_cible = -1 if grimoire_cible == i else i
			afficher("Sorts",true))
	return b

func equip(id:String):
	if id not in CatalogueArena.COMMUNS:
		return
	if id in profil.communs:
		profil.communs.erase(id)
	elif profil.communs.size()<4:
		profil.communs.append(id)
		grimoire_cible = -1
	else:
		notifier("Retire d’abord un sort commun.",Notifications.Genre.ERREUR)
		return
	afficher("Sorts")

func valider_sorts():
	if IndicateurChargement.en_cours(sorts_bouton):
		return
	if Api.actif:
		if not profil.get("id",""):
			afficher("Personnages",true)
			notifier("Crée le personnage pour enregistrer ces sorts.",Notifications.Genre.ERREUR)
			return
		IndicateurChargement.demarrer(sorts_bouton,"Enregistrement…")
		var r: Dictionary = await Api.modifier_personnage(profil.id,{"spells":sorts_api(profil)})
		IndicateurChargement.arreter(sorts_bouton)
		if not r.ok:
			notifier(Api.message(r),Notifications.Genre.ERREUR)
			return
		_remplacer_profil(r.data)
		sorts_initiaux = profil.communs.duplicate()
		notifier("Sorts enregistrés.",Notifications.Genre.SUCCES)
		if onglet == "Sorts":
			afficher("Accueil",true)
		return
	if not profil.nom.strip_edges():
		afficher("Personnages",true)
		notifier("Entre un nom pour enregistrer ces sorts.",Notifications.Genre.ERREUR)
		return
	sauver_profil()
	sorts_initiaux = profil.communs.duplicate()
	afficher("Accueil",true)
	notifier("Sorts enregistrés.",Notifications.Genre.SUCCES)

## Salons (v0.6.6, option A sans titre) : l'illustration du théâtre sans
## l'inscription « Salons privés », les boutons Créer et Rejoindre à coins
## coupés posés sur les boutons dessinés, une lueur chaude au survol de chaque
## guichet, un bouton Coller dans le champ du code, la pastille des amis en
## ligne et le globe des paramètres réseau.
func guichet():
	art("guichet",0,108,1920,805)
	var creer_zone := _zone_guichet("ZoneCreer",250,180)
	var creer := BoutonJouer.new("+  Créer")
	creer.name = "Creer"
	creer.taille_texte = 30
	creer.espacement = 2.0
	creer.pressed.connect(lancer.bind("creer"))
	creer_zone.add_child(creer)
	placer(creer,131,571,400,104)

	var rejoindre_zone := _zone_guichet("ZoneRejoindre",990,180)
	code_edit = LineEdit.new()
	code_edit.name = "Code"
	code_edit.placeholder_text = "ABCDEF"
	code_edit.max_length = 6
	code_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	code_edit.add_theme_font_override("font",police_grasse())
	code_edit.add_theme_font_size_override("font_size",34)
	code_edit.add_theme_color_override("font_color",Color("ffe6b0"))
	code_edit.add_theme_color_override("font_placeholder_color",Color(1,0.9,0.69,0.28))
	code_edit.add_theme_constant_override("minimum_character_width",0)
	for etat in ["normal","read_only"]:
		var st := StyleModerne.boite(Color("100614"),Color(0.94,0.72,0.35,0.6),12)
		st.content_margin_left = 56
		st.content_margin_right = 56
		code_edit.add_theme_stylebox_override(etat,st)
	var focus_st := StyleModerne.boite(Color("100614"),Color("ffd28a"),12,2)
	focus_st.content_margin_left = 56
	focus_st.content_margin_right = 56
	code_edit.add_theme_stylebox_override("focus",focus_st)
	rejoindre_zone.add_child(code_edit)
	placer(code_edit,131,485,447,76)
	code_edit.text_submitted.connect(func(t): lancer("rejoindre",t))
	code_edit.text_changed.connect(func(t):
		var majuscules: String = t.to_upper()
		if majuscules != t:
			var curseur := code_edit.caret_column
			code_edit.text = majuscules
			code_edit.caret_column = curseur)
	var coller := Button.new()
	coller.name = "Coller"
	rejoindre_zone.add_child(coller)
	placer(coller,524,501,44,44)
	StyleModerne.bouton_icone(coller,"Coller le code")
	coller.add_child(IconeVectorielle.creer("coller",Color("f0c27a"),Vector2(22,22)))
	coller.get_child(coller.get_child_count()-1).position = Vector2(11,11)
	coller.pressed.connect(coller_code)
	var rejoindre := BoutonJouer.new("Rejoindre")
	rejoindre.name = "Rejoindre"
	rejoindre.taille_texte = 30
	rejoindre.espacement = 2.0
	rejoindre.pressed.connect(func(): lancer("rejoindre",code_edit.text))
	rejoindre_zone.add_child(rejoindre)
	placer(rejoindre,153,571,400,104)

	if Api.actif and amis_panneau:
		_pastille_amis(creer_zone)
	var reseau := Button.new()
	reseau.name = "ParametresReseau"
	interface.add_child(reseau)
	placer(reseau,1812,960,68,68)
	StyleModerne.bouton_icone(reseau,"Paramètres réseau")
	reseau.add_child(IconeVectorielle.creer("globe",Color("f0c27a"),Vector2(38,38),2.2))
	reseau.get_child(reseau.get_child_count()-1).position = Vector2(15,15)
	reseau.pressed.connect(option_page.bind(3))

## Collé depuis le presse-papiers : lettres et chiffres, 6 au plus, en capitales.
func coller_code() -> void:
	if not is_instance_valid(code_edit):
		return
	var brut := DisplayServer.clipboard_get().strip_edges().to_upper()
	var code := ""
	for car in brut:
		if (car >= "A" and car <= "Z") or (car >= "0" and car <= "9"):
			code += car
	code = code.substr(0,6)
	if code.is_empty():
		ErreurChamp.afficher(code_edit,"Aucun code dans le presse-papiers.")
		return
	code_edit.text = code
	code_edit.caret_column = code.length()
	code_edit.grab_focus()

## Zone d'un guichet : une lueur chaude apparaît quand la souris la survole.
## Les boutons du guichet sont ses enfants (la lueur reste allumée dessus).
func _zone_guichet(nom: String,x: float,y: float) -> Control:
	var zone := Control.new()
	zone.name = nom
	zone.mouse_filter = Control.MOUSE_FILTER_PASS
	interface.add_child(zone)
	placer(zone,x,y,700,740)
	var lueur := TextureRect.new()
	lueur.name = "Lueur"
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5,0.5)
	g.fill_to = Vector2(0.5,0.0)
	g.gradient = Gradient.new()
	g.gradient.set_color(0,Color(1,0.77,0.43,0.32))
	g.gradient.add_point(0.55,Color(1,0.55,0.24,0.12))
	g.gradient.set_color(g.gradient.get_point_count()-1,Color(1,0.55,0.24,0.0))
	lueur.texture = g
	lueur.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lueur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var additif := CanvasItemMaterial.new()
	additif.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	lueur.material = additif
	lueur.modulate.a = 0.0
	zone.add_child(lueur)
	placer(lueur,-30,-30,760,800)
	zone.mouse_entered.connect(func(): zone.create_tween().tween_property(lueur,"modulate:a",1.0,0.25))
	zone.mouse_exited.connect(func():
		if not zone.get_global_rect().has_point(zone.get_global_mouse_position()):
			zone.create_tween().tween_property(lueur,"modulate:a",0.0,0.25))
	return zone

## « 3 amis en ligne » sous le guichet Créer : ouvre le menu Amis.
func _pastille_amis(zone: Control) -> void:
	var b := Button.new()
	b.name = "AmisEnLigne"
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = "Ouvrir la liste d’amis"
	zone.add_child(b)
	b.pressed.connect(func(): amis_panneau.basculer())
	var maj := func():
		if not is_instance_valid(b):
			return
		for enfant in b.get_children():
			enfant.queue_free()
		var en_ligne: Array = amis_panneau.amis_en_ligne()
		var n := en_ligne.size()
		var texte_p := "Aucun ami en ligne" if n == 0 else ("1 ami en ligne" if n == 1 else "%d amis en ligne" % n)
		var avatars := mini(n,3)
		var largeur := 16.0+avatars*18.0+(8.0 if avatars else 0.0)+18.0 \
			+police_grasse().get_string_size(texte_p,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+30.0
		placer(b,350-largeur/2.0,728,largeur,40)
		var normal := StyleModerne.boite(Color(0.063,0.024,0.078,0.88),Color(0.94,0.72,0.35,0.4),20)
		var survol := StyleModerne.boite(Color(0.12,0.047,0.13,0.95),Color(0.94,0.72,0.35,0.7),20)
		for etat in ["normal","focus","disabled"]:
			b.add_theme_stylebox_override(etat,normal)
		b.add_theme_stylebox_override("hover",survol)
		b.add_theme_stylebox_override("pressed",survol)
		var x := 8.0
		for i in avatars:
			var ami: Dictionary = en_ligne[i]
			var classe := CatalogueArena.classe(str(ami.get("class_id","")))
			var rond := Panel.new()
			rond.mouse_filter = Control.MOUSE_FILTER_IGNORE
			rond.add_theme_stylebox_override("panel",StyleModerne.boite(StyleModerne.accent(str(ami.get("class_id",""))),Color("1a0a1e"),13,2))
			b.add_child(rond)
			placer(rond,x,7,26,26)
			if classe:
				var tete := TextureRect.new()
				tete.texture = classe.portrait
				tete.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tete.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
				tete.material = masque_rond()
				tete.mouse_filter = Control.MOUSE_FILTER_IGNORE
				rond.add_child(tete)
				placer(tete,2,2,22,22)
			else:
				StyleModerne.libelle(rond,str(ami.get("display_name","?")).left(1).to_upper(),0,0,26,26,11,Color("2a0e06"),true,HORIZONTAL_ALIGNMENT_CENTER)
			x += 18
		if avatars:
			x += 16
		var point := PastilleEtat.new(PastilleEtat.Etat.CONNECTE if n else PastilleEtat.Etat.NEUTRE)
		b.add_child(point)
		placer(point,x,16,8,8)
		StyleModerne.libelle(b,texte_p,x+18,0,largeur-x-40,40,15,Color("f4e2ec"),true)
		StyleModerne.libelle(b,"›",largeur-24,-1,14,40,20,Color("f0c27a"),true)
	maj.call()
	amis_panneau.amis_changes.connect(maj)
	b.tree_exiting.connect(func(): if amis_panneau.amis_changes.is_connected(maj): amis_panneau.amis_changes.disconnect(maj))

## Salle d'attente (v0.6.6, option B, face à face) : une équipe sur chaque
## bord de l'écran avec de grandes cartes illustrées ; au centre le code (clic
## = copier), le médaillon VS avec le format en direct, Prêt, LANCER LE COMBAT
## avec la raison écrite quand il est grisé, la discussion, Changer d'équipe
## et Quitter.
var chat_liste: VBoxContainer

func salle():
	var membres_equipe := [[],[]]
	for id in salon.membres:
		var f: Dictionary = salon.membres[id]
		membres_equipe[int(f.equipe)].append(id)
	var attente := PackedStringArray()
	var prets := true
	for id in salon.membres:
		var f: Dictionary = salon.membres[id]
		var present: bool = f.get("connecte",true)
		var disponible: bool = f.get("etape","salon") == "salon"
		if not present:
			attente.append("%s déconnecté" % f.nom)
		elif not disponible:
			attente.append("%s voit ses résultats" % f.nom)
		elif not f.pret:
			attente.append("%s pas prêt" % f.nom)
		prets = prets and f.pret and present and disponible
	var equilibre: bool = membres_equipe[0].size() == membres_equipe[1].size()
	for eq in 2:
		_equipe_salle(eq,membres_equipe[eq])

	StyleModerne.surtitre(interface,"Salon privé",600,108,720).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var police := police_grasse()
	var code_t: String = str(salon.code)
	var largeur_code := 22.0+police.get_string_size(code_t,HORIZONTAL_ALIGNMENT_LEFT,-1,30).x+8.0*code_t.length()+14+22+18
	var code_b := Button.new()
	code_b.name = "CopierCode"
	code_b.focus_mode = Control.FOCUS_NONE
	code_b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	code_b.tooltip_text = "Copier le code"
	var normal_code := StyleModerne.boite(Color(0.063,0.024,0.078,0.9),Color(0.94,0.72,0.35,0.55),14)
	var survol_code := StyleModerne.boite(Color(0.11,0.04,0.12,0.95),Color("ffd28a"),14)
	survol_code.shadow_color = Color(0.94,0.72,0.35,0.3)
	survol_code.shadow_size = 16
	for etat in ["normal","focus","disabled"]:
		code_b.add_theme_stylebox_override(etat,normal_code)
	code_b.add_theme_stylebox_override("hover",survol_code)
	code_b.add_theme_stylebox_override("pressed",survol_code)
	interface.add_child(code_b)
	placer(code_b,960-largeur_code/2.0,138,largeur_code,56)
	var x_lettre := 22.0
	for lettre in code_t:
		StyleModerne.libelle(code_b,lettre,x_lettre,0,40,56,30,Color("ffe1a6"),true)
		x_lettre += police.get_string_size(lettre,HORIZONTAL_ALIGNMENT_LEFT,-1,30).x+8.0
	code_b.add_child(IconeVectorielle.creer("copier",Color("f0c27a"),Vector2(22,22)))
	code_b.get_child(code_b.get_child_count()-1).position = Vector2(largeur_code-18-22,17)
	code_b.pressed.connect(func(): DisplayServer.clipboard_set(code_t); notifier("Code copié.",Notifications.Genre.SUCCES))

	var vs := MedaillonVS.new()
	vs.name = "VS"
	vs.format = "%d v %d" % [membres_equipe[0].size(),membres_equipe[1].size()]
	interface.add_child(vs)
	placer(vs,860,240,200,200)

	var moi: Dictionary = salon.membres.get(Reseau.identite,{})
	var pret_moi: bool = moi.get("pret",false)
	var pret_b := Button.new()
	pret_b.name = "Pret"
	pret_b.focus_mode = Control.FOCUS_NONE
	pret_b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pret_b.text = "      Prêt !" if pret_moi else "      Je suis prêt"
	pret_b.add_theme_font_override("font",police)
	pret_b.add_theme_font_size_override("font_size",18)
	var vert := Color("3ddc84")
	var normal_pret := StyleModerne.boite(Color("143a26f0") if pret_moi else Color("1c0d22f0"),Color(vert,0.7) if pret_moi else Color(1,1,1,0.18),14)
	if pret_moi:
		normal_pret.shadow_color = Color(vert,0.3)
		normal_pret.shadow_size = 18
	var survol_pret := normal_pret.duplicate() as StyleBoxFlat
	survol_pret.bg_color = Color("1a4a30f5") if pret_moi else Color("2a1630f5")
	survol_pret.border_color = Color(vert,0.9) if pret_moi else Color(1,0.84,0.55,0.7)
	for etat in ["normal","focus","disabled"]:
		pret_b.add_theme_stylebox_override(etat,normal_pret)
	pret_b.add_theme_stylebox_override("hover",survol_pret)
	pret_b.add_theme_stylebox_override("pressed",survol_pret)
	var couleur_pret := Color("bff7d2") if pret_moi else StyleModerne.TEXTE
	for cle in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		pret_b.add_theme_color_override(cle,couleur_pret)
	interface.add_child(pret_b)
	placer(pret_b,600,470,720,62)
	var largeur_pret := police.get_string_size(pret_b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
	var coche := IconeVectorielle.creer("coche",couleur_pret,Vector2(22,22),2.6)
	pret_b.add_child(coche)
	coche.position = Vector2(360-largeur_pret/2.0,20)
	pret_b.pressed.connect(func(): Reseau.envoyer("pret"))

	var hote: bool = salon.hote == Reseau.identite
	var lancement := BoutonJouer.new("LANCER LE COMBAT",true)
	lancement.name = "Lancer"
	lancement.taille_texte = 25
	lancement.pressed.connect(func():
		ouvrir_chargement("Lancement du combat…")
		Reseau.envoyer("demarrer"))
	interface.add_child(lancement)
	placer(lancement,600,546,720,76)
	var raison := ""
	if not equilibre:
		attente.insert(0,"équipes déséquilibrées (%d v %d)" % [membres_equipe[0].size(),membres_equipe[1].size()])
	if not attente.is_empty():
		raison = "En attente : "+" · ".join(attente)
	elif not hote:
		raison = "En attente de l’hôte"
	lancement.disabled = not hote or not prets or not equilibre
	lancement.tooltip_text = "Les équipes doivent être équilibrées, tous les joueurs connectés et prêts."
	var raison_l := StyleModerne.libelle(interface,raison if raison else "Tout le monde est prêt !",600,628,720,26,14,
		Color("ffc66e") if raison else Color("7ef0a8"),true,HORIZONTAL_ALIGNMENT_CENTER)
	raison_l.name = "Raison"

	var chat := StyleModerne.panneau_jeu(interface,600,680,720,276,20,Color(0.94,0.72,0.35,0.4))
	chat.name = "Discussion"
	StyleModerne.surtitre(chat,"Discussion",18,16,300)
	var defile := ScrollContainer.new()
	defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	defile.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	chat.add_child(defile)
	placer(defile,18,42,684,164)
	chat_liste = VBoxContainer.new()
	chat_liste.alignment = BoxContainer.ALIGNMENT_END
	chat_liste.add_theme_constant_override("separation",6)
	chat_liste.custom_minimum_size = Vector2(684,164)
	defile.add_child(chat_liste)
	maj_chat()
	var msg := LineEdit.new()
	msg.name = "Message"
	msg.placeholder_text = "Écris un message…"
	msg.text = discussion
	msg.max_length = 160
	StyleModerne.champ(msg)
	chat.add_child(msg)
	placer(msg,18,212,624,50)
	msg.text_changed.connect(func(t): discussion=t)
	var envoi := func():
		if msg.text.strip_edges().is_empty():
			return
		Reseau.envoyer("chat",{"message":msg.text})
		msg.clear()
		discussion=""
	msg.text_submitted.connect(func(_t): envoi.call())
	var envoyer := Button.new()
	envoyer.name = "Envoyer"
	chat.add_child(envoyer)
	placer(envoyer,652,212,50,50)
	StyleModerne.bouton_icone(envoyer,"Envoyer")
	envoyer.add_child(IconeVectorielle.creer("envoyer",Color("ffd28a"),Vector2(22,22),2.2))
	envoyer.get_child(envoyer.get_child_count()-1).position = Vector2(13,14)
	envoyer.pressed.connect(envoi)

	var changer := _bouton_texte_icone("Changer d’équipe","echange",StyleModerne.TEXTE,false)
	changer.name = "ChangerEquipe"
	changer.pressed.connect(func(): Reseau.envoyer("equipe"))
	var quitter := _bouton_texte_icone("Quitter le salon","sortie",Color("ffaaaa"),true)
	quitter.name = "QuitterSalon"
	quitter.pressed.connect(func(): Reseau.envoyer("quitter"))
	var total := changer.size.x+12+quitter.size.x
	changer.position = Vector2(960-total/2.0,970)
	quitter.position = Vector2(changer.position.x+changer.size.x+12,970)

## Petit bouton texte + icône (Changer d'équipe, Quitter le salon).
func _bouton_texte_icone(t: String,forme: String,couleur: Color,danger: bool) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.text = "       "+t
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font",police_grasse())
	b.add_theme_font_size_override("font_size",15)
	for cle in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		b.add_theme_color_override(cle,couleur)
	var bord := Color(1,0.55,0.55,0.35) if danger else Color(1,1,1,0.18)
	var fond := Color(0.16,0.05,0.09,0.7) if danger else Color(1,1,1,0.05)
	for etat in ["normal","focus","disabled"]:
		b.add_theme_stylebox_override(etat,StyleModerne.boite(fond,bord,12))
	var survol := StyleModerne.boite(fond.lightened(0.1),Color(1,0.45,0.45,0.8) if danger else Color(1,0.84,0.55,0.7),12)
	b.add_theme_stylebox_override("hover",survol)
	b.add_theme_stylebox_override("pressed",survol)
	interface.add_child(b)
	var largeur := police_grasse().get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+62
	b.size = Vector2(largeur,44)
	var icone := IconeVectorielle.creer(forme,couleur,Vector2(18,18),2.2)
	b.add_child(icone)
	icone.position = Vector2(18,13)
	return b

## Colonne d'une équipe : titre, compteur, cartes des joueurs puis places libres.
func _equipe_salle(eq: int,ids: Array) -> void:
	var couleur := StyleModerne.AZUR if eq == 0 else StyleModerne.CARMIN
	var texte_c := Color("9fd0ff") if eq == 0 else Color("ffa0aa")
	var haut := Color(0.12,0.2,0.35,0.6) if eq == 0 else Color(0.35,0.09,0.16,0.6)
	var p := StyleModerne.panneau_jeu(interface,40 if eq == 0 else 1360,108,520,908,22,Color(couleur,0.5),haut,couleur)
	p.name = "Equipe%d" % eq
	var losange := Panel.new()
	losange.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s_los := StyleModerne.boite(couleur,Color(0,0,0,0),0,0)
	s_los.shadow_color = Color(couleur,0.7)
	s_los.shadow_size = 8
	losange.add_theme_stylebox_override("panel",s_los)
	p.add_child(losange)
	placer(losange,24,30,14,14)
	losange.pivot_offset = Vector2(7,7)
	losange.rotation_degrees = 45
	StyleModerne.libelle(p,"Équipe azur" if eq == 0 else "Équipe carmin",52,18,300,38,24,texte_c,true)
	var compteur := RichTextLabel.new()
	compteur.bbcode_enabled = true
	compteur.scroll_active = false
	compteur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	compteur.add_theme_font_override("normal_font",police_grasse())
	compteur.add_theme_font_override("bold_font",police_grasse())
	compteur.add_theme_font_size_override("normal_font_size",16)
	compteur.add_theme_font_size_override("bold_font_size",20)
	compteur.add_theme_color_override("default_color",Color("cdbcc9"))
	compteur.text = "[right][b][color=#ffffff]%d[/color][/b] / 5[/right]" % ids.size()
	p.add_child(compteur)
	placer(compteur,360,22,136,30)
	var filet := ColorRect.new()
	filet.color = Color(couleur,0.3)
	filet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(filet)
	placer(filet,20,66,480,1)
	for i in 5:
		var y := 80+i*160
		if i < ids.size():
			_carte_joueur_salle(p,ids[i],y)
		else:
			_place_libre(p,y,i)

## Place libre d'une équipe (v0.8.5) : au survol, bordure blanche plus
## épaisse, « + » et texte en blanc ; un clic ouvre le menu Amis sans quitter
## le salon. Sans compte (mode local, pas de menu Amis), elle reste inerte.
func _place_libre(parent: Control,y: float,rang: int) -> void:
	var libre := Button.new()
	libre.name = "PlaceLibre%d" % rang
	libre.focus_mode = Control.FOCUS_NONE
	var normal := StyleModerne.boite(Color(1,1,1,0.015),Color(1,1,1,0.14),16)
	var survol := StyleModerne.boite(Color(1,1,1,0.06),Color(1,1,1,0.92),16,2)
	for etat in ["normal","focus","disabled"]:
		libre.add_theme_stylebox_override(etat,normal)
	libre.add_theme_stylebox_override("hover",survol)
	libre.add_theme_stylebox_override("pressed",survol)
	parent.add_child(libre)
	placer(libre,20,y,480,148)
	var rond := Panel.new()
	rond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rond_normal := StyleModerne.boite(Color(0,0,0,0),Color(1,1,1,0.22),22)
	var rond_survol := StyleModerne.boite(Color(1,1,1,0.08),Color(1,1,1,0.92),22,2)
	rond.add_theme_stylebox_override("panel",rond_normal)
	libre.add_child(rond)
	placer(rond,170,52,44,44)
	var plus := IconeVectorielle.creer("plus",Color("8f7d8c"),Vector2(44,44),1.6)
	rond.add_child(plus)
	var texte := StyleModerne.libelle(libre,"Place libre",228,52,160,44,16,Color("8f7d8c"))
	if amis_panneau == null:
		libre.disabled = true
		libre.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return
	libre.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	libre.tooltip_text = "Inviter un ami"
	libre.mouse_entered.connect(func():
		rond.add_theme_stylebox_override("panel",rond_survol)
		plus.couleur = Color.WHITE
		plus.queue_redraw()
		texte.add_theme_color_override("font_color",Color.WHITE))
	libre.mouse_exited.connect(func():
		rond.add_theme_stylebox_override("panel",rond_normal)
		plus.couleur = Color("8f7d8c")
		plus.queue_redraw()
		texte.add_theme_color_override("font_color",Color("8f7d8c")))
	libre.pressed.connect(ouvrir_amis)

## Ouvre le menu Amis (sans le refermer s'il est déjà ouvert).
func ouvrir_amis() -> void:
	if amis_panneau and not amis_panneau.ouvert:
		amis_panneau.basculer()

## Carte d'un joueur du salon : illustration de sa classe à droite, liseré de
## couleur, nom (couronne pour l'hôte), badge VOUS, état.
func _carte_joueur_salle(parent: Control,id,y: float) -> void:
	var f: Dictionary = salon.membres[id]
	var c := CatalogueArena.classe(f.classe)
	var accent := StyleModerne.accent(f.classe)
	var present: bool = f.get("connecte",true)
	var disponible: bool = f.get("etape","salon") == "salon"
	var moi: bool = id == Reseau.identite
	var carte := Panel.new()
	carte.name = "Joueur_"+str(f.nom)
	carte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	carte.add_theme_stylebox_override("panel",StyleModerne.boite(Color("1c0b20"),Color(0.94,0.72,0.35,0.55) if moi else Color(1,1,1,0.07),16))
	parent.add_child(carte)
	placer(carte,20,y,480,148)
	if not present:
		carte.modulate = Color(1,1,1,0.6)
	var masque := Panel.new()
	masque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	masque.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	masque.add_theme_stylebox_override("panel",StyleModerne.boite(Color.WHITE,Color(0,0,0,0),15,0))
	carte.add_child(masque)
	placer(masque,1,1,478,146)
	var image := TextureRect.new()
	image.texture = _recadrer(c.portrait_selection if c.portrait_selection else c.portrait,300.0/146.0,0.2)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_SCALE
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not present:
		var gris := ShaderMaterial.new()
		gris.shader = preload("res://ui/desaturation.gdshader")
		gris.set_shader_parameter("saturation",0.2)
		image.material = gris
	masque.add_child(image)
	placer(image,178,0,300,146)
	var fondu := TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.set_color(0,Color("1c0b20"))
	g.gradient.add_point(0.35,Color("1c0b20"))
	g.gradient.add_point(0.62,Color(0.11,0.043,0.125,0.75))
	g.gradient.set_color(g.gradient.get_point_count()-1,Color(0.11,0.043,0.125,0.1))
	fondu.texture = g
	fondu.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fondu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	masque.add_child(fondu)
	placer(fondu,0,0,478,146)
	var liseret := Panel.new()
	liseret.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s_lis := StyleModerne.boite(accent,Color(0,0,0,0),0,0)
	s_lis.shadow_color = Color(accent,0.6)
	s_lis.shadow_size = 10
	liseret.add_theme_stylebox_override("panel",s_lis)
	masque.add_child(liseret)
	placer(liseret,0,0,5,146)
	var x_nom := 24.0
	if id == salon.hote:
		var couronne := IconeVectorielle.creer("couronne",Color("f0c27a"),Vector2(20,20))
		couronne.tooltip_text = "Hôte"
		carte.add_child(couronne)
		couronne.position = Vector2(24,26)
		x_nom = 50.0
	var nom := StyleModerne.libelle(carte,str(f.nom),x_nom,18,300,34,22,Color.WHITE,true)
	nom.add_theme_color_override("font_shadow_color",Color(0,0,0,0.6))
	nom.add_theme_constant_override("shadow_offset_y",2)
	StyleModerne.libelle(carte," ".join(c.nom.to_upper().split("")).replace("   ","  "),24,52,260,20,12,accent,true)
	if moi:
		StyleModerne.pastille(carte,"VOUS",24,76,Color(0.94,0.72,0.35,0.16),Color(0.94,0.72,0.35,0.5),Color("ffd99a"),11)
	var libelle_etat := "Prêt"
	var couleur_etat := Color("7ef0a8")
	var etat_pastille := PastilleEtat.Etat.CONNECTE
	if not present:
		libelle_etat = "Déconnecté"
		couleur_etat = Color("ff8a96")
		etat_pastille = PastilleEtat.Etat.DECONNECTE
	elif not disponible:
		libelle_etat = "Résultats"
		couleur_etat = Color("d6b3ff")
		etat_pastille = PastilleEtat.Etat.NEUTRE
	elif not f.pret:
		libelle_etat = "En attente"
		couleur_etat = Color("ffc66e")
		etat_pastille = PastilleEtat.Etat.EN_COURS
	var etat := StyleModerne.pastille(carte,"     "+libelle_etat,24,104,Color(couleur_etat,0.1),Color(couleur_etat,0.4),couleur_etat,14)
	etat.name = "Etat"
	var point := PastilleEtat.new(etat_pastille)
	etat.add_child(point)
	placer(point,12,11,8,8)

## Messages du salon, la couleur du nom suit l'équipe de celui qui parle.
func maj_chat():
	if not is_instance_valid(chat_liste):
		return
	for enfant in chat_liste.get_children():
		enfant.queue_free()
	var equipes := {}
	for id in salon.get("membres",{}):
		var f: Dictionary = salon.membres[id]
		equipes[str(f.nom)] = int(f.equipe)
	for m in messages.slice(maxi(0,messages.size()-6)):
		var texte_m := str(m)
		var nom := ""
		var corps := texte_m
		var separateur := texte_m.find(" : ")
		if separateur > 0:
			nom = texte_m.substr(0,separateur)
			corps = texte_m.substr(separateur+3)
		var l := RichTextLabel.new()
		l.bbcode_enabled = true
		l.fit_content = true
		l.scroll_active = false
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.custom_minimum_size.x = 684
		l.add_theme_font_size_override("normal_font_size",15)
		l.add_theme_font_size_override("bold_font_size",15)
		l.add_theme_font_override("bold_font",police_grasse())
		l.add_theme_color_override("default_color",Color("f1e2ea"))
		var corps_sur := corps.replace("[","[lb]")
		if nom:
			var couleur := "9fd0ff" if equipes.get(nom,0) == 0 else "ffa0aa"
			if not equipes.has(nom):
				couleur = "f0c27a"
			l.text = "[b][color=#%s]%s[/color][/b]   %s" % [couleur,nom.replace("[","[lb]"),corps_sur]
		else:
			l.text = "[color=#cdbcc9]%s[/color]" % corps_sur
		chat_liste.add_child(l)

## Ouvre (ou reconstruit) la fenêtre des paramètres sur l'onglet i.
func option_page(i):
	tab_options=i
	ouvrir_parametres()

## Paramètres (v0.6.6, option A) : fenêtre par-dessus n'importe quel écran,
## onglets à gauche (Audio, Graphismes, Commandes, Général), réglages à
## droite en sections. Construite par FenetreParametres (v0.6.7), commune au
## combat. Échap, × ou Annuler la ferment sans rien garder ;
## Appliquer enregistre. Le brouillon survit aux reconstructions (changement
## d'onglet, touche capturée).
var parametres_calque: Control
var parametres_appliquer: BoutonJouer
var parametres_modifs: Control
var test_reseau_etat := ""

func ouvrir_parametres() -> void:
	if brouillon.is_empty():
		brouillon=Preferences.options.duplicate(true)
		brouillon.port=port
		brouillon.adresse=adresse
		test_reseau_etat = ""
	if not is_instance_valid(interface):
		return
	# Reconstruction (onglet, touche capturée) : l'ancienne fenêtre est remplacée
	# sans abandonner le brouillon.
	parametres_calque = null
	parametres_calque = _dans_fenetre(options_page)

func options_page():
	reseau_edits.clear()
	FenetreParametres.construire(self,interface,["audio","graphismes","commandes","general"])

func _parametres_general(c: Control) -> void:
	StyleModerne.surtitre(c,"Langue",12,0)
	var l := FenetreParametres.ligne_reglage(c,"Langue du jeu",26)
	var langue := OptionButton.new()
	langue.name = "Langue"
	langue.add_item("Français")
	StyleModerne.liste(langue)
	l.add_child(langue)
	placer(langue,596,7,300,44)
	StyleModerne.surtitre(c,"Réseau",12,104)
	var champs := [["Adresse du serveur","adresse"],["Port","port"],["Adresse de l’API","api"]]
	for i in 3:
		var ligne := FenetreParametres.ligne_reglage(c,champs[i][0],130+i*58)
		var cle: String = champs[i][1]
		var e := LineEdit.new()
		e.name = "Champ_"+cle
		e.text = str(brouillon.get(cle,Api.url if cle == "api" else ""))
		StyleModerne.champ(e)
		ligne.add_child(e)
		placer(e,596,7,300,44)
		e.text_changed.connect(func(t): brouillon[cle]=t; _maj_etat_parametres())
		if cle != "api":
			reseau_edits[cle] = e
	var couleurs_test := {"":Color("9a8fa0"),"cours":Color("ffb03b"),"ok":Color("3ddc84"),"ko":Color("ff5a6a")}
	var textes_test := {"":"Pas encore testé","cours":"Test en cours…","ok":"Serveur joignable","ko":"Aucune réponse du serveur"}
	var etat_test := {"":PastilleEtat.Etat.NEUTRE,"cours":PastilleEtat.Etat.EN_COURS,"ok":PastilleEtat.Etat.CONNECTE,"ko":PastilleEtat.Etat.DECONNECTE}
	var point := PastilleEtat.new(etat_test[test_reseau_etat])
	point.name = "EtatTest"
	c.add_child(point)
	var texte_t: String = textes_test[test_reseau_etat]
	var largeur_t := police_grasse().get_string_size(texte_t,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
	placer(point,908-12-200-14-largeur_t-18,321,9,9)
	StyleModerne.libelle(c,texte_t,908-12-200-14-largeur_t,306,largeur_t+4,40,14,couleurs_test[test_reseau_etat],true)
	var test_b := Button.new()
	test_b.name = "TesterServeur"
	test_b.text = "Tester la connexion"
	test_b.focus_mode = Control.FOCUS_NONE
	test_b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	test_b.add_theme_font_override("font",police_grasse())
	test_b.add_theme_font_size_override("font_size",15)
	for etat in ["normal","focus","disabled"]:
		test_b.add_theme_stylebox_override(etat,StyleModerne.boite(Color(0.94,0.72,0.35,0.1),Color(0.94,0.72,0.35,0.45),10))
	test_b.add_theme_stylebox_override("hover",StyleModerne.boite(Color(0.94,0.72,0.35,0.18),Color("ffd28a"),10))
	test_b.add_theme_stylebox_override("pressed",StyleModerne.boite(Color(0.94,0.72,0.35,0.18),Color("ffd28a"),10))
	for cle in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		test_b.add_theme_color_override(cle,Color("ffd99a"))
	c.add_child(test_b)
	placer(test_b,908-12-200,305,200,42)
	test_b.pressed.connect(func(): tester_reseau(test_b))
	StyleModerne.surtitre(c,"Vidéos",12,480)
	var ligne_video := FenetreParametres.ligne_reglage(c,"Vidéo d’ouverture",506)
	var inter_video := CheckButton.new()
	inter_video.name = "Interrupteur_ouverture"
	StyleModerne.interrupteur(inter_video)
	var id_video: String = VideoOuverture.ACTUELLE.id
	inter_video.button_pressed = id_video not in brouillon.get("videos_masquees",[])
	ligne_video.add_child(inter_video)
	placer(inter_video,908-12-64,10,64,38)
	inter_video.toggled.connect(func(montrer: bool):
		brouillon.videos_masquees = VideoOuverture.liste_apres(brouillon.get("videos_masquees",[]),id_video,not montrer)
		_maj_etat_parametres())
	StyleModerne.surtitre(c,"Compte",12,372)
	if Api.actif:
		var compte := FenetreParametres.ligne_reglage(c,"",398)
		var connecte_api := Api.connecte()
		var pc := PastilleEtat.new(PastilleEtat.Etat.CONNECTE if connecte_api else PastilleEtat.Etat.DECONNECTE)
		compte.add_child(pc)
		placer(pc,14,25,9,9)
		StyleModerne.libelle(compte,Api.nom_public() if connecte_api else "Compte déconnecté",34,0,400,58,17,Color("f1e2ea"),true)
		if connecte_api:
			var sortie := Button.new()
			sortie.name = "SeDeconnecter"
			sortie.text = "Se déconnecter"
			compte.add_child(sortie)
			placer(sortie,908-12-170,8,170,42)
			StyleModerne.bouton(sortie,"danger")
			sortie.add_theme_font_override("font",police_grasse())
			sortie.add_theme_font_size_override("font_size",15)
			sortie.focus_mode = Control.FOCUS_NONE
			# Les lambdas capturent les variables à leur création : le bouton
			# est relié après coup pour pouvoir l'afficher en chargement.
			sortie.pressed.connect(func():
				IndicateurChargement.demarrer(sortie,"Déconnexion…")
				await Api.deconnexion()
				notifier("Compte déconnecté."))
	else:
		var local_l := FenetreParametres.ligne_reglage(c,"Mode local (sans compte)",398)
		local_l.name = "ModeLocal"

## Interrupteur et liste d'une option (fenêtre commune FenetreParametres).
func interrupteur(nom,cle,y,parent: Control = null):
	return FenetreParametres.interrupteur(self,parent if parent else interface,nom,cle,y)

func choix(nom,cle,y,items,valeurs=[],parent: Control = null):
	return FenetreParametres.choix(self,parent if parent else interface,nom,cle,y,items,valeurs)

## Brouillon différent des réglages enregistrés ? (réseau et API compris)
func parametres_modifies() -> bool:
	if brouillon.is_empty():
		return false
	if FenetreParametres.brouillon_modifie(brouillon,["adresse","port","api"]):
		return true
	return str(brouillon.get("adresse","")).strip_edges() != adresse or str(brouillon.get("port","")) != str(port) \
		or (Api.actif and str(brouillon.get("api",Api.url)).strip_edges() != Api.url)

func _maj_etat_parametres() -> void:
	FenetreParametres.maj_etat(self)

func valide_reseau() -> bool:
	var p := str(brouillon.port)
	var erreur := false
	if brouillon.adresse.strip_edges().is_empty():
		erreur = true
		_erreur_reseau("adresse","Entre l’adresse du serveur.")
	if not p.is_valid_int() or int(p)<1 or int(p)>65535:
		erreur = true
		_erreur_reseau("port","Port entre 1 et 65535.")
	if erreur:
		return false
	brouillon.port=int(p)
	brouillon.adresse=brouillon.adresse.strip_edges()
	return true

## Erreur sous le champ s'il est affiché (onglet Général), sinon notification.
func _erreur_reseau(cle: String,message: String) -> void:
	var champ: LineEdit = reseau_edits.get(cle)
	if is_instance_valid(champ):
		ErreurChamp.afficher(champ,message)
	else:
		notifier("Paramètres réseau : "+message,Notifications.Genre.ERREUR)

func tester_reseau(b: Button = null):
	if not valide_reseau() or IndicateurChargement.en_cours(b):
		return
	var test := ENetMultiplayerPeer.new()
	if test.create_client(brouillon.adresse,brouillon.port)!=OK:
		_erreur_reseau("adresse","Adresse inaccessible.")
		return
	IndicateurChargement.demarrer(b,"Test…")
	_etat_test_reseau("cours")
	var limite := Time.get_ticks_msec()+3500
	while test.get_connection_status()==MultiplayerPeer.CONNECTION_CONNECTING and Time.get_ticks_msec()<limite:
		test.poll()
		await get_tree().create_timer(0.08).timeout
	IndicateurChargement.arreter(b)
	var joignable := test.get_connection_status()==MultiplayerPeer.CONNECTION_CONNECTED
	if is_instance_valid(parametres_calque) and parametres_calque == fenetre_ouverte:
		_etat_test_reseau("ok" if joignable else "ko")
	elif joignable:
		notifier("Serveur ENet joignable.",Notifications.Genre.SUCCES)
	else:
		notifier("Aucune réponse du serveur.",Notifications.Genre.ERREUR)
	test.close()

## Résultat du test réseau, affiché à côté du bouton (onglet Général).
func _etat_test_reseau(etat: String) -> void:
	test_reseau_etat = etat
	if etat != "cours" and is_instance_valid(parametres_calque) and parametres_calque == fenetre_ouverte and tab_options == 3:
		option_page(3)

func appliquer_options():
	if not valide_reseau():
		return
	if adresse!=brouillon.adresse or port!=brouillon.port:
		connecte=false
		pending=""
	adresse=brouillon.adresse
	port=brouillon.port
	Reseau.port=port
	if Api.actif:
		brouillon.api=str(brouillon.get("api",Api.url)).strip_edges()
		Api.changer_url(brouillon.api)
	var ok := Preferences.appliquer(brouillon)
	if ok:
		notifier("Paramètres enregistrés.",Notifications.Genre.SUCCES)
	else:
		notifier("Impossible d’enregistrer les paramètres.",Notifications.Genre.ERREUR)
	_maj_etat_parametres()

func _input(e):
	if Reseau.serveur or not e is InputEventKey or not e.pressed or e.echo or is_instance_valid(combat):
		return
	if is_instance_valid(video_ouverture) and not video_ouverture.fin:
		# Vidéo d'ouverture : Échap ouvre (ou referme) la fenêtre « Passer ».
		if e.keycode == KEY_ESCAPE:
			if is_instance_valid(fenetre_ouverte):
				_reprendre_ouverture()
			else:
				_demander_passer_ouverture()
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(ecran_connexion) and ecran_connexion.en_cinematique:
		# Pendant la cinématique : Échap la passe (une fois), rien d'autre.
		if e.keycode == KEY_ESCAPE:
			ecran_connexion.passer()
		get_viewport().set_input_as_handled()
		return
	if onglet == "Connexion" and e.keycode == KEY_F10 and not is_instance_valid(fenetre_ouverte):
		# Accès discret aux réglages (adresse de l'API et du serveur de jeu).
		ouvrir_parametres()
		get_viewport().set_input_as_handled()
		return
	if touche>=0:
		var autre:int=brouillon.touches.find(e.keycode)
		if autre>=0:
			brouillon.touches[autre]=brouillon.touches[touche]
		brouillon.touches[touche]=e.keycode
		touche=-1
		get_viewport().set_input_as_handled()
		option_page(2)
		notifier("Raccourci modifié. Clique sur Appliquer pour enregistrer.")
		return
	if e.keycode==KEY_ESCAPE:
		# Échap ferme seulement la fenêtre ouverte : jamais de changement de page.
		if has_node("Fiche"):
			return
		if is_instance_valid(fenetre_ouverte):
			fermer_fenetre()
			get_viewport().set_input_as_handled()
		elif amis_panneau and amis_panneau.ouvert:
			amis_panneau.fermer()
			get_viewport().set_input_as_handled()
		return
	if get_viewport().gui_get_focus_owner() is LineEdit or not salon.is_empty() or has_node("Fiche") \
			or is_instance_valid(fenetre_ouverte):
		return
	if e.keycode==Preferences.options.touches[13]:
		afficher("Sorts")
	elif e.keycode==Preferences.options.touches[12]:
		fiche_complete()

func fiche_complete():
	var c := CatalogueArena.classe(profil.classe)
	var e := c.creer_entite(Vector2i.ZERO,0)
	if profil.nom:
		e.nom=profil.nom
	preload("res://ui/rang/fiche.gd").ouvrir(self,e,c)

# --- Compte Rang Arena (v0.6) -------------------------------------------------

const COULEURS := ["color_1","color_2","color_3","color_4","color_5"]
var email_edit: LineEdit
var mdp_edit: LineEdit
var souvenir := true
var hist_cache := false
## Statistiques déjà chargées pour cette ouverture de l'Historique : changer
## de page ne recharge que la liste des parties (v0.8.3).
var hist_stats_chargees := false
var hist_decalage := 0
var hist_page := {}
var hist_stats := {}
var hist_stats_perso := {}
## Écran « Reprise de la partie… » ouvert : il se ferme au salon ou au combat,
## ou si le serveur répond qu'il n'y a plus de partie.
var _attente_reprise := false

## Connexion, reprise ou perte de la session du compte.
func _compte_change() -> void:
	_revision_compte += 1
	var revision := _revision_compte
	_statut("")
	if Api.connecte():
		# Film seulement après une connexion manuelle, depuis l'écran de connexion.
		var avec_film := _cinematique_armee and onglet == "Connexion" and is_instance_valid(ecran_connexion) \
			and not Reseau.partie_a_reprendre
		_cinematique_armee = false
		var suivi := {"fini": not avec_film, "charge": false}
		if Reseau.partie_a_reprendre:
			ouvrir_chargement("Reprise de la partie…")
			_attente_reprise = true
			var ticket: String = await Api.ticket()
			if revision != _revision_compte:
				return
			if ticket and Reseau.partie_a_reprendre:
				Reseau.reprendre_partie(ticket)
				Reseau.maintenir = true
			else:
				_attente_reprise = false
				fermer_chargement()
		else:
			# Connexion permanente au serveur de jeu : amis, présence, invitations.
			Reseau.connecter_lobby(adresse,port)
			if avec_film:
				_derouler_cinematique(revision,suivi)
			else:
				ouvrir_chargement("Chargement des personnages…")
		if Reseau.connecte() and Reseau.serveur_comptes:
			# Compte revenu sans que la connexion au serveur de jeu ait été coupée
			# (dans un salon ou en combat) : la présence des amis a été vidée,
			# le serveur relit la liste et la renvoie (v0.6.7.1).
			Reseau.envoyer("amis_maj",{})
		if amis_panneau:
			amis_panneau.rafraichir()
		await charger_personnages()
		suivi.charge = true
		if not _attente_reprise:
			fermer_chargement()
		# Une réponse HTTP peut arriver après le salon ou la scène de combat.
		if revision != _revision_compte or is_instance_valid(combat) or not salon.is_empty():
			if avec_film:
				_annuler_cinematique()
			return
		if not suivi.fini:
			# Film encore en cours : l'accueil attend sa fin (ou Échap).
			while not suivi.fini:
				await get_tree().process_frame
			if revision != _revision_compte or is_instance_valid(combat) or not salon.is_empty():
				_annuler_cinematique()
				return
		if onglet == "Connexion":
			# Vidéo d'ouverture : une fois par lancement, avant l'Accueil.
			if not _ouverture_jouee and VideoOuverture.a_montrer():
				_ouverture_jouee = true
				await _jouer_ouverture(revision)
				if revision != _revision_compte or is_instance_valid(combat) or not salon.is_empty():
					_annuler_cinematique()
					return
				avec_film = true
			_vers_accueil(avec_film)
		else:
			_actualiser_statut()
	elif Api.etat == Api.Etat.CONNEXION:
		# Session reprise (« Rester connecté ») : l'écran de connexion n'a plus de
		# barre d'état, le bouton montre que le compte se connecte.
		if onglet == "Connexion" and is_instance_valid(connexion_bouton) \
				and not IndicateurChargement.en_cours(connexion_bouton):
			IndicateurChargement.demarrer(connexion_bouton,"Connexion…")
	elif Api.etat == Api.Etat.HORS_LIGNE:
		profils.clear()
		accueil_donnees = {}
		profil = brouillon_personnage("flambeur")
		if amis_panneau:
			amis_panneau.vider()
		if salon.is_empty() and not is_instance_valid(combat):
			Reseau.deconnecter_lobby()
			_attente_reprise = false
			fermer_chargement()
			afficher("Connexion",true)

## Cinématique du Lieur : le formulaire s'efface (0,5 s), le film
## part depuis la boucle, une lueur chaude couvre le rayon doré final. Les
## personnages se chargent pendant ce temps ; si le film finit avant, une
## petite mention « Chargement… » reste à l'écran. Jamais plus de la durée du
## film + 3 s ; Échap le passe ; annulé si le compte ou la page changent.
func _derouler_cinematique(revision: int, suivi: Dictionary) -> void:
	var e := ecran_connexion
	var avec_film := e.commencer_cinematique()
	var depart := Time.get_ticks_msec()
	var interrompu := func() -> bool:
		return revision != _revision_compte or not is_instance_valid(e) or onglet != "Connexion" \
			or is_instance_valid(combat) or not salon.is_empty()
	# Le film démarre pendant le fondu du formulaire.
	while Time.get_ticks_msec() - depart < (200 if avec_film else int(EcranConnexion.DUREE_FONDU * 1000)):
		await get_tree().process_frame
		if interrompu.call():
			suivi.fini = true
			return
	if avec_film:
		e.lancer_film()
		_baisser_musique()
		var duree: float = e.film.get_stream_length() if is_instance_valid(e.film) else 0.0
		var limite := Time.get_ticks_msec() + int(((duree if duree > 0.0 else 5.1) + 3.0) * 1000)
		await get_tree().process_frame
		while not interrompu.call() and e.film_en_cours() and not e.passe and Time.get_ticks_msec() < limite:
			if e.fin_proche(0.38):
				e.lueur(0.27)
			await get_tree().process_frame
		if interrompu.call():
			suivi.fini = true
			return
		e.lueur(0.12 if e.passe else 0.2)
		await get_tree().create_timer(0.2).timeout
	if is_instance_valid(e) and not suivi.charge and not interrompu.call():
		e.montrer_attente()
	suivi.fini = true

## Vidéo d'ouverture jouée une fois par lancement (voir VideoOuverture).
var video_ouverture: VideoOuverture
var _ouverture_jouee := false
var _case_ne_plus_afficher: Button

## Joue la vidéo d'ouverture par-dessus la page de connexion, musique du menu
## baissée ; rend la main à sa fin, quand elle est passée, ou si le compte change.
func _jouer_ouverture(revision: int) -> void:
	video_ouverture = VideoOuverture.new()
	interface.add_child(video_ouverture)
	if not video_ouverture.demarrer():
		video_ouverture.queue_free()
		return
	_baisser_musique()
	while is_instance_valid(video_ouverture) and not video_ouverture.fin \
			and revision == _revision_compte and not is_instance_valid(combat) and salon.is_empty():
		await get_tree().process_frame
	if is_instance_valid(fenetre_ouverte):
		fermer_fenetre()
	if is_instance_valid(video_ouverture):
		video_ouverture.terminer()
		video_ouverture = null

## Échap pendant la vidéo : pause et fenêtre du menu « Passer la vidéo
## d'ouverture ? », avec la case « Ne plus afficher » (propre à cette vidéo).
func _demander_passer_ouverture() -> void:
	video_ouverture.mettre_en_pause(true)
	_dans_fenetre(func():
		var hauteur := 300
		var o := fenetre(640,hauteur,"Passer la vidéo d’ouverture ?","Tu pourras la réactiver dans Paramètres › Général.")
		_case_ne_plus_afficher = case_a_cocher("Ne plus afficher",o.x+(640-230)/2.0,o.y+132)
		_case_ne_plus_afficher.name = "NePlusAfficher"
		bouton_moderne("Reprendre",_reprendre_ouverture,o.x+40,o.y+hauteur-90,270,60).name = "Reprendre"
		bouton_moderne("Passer",_passer_ouverture,o.x+330,o.y+hauteur-90,270,60,"principal").name = "Passer")

func _retenir_choix_ouverture() -> void:
	if is_instance_valid(_case_ne_plus_afficher) and is_instance_valid(video_ouverture) \
			and _case_ne_plus_afficher.button_pressed:
		VideoOuverture.masquer(video_ouverture.id)

func _reprendre_ouverture() -> void:
	_retenir_choix_ouverture()
	fermer_fenetre()
	if is_instance_valid(video_ouverture):
		video_ouverture.mettre_en_pause(false)

func _passer_ouverture() -> void:
	_retenir_choix_ouverture()
	fermer_fenetre()
	if is_instance_valid(video_ouverture):
		video_ouverture.terminer()

## Case à cocher du style de l'écran de connexion (« Rester connecté »).
func case_a_cocher(texte: String,x: float,y: float,coche := false) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.button_pressed = coche
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var vide := StyleBoxEmpty.new()
	for etat in ["normal","hover","pressed","hover_pressed","disabled","focus"]:
		b.add_theme_stylebox_override(etat,vide)
	interface.add_child(b)
	placer(b,x,y,230,44)
	var boite := Control.new()
	boite.name = "Case"
	boite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(boite)
	boite.position = Vector2(8,9)
	boite.size = Vector2(26,26)
	boite.draw.connect(func():
		var r := Rect2(Vector2(0.5,0.5),Vector2(25,25))
		boite.draw_rect(r,Color(0.141,0.098,0.141,0.75),true)
		boite.draw_rect(r,Color("c98a4b"),false,1.5)
		if b.button_pressed:
			boite.draw_polyline(PackedVector2Array([Vector2(6,13),Vector2(11,18),Vector2(20,7)]),
				Color("ffd28a"),2.6,true))
	b.toggled.connect(func(_actif: bool): boite.queue_redraw())
	StyleModerne.libelle(b,texte,46,0,184,44,20,StyleModerne.TEXTE)
	return b

## Le son du film passe devant la musique et l'ambiance du menu.
func _baisser_musique() -> void:
	var t := create_tween().set_parallel()
	for bus in ["Musique","Ambiances"]:
		var i := AudioServer.get_bus_index(bus)
		if i >= 0:
			t.tween_method(func(db: float): AudioServer.set_bus_volume_db(i,db),
				AudioServer.get_bus_volume_db(i),-40.0,0.4)

func _annuler_cinematique() -> void:
	if is_instance_valid(ecran_connexion):
		ecran_connexion.liberer()
	Preferences.volume(Preferences.options)

## Fondu bref de la dernière image (lueur du film ou image fixe) vers
## l'accueil réel, sans écran noir.
func _vers_accueil(avec_transition: bool) -> void:
	var calque: TextureRect = null
	if avec_transition and DisplayServer.get_name() != "headless":
		var image := get_viewport().get_texture().get_image()
		if image and not image.is_empty():
			calque = TextureRect.new()
			calque.name = "FonduConnexion"
			calque.texture = ImageTexture.create_from_image(image)
			calque.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			calque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_annuler_cinematique()
	afficher("Accueil",true)
	if calque:
		add_child(calque)
		calque.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var t := calque.create_tween()
		t.tween_property(calque,"modulate:a",0.0,0.45)
		t.tween_callback(calque.queue_free)

func charger_personnages() -> void:
	var revision := _revision_compte
	var r: Dictionary = await Api.personnages()
	if revision != _revision_compte:
		return
	if not r.ok:
		notifier(Api.message(r),Notifications.Genre.ERREUR)
		return
	profils = r.data.characters.map(profil_api)
	var dernier = r.data.get("last_character_id")
	profil = brouillon_personnage(profil.get("classe","flambeur"))
	for f in profils:
		if f.id == dernier or (dernier == null and profil.id == ""):
			profil = f.duplicate(true)

static func profil_api(c: Dictionary) -> Dictionary:
	var couleurs: Dictionary = c.get("colors",{})
	return {"id":str(c.id),"nom":c.name,"classe":c.class_id,"communs":c.spells.slice(6),
		"teinte":Color.from_string(str(couleurs.get("color_1","#FFFFFF")),Color.WHITE),"couleurs":couleurs.duplicate()}

static func brouillon_personnage(classe: String) -> Dictionary:
	var couleurs := {}
	for cle in COULEURS:
		couleurs[cle] = "#FFFFFF"
	return {"id":"","nom":"","classe":classe,"communs":CatalogueArena.COMMUNS.slice(0,4),"teinte":Color.WHITE,"couleurs":couleurs}

## Ordre fixe de Godot : six sorts de classe puis les quatre communs.
static func sorts_api(f: Dictionary) -> Array:
	var liste: Array = CatalogueArena.classe(f.classe).sorts.map(func(s): return s.identifiant)
	liste.append_array(f.communs)
	return liste

func _remplacer_profil(donnees: Dictionary) -> void:
	profil = profil_api(donnees)
	for i in profils.size():
		if profils[i].id == profil.id:
			profils[i] = profil.duplicate(true)
			return
	profils.append(profil.duplicate(true))

func enregistrer_compte() -> void:
	if not profil.communs.size() == 4:
		notifier("Choisis quatre sorts communs dans Sorts.",Notifications.Genre.ERREUR)
		return
	var r: Dictionary
	if profil.id:
		r = await Api.modifier_personnage(profil.id,{"colors":profil.couleurs,"spells":sorts_api(profil)})
	else:
		if profil.nom.strip_edges().length() < 3:
			_erreur_nom("Choisis un nom de 3 à 20 caractères.")
			return
		r = await Api.creer_personnage(profil.nom,profil.classe,profil.couleurs)
		if r.ok and profil.communs != CatalogueArena.COMMUNS.slice(0,4):
			var id: String = r.data.id
			r = await Api.modifier_personnage(id,{"spells":sorts_api(profil)})
	if not r.ok:
		var message := Api.message(r,"nom")
		if int(r.code) == 422 or (int(r.code) == 409 and not message.begins_with("Nombre")):
			_erreur_nom(message)
		else:
			notifier(message,Notifications.Genre.ERREUR)
		return
	_remplacer_profil(r.data)
	Api.selectionner_personnage(profil.id)
	notifier("Personnage enregistré.",Notifications.Genre.SUCCES)
	afficher("Personnages",true)

## Erreur sur le nom : sous le champ de la création s'il est affiché.
func _erreur_nom(message: String) -> void:
	if onglet == "Création" and is_instance_valid(nom_edit):
		ErreurChamp.afficher(nom_edit,message)
	else:
		notifier(message,Notifications.Genre.ERREUR)

func supprimer_personnage() -> void:
	var nom: String = profil.nom
	var r: Dictionary = await Api.supprimer_personnage(profil.id)
	if not r.ok:
		notifier(Api.message(r),Notifications.Genre.ERREUR)
		return
	await charger_personnages()
	notifier("%s a été supprimé." % nom,Notifications.Genre.SUCCES)
	afficher("Personnages",true)

## Construit une fenêtre (v0.6.5) dans un calque au-dessus de la page :
## Échap, Annuler ou Rester la ferment sans reconstruire la page.
func _dans_fenetre(construire: Callable) -> Control:
	fermer_fenetre()
	var calque := Control.new()
	calque.name = "Fenetre"
	interface.add_child(calque)
	calque.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var page_courante := interface
	interface = calque
	construire.call()
	interface = page_courante
	fenetre_ouverte = calque
	return calque

func fermer_fenetre() -> void:
	if is_instance_valid(parametres_calque) and fenetre_ouverte == parametres_calque:
		# Paramètres fermés sans Appliquer : rien n'est gardé.
		brouillon = {}
		touche = -1
		parametres_calque = null
		Preferences.volume(Preferences.options)
	if is_instance_valid(fenetre_ouverte):
		fenetre_ouverte.get_parent().remove_child(fenetre_ouverte)
		fenetre_ouverte.queue_free()
	fenetre_ouverte = null

## Fenêtre moderne (v0.6.5.1) par-dessus la page courante : voile, panneau
## sombre à bordure dorée fine, filet lumineux, titre. À appeler depuis
## _dans_fenetre ; rend le coin haut gauche du panneau.
func fenetre(largeur: int,hauteur: int,intitule: String,detail := "") -> Vector2:
	var voile := ColorRect.new()
	voile.color = Color(0.03,0.01,0.04,0.72)
	voile.mouse_filter = Control.MOUSE_FILTER_STOP
	interface.add_child(voile)
	placer(voile,0,0,1920,1080)
	var origine := Vector2((1920-largeur)/2,(1080-hauteur)/2)
	var cadre := Panel.new()
	cadre.name = "Cadre"
	cadre.mouse_filter = Control.MOUSE_FILTER_STOP
	cadre.add_theme_stylebox_override("panel",StyleModerne.panneau_fenetre())
	interface.add_child(cadre)
	placer(cadre,origine.x,origine.y,largeur,hauteur)
	StyleModerne.filet_lumineux(cadre,largeur-80,40)
	var t := etiquette(intitule,origine.x+40,origine.y+34,largeur-80,46,32,StyleModerne.TEXTE)
	t.name = "Titre"
	t.add_theme_font_override("font",police_grasse())
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if detail:
		var d := etiquette(detail,origine.x+40,origine.y+86,largeur-80,30,19,StyleModerne.TEXTE_DOUX)
		d.name = "Detail"
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return origine

## Confirmation. La première ligne de la question sert de titre, la suite de
## détail. Avec un texte d'attente, la fenêtre reste ouverte pendant
## l'opération (bouton en chargement), puis se ferme. genre : principal ou
## danger (Quitter, Supprimer).
func confirmer(texte_question: String,suite: Callable,oui := "Confirmer",attente := "",non := "Annuler",genre := "principal") -> void:
	var lignes := texte_question.split("\n",true,1)
	_dans_fenetre(func():
		var detail: String = lignes[1] if lignes.size() > 1 else ""
		var hauteur := 250 if detail else 210
		var o := fenetre(640,hauteur,lignes[0],detail)
		bouton_moderne(non,fermer_fenetre,o.x+40,o.y+hauteur-90,270,60).name = "Annuler"
		bouton_moderne(oui,_valider_confirmation.bind(suite,attente),o.x+330,o.y+hauteur-90,270,60,genre).name = "Confirmer")

func _valider_confirmation(suite: Callable,attente: String) -> void:
	var calque := fenetre_ouverte
	if not attente or not is_instance_valid(calque):
		fermer_fenetre()
		suite.call()
		return
	var oui: Button = calque.get_node_or_null("Confirmer")
	if IndicateurChargement.en_cours(oui):
		return
	var non: Button = calque.get_node_or_null("Annuler")
	if non:
		non.disabled = true
	IndicateurChargement.demarrer(oui,attente)
	await suite.call()
	if is_instance_valid(calque) and calque == fenetre_ouverte:
		fermer_fenetre()

## Écran de connexion provisoire : le lanceur le remplacera.
## Écran de connexion animé (maquette A). Toute la logique reste ici :
## validation, API, session (« Rester connecté »), cinématique au succès.
var ecran_connexion: EcranConnexion
## Armée par une soumission manuelle valide ; consommée au succès confirmé
## (une session reprise ou un jeton renouvelé ne lancent jamais le film).
var _cinematique_armee := false
var _oubli_en_cours := false

func connexion_page() -> void:
	ecran_connexion = EcranConnexion.new()
	ecran_connexion.name = "EcranConnexion"
	interface.add_child(ecran_connexion)
	ecran_connexion.construire(email_edit.text if is_instance_valid(email_edit) else "",souvenir)
	email_edit = ecran_connexion.email_edit
	mdp_edit = ecran_connexion.mdp_edit
	connexion_bouton = ecran_connexion.bouton
	email_edit.text_submitted.connect(func(_t): mdp_edit.grab_focus())
	mdp_edit.text_submitted.connect(func(_t): valider_connexion())
	connexion_bouton.pressed.connect(valider_connexion)
	ecran_connexion.souvenir_change.connect(func(v): souvenir = v)
	ecran_connexion.quitter.connect(confirmer_quitter)
	ecran_connexion.mot_de_passe_oublie.connect(_mot_de_passe_oublie)
	ecran_connexion.creer_compte.connect(func():
		notifier("La création de compte n’est pas encore disponible dans le jeu.",Notifications.Genre.INFO))
	if Api.etat == Api.Etat.CONNEXION:
		IndicateurChargement.demarrer(connexion_bouton,"Connexion…")

## « Mot de passe oublié ? » : envoie l'adresse saisie à l'API, qui répond
## toujours de la même façon (elle ne dit pas si le compte existe).
func _mot_de_passe_oublie() -> void:
	if _oubli_en_cours or not is_instance_valid(email_edit):
		return
	var email := email_edit.text.strip_edges()
	if email.is_empty() or not "@" in email or email.ends_with("@"):
		ErreurChamp.afficher(email_edit,"Entre ton adresse email pour recevoir le lien.")
		email_edit.grab_focus()
		return
	_oubli_en_cours = true
	var r: Dictionary = await Api.mot_de_passe_oublie(email)
	_oubli_en_cours = false
	if r.ok:
		notifier("Si un compte vérifié existe pour cette adresse, un email de réinitialisation vient d’être envoyé.",Notifications.Genre.SUCCES)
	else:
		notifier(Api.message(r),Notifications.Genre.ERREUR)

func valider_connexion() -> void:
	if Api.etat == Api.Etat.CONNEXION or IndicateurChargement.en_cours(connexion_bouton):
		return
	var email := email_edit.text.strip_edges()
	var erreur_saisie := false
	if email.is_empty():
		ErreurChamp.afficher(email_edit,"Entre ton adresse email.")
		erreur_saisie = true
	elif not "@" in email or email.ends_with("@"):
		ErreurChamp.afficher(email_edit,"Adresse email invalide.")
		erreur_saisie = true
	if mdp_edit.text.is_empty():
		ErreurChamp.afficher(mdp_edit,"Entre ton mot de passe.")
		erreur_saisie = true
	if erreur_saisie:
		return
	IndicateurChargement.demarrer(connexion_bouton,"Connexion…")
	_cinematique_armee = true
	var erreur: String = await Api.connexion(email,mdp_edit.text,souvenir)
	if not erreur:
		return
	_cinematique_armee = false
	if onglet != "Connexion":
		notifier(erreur,Notifications.Genre.ERREUR)
		return
	IndicateurChargement.arreter(connexion_bouton)
	# La page a pu être reconstruite pendant l'attente : champs actuels.
	if erreur.contains("mot de passe"):
		ErreurChamp.afficher(mdp_edit,erreur)
	elif erreur.contains("email"):
		ErreurChamp.afficher(email_edit,erreur)
	else:
		notifier(erreur,Notifications.Genre.ERREUR)

## Historique (v0.6.6, option A, façon LoL) : à gauche les statistiques
## (Compte ou Personnage, anneau du taux de victoire, dégâts, soins, puis
## chaque classe) ; à droite les parties : bande bleue (victoire), rouge
## (défaite) ou grise, mode, date relative (date exacte en infobulle),
## personnage, dégâts avec barre, soins et les deux équipes en miniatures.
var hist_vue := "compte"
var hist_classes: Array = []
var hist_classes_ok := false
const HIST_PAR_PAGE := 7

func historique_page() -> void:
	var gauche_p := StyleModerne.panneau_jeu(interface,40,108,440,912)
	gauche_p.name = "Statistiques"
	var droite_p := StyleModerne.panneau_jeu(interface,520,108,1360,912)
	droite_p.name = "Historique"
	StyleModerne.libelle(gauche_p,"Statistiques",24,20,390,40,28,StyleModerne.TEXTE,true)
	StyleModerne.libelle(droite_p,"Historique",24,20,600,40,28,StyleModerne.TEXTE,true)
	if not hist_cache:
		var attente := StyleModerne.libelle(droite_p,"Chargement…",0,400,1360,40,22,Color("cdbcc9"),true,HORIZONTAL_ALIGNMENT_CENTER)
		attente.name = "Chargement"
		if hist_stats_chargees:
			# Changement de page : les statistiques restent affichées.
			_stats_historique(gauche_p)
		_charger_historique()
		return
	_stats_historique(gauche_p)
	var total: int = hist_page.get("total",0)
	StyleModerne.libelle(droite_p,"%d partie%s" % [total,"s" if total > 1 else ""],1000,28,336,30,14,Color("a8949f"),false,HORIZONTAL_ALIGNMENT_RIGHT)
	var matchs: Array = hist_page.get("matches",[])
	if matchs.is_empty():
		StyleModerne.libelle(droite_p,"Aucune partie enregistrée pour l’instant.",0,400,1360,40,22,Color("cdbcc9"),true,HORIZONTAL_ALIGNMENT_CENTER)
	var degats_max := 1
	for m in matchs:
		degats_max = maxi(degats_max,int(_participant_moi(m).get("damage_dealt",0)))
	for i in matchs.size():
		_ligne_match(droite_p,matchs[i],24,72+i*110,degats_max)
	if total > HIST_PAR_PAGE:
		var pages := ceili(float(total)/HIST_PAR_PAGE)
		var page := hist_decalage/HIST_PAR_PAGE+1
		var precedent := Button.new()
		precedent.name = "PagePrecedente"
		droite_p.add_child(precedent)
		placer(precedent,560,852,40,40)
		StyleModerne.bouton_icone(precedent,"Parties plus récentes")
		precedent.add_child(IconeVectorielle.creer("chevron_g",Color("f0c27a"),Vector2(20,20)))
		precedent.get_child(precedent.get_child_count()-1).position = Vector2(10,10)
		precedent.disabled = hist_decalage <= 0
		precedent.pressed.connect(func(): hist_decalage = maxi(0,hist_decalage-HIST_PAR_PAGE); hist_cache = false; afficher("Historique",true))
		StyleModerne.libelle(droite_p,"Page %d / %d" % [page,pages],610,852,140,40,15,Color("cdbcc9"),true,HORIZONTAL_ALIGNMENT_CENTER)
		var suivant := Button.new()
		suivant.name = "PageSuivante"
		droite_p.add_child(suivant)
		placer(suivant,760,852,40,40)
		StyleModerne.bouton_icone(suivant,"Parties plus anciennes")
		suivant.add_child(IconeVectorielle.creer("chevron_d",Color("f0c27a"),Vector2(20,20)))
		suivant.get_child(suivant.get_child_count()-1).position = Vector2(10,10)
		suivant.disabled = hist_decalage+HIST_PAR_PAGE >= total
		suivant.pressed.connect(func(): hist_decalage += HIST_PAR_PAGE; hist_cache = false; afficher("Historique",true))
		for b in [precedent,suivant]:
			if b.disabled:
				b.modulate = Color(1,1,1,0.4)

func _charger_historique() -> void:
	# Les requêtes partent ensemble au lieu de l'une après l'autre (v0.8.3).
	var appels: Array[Callable] = [func(): return await Api.historique(hist_decalage,HIST_PAR_PAGE)]
	if not hist_stats_chargees:
		appels.append(func(): return await Api.statistiques())
		appels.append(func(): return await Api.statistiques(profil.id) if profil.get("id","") else {"ok":false})
		appels.append(func(): return await Api.statistiques_classes())
	var r := await en_parallele(appels)
	var page: Dictionary = r[0]
	if not page.ok:
		notifier(Api.message(page),Notifications.Genre.ERREUR)
		return
	if r.size() > 1:
		var stats: Dictionary = r[1]
		var perso: Dictionary = r[2]
		var classes: Dictionary = r[3]
		if not stats.ok:
			notifier(Api.message(stats),Notifications.Genre.ERREUR)
			return
		hist_stats = stats.data
		hist_stats_perso = perso.data if perso.ok else {}
		hist_classes_ok = classes.ok and classes.data is Array
		hist_classes = classes.data if hist_classes_ok else []
		hist_stats_chargees = true
	hist_page = page.data
	hist_cache = true
	if onglet == "Historique":
		afficher("Historique",true)

## Lance plusieurs requêtes (coroutines) en même temps et rend leurs
## résultats dans le même ordre, une fois toutes terminées.
func en_parallele(appels: Array[Callable]) -> Array:
	var resultats := []
	resultats.resize(appels.size())
	var restants := [appels.size()]
	for i in appels.size():
		var lancer_appel := func(n: int):
			resultats[n] = await appels[n].call()
			restants[0] -= 1
		lancer_appel.call(i)
	while restants[0] > 0:
		await get_tree().process_frame
	return resultats

## Colonne de gauche : Compte / Personnage, anneau, tuiles, classes.
func _stats_historique(p: Control) -> void:
	var bascule := Panel.new()
	bascule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bascule.add_theme_stylebox_override("panel",StyleModerne.boite(Color(0,0,0,0.3),Color(1,1,1,0.08),12))
	p.add_child(bascule)
	placer(bascule,24,74,392,48)
	for i in 2:
		var cle := "compte" if i == 0 else "personnage"
		var actif := hist_vue == cle
		var b := Button.new()
		b.name = "Vue"+cle.capitalize()
		b.text = "Compte" if i == 0 else "Personnage"
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.add_theme_font_override("font",police_grasse())
		b.add_theme_font_size_override("font_size",15)
		var fond := StyleModerne.boite(Color(0.94,0.72,0.35,0.2) if actif else Color(0,0,0,0),Color(0,0,0,0),9,0)
		for etat in ["normal","focus","disabled","pressed"]:
			b.add_theme_stylebox_override(etat,fond)
		b.add_theme_stylebox_override("hover",StyleModerne.boite(Color(0.94,0.72,0.35,0.25) if actif else Color(1,1,1,0.05),Color(0,0,0,0),9,0))
		for c in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
			b.add_theme_color_override(c,Color("ffe2b0") if actif else Color("a8949f"))
		b.pressed.connect(func(): hist_vue = cle; afficher("Historique",true))
		p.add_child(b)
		placer(b,28+i*194,78,190,40)
	var d: Dictionary = hist_stats if hist_vue == "compte" else hist_stats_perso
	var qui := "Compte · "+Api.nom_public()
	if hist_vue != "compte":
		var c := CatalogueArena.classe(profil.classe)
		qui = "Personnage · %s (%s)" % [profil.nom,c.nom if c else profil.classe] if profil.get("id","") else "Personnage · aucun"
	StyleModerne.libelle(p,qui,24,128,392,24,14,Color("cbb8c7"))
	var victoires := int(d.get("wins",0))
	var defaites := int(d.get("losses",0))
	var nuls := int(d.get("draws",0))
	var anneau := Control.new()
	anneau.name = "Anneau"
	anneau.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(anneau)
	placer(anneau,24,164,132,132)
	anneau.draw.connect(func():
		var centre := Vector2(66,66)
		draw_halo(anneau,centre)
		var t := victoires+defaites
		if t == 0:
			anneau.draw_arc(centre,59,0,TAU,72,Color(1,1,1,0.12),14,true)
		else:
			var part := float(victoires)/t
			anneau.draw_arc(centre,59,-PI/2,-PI/2+TAU*part,72,StyleModerne.VICTOIRE,14,true)
			anneau.draw_arc(centre,59,-PI/2+TAU*part,-PI/2+TAU,72,StyleModerne.DEFAITE,14,true)
		anneau.draw_circle(centre,52,Color("1a0b1e")))
	var taux := float(d.get("win_rate",0))
	var taux_l := StyleModerne.libelle(anneau,"%d %%" % roundi(taux),0,36,132,40,30,Color.WHITE,true,HORIZONTAL_ALIGNMENT_CENTER)
	taux_l.tooltip_text = "%.1f %% de victoires" % taux
	StyleModerne.libelle(anneau,"victoires",0,74,132,20,12,Color("a8949f"),true,HORIZONTAL_ALIGNMENT_CENTER)
	var parties := RichTextLabel.new()
	parties.bbcode_enabled = true
	parties.scroll_active = false
	parties.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parties.add_theme_font_override("bold_font",police_grasse())
	parties.add_theme_font_size_override("normal_font_size",15)
	parties.add_theme_font_size_override("bold_font_size",26)
	parties.add_theme_color_override("default_color",Color("cbb8c7"))
	var n := int(d.get("games",0))
	parties.text = "[b][color=#ffffff]%d[/color][/b] partie%s" % [n,"s" if n > 1 else ""]
	p.add_child(parties)
	placer(parties,180,190,236,40)
	var vdn := RichTextLabel.new()
	vdn.bbcode_enabled = true
	vdn.scroll_active = false
	vdn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vdn.add_theme_font_override("normal_font",police_grasse())
	vdn.add_theme_font_size_override("normal_font_size",15)
	vdn.text = "[color=#7fc0ff]%dV[/color]   [color=#ff8a96]%dD[/color]   [color=#b6aabb]%dN[/color]" % [victoires,defaites,nuls]
	p.add_child(vdn)
	placer(vdn,180,236,236,26)
	var tuiles := [["Dégâts infligés",d.get("damage_dealt",0),Color("ffd0a0")],["Dégâts subis",d.get("damage_taken",0),Color("ff9aa4")],
		["Soins",d.get("healing_done",0),Color("a8f0a0")]]
	for i in 3:
		var tuile := Panel.new()
		tuile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tuile.add_theme_stylebox_override("panel",StyleModerne.boite(Color(1,1,1,0.04),Color(1,1,1,0.08),12))
		p.add_child(tuile)
		placer(tuile,24+i*134,316,124,70)
		StyleModerne.libelle(tuile,tuiles[i][0],12,10,104,18,12,Color("a8949f"),true)
		StyleModerne.libelle(tuile,_milliers(int(tuiles[i][1])),12,32,104,28,20,tuiles[i][2],true)
	_filet_section(p,24,406,392)
	StyleModerne.surtitre(p,"Par classe",24,422,300)
	var ordre: Array = []
	var par_classe := {}
	for ligne in hist_classes:
		par_classe[str(ligne.get("class_id",""))] = ligne
		ordre.append(str(ligne.get("class_id","")))
	for cle in CatalogueArena.CLASSES:
		if cle not in ordre:
			ordre.append(cle)
	if not hist_classes_ok:
		StyleModerne.libelle(p,"Indisponible (mets l’API à jour en 0.6.6).",24,450,392,40,14,Color("a8949f"))
		return
	for i in mini(ordre.size(),8):
		var cle: String = ordre[i]
		var c := CatalogueArena.classe(cle)
		if c == null:
			continue
		var ligne: Dictionary = par_classe.get(cle,{})
		_ligne_classe(p,c,cle,ligne,24,452+i*56)

func draw_halo(c: Control,centre: Vector2) -> void:
	for i in 4:
		c.draw_circle(centre,66+i*3,Color(0.29,0.64,1,0.03))

## Une classe : portrait rond, nom, « 4 parties · 50 % », barre de victoires.
func _ligne_classe(p: Control,c: ClassePersonnage,cle: String,ligne: Dictionary,x: float,y: float) -> void:
	var jeux := int(ligne.get("games",0))
	var rond := Panel.new()
	rond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rond.add_theme_stylebox_override("panel",StyleModerne.boite(StyleModerne.accent(cle),Color(0,0,0,0),20,0))
	p.add_child(rond)
	placer(rond,x,y+3,40,40)
	var tete := TextureRect.new()
	tete.texture = c.portrait
	tete.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tete.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tete.material = masque_rond()
	tete.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rond.add_child(tete)
	placer(tete,2,2,36,36)
	var opacite := 1.0 if jeux else 0.45
	rond.modulate.a = opacite
	StyleModerne.libelle(p,c.nom,x+52,y+2,160,24,15,Color(1,1,1,opacite),true)
	var detail := "Pas encore jouée"
	var part := 0.0
	if jeux:
		part = float(ligne.get("wins",0))/jeux
		detail = "%d partie%s · %d %%" % [jeux,"s" if jeux > 1 else "",roundi(float(ligne.get("win_rate",part*100)))]
	StyleModerne.libelle(p,detail,x+200,y+2,192,24,14,Color("cbb8c7"),true,HORIZONTAL_ALIGNMENT_RIGHT)
	var piste := Panel.new()
	piste.mouse_filter = Control.MOUSE_FILTER_IGNORE
	piste.add_theme_stylebox_override("panel",StyleModerne.boite(Color(1,1,1,0.08),Color(0,0,0,0),3,0))
	p.add_child(piste)
	placer(piste,x+52,y+32,340,5)
	if part > 0:
		var barre := Panel.new()
		barre.mouse_filter = Control.MOUSE_FILTER_IGNORE
		barre.add_theme_stylebox_override("panel",StyleModerne.boite(StyleModerne.VICTOIRE,Color(0,0,0,0),3,0))
		piste.add_child(barre)
		placer(barre,0,0,340*part,5)

func _participant_moi(m: Dictionary) -> Dictionary:
	for part in m.get("participants",[]):
		if part.character_id != null and part.character_id == m.get("own_character_id"):
			return part
	return {}

## Une partie de l'historique.
func _ligne_match(p: Control,m: Dictionary,x: int,y: int,degats_max: int) -> void:
	var moi := _participant_moi(m)
	var resultat := "Annulée"
	var couleur := StyleModerne.ANNULEE
	var couleur_texte := Color("b6aabb")
	if m.status == "completed":
		if m.winner_team == null:
			resultat = "Égalité"
			couleur = Color("c9a6d6")
			couleur_texte = Color("dcc4e6")
		elif not moi.is_empty() and int(m.winner_team) == int(moi.team):
			resultat = "Victoire"
			couleur = StyleModerne.VICTOIRE
			couleur_texte = Color("7fc0ff")
		else:
			resultat = "Défaite"
			couleur = StyleModerne.DEFAITE
			couleur_texte = Color("ff8a96")
	var ligne := Panel.new()
	ligne.name = "Partie%d" % (y/110)
	ligne.mouse_filter = Control.MOUSE_FILTER_PASS
	ligne.add_theme_stylebox_override("panel",StyleModerne.boite(Color(1,1,1,0.025),Color(couleur,0.3),12))
	p.add_child(ligne)
	placer(ligne,x,y,1312,98)
	var masque := Panel.new()
	masque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	masque.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	masque.add_theme_stylebox_override("panel",StyleModerne.boite(Color.WHITE,Color(0,0,0,0),11,0))
	ligne.add_child(masque)
	placer(masque,1,1,1310,96)
	var teinte := TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.set_color(0,Color(couleur,0.16))
	g.gradient.set_color(1,Color(couleur,0.0))
	teinte.texture = g
	teinte.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	teinte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	masque.add_child(teinte)
	placer(teinte,0,0,590,96)
	var bande := ColorRect.new()
	bande.color = couleur
	bande.mouse_filter = Control.MOUSE_FILTER_IGNORE
	masque.add_child(bande)
	placer(bande,0,0,6,96)
	StyleModerne.libelle(ligne,resultat,22,12,200,28,20,couleur_texte,true)
	var mode := "Entraînement"
	if m.mode != "training":
		var n := int(m.get("team_size",1))
		mode = "Duel · 1v1" if n <= 1 else "Équipes · %dv%d" % [n,n]
	StyleModerne.libelle(ligne,mode,22,40,200,22,14,Color("e6d6e1"),true)
	var date := StyleModerne.libelle(ligne,_date_relative(str(m.ended_at)),22,62,200,22,13,Color("a8949f"))
	date.mouse_filter = Control.MOUSE_FILTER_STOP
	date.tooltip_text = _date_exacte(str(m.ended_at))
	date.mouse_default_cursor_shape = Control.CURSOR_HELP
	var classe := CatalogueArena.classe(str(moi.get("class_id","")))
	var cle := str(moi.get("class_id",""))
	var rond := Panel.new()
	rond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rond.add_theme_stylebox_override("panel",StyleModerne.boite(StyleModerne.accent(cle),Color(0,0,0,0),30,0))
	ligne.add_child(rond)
	placer(rond,232,19,60,60)
	if classe:
		var tete := TextureRect.new()
		tete.texture = classe.portrait
		tete.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tete.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tete.material = masque_rond()
		tete.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rond.add_child(tete)
		placer(tete,3,3,54,54)
	StyleModerne.libelle(ligne,str(moi.get("name","—")),306,14,250,26,18,Color.WHITE,true)
	StyleModerne.libelle(ligne,classe.nom if classe else "",306,40,250,20,13,StyleModerne.accent(cle),true)
	var tours := int(m.get("turns",0))
	StyleModerne.libelle(ligne,"%d tour%s · %d min" % [tours,"s" if tours > 1 else "",int(m.get("duration_seconds",0))/60],306,60,250,22,13,Color("a8949f"))
	var degats := int(moi.get("damage_dealt",0))
	StyleModerne.libelle(ligne,"Dégâts",562,12,70,26,13,Color("a8949f"),true)
	StyleModerne.libelle(ligne,_milliers(degats),636,10,200,30,20,Color("ffd0a0"),true)
	var piste := Panel.new()
	piste.mouse_filter = Control.MOUSE_FILTER_IGNORE
	piste.add_theme_stylebox_override("panel",StyleModerne.boite(Color(1,1,1,0.08),Color(0,0,0,0),3,0))
	ligne.add_child(piste)
	placer(piste,562,46,240,5)
	if degats > 0:
		var barre := TextureRect.new()
		var gb := GradientTexture2D.new()
		gb.gradient = Gradient.new()
		gb.gradient.set_color(0,Color("ff9a4a"))
		gb.gradient.set_color(1,Color("ffd27a"))
		barre.texture = gb
		barre.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		barre.mouse_filter = Control.MOUSE_FILTER_IGNORE
		piste.add_child(barre)
		placer(barre,0,0,maxf(3.0,240.0*degats/degats_max),5)
	StyleModerne.libelle(ligne,"Soins",562,60,70,26,13,Color("a8949f"),true)
	StyleModerne.libelle(ligne,_milliers(int(moi.get("healing_done",0))),636,60,200,26,16,Color("a8f0a0"),true)
	var equipes := [[],[]]
	for part in m.get("participants",[]):
		equipes[clampi(int(part.get("team",0)),0,1)].append(part)
	for eq in 2:
		var liste: Array = equipes[eq]
		for i in liste.size():
			var part: Dictionary = liste[i]
			var c := CatalogueArena.classe(str(part.get("class_id","")))
			var mini := Panel.new()
			mini.mouse_filter = Control.MOUSE_FILTER_STOP
			mini.tooltip_text = "%s · %s" % [str(part.get("name","")),c.nom if c else ""]
			mini.add_theme_stylebox_override("panel",StyleModerne.boite(StyleModerne.VICTOIRE if eq == 0 else StyleModerne.DEFAITE,Color(0,0,0,0),15,0))
			ligne.add_child(mini)
			placer(mini,1312-22-(liste.size()-i)*34,14+eq*38,30,30)
			if c:
				var tete := TextureRect.new()
				tete.texture = c.portrait
				tete.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tete.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
				tete.material = masque_rond()
				tete.mouse_filter = Control.MOUSE_FILTER_IGNORE
				mini.add_child(tete)
				placer(tete,2,2,26,26)

## Date ISO de l'API en heure locale (unix).
static func _unix_local(iso: String) -> int:
	var unix := Time.get_unix_time_from_datetime_string(iso.substr(0,19))
	return unix + Time.get_time_zone_from_system().get("bias",0)*60

## « il y a 16 h », « il y a 3 jours »… comme LoL.
static func _date_relative(iso: String) -> String:
	var ecart := int(Time.get_unix_time_from_system()) - int(Time.get_unix_time_from_datetime_string(iso.substr(0,19)))
	if ecart < 60:
		return "à l’instant"
	if ecart < 3600:
		return "il y a %d min" % (ecart/60)
	if ecart < 86400:
		return "il y a %d h" % (ecart/3600)
	var jours := ecart/86400
	if jours < 30:
		return "hier" if jours == 1 else "il y a %d jours" % jours
	if jours < 365:
		return "il y a %d mois" % maxi(1,jours/30)
	var ans := jours/365
	return "il y a %d an%s" % [ans,"s" if ans > 1 else ""]

const MOIS := ["janvier","février","mars","avril","mai","juin","juillet","août","septembre","octobre","novembre","décembre"]

## « 24 décembre 2026 · 19:59 » (heure locale).
static func _date_exacte(iso: String) -> String:
	var d := Time.get_datetime_dict_from_unix_time(_unix_local(iso))
	return "%d %s %d · %02d:%02d" % [d.day,MOIS[d.month-1],d.year,d.hour,d.minute]



# --- Amis (v0.6.3) ----------------------------------------------------------------

## « Inviter » dans le menu Amis : invitation directe depuis un salon, sinon
## création d'un salon puis invitation dès son arrivée.
func inviter_ami(compte: String) -> void:
	if not Reseau.connecte():
		notifier("Serveur de jeu indisponible : invitation impossible.",Notifications.Genre.ERREUR)
		return
	if salon.is_empty():
		invitation_en_attente = compte
		lancer("creer")
	else:
		Reseau.envoyer("inviter",{"compte":compte})

## « Rejoindre » sur une invitation : choix du personnage s'il y en a plusieurs.
func rejoindre_invitation(code: String) -> void:
	if not salon.is_empty() or is_instance_valid(combat):
		notifier("Quitte d’abord ton salon.",Notifications.Genre.ERREUR)
		return
	if profils.is_empty():
		afficher("Personnages")
		notifier("Crée un personnage pour rejoindre ton ami.",Notifications.Genre.ERREUR)
		return
	if profils.size() == 1:
		charger_profil(profils[0])
		lancer("rejoindre",code)
		return
	_dans_fenetre(func():
		var n := mini(profils.size(),6)
		var o := fenetre(500,150+n*102+96,"Choisir un personnage","Avec qui rejoins-tu ton ami ?")
		for i in n:
			var f: Dictionary = profils[i]
			var ligne := _ligne_personnage(f,func():
				fermer_fenetre()
				charger_profil(f)
				lancer("rejoindre",code))
			interface.add_child(ligne)
			placer(ligne,o.x+48,o.y+140+i*102,404,92)
		bouton_moderne("Annuler",fermer_fenetre,o.x+115,o.y+150+n*102+18,270,60).name = "Annuler")

# --- Personnages et création façon Dofus 3 (v0.6.4) ---------------------------

## Même limite que l'API (MAX_CHARACTERS) : le compteur l'affiche.
const MAX_PERSONNAGES := 10
const NOMS_ALEATOIRES := ["Ombrelune","Kraskor","Vellia","Brasier","Mordane","Tisseval",
	"Gribouille","Azrok","Sélène","Torvald","Pimprenelle","Zéphyr","Corvina","Bastrok"]
const ZONES := ["Teinte du modèle","Zone 2","Zone 3","Zone 4","Zone 5"]
## Écran de création ouvert : mode « nouveau » ou « couleurs », classe, nom,
## couleurs en cours et couleurs de départ (Réinitialiser), zone éditée.
var creation := {}
var creation_scene: ScenePersonnage
var creation_zones: Array = []
var creation_picker: ColorPicker
static var _masque_rond: Shader

func style_moderne(fond: Color,bord: Color,rayon := 12,epaisseur := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fond
	s.border_color = bord
	s.set_border_width_all(epaisseur)
	s.set_corner_radius_all(rayon)
	s.set_content_margin_all(10)
	return s

func panneau_moderne(x,y,w,h) -> Panel:
	var n := Panel.new()
	interface.add_child(n)
	placer(n,x,y,w,h)
	var s := style_moderne(Color("160b19f0"),Color(1,1,1,0.1),18)
	s.shadow_color = Color(0,0,0,0.45)
	s.shadow_size = 18
	n.add_theme_stylebox_override("panel",s)
	return n

func etiquette(t: String,x,y,w,h,taille: int,couleur := TEXTE) -> Label:
	var l := texte(interface,t,taille,couleur)
	placer(l,x,y,w,h)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_color_override("font_shadow_color",Color(0,0,0,0.75))
	l.add_theme_constant_override("shadow_offset_y",2)
	return l

## Bouton du style des panneaux modernes (genre : principal, secondaire,
## danger ou pointille).
func bouton_moderne(t: String,cb: Callable,x,y,w,h,genre := "secondaire") -> Button:
	var b := bouton(interface,t,cb,w,h)
	placer(b,x,y,w,h)
	StyleModerne.bouton(b,genre)
	return b

## Portrait rond (têtes de classe, liste des personnages).
func masque_rond() -> ShaderMaterial:
	if _masque_rond == null:
		_masque_rond = Shader.new()
		_masque_rond.code = "shader_type canvas_item;\nvoid fragment() {\n\tCOLOR = texture(TEXTURE, UV);\n\tCOLOR.a *= 1.0 - smoothstep(0.47, 0.5, length(UV - vec2(0.5)));\n}\n"
	var m := ShaderMaterial.new()
	m.shader = _masque_rond
	return m

## Couleurs complètes d'une fiche (compte : couleurs de l'API ; local : la
## teinte sert de couleur 1).
static func couleurs_de(f: Dictionary) -> Dictionary:
	var couleurs: Dictionary = f.get("couleurs",{}).duplicate()
	var teinte: Color = f.get("teinte",Color.WHITE) if f.get("teinte") is Color else Color.WHITE
	for i in COULEURS.size():
		if not couleurs.has(COULEURS[i]):
			couleurs[COULEURS[i]] = "#"+teinte.to_html(false).to_upper() if i == 0 else "#FFFFFF"
	return couleurs

func est_selectionne(f: Dictionary) -> bool:
	if Api.actif:
		return f.get("id","") != "" and f.get("id","") == profil.get("id","")
	return f.nom == profil.nom and f.classe == profil.classe

## Mes personnages (v0.6.6, variante 2) : l'îlot du personnage choisi sous le
## projecteur ; à gauche les cartes des personnages (portrait en fond, celle
## choisie plus grande avec ses rôles) ; en bas une barre avec le nom, les
## rôles, les PV, la corbeille, les couleurs, le grimoire et JOUER.
func personnages_page() -> void:
	var c := CatalogueArena.classe(profil.classe)
	var accent := StyleModerne.accent(profil.classe)
	var scene := ScenePersonnage.new()
	scene.name = "Scene"
	interface.add_child(scene)
	placer(scene,340,70,1560,880)
	scene.installer(c,couleurs_de(profil))
	var poussieres := Poussieres.new()
	interface.add_child(poussieres)
	placer(poussieres,1000,170,300,400)
	_degrade(Vector2(0,820),Vector2(1920,260),Color(0.07,0.02,0.04,0.0),Color("0f050a"),true)
	_degrade(Vector2(0,84),Vector2(640,996),Color(0.04,0.016,0.05,0.9),Color(0.04,0.016,0.05,0.0),false)

	var liste_p := StyleModerne.panneau_jeu(interface,28,108,440,904)
	liste_p.name = "ListePersonnages"
	StyleModerne.libelle(liste_p,"Mes personnages",22,20,300,44,30,StyleModerne.TEXTE,true)
	var compteur := "%d / %d" % [profils.size(),MAX_PERSONNAGES] if Api.actif else str(profils.size())
	StyleModerne.libelle(liste_p,compteur,300,26,118,36,15,Color("ffd99a"),true,HORIZONTAL_ALIGNMENT_RIGHT)
	var trait_sep := ColorRect.new()
	trait_sep.color = Color(0.94,0.72,0.35,0.22)
	trait_sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	liste_p.add_child(trait_sep)
	placer(trait_sep,22,72,396,1)
	var defilement := ScrollContainer.new()
	defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	liste_p.add_child(defilement)
	placer(defilement,22,86,400,676)
	var liste := VBoxContainer.new()
	liste.add_theme_constant_override("separation",10)
	liste.custom_minimum_size.x = 396
	defilement.add_child(liste)
	for f in profils:
		liste.add_child(_carte_personnage(f))
	var creer := bouton(liste_p,"",ouvrir_creation,396,72)
	creer.name = "CreerPersonnage"
	placer(creer,22,776,396,72)
	StyleModerne.bouton(creer,"pointille")
	creer.focus_mode = Control.FOCUS_NONE
	var rond := Panel.new()
	rond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rond.add_theme_stylebox_override("panel",StyleModerne.boite(Color("f0b85a"),Color("ffe0a0"),15,1))
	creer.add_child(rond)
	placer(rond,84,21,30,30)
	rond.add_child(IconeVectorielle.creer("plus",Color("2a1206"),Vector2(30,30),3.0))
	StyleModerne.libelle(creer,"Créer un personnage",126,0,240,72,18,Color("ffd28a"),true)
	if Api.actif:
		var libres := maxi(0,MAX_PERSONNAGES-profils.size())
		StyleModerne.libelle(liste_p,"%d emplacement%s libre%s" % [libres,"s" if libres > 1 else "","s" if libres > 1 else ""],
			22,856,396,26,13,Color("a8949f"),false,HORIZONTAL_ALIGNMENT_CENTER)

	_barre_personnage(c,accent)

## Barre du bas de Mes personnages.
func _barre_personnage(c: ClassePersonnage,accent: Color) -> void:
	var barre := StyleModerne.panneau_jeu(interface,500,924,1380,112,18)
	barre.name = "BarrePersonnage"
	var liseret := Panel.new()
	liseret.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s_lis := StyleModerne.boite(accent,Color(0,0,0,0),3,0)
	s_lis.shadow_color = Color(accent,0.6)
	s_lis.shadow_size = 12
	liseret.add_theme_stylebox_override("panel",s_lis)
	barre.add_child(liseret)
	placer(liseret,-1,20,5,72)
	var nom_t: String = profil.nom if profil.nom else c.nom
	var police := police_grasse()
	var nom := StyleModerne.libelle(barre,nom_t,32,12,560,50,40,Color("ffe1a6"),true)
	nom.name = "NomPersonnage"
	nom.add_theme_color_override("font_shadow_color",Color("7a4316"))
	nom.add_theme_constant_override("shadow_offset_y",2)
	var largeur_nom := minf(560.0,police.get_string_size(nom_t,HORIZONTAL_ALIGNMENT_LEFT,-1,40).x)
	StyleModerne.libelle(barre,c.nom.to_upper(),32+largeur_nom+16,26,200,24,13,accent,true)
	var x := 32.0
	for role in c.role.split(" · "):
		var pill := StyleModerne.pastille(barre,role,x,66,Color(1,1,1,0.06))
		x += pill.size.x+8
	var pv := StyleModerne.pastille(barre,"     %s PV" % _milliers(c.pv),x,66,Color(1,0.35,0.47,0.08),
		Color(1,0.47,0.55,0.35),Color("ffd0d8"))
	var coeur := IconeVectorielle.creer("coeur",Color("ff6f8a"),Vector2(14,14))
	pv.add_child(coeur)
	placer(coeur,12,8,14,14)
	var droite := 1380.0-22.0-284.0
	var jouer := BoutonJouer.new("JOUER",true)
	jouer.name = "Jouer"
	jouer.taille_texte = 27
	jouer.pressed.connect(jouer_personnage)
	barre.add_child(jouer)
	placer(jouer,droite,20,284,72)
	var sorts_b := Button.new()
	sorts_b.name = "Sorts"
	sorts_b.pressed.connect(ouvrir_sorts)
	barre.add_child(sorts_b)
	placer(sorts_b,droite-6-64-10,24,64,64)
	StyleModerne.bouton_icone(sorts_b,"Sorts")
	var livre := TextureRect.new()
	livre.texture = preload("res://ui/rang/livre.png")
	livre.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	livre.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	livre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sorts_b.add_child(livre)
	placer(livre,13,13,38,38)
	var couleurs_b := Button.new()
	couleurs_b.name = "Couleurs"
	couleurs_b.pressed.connect(modifier_couleurs)
	barre.add_child(couleurs_b)
	placer(couleurs_b,sorts_b.position.x-10-64,24,64,64)
	StyleModerne.bouton_icone(couleurs_b,"Couleurs")
	var roue := IconeVectorielle.creer("roue",Color.WHITE,Vector2(32,32))
	couleurs_b.add_child(roue)
	placer(roue,16,16,32,32)
	if Api.actif:
		var sep := ColorRect.new()
		sep.color = Color(1,1,1,0.14)
		sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
		barre.add_child(sep)
		placer(sep,couleurs_b.position.x-14,34,1,44)
		var corbeille := Button.new()
		corbeille.name = "Supprimer"
		corbeille.pressed.connect(confirmer.bind("Supprimer %s ?\nCette action est définitive." % profil.nom,supprimer_personnage,
			"Supprimer","Suppression…","Annuler","danger"))
		barre.add_child(corbeille)
		placer(corbeille,couleurs_b.position.x-28-64,24,64,64)
		StyleModerne.bouton_icone(corbeille,"Supprimer",true)
		corbeille.add_child(IconeVectorielle.creer("corbeille",Color("ff9d9d"),Vector2(26,26)))
		corbeille.get_child(corbeille.get_child_count()-1).position = Vector2(19,19)

## Carte d'un personnage : portrait en fond qui se fond dans la carte, nom,
## classe ; la carte choisie est plus grande, liserete d'or et montre ses rôles.
func _carte_personnage(f: Dictionary) -> Button:
	var c := CatalogueArena.classe(f.classe)
	var accent := StyleModerne.accent(f.classe)
	var actif := est_selectionne(f)
	var h := 124 if actif else 88
	var b := Button.new()
	b.name = "Carte_"+str(f.nom)
	b.custom_minimum_size = Vector2(396,h)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = "%s · %s" % [f.nom,c.nom]
	var bord := Color("f0b85a") if actif else Color(1,1,1,0.08)
	var normal := StyleModerne.boite(Color("1c0b20"),bord,14,1)
	if actif:
		normal.shadow_color = Color(accent,0.33)
		normal.shadow_size = 16
	var survol := normal.duplicate() as StyleBoxFlat
	survol.border_color = Color("f0b85a") if actif else Color(1,0.84,0.55,0.45)
	for etat in ["normal","focus","disabled"]:
		b.add_theme_stylebox_override(etat,normal)
	b.add_theme_stylebox_override("hover",survol)
	b.add_theme_stylebox_override("pressed",survol)
	b.pressed.connect(selectionner_profil.bind(f))
	var masque := Panel.new()
	masque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	masque.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	masque.add_theme_stylebox_override("panel",StyleModerne.boite(Color.WHITE,Color(0,0,0,0),13,0))
	b.add_child(masque)
	placer(masque,1,1,394,h-2)
	var portrait := TextureRect.new()
	portrait.name = "Portrait"
	portrait.texture = _recadrer(c.portrait_selection if c.portrait_selection else c.portrait,150.0/(h-2),0.18)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_SCALE
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.modulate = Color(1,1,1,1.0 if actif else 0.75)
	masque.add_child(portrait)
	placer(portrait,0,0,150,h-2)
	var fondu := TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.set_color(0,Color(0.11,0.043,0.125,0.0))
	g.gradient.add_point(0.7,Color(0.11,0.043,0.125,0.75))
	g.gradient.set_color(g.gradient.get_point_count()-1,Color("1c0b20"))
	fondu.texture = g
	fondu.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fondu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	masque.add_child(fondu)
	placer(fondu,0,0,151,h-2)
	if actif:
		var teinte := TextureRect.new()
		var gt := GradientTexture2D.new()
		gt.gradient = Gradient.new()
		gt.gradient.set_color(0,Color(accent,0.19))
		gt.gradient.set_color(1,Color(accent,0.0))
		teinte.texture = gt
		teinte.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		teinte.mouse_filter = Control.MOUSE_FILTER_IGNORE
		masque.add_child(teinte)
		placer(teinte,0,0,280,h-2)
	var y0 := 18.0 if actif else 16.0
	var nom := StyleModerne.libelle(b,str(f.nom),132,y0,250,30,22,Color.WHITE,true)
	nom.add_theme_color_override("font_shadow_color",Color(0,0,0,0.6))
	nom.add_theme_constant_override("shadow_offset_y",2)
	var losange := Panel.new()
	losange.mouse_filter = Control.MOUSE_FILTER_IGNORE
	losange.add_theme_stylebox_override("panel",StyleModerne.boite(accent,Color(0,0,0,0),0,0))
	b.add_child(losange)
	placer(losange,134,y0+40,8,8)
	losange.pivot_offset = Vector2(4,4)
	losange.rotation_degrees = 45
	StyleModerne.libelle(b," ".join(c.nom.to_upper().split("")).replace("   ","  "),150,y0+33,240,22,11,accent,true)
	if actif:
		var x := 132.0
		var roles := c.role.split(" · ")
		for i in mini(2,roles.size()):
			var pill := StyleModerne.pastille(b,roles[i],x,y0+62,Color(1,1,1,0.08),Color(1,1,1,0.14),Color("f1dfe9"),13)
			x += pill.size.x+6
	b.mouse_entered.connect(func(): b.modulate = Color(1.13,1.13,1.13))
	b.mouse_exited.connect(func(): b.modulate = Color.WHITE)
	return b

## Partie d'une image au rapport largeur/hauteur voulu, centrée en largeur et
## autour de centre_y (fraction de la hauteur) : portraits en bandeau.
static func _recadrer(tex: Texture2D,rapport: float,centre_y: float) -> Texture2D:
	if tex == null:
		return null
	var w := float(tex.get_width())
	var h := float(tex.get_height())
	var rw := w
	var rh := w/rapport
	if rh > h:
		rh = h
		rw = h*rapport
	var top := clampf(centre_y*h-rh/2.0,0.0,h-rh)
	var a := AtlasTexture.new()
	a.atlas = tex
	a.region = Rect2((w-rw)/2.0,top,rw,rh)
	return a

## Dégradé rectangulaire (vertical ou horizontal) sous l'interface.
func _degrade(pos: Vector2,taille: Vector2,depart: Color,arrivee: Color,vertical: bool) -> TextureRect:
	var r := TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.set_color(0,depart)
	g.gradient.set_color(1,arrivee)
	g.fill_from = Vector2.ZERO
	g.fill_to = Vector2(0,1) if vertical else Vector2(1,0)
	r.texture = g
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interface.add_child(r)
	placer(r,pos.x,pos.y,taille.x,taille.y)
	return r

## 11000 → « 11 000 ».
static func _milliers(n: int) -> String:
	var t := str(absi(n))
	var sortie := ""
	while t.length() > 3:
		sortie = " "+t.substr(t.length()-3)+sortie
		t = t.substr(0,t.length()-3)
	return ("-" if n < 0 else "")+t+sortie

## Ligne de la liste des personnages ; cb remplace la sélection (fenêtre
## « Choisir un personnage » d'une invitation).
func _ligne_personnage(f: Dictionary,cb := Callable()) -> Button:
	var c := CatalogueArena.classe(f.classe)
	var actif := est_selectionne(f)
	var b := Button.new()
	b.custom_minimum_size = Vector2(404,92)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = "%s · %s" % [f.nom,c.nom]
	var fond := style_moderne(Color(0.94,0.72,0.35,0.14) if actif else Color(1,1,1,0.03),Color("f0b85a") if actif else Color(1,1,1,0.06),14,2)
	b.add_theme_stylebox_override("normal",fond)
	b.add_theme_stylebox_override("focus",style_moderne(Color(0,0,0,0),OR,14,2))
	var survol := fond.duplicate() as StyleBoxFlat
	survol.bg_color = Color(1,1,1,0.08) if not actif else fond.bg_color
	b.add_theme_stylebox_override("hover",survol)
	b.add_theme_stylebox_override("pressed",survol)
	b.pressed.connect(cb if cb.is_valid() else selectionner_profil.bind(f))
	var portrait := TextureRect.new()
	portrait.texture = c.portrait
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(portrait)
	placer(portrait,12,8,76,76)
	var nom := Label.new()
	nom.text = f.nom
	nom.add_theme_font_size_override("font_size",24)
	nom.add_theme_color_override("font_color",TEXTE)
	nom.clip_text = true
	nom.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(nom)
	placer(nom,104,12,286,36)
	var classe_l := Label.new()
	classe_l.text = c.nom
	classe_l.add_theme_font_size_override("font_size",18)
	classe_l.add_theme_color_override("font_color",Color("f0b85a"))
	classe_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(classe_l)
	placer(classe_l,104,48,286,28)
	return b

func selectionner_profil(f: Dictionary) -> void:
	if Api.actif:
		profil = f.duplicate(true)
		Api.selectionner_personnage(profil.id)
	else:
		charger_profil(f)
	afficher("Personnages",true)

func jouer_personnage() -> void:
	if not Api.actif:
		sauver_profil()
	afficher("Accueil")

func ouvrir_sorts() -> void:
	if not Api.actif:
		sauver_profil()
	afficher("Sorts")

func ouvrir_creation() -> void:
	if Api.actif and profils.size() >= MAX_PERSONNAGES:
		notifier("Tu as atteint la limite de %d personnages." % MAX_PERSONNAGES,Notifications.Genre.ERREUR)
		return
	preparer_creation("nouveau")
	afficher("Création")

func modifier_couleurs() -> void:
	preparer_creation("couleurs")
	afficher("Création")

func preparer_creation(mode: String) -> void:
	var classe: String = profil.classe if profil.classe in CatalogueArena.CLASSES else CatalogueArena.CLASSES[0]
	var couleurs: Dictionary = couleurs_de(profil) if mode == "couleurs" else brouillon_personnage(classe).couleurs
	creation = {"mode":mode,"classe":classe,"nom":profil.nom if mode == "couleurs" else "",
		"couleurs":couleurs.duplicate(),"initiales":couleurs.duplicate(),"zone":0,
		"classe_initiale":classe}

## Création (classe, nom ou couleurs changés) ou sorts communs pas encore
## enregistrés : quitter la page demande confirmation (v0.6.5).
func modifications_non_enregistrees() -> bool:
	if onglet == "Création" and not creation.is_empty():
		if creation.couleurs != creation.initiales:
			return true
		if creation.mode == "nouveau":
			return creation.classe != creation.get("classe_initiale",creation.classe) \
				or not str(creation.nom).strip_edges().is_empty()
	if onglet == "Sorts":
		return profil.get("communs",[]) != sorts_initiaux
	return false

func abandonner_modifications() -> void:
	if onglet == "Sorts":
		profil.communs = sorts_initiaux.duplicate()
	creation = {}

func creation_page() -> void:
	var c := CatalogueArena.classe(creation.classe)
	var nouveau: bool = creation.mode == "nouveau"
	if not profils.is_empty():
		_outil_couleur("chevron_g", "Mes personnages", afficher.bind("Personnages"), 40, 108)
	etiquette("Création de personnage" if nouveau else "Couleurs de %s" % creation.nom,110 if not profils.is_empty() else 40,108,830,54,30)

	creation_scene = ScenePersonnage.new()
	interface.add_child(creation_scene)
	placer(creation_scene,500,160,960,740)
	creation_scene.installer(c,creation.couleurs)
	etiquette("↻  Glisser sur le personnage pour le faire tourner",500,168,960,30,16,Color("e2d3de")).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_panneau_couleurs()
	_panneau_classe(c,nouveau)
	if nouveau:
		_tetes_de_classe()

func _outil_couleur(icone: String, aide: String, action: Callable, x: int, y: int) -> void:
	var b := Button.new()
	b.name = aide
	StyleModerne.bouton_icone(b, aide)
	interface.add_child(b)
	placer(b,x,y,48,48)
	var dessin := IconeVectorielle.creer(icone, StyleModerne.OR, Vector2(30,30), 3)
	b.add_child(dessin)
	dessin.position = Vector2(9,9)
	b.pressed.connect(action)

func _panneau_couleurs() -> void:
	panneau_moderne(40,176,440,708)
	StyleModerne.libelle(interface,"COULEURS",62,190,230,48,22,StyleModerne.TEXTE,true)
	_outil_couleur("de", "Couleur aléatoire", _couleur_aleatoire, 348, 190)
	_outil_couleur("restaurer", "Réinitialiser la couleur", _reinitialiser_couleur, 410, 190)
	creation_zones.clear()
	for i in COULEURS.size():
		var b := Button.new()
		interface.add_child(b)
		placer(b,62,254+i*58,396,52)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.pressed.connect(_choisir_zone.bind(i))
		var pastille := ColorRect.new()
		pastille.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(pastille)
		placer(pastille,12,10,32,32)
		var nom := Label.new()
		var zones = preload("res://rang_fx/repere.gd").ZONES.get(creation.classe,ZONES)
		nom.text = "%d · %s" % [i+1,zones[i]]
		nom.add_theme_font_size_override("font_size",18)
		nom.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(nom)
		placer(nom,58,0,220,52)
		nom.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var hexa := Label.new()
		hexa.add_theme_font_size_override("font_size",16)
		hexa.add_theme_color_override("font_color",Color("b9a6b6"))
		hexa.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		hexa.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hexa.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(hexa)
		placer(hexa,270,0,112,52)
		creation_zones.append({"bouton":b,"pastille":pastille,"hexa":hexa})
	creation_picker = ColorPicker.new()
	creation_picker.edit_alpha = false
	creation_picker.picker_shape = ColorPicker.SHAPE_HSV_RECTANGLE
	creation_picker.presets_visible = false
	creation_picker.sliders_visible = false
	creation_picker.sampler_visible = false
	creation_picker.color_modes_visible = false
	creation_picker.can_add_swatches = false
	creation_picker.hex_visible = true
	creation_picker.add_theme_constant_override("sv_width",340)
	creation_picker.add_theme_constant_override("sv_height",220)
	creation_picker.add_theme_constant_override("h_width",30)
	interface.add_child(creation_picker)
	creation_picker.position = Vector2(64,554)
	creation_picker.color_changed.connect(_couleur_modifiee)
	_choisir_zone(creation.zone)

func _choisir_zone(i: int) -> void:
	creation.zone = i
	for j in creation_zones.size():
		var z: Dictionary = creation_zones[j]
		var choisi := j == i
		var s := style_moderne(Color(0.94,0.72,0.35,0.12) if choisi else Color(1,1,1,0.03),Color("f0b85a") if choisi else Color(1,1,1,0.06),12,2)
		for etat in ["normal","hover","pressed","focus"]:
			z.bouton.add_theme_stylebox_override(etat,s)
		var couleur := Color.from_string(str(creation.couleurs[COULEURS[j]]),Color.WHITE)
		z.pastille.color = couleur
		z.hexa.text = str(creation.couleurs[COULEURS[j]])
	creation_picker.color = Color.from_string(str(creation.couleurs[COULEURS[i]]),Color.WHITE)

func _couleur_modifiee(couleur: Color, exacte := "") -> void:
	var i: int = creation.zone
	var hexa := "#"+couleur.to_html(false).to_upper()
	# « #FFFFFF » veut dire « couleur d'origine du modèle » (zones jamais
	# choisies) : un blanc choisi par le joueur est enregistré en #FEFEFE,
	# identique à l'œil (v0.8.3). `exacte` (Réinitialiser) garde la valeur
	# de départ telle quelle.
	if hexa == "#FFFFFF":
		hexa = "#FEFEFE"
	if not exacte.is_empty():
		hexa = exacte.to_upper()
	creation.couleurs[COULEURS[i]] = hexa
	creation_zones[i].pastille.color = couleur
	creation_zones[i].hexa.text = hexa
	if is_instance_valid(creation_scene):
		creation_scene.appliquer_couleurs(creation.couleurs)

func _couleur_aleatoire() -> void:
	var couleur := Color.from_hsv(randf(),randf_range(0.35,1.0),randf_range(0.35,1.0))
	creation_picker.color = couleur
	_couleur_modifiee(couleur)

func _reinitialiser_couleur() -> void:
	var initiale := str(creation.initiales[COULEURS[creation.zone]])
	var couleur := Color.from_string(initiale,Color.WHITE)
	creation_picker.color = couleur
	_couleur_modifiee(couleur,initiale)

func _panneau_classe(c: ClassePersonnage,nouveau: bool) -> void:
	panneau_moderne(1480,176,400,790)
	etiquette(c.nom,1504,190,352,56,40)
	etiquette(c.role,1504,246,352,30,19,Color("f0b85a"))
	etiquette("♥  %s PV" % c.pv,1504,276,352,30,19,Color("e2d3de"))
	etiquette("SORTS DE CLASSE",1504,320,352,28,15,Color("b9a6b6"))
	# Infobulle de sort du Grimoire et du combat au survol de chaque ligne
	# (v0.8.6), calculée sur les caractéristiques de base de la classe.
	var acteur := c.creer_entite(Vector2i.ZERO,0)
	if creation.get("nom",""):
		acteur.nom = creation.nom
	var bulle := preload("res://ui/survol_sort.gd").new()
	bulle.name = "InfobulleSort"
	for i in mini(6,c.sorts.size()):
		var s: Sort = c.sorts[i]
		var y := 354+i*56
		var ligne := Panel.new()
		ligne.name = "SortCreation%d" % i
		ligne.mouse_filter = Control.MOUSE_FILTER_STOP
		var normal := StyleModerne.boite(Color(1,1,1,0.0),Color(1,1,1,0.0),10,0)
		var survol := StyleModerne.boite(Color(1,1,1,0.06),Color(0.94,0.72,0.35,0.45),10)
		ligne.add_theme_stylebox_override("panel",normal)
		ligne.mouse_entered.connect(func(): ligne.add_theme_stylebox_override("panel",survol))
		ligne.mouse_exited.connect(func(): ligne.add_theme_stylebox_override("panel",normal))
		interface.add_child(ligne)
		placer(ligne,1496,y-4,368,54)
		bulle.lier(ligne,s,acteur)
		image_ui(s.icone,1504,y,46,46)
		etiquette(s.nom,1562,y,240,46,19)
		etiquette("%d PA" % s.cout_pa,1800,y,60,46,16,Color("8fd0ff")).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	interface.add_child(bulle)
	etiquette("NOM DU PERSONNAGE",1504,700,352,28,15,Color("b9a6b6"))
	if nouveau:
		nom_edit = entree(interface,"3 à 20 caractères" if Api.actif else "Nom du personnage",creation.nom,288)
		placer(nom_edit,1504,732,288,56)
		nom_edit.max_length = 20 if Api.actif else 24
		nom_edit.text_changed.connect(func(t): creation.nom = t)
		nom_edit.text_submitted.connect(func(_t): valider_creation())
		var de := bouton_moderne("🎲",_nom_aleatoire,1800,732,56,56)
		de.tooltip_text = "Nom au hasard"
		creation_bouton = bouton_moderne("Créer le personnage",valider_creation,1504,868,352,76,"principal")
	else:
		etiquette(creation.nom,1504,732,352,56,26)
		bouton_moderne("Annuler",afficher.bind("Personnages"),1504,868,140,76)
		var sauver := BoutonJouer.new("Enregistrer")
		sauver.taille_texte = 23
		sauver.espacement = 0.0
		sauver.pressed.connect(valider_creation)
		interface.add_child(sauver)
		placer(sauver,1656,868,200,76)
		creation_bouton = sauver

func _nom_aleatoire() -> void:
	creation.nom = NOMS_ALEATOIRES.pick_random()
	if is_instance_valid(nom_edit):
		nom_edit.text = creation.nom

func _tetes_de_classe() -> void:
	var ids := CatalogueArena.CLASSES
	# Dix têtes et plus : le pas se resserre pour rester entre les deux panneaux.
	var pas := mini(118,(1000-48-96)/maxi(1,ids.size()-1))
	var largeur := (ids.size()-1)*pas+96+48
	var x0 := 980-largeur/2
	panneau_moderne(x0,902,largeur,116)
	for i in ids.size():
		var c := CatalogueArena.classe(ids[i])
		var choisi: bool = ids[i] == creation.classe
		var t := 76 if choisi else 64
		var x := x0+24+i*pas+(96-t)/2
		var y := 912+(76-t)/2
		var anneau := Panel.new()
		interface.add_child(anneau)
		placer(anneau,x-4,y-4,t+8,t+8)
		var bord := style_moderne(Color("160b19"),Color("f0b85a") if choisi else Color(1,1,1,0.25),(t+8)/2,4 if choisi else 2)
		if choisi:
			bord.shadow_color = Color(0.94,0.72,0.35,0.5)
			bord.shadow_size = 14
		anneau.add_theme_stylebox_override("panel",bord)
		anneau.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tete := image_ui(c.portrait,x,y,t,t)
		tete.stretch_mode = TextureRect.STRETCH_SCALE
		tete.material = masque_rond()
		var nom := etiquette(c.nom,x0+24+i*pas-12,992,120,24,16,Color("f0b85a") if choisi else Color("e2d3de"))
		nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var b := bouton(interface,"",_choisir_classe.bind(ids[i]),96,96)
		placer(b,x0+24+i*pas,906,96,108)
		b.flat = true
		b.tooltip_text = "%s · %s" % [c.nom,c.role]
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _choisir_classe(id: String) -> void:
	if id == creation.classe:
		return
	creation.classe = id
	afficher("Création")

func valider_creation() -> void:
	if IndicateurChargement.en_cours(creation_bouton):
		return
	if creation.mode == "couleurs":
		await _enregistrer_couleurs()
		return
	var nom := str(creation.nom).strip_edges()
	var teinte := Color.from_string(str(creation.couleurs.color_1),Color.WHITE)
	if Api.actif:
		if nom.length() < 3:
			_erreur_nom("Choisis un nom de 3 à 20 caractères.")
			return
		var ancien := profil
		profil = brouillon_personnage(creation.classe)
		profil.nom = nom
		profil.couleurs = creation.couleurs.duplicate()
		profil.teinte = teinte
		# Crée, sélectionne puis revient sur Mes personnages si l'API accepte.
		IndicateurChargement.demarrer(creation_bouton,"Création…")
		await enregistrer_compte()
		IndicateurChargement.arreter(creation_bouton)
		if not profil.get("id",""):
			profil = ancien
		return
	if nom.is_empty():
		_erreur_nom("Choisis un nom.")
		return
	for f in profils:
		if f.nom == nom and f.classe == creation.classe:
			_erreur_nom("Tu as déjà un personnage nommé %s." % nom)
			return
	profil = {"nom":nom,"classe":creation.classe,"communs":CatalogueArena.COMMUNS.slice(0,4),
		"teinte":teinte,"couleurs":creation.couleurs.duplicate()}
	sauver_profil()
	notifier("Personnage créé.",Notifications.Genre.SUCCES)
	afficher("Personnages",true)

func _enregistrer_couleurs() -> void:
	var couleurs: Dictionary = creation.couleurs.duplicate()
	if Api.actif:
		IndicateurChargement.demarrer(creation_bouton,"Sauvegarde…")
		var r: Dictionary = await Api.modifier_personnage(profil.id,{"colors":couleurs})
		IndicateurChargement.arreter(creation_bouton)
		if not r.ok:
			notifier(Api.message(r),Notifications.Genre.ERREUR)
			return
		_remplacer_profil(r.data)
	else:
		profil.couleurs = couleurs
		profil.teinte = Color.from_string(str(couleurs.color_1),Color.WHITE)
		sauver_profil()
	notifier("Couleurs enregistrées.",Notifications.Genre.SUCCES)
	afficher("Personnages",true)
