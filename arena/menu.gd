extends Control
const OR = Color("#eac18a")
const FOND = Color("#251a30")
const CUIVRE = Color("#a56b43")
const TEXTE = Color("#f7e4d7")
const SAUVEGARDE := "user://personnages.json"
var interface: Control
var page: VBoxContainer
var statut_label: Label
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
	if not force and nom != onglet and modifications_non_enregistrees():
		confirmer("Quitter sans enregistrer ?\nTes modifications seront perdues.",func():
			abandonner_modifications()
			afficher(nom,true),"Quitter","","Rester","danger")
		return
	if nom == "Sorts" and onglet != "Sorts":
		sorts_initiaux = profil.get("communs",[]).duplicate()
	fenetre_ouverte = null
	if Api.actif and not Api.connecte() and nom not in ["Connexion","Paramètres","Salon"]:
		nom = "Connexion"
	if nom == "Historique" and onglet != nom:
		hist_cache = false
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
	if nom!="Paramètres":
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
		"Paramètres": options_page()
		"Salon": salle()
		"Connexion": connexion_page()
		"Historique": historique_page()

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
	image_ui(preload("res://ui/rang/logo.png"),40,8,130,68).name = "Logo"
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
	statut_label = etiquette("",36,1042,1850,30,15,Color("cdbcc9"))
	_actualiser_statut()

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

## Accueil (v0.6.5, option A) : personnage sur son podium à gauche, sous un
## faisceau de lumière ; à droite, le panneau « Jouer ».
func accueil() -> void:
	var c := CatalogueArena.classe(profil.classe)
	var faisceau := Control.new()
	faisceau.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interface.add_child(faisceau)
	placer(faisceau,250,84,620,760)
	faisceau.draw.connect(func():
		var w := faisceau.size.x
		var h := faisceau.size.y
		faisceau.draw_polygon(PackedVector2Array([Vector2(w*0.4,0),Vector2(w*0.6,0),Vector2(w,h),Vector2(0,h)]),
			PackedColorArray([Color(1,0.93,0.75,0.30),Color(1,0.93,0.75,0.30),Color(1,0.82,0.59,0.0),Color(1,0.82,0.59,0.0)])))
	var halo := TextureRect.new()
	var lueur := GradientTexture2D.new()
	lueur.fill = GradientTexture2D.FILL_RADIAL
	lueur.fill_from = Vector2(0.5,0.5)
	lueur.fill_to = Vector2(0.5,0.0)
	lueur.gradient = Gradient.new()
	lueur.gradient.set_color(0,Color(1,0.75,0.39,0.45))
	lueur.gradient.set_color(1,Color(1,0.67,0.35,0.0))
	lueur.gradient.add_point(0.5,Color(1,0.67,0.35,0.12))
	halo.texture = lueur
	halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interface.add_child(halo)
	placer(halo,230,700,660,220)
	var socle := preload("res://ui/rang/podium.gd").new()
	interface.add_child(socle)
	# Même cadrage que l'ancien accueil, réduit à 90 % pour laisser la place au
	# nom sous le socle.
	placer(socle,101,81,918,821)
	if not socle.installer(c):
		var image := image_ui(c.illustration,215,110,689,657)
		image.name = "Illustration"

	var nom := etiquette(profil.nom if profil.nom else c.nom,280,920,330,44,34)
	nom.add_theme_font_override("font",police_grasse())
	etiquette(c.nom if profil.nom else "Personnage à créer",280,964,330,26,17,Color("f0b85a")).add_theme_font_override("font",police_grasse())
	var fiche_b := bouton_moderne("",fiche_complete,612,928,52,52)
	fiche_b.name = "Caracteristiques"
	fiche_b.tooltip_text = "Caractéristiques"
	_icone_trait(fiche_b,"stats")
	var changer := bouton_moderne("Changer de personnage",afficher.bind("Personnages"),676,928,224,52)
	changer.name = "ChangerPersonnage"
	changer.add_theme_font_override("font",police_grasse())
	changer.add_theme_font_size_override("font_size",16)

	var panneau := Panel.new()
	panneau.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interface.add_child(panneau)
	var hauteur := 34+20+16+140+16+112+34+(16+1+16+72)
	placer(panneau,990,270,720,hauteur)
	var cadre := style_moderne(Color(0.2,0.07,0.19,0.86),Color(0.94,0.72,0.35,0.5),24)
	cadre.shadow_color = Color(0.94,0.63,0.31,0.18)
	cadre.shadow_size = 40
	panneau.add_theme_stylebox_override("panel",cadre)
	var ligne := TextureRect.new()
	var eclat := GradientTexture2D.new()
	eclat.gradient = Gradient.new()
	eclat.gradient.set_color(0,Color(1,0.84,0.55,0))
	eclat.gradient.add_point(0.5,Color(1,0.88,0.63,0.95))
	eclat.gradient.set_color(eclat.gradient.get_point_count()-1,Color(1,0.84,0.55,0))
	ligne.texture = eclat
	ligne.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ligne.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panneau.add_child(ligne)
	placer(ligne,40,0,640,2)
	etiquette("JOUER",1024,300,300,22,15,Color("f0c27a")).add_theme_font_override("font",police_grasse())
	var y := 338
	_choix_accueil("Salon entre amis","Crée un salon ou rejoins celui d’un ami · 1v1 à 5v5","amis",
		afficher.bind("Salons"),1024,y,652,140,true).name = "SalonAmis"
	y += 156
	_choix_accueil("Entraînement contre l’IA","Choisis la classe de ton adversaire","ia",
		choisir_adversaire,1024,y,652,112).name = "Entrainement"
	y += 128
	var separation := TextureRect.new()
	var dore := GradientTexture2D.new()
	dore.gradient = Gradient.new()
	dore.gradient.set_color(0,Color(0.94,0.72,0.35,0))
	dore.gradient.add_point(0.5,Color(0.94,0.72,0.35,0.35))
	dore.gradient.set_color(dore.gradient.get_point_count()-1,Color(0.94,0.72,0.35,0))
	separation.texture = dore
	separation.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	separation.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interface.add_child(separation)
	placer(separation,1024,y,652,1)
	y += 17
	var largeur := 320 if Api.actif else 652
	_choix_accueil("Préparer mes sorts","","livre",afficher.bind("Sorts"),1024,y,largeur,72).name = "PreparerSorts"
	if Api.actif:
		_choix_accueil("Historique","","historique",afficher.bind("Historique"),1356,y,320,72).name = "Historique"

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
	if Api.actif:
		compte = "Compte déconnecté"
		if Api.connecte():
			compte = Api.nom_public() + " · Compte connecté"
		elif Api.etat == Api.Etat.CONNEXION:
			compte = "Connexion au compte…"
	var jeu := "Hors partie"
	match Reseau.etat:
		Reseau.Connexion.CONNECTE: jeu = "connecté"
		Reseau.Connexion.CONNEXION: jeu = "connexion…"
		Reseau.Connexion.RECONNEXION:
			jeu = "reprise…" if Reseau.reprise_initiale else "reconnexion… (tentative %d)" % maxi(1,Reseau.tentative)
	statut_label.text = compte + "    |    Serveur de jeu · " + jeu
	if statut:
		statut_label.text += "    |    " + statut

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
var chat_label:Label

func art(id,x,y,w,h):
	return image_ui(load("res://ui/rang/art/"+id+".webp"),x,y,w,h)

func gauche(t,x,y,w,h,taille,c:=TEXTE) -> Label:
	var l := titre(t,x,y,w,h,taille,c)
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	l.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	return l

func sorts_page():
	var fiche := CatalogueArena.classe(profil.classe)
	plaque(380,114,1160,111)
	image_ui(fiche.portrait,393,120,98,98)
	titre("Grimoire du "+fiche.nom,490,118,940,102,58,OR)
	Fiole.ornement(interface,1420,114,108)
	var acteur := fiche.creer_entite(Vector2i.ZERO,0)
	var bulle := preload("res://ui/survol_sort.gd").new()
	interface.add_child(bulle)
	for col in 2:
		var x := 85+col*880
		plaque(x,228,870,578,true)
		gauche("Sorts de classe   ·   6" if col==0 else "Sorts communs   ·   %d / 4"%profil.communs.size(),x+70,243,690,66,34,OR)
		for i in 6:
			var s:Sort=fiche.sorts[i] if col==0 else CatalogueArena.sort_id(CatalogueArena.COMMUNS[i])
			var y := 313+i*76
			var b := bouton(interface,"",equip.bind(s.identifiant),792,73)
			b.position=Vector2(x+39,y)
			b.flat=true
			b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if col else Control.CURSOR_HELP
			var effets := PackedStringArray()
			for e in s.effets:
				effets.append(str(e.infos_infobulle(acteur).get("texte","")).replace("\n"," · "))
			var desc := " · ".join(effets)
			bulle.lier(b,s,acteur)
			image_ui(s.icone,x+51,y+4,64,64)
			gauche(s.nom,x+130,y,415,39,28)
			gauche(desc,x+130,y+36,414,32,19)
			titre("%d PA"%s.cout_pa,x+549,y,83,70,23,OR)
			titre("%d–%d PO"%[s.portee_min,s.portee_max]+(" +" if s.portee_flexible else ""),x+630,y,134,70,21,OR)
			if col:
				var case := plaque(x+769,y+13,46,46)
				case.mouse_filter=Control.MOUSE_FILTER_IGNORE
				if s.identifiant in profil.communs:
					case.add_theme_stylebox_override("panel",style(Color("8e2485")))
					titre("✓",x+769,y+10,46,48,29).remove_theme_font_override("font")
	plaque(87,829,1747,170,true)
	gauche("Sorts\néquipés",157,854,180,112,30,OR)
	var liste := fiche.sorts.duplicate()
	for id in profil.communs:
		liste.append(CatalogueArena.sort_id(id))
	for i in 10:
		var x := 330+i*99
		var slot := plaque(x,860,78,78)
		if i<liste.size():
			slot.mouse_filter = Control.MOUSE_FILTER_STOP
			bulle.lier(slot,liste[i],acteur)
			image_ui(liste[i].icone,x+2,862,74,74)
		titre(OS.get_keycode_string(Preferences.options.touches[i]),x,940,78,35,22,OR)
	sorts_bouton = action("Enregistrer",valider_sorts,1360,868,401,94,true)
	sorts_bouton.disabled = profil.communs.size()!=4

func equip(id:String):
	if id not in CatalogueArena.COMMUNS:
		return
	if id in profil.communs:
		profil.communs.erase(id)
	elif profil.communs.size()<4:
		profil.communs.append(id)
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

func guichet():
	art("guichet",0,108,1920,805)
	code_edit=entree(interface,"A B C D E F","",441)
	placer(code_edit,1121,665,447,76)
	code_edit.add_theme_font_size_override("font_size",32)
	code_edit.alignment=HORIZONTAL_ALIGNMENT_CENTER
	code_edit.max_length=6
	code_edit.text_submitted.connect(func(t): lancer("rejoindre",t))
	code_edit.text_changed.connect(func(t):
		var majuscules: String = t.to_upper()
		if majuscules != t:
			var curseur := code_edit.caret_column
			code_edit.text = majuscules
			code_edit.caret_column = curseur)
	action("Créer",lancer.bind("creer"),383,758,397,101,true)
	action("Rejoindre",func(): lancer("rejoindre",code_edit.text),1140,758,405,101,true)
	action("Entraînement contre l’IA",choisir_adversaire,621,916,680,94,false,"ia")
	action("Paramètres réseau",func(): tab_options=3; afficher("Paramètres"),1500,934,351,68)

func salle():
	plaque(504,115,912,109)
	titre("Salon privé    ·    "+salon.code,526,123,620,92,44,OR)
	action("Copier le code",func(): DisplayServer.clipboard_set(salon.code); notifier("Code copié.",Notifications.Genre.SUCCES),1145,133,250,72)
	var prets := true
	var comptes := [0,0]
	for eq in 2:
		var x := 104+eq*870
		var couleur := Color("90cdff") if eq==0 else Color("ff9caa")
		plaque(x,245,844,479,true)
		Fiole.ornement(interface,x+58,228,94,Color("328be6") if eq==0 else Color("ee3658"))
		for id in salon.membres:
			var f:Dictionary=salon.membres[id]
			if f.equipe!=eq:
				continue
			var c := CatalogueArena.classe(f.classe)
			var y:int=328+comptes[eq]*72
			var present:bool = f.get("connecte",true)
			var disponible:bool = f.get("etape","salon")=="salon"
			plaque(x+45,y,755,65)
			var portrait := image_ui(c.portrait,x+54,y+2,62,61)
			if not present:
				portrait.modulate = Color(0.55,0.45,0.6)
			gauche(("★  " if id==salon.hote else "")+f.nom,x+130,y,267,65,26,OR if id==Reseau.identite else TEXTE)
			gauche(c.nom,x+408,y,190,65,23,couleur)
			if not present:
				titre("Déconnecté",x+590,y,205,65,24,Color("e58fa6"))
			elif not disponible:
				titre("Résultats",x+590,y,205,65,24,Color("c9a6d6"))
			else:
				titre("Prêt" if f.pret else "En attente",x+590,y,205,65,24,Color("afe18b") if f.pret else OR)
			prets=prets and f.pret and present and disponible
			comptes[eq]+=1
		gauche(("Équipe azur" if eq==0 else "Équipe carmin")+"    ·    %d / 5"%comptes[eq],x+175,259,550,60,37,couleur)
		for i in range(comptes[eq],5):
			gauche("+     Place libre",x+72,330+i*72,650,60,24,Color("b89caa"))
	plaque(104,739,844,270,true)
	chat_label=gauche("",158,767,747,125,21)
	chat_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	chat_label.max_lines_visible=4
	maj_chat()
	var msg := entree(interface,"Message…",discussion,563)
	placer(msg,152,904,563,62)
	msg.max_length=160
	msg.text_changed.connect(func(t): discussion=t)
	var envoi := func():
		Reseau.envoyer("chat",{"message":msg.text})
		msg.clear()
		discussion=""
	msg.text_submitted.connect(func(_t): envoi.call())
	action("Envoyer",envoi,728,902,172,66)
	action("Changer d’équipe",func(): Reseau.envoyer("equipe"),984,752,405,78)
	var pret:bool=salon.membres.get(Reseau.identite,{}).get("pret",false)
	action("Annuler prêt" if pret else "Je suis prêt",func(): Reseau.envoyer("pret"),1402,752,406,78,not pret)
	if salon.hote==Reseau.identite:
		var lancement := action("Lancer le combat",func():
			ouvrir_chargement("Lancement du combat…")
			Reseau.envoyer("demarrer"),984,844,824,92,true)
		lancement.disabled=not prets or comptes[0]!=comptes[1]
		lancement.tooltip_text="Les équipes doivent être équilibrées, tous les joueurs connectés et prêts."
	else:
		titre("En attente de l’hôte",990,847,810,89,29,OR)
	action("Quitter le salon",func(): Reseau.envoyer("quitter"),1180,945,438,69)

func maj_chat():
	var lignes := PackedStringArray()
	for m in messages.slice(maxi(0,messages.size()-4)):
		for i in range(0,m.length(),58):
			lignes.append(m.substr(i,58))
	chat_label.text="\n".join(lignes.slice(maxi(0,lignes.size()-4)))

func option_page(i):
	tab_options=i
	afficher("Paramètres")

func options_page():
	reseau_edits.clear()
	if brouillon.is_empty():
		brouillon=Preferences.options.duplicate(true)
		brouillon.port=port
	plaque(170,165,1580,827,true)
	titre("Paramètres",530,174,860,85,58,OR)
	var c := CatalogueArena.classe(profil.classe)
	image_ui(c.illustration if c.illustration else c.portrait,204,296,380,527)
	titre(c.nom,229,817,334,57,34,OR)
	for i in 4:
		action(["Audio","Graphismes","Commandes","Général"][i],option_page.bind(i),585+i*272,279,265,76,tab_options==i)
	match tab_options:
		0:
			for i in 5:
				var y := 392+i*73
				gauche(["Général","Musique","Ambiances","Effets","Interface"][i],610,y,277,59,32)
				var s := HSlider.new()
				interface.add_child(s)
				s.value=brouillon.volumes[i]
				placer(s,890,y,580,59)
				for k in ["slider","grabber_area","grabber_area_highlight"]:
					var f := style(Color("320f31") if k=="slider" else Color("c32db3"),11)
					f.set_content_margin_all(10)
					f.border_color=OR
					s.add_theme_stylebox_override(k,f)
				for k in ["grabber","grabber_highlight"]:
					s.add_theme_icon_override(k,preload("res://ui/rang/art/bouton.webp"))
				var l := titre("%d %%"%s.value,1480,y,151,59,30,OR)
				s.value_changed.connect(func(v): brouillon.volumes[i]=int(v); l.text="%d %%"%v; Preferences.volume(brouillon))
			interrupteur("Couper le son","muet",760)
		1:
			choix("Résolution en fenêtre","resolution",390,["1024 × 576","1280 × 720","1600 × 900","1920 × 1080","2560 × 1440"])
			interrupteur("Plein écran","plein",474)
			interrupteur("Synchronisation verticale","vsync",558)
			choix("Limite de FPS","fps",642,["30","60","90","120","144","Illimitée"],[30,60,90,120,144,0])
			choix("Qualité · Anticrénelage","qualite",726,["Faible · Désactivé","Moyenne · 2×","Élevée · 4×"])
		2:
			for i in 14:
				var x := 604+(i/7)*539
				var y := 375+(i%7)*65
				var nom:String= "Sort %d"%(i+1) if i<10 else ["Fin de tour","Annuler","Caractéristiques","Grimoire"][i-10]
				gauche(nom,x,y,284,60,26)
				var b := action(OS.get_keycode_string(brouillon.touches[i]),func(): touche=i; notifier("Appuie sur une touche. Les doublons seront échangés."),x+285,y,200,59)
				b.focus_mode=Control.FOCUS_NONE
		3:
			gauche("Langue",610,385,385,56,30)
			titre("Français",1100,385,465,56,29,OR)
			for i in 2:
				var k := "adresse" if i==0 else "port"
				gauche("Adresse serveur" if i==0 else "Port",610,464+85*i,404,58,30)
				var e := entree(interface,"",str(brouillon[k]),487)
				placer(e,1100,464+85*i,487,68)
				e.text_changed.connect(func(t): brouillon[k]=t)
				reseau_edits[k] = e
			gauche("Adresse API",610,634,404,58,30)
			var api_edit := entree(interface,"",str(brouillon.get("api",Api.url)),487)
			placer(api_edit,1100,634,487,68)
			api_edit.text_changed.connect(func(t): brouillon.api=t)
			if Api.connecte():
				gauche("Compte : "+Api.nom_public(),610,724,480,60,26,OR)
				# Les lambdas capturent les variables à leur création : le bouton
				# est relié après coup pour pouvoir l'afficher en chargement.
				var sortie := action("Se déconnecter",func(): pass,1100,724,240,66)
				sortie.pressed.connect(func():
					IndicateurChargement.demarrer(sortie,"Déconnexion…")
					await Api.deconnexion()
					notifier("Compte déconnecté."))
			var test_b := action("Tester le serveur",func(): pass,1350,724,240,66)
			test_b.pressed.connect(func(): tester_reseau(test_b))
	action("Réinitialiser",func(): brouillon=Preferences.DEFAUT.duplicate(true); Preferences.volume(brouillon); option_page(tab_options),606,862,465,85)
	action("Appliquer",appliquer_options,1108,862,493,85,true)
	Fiole.ornement(interface,145,894,124)
	Fiole.ornement(interface,1654,894,124)

func interrupteur(nom,cle,y):
	gauche(nom,610,y,735,65,30)
	var b := CheckButton.new()
	interface.add_child(b)
	b.button_pressed=brouillon[cle]
	b.text="Oui" if b.button_pressed else "Non"
	placer(b,1430,y,161,63)
	b.toggled.connect(func(v): b.text="Oui" if v else "Non"; brouillon[cle]=v; Preferences.volume(brouillon))

func choix(nom,cle,y,items,valeurs=[]):
	gauche(nom,610,y,475,65,30)
	var b := OptionButton.new()
	interface.add_child(b)
	for item in items:
		b.add_item(item)
	placer(b,1100,y,487,67)
	b.select(brouillon[cle] if valeurs.is_empty() else valeurs.find(brouillon[cle]))
	b.item_selected.connect(func(i): brouillon[cle]=i if valeurs.is_empty() else valeurs[i])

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
	var limite := Time.get_ticks_msec()+3500
	while test.get_connection_status()==MultiplayerPeer.CONNECTION_CONNECTING and Time.get_ticks_msec()<limite:
		test.poll()
		await get_tree().create_timer(0.08).timeout
	IndicateurChargement.arreter(b)
	if onglet=="Paramètres":
		if test.get_connection_status()==MultiplayerPeer.CONNECTION_CONNECTED:
			notifier("Serveur ENet joignable.",Notifications.Genre.SUCCES)
		else:
			notifier("Aucune réponse du serveur.",Notifications.Genre.ERREUR)
	test.close()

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

func _input(e):
	if Reseau.serveur or not e is InputEventKey or not e.pressed or e.echo or is_instance_valid(combat):
		return
	if touche>=0:
		var autre:int=brouillon.touches.find(e.keycode)
		if autre>=0:
			brouillon.touches[autre]=brouillon.touches[touche]
		brouillon.touches[touche]=e.keycode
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
			ouvrir_chargement("Chargement des personnages…")
		if amis_panneau:
			amis_panneau.rafraichir()
		await charger_personnages()
		if not _attente_reprise:
			fermer_chargement()
		# Une réponse HTTP peut arriver après le salon ou la scène de combat.
		if revision != _revision_compte or is_instance_valid(combat) or not salon.is_empty():
			return
		if onglet == "Connexion":
			afficher("Accueil",true)
		else:
			_actualiser_statut()
	elif Api.etat == Api.Etat.HORS_LIGNE:
		profils.clear()
		profil = brouillon_personnage("flambeur")
		if amis_panneau:
			amis_panneau.vider()
		if salon.is_empty() and not is_instance_valid(combat):
			Reseau.deconnecter_lobby()
			_attente_reprise = false
			fermer_chargement()
			afficher("Connexion",true)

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
func connexion_page() -> void:
	plaque(560,170,800,760,true)
	titre("Connexion",600,215,720,90,62,OR)
	titre("Compte Rang Arena",600,300,720,45,28)
	email_edit = entree(interface,"Adresse email",email_edit.text if is_instance_valid(email_edit) else "",640)
	placer(email_edit,640,370,640,72)
	mdp_edit = entree(interface,"Mot de passe","",640)
	mdp_edit.secret = true
	placer(mdp_edit,640,476,640,72)
	var case := CheckBox.new()
	case.text = "  Se souvenir de moi"
	case.button_pressed = souvenir
	case.toggled.connect(func(v): souvenir = v)
	interface.add_child(case)
	placer(case,640,592,640,56)
	mdp_edit.text_submitted.connect(func(_t): valider_connexion())
	email_edit.text_submitted.connect(func(_t): mdp_edit.grab_focus())
	connexion_bouton = action("Se connecter",valider_connexion,640,664,640,96,true)
	if Api.etat == Api.Etat.CONNEXION:
		IndicateurChargement.demarrer(connexion_bouton,"Connexion…")
	titre("Pas encore de compte ? Crée-le dans l’API : %s/docs" % Api.url,580,786,760,44,21,OR)
	titre("Adresse de l’API modifiable dans Paramètres › Général.",580,828,760,40,21)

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
	ouvrir_chargement("Connexion au compte…")
	var erreur: String = await Api.connexion(email,mdp_edit.text,souvenir)
	if not erreur:
		return
	fermer_chargement()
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

func historique_page() -> void:
	plaque(60,120,640,880,true)
	plaque(730,120,1130,880,true)
	titre("Statistiques",80,150,600,70,46,OR)
	titre("Historique",750,150,1090,70,46,OR)
	if not hist_cache:
		titre("Chargement…",750,480,1090,60,32,OR)
		_charger_historique()
		return
	_bloc_stats(hist_stats,"Compte · "+Api.nom_public(),240)
	if not hist_stats_perso.is_empty():
		_bloc_stats(hist_stats_perso,"Personnage · "+profil.nom,610)
	var matchs: Array = hist_page.get("matches",[])
	if matchs.is_empty():
		titre("Aucune partie enregistrée.",750,480,1090,60,30)
	for i in matchs.size():
		_ligne_match(matchs[i],765,240+i*96)
	var total: int = hist_page.get("total",0)
	if hist_decalage > 0:
		action("‹ Plus récentes",func(): hist_decalage = maxi(0,hist_decalage-7); hist_cache = false; afficher("Historique"),770,915,300,66)
	if hist_decalage+7 < total:
		action("Plus anciennes ›",func(): hist_decalage += 7; hist_cache = false; afficher("Historique"),1520,915,300,66)
	if total:
		titre("%d–%d sur %d" % [hist_decalage+1,mini(total,hist_decalage+7),total],1090,920,400,56,24,OR)

func _charger_historique() -> void:
	var page: Dictionary = await Api.historique(hist_decalage,7)
	var stats: Dictionary = await Api.statistiques()
	var perso: Dictionary = await Api.statistiques(profil.id) if profil.get("id","") else {"ok":false}
	if not page.ok or not stats.ok:
		notifier(Api.message(page if not page.ok else stats),Notifications.Genre.ERREUR)
		return
	hist_page = page.data
	hist_stats = stats.data
	hist_stats_perso = perso.data if perso.ok else {}
	hist_cache = true
	if onglet == "Historique":
		afficher("Historique")

func _bloc_stats(d: Dictionary,intitule: String,y: int) -> void:
	gauche(intitule,100,y,560,50,28,OR)
	var lignes := [["Parties",d.get("games",0)],["Victoires",d.get("wins",0)],["Défaites",d.get("losses",0)],
		["Nuls",d.get("draws",0)],["Victoires (%)",d.get("win_rate",0)],["Dégâts infligés",d.get("damage_dealt",0)],
		["Dégâts subis",d.get("damage_taken",0)],["Soins",d.get("healing_done",0)]]
	for i in lignes.size():
		var x := 100+(i%2)*290
		var ly := y+56+(i/2)*72
		gauche(lignes[i][0],x,ly,270,32,20)
		var valeur: float = float(lignes[i][1])
		gauche(("%.1f %%" % valeur) if i == 4 else str(int(valeur)),x,ly+28,270,40,30,TEXTE)

func _ligne_match(m: Dictionary,x: int,y: int) -> void:
	plaque(x,y,1060,86)
	var moi: Dictionary = {}
	for p in m.participants:
		if p.character_id != null and p.character_id == m.get("own_character_id"):
			moi = p
	var resultat := "Annulé"
	var couleur := Color("c9a6d6")
	if m.status == "completed":
		if m.winner_team == null:
			resultat = "Nul"
		elif not moi.is_empty() and int(m.winner_team) == int(moi.team):
			resultat = "Victoire"
			couleur = Color("afe18b")
		else:
			resultat = "Défaite"
			couleur = Color("e58fa6")
	gauche(_date_locale(str(m.ended_at)),x+20,y+4,190,40,22,OR)
	gauche("Entraînement" if m.mode == "training" else "%dv%d" % [int(m.team_size),int(m.team_size)],x+20,y+42,190,38,22)
	titre(resultat,x+210,y,180,86,32,couleur)
	var nom: String = moi.get("name","—")
	var classe := CatalogueArena.classe(str(moi.get("class_id","")))
	gauche(nom+(" · "+classe.nom if classe else ""),x+400,y+4,360,40,26)
	gauche("%d tours · %d min" % [int(m.turns),int(m.duration_seconds)/60],x+400,y+44,360,36,21,OR)
	gauche("⚔ %d   ✚ %d" % [int(moi.get("damage_dealt",0)),int(moi.get("healing_done",0))],x+780,y,270,86,25)

static func _date_locale(iso: String) -> String:
	var unix := Time.get_unix_time_from_datetime_string(iso.substr(0,19))
	unix += Time.get_time_zone_from_system().get("bias",0)*60
	var d := Time.get_datetime_dict_from_unix_time(unix)
	return "%02d/%02d  %02d:%02d" % [d.day,d.month,d.hour,d.minute]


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

func personnages_page() -> void:
	var c := CatalogueArena.classe(profil.classe)
	var scene := ScenePersonnage.new()
	interface.add_child(scene)
	placer(scene,520,100,1400,820)
	scene.installer(c,couleurs_de(profil))

	panneau_moderne(40,112,460,896)
	etiquette("Mes personnages",70,128,300,56,36)
	var total := "%d / %d" % [profils.size(),MAX_PERSONNAGES] if Api.actif else str(profils.size())
	etiquette(total,350,134,120,46,22,OR).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var defilement := ScrollContainer.new()
	defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	interface.add_child(defilement)
	placer(defilement,60,196,420,712)
	var liste := VBoxContainer.new()
	liste.add_theme_constant_override("separation",10)
	liste.custom_minimum_size.x = 404
	defilement.add_child(liste)
	for f in profils:
		liste.add_child(_ligne_personnage(f))
	bouton_moderne("+   Créer un personnage",ouvrir_creation,60,924,420,68,"pointille")

	etiquette("ÎLOT DU "+c.nom.to_upper(),560,112,800,30,17,c.teinte.lightened(0.5))
	etiquette(profil.nom if profil.nom else c.nom,560,140,900,70,56)
	etiquette("%s   ·   ♥ %s PV" % [c.role,c.pv],560,208,900,36,22,Color("f1dcc8"))
	bouton_moderne("Jouer",jouer_personnage,1600,920,280,78,"principal")
	bouton_moderne("Sorts",ouvrir_sorts,1446,929,140,60)
	bouton_moderne("Couleurs",modifier_couleurs,1286,929,146,60)
	if Api.actif:
		bouton_moderne("Supprimer",confirmer.bind("Supprimer %s ?\nCette action est définitive." % profil.nom,supprimer_personnage,
			"Supprimer","Suppression…","Annuler","danger"),1132,929,140,60,"danger")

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
		bouton_moderne("‹   Mes personnages",afficher.bind("Personnages"),40,108,280,54)
	etiquette("Création de personnage" if nouveau else "Couleurs de %s" % creation.nom,340,108,900,54,30)

	creation_scene = ScenePersonnage.new()
	interface.add_child(creation_scene)
	placer(creation_scene,500,160,960,740)
	creation_scene.installer(c,creation.couleurs)
	etiquette("↻  Glisser sur le personnage pour le faire tourner",500,168,960,30,16,Color("e2d3de")).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_panneau_couleurs()
	_panneau_classe(c,nouveau)
	if nouveau:
		_tetes_de_classe()

func _panneau_couleurs() -> void:
	panneau_moderne(40,176,440,790)
	etiquette("COULEURS",64,190,300,32,16,Color("b9a6b6"))
	creation_zones.clear()
	for i in COULEURS.size():
		var b := Button.new()
		interface.add_child(b)
		placer(b,62,228+i*58,396,52)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.pressed.connect(_choisir_zone.bind(i))
		var pastille := ColorRect.new()
		pastille.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(pastille)
		placer(pastille,12,10,32,32)
		var nom := Label.new()
		nom.text = "%d · %s" % [i+1,ZONES[i]]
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
	creation_picker.position = Vector2(64,528)
	creation_picker.color_changed.connect(_couleur_modifiee)
	bouton_moderne("Aléatoire",_couleur_aleatoire,62,898,190,52)
	bouton_moderne("Réinitialiser",_reinitialiser_couleur,268,898,190,52)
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

func _couleur_modifiee(couleur: Color) -> void:
	var i: int = creation.zone
	var hexa := "#"+couleur.to_html(false).to_upper()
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
	var couleur := Color.from_string(str(creation.initiales[COULEURS[creation.zone]]),Color.WHITE)
	creation_picker.color = couleur
	_couleur_modifiee(couleur)

func _panneau_classe(c: ClassePersonnage,nouveau: bool) -> void:
	panneau_moderne(1480,176,400,790)
	etiquette(c.nom,1504,190,352,56,40)
	etiquette(c.role,1504,246,352,30,19,Color("f0b85a"))
	etiquette("♥  %s PV" % c.pv,1504,276,352,30,19,Color("e2d3de"))
	etiquette("SORTS DE CLASSE",1504,320,352,28,15,Color("b9a6b6"))
	for i in mini(6,c.sorts.size()):
		var s: Sort = c.sorts[i]
		var y := 354+i*56
		image_ui(s.icone,1504,y,46,46)
		etiquette(s.nom,1562,y,240,46,19)
		etiquette("%d PA" % s.cout_pa,1800,y,60,46,16,Color("8fd0ff")).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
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
		creation_bouton = bouton_moderne("Enregistrer",valider_creation,1656,868,200,76,"principal")

func _nom_aleatoire() -> void:
	creation.nom = NOMS_ALEATOIRES.pick_random()
	if is_instance_valid(nom_edit):
		nom_edit.text = creation.nom

func _tetes_de_classe() -> void:
	var ids := CatalogueArena.CLASSES
	var largeur := ids.size()*96+(ids.size()-1)*22+48
	var x0 := 980-largeur/2
	panneau_moderne(x0,902,largeur,116)
	for i in ids.size():
		var c := CatalogueArena.classe(ids[i])
		var choisi: bool = ids[i] == creation.classe
		var t := 76 if choisi else 64
		var x := x0+24+i*118+(96-t)/2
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
		var nom := etiquette(c.nom,x0+24+i*118-12,992,120,24,16,Color("f0b85a") if choisi else Color("e2d3de"))
		nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var b := bouton(interface,"",_choisir_classe.bind(ids[i]),96,96)
		placer(b,x0+24+i*118,906,96,108)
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
		IndicateurChargement.demarrer(creation_bouton,"Enregistrement…")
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
