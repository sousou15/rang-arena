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
var onglet := "Accueil"
var nom_edit: LineEdit
var code_edit: LineEdit
var choix_sorts: Label
var pending := ""
var pending_data := {}
var bandeau: BandeauConnexion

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
	afficher("Accueil")
	_etat_connexion(Reseau.etat,Reseau.tentative)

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

func afficher(nom: String) -> void:
	if nom == "Personnages" and onglet != nom:
		debut = maxi(0,CatalogueArena.CLASSES.find(profil.classe)-4)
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
	if nom!="Accueil":
		bg.modulate=Color(0.65,0.55,0.7)
	touche=-1
	if nom!="Paramètres":
		brouillon={}
		Preferences.volume(Preferences.options)
	Preferences.contexte("selection" if nom=="Personnages" else "menu")
	entete()
	match nom:
		"Accueil": accueil()
		"Personnages": personnages()
		"Sorts": sorts_page()
		"Salons": guichet()
		"Paramètres": options_page()
		"Salon": salle()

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
var debut := 0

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

func entete() -> void:
	plaque(-10,-12,1940,101)
	image_ui(preload("res://ui/rang/logo.png"),30,0,260,103)
	var tabs := ["Accueil","Personnages","Sorts","Salons","Paramètres","Quitter"]
	var icones := ["accueil","persos","sorts","salons","reglages","sortie"]
	for i in tabs.size():
		var tab:String = tabs[i]
		var b := bouton(interface,tab if i<4 else "",get_tree().quit if i==5 else afficher.bind(tab),290 if i<4 else 80,70)
		b.position = Vector2(365+i*305 if i<4 else 1700+(i-4)*100,9)
		b.flat = true
		b.tooltip_text = tab
		image_ui(load("res://ui/rang/"+icones[i]+".png"),b.position.x+(14 if i<4 else 20),24,40,40)
		if i<4:
			b.text = "     "+tab
		b.disabled=onglet=="Salon" and i!=5
		if tab == onglet or (tab=="Salons" and onglet=="Salon"):
			b.add_theme_color_override("font_color",Color("ffcc55"))
			plaque(b.position.x+25,81,240,5)
	statut_label = titre(statut if statut else ("Connecté au serveur" if connecte else "Serveur local · non connecté"),34,1024,1850,46,23,OR)
	statut_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT

func accueil() -> void:
	var c := CatalogueArena.classe(profil.classe)
	var socle := preload("res://ui/rang/podium.gd").new()
	interface.add_child(socle)
	placer(socle,5,92,1020,912)
	if not socle.installer(c):
		image_ui(c.illustration,132,124,766,730)
	plaque(281,864,468,81)
	titre(profil.nom if profil.nom else c.nom,295,866,440,48,36)
	titre(c.nom if profil.nom else "Personnage à créer",300,910,430,31,23,OR)
	action("Choisir un personnage",afficher.bind("Personnages"),256,951,518,70)
	action("Caractéristiques",fiche_complete,1122,911,590,77)
	plaque(1030,210,775,675,true)
	titre("Le Grand Théâtre",1070,267,695,90,73,OR)
	titre("◆     Combats de 1v1 à 5v5     ◆",1070,365,695,53,32)
	action("Jouer avec des amis",afficher.bind("Salons"),1080,448,675,112,true,"amis")
	action("Entraînement contre l’IA",choisir_adversaire,1080,578,675,98,false,"ia")
	action("Préparer mes sorts",afficher.bind("Sorts"),1080,694,675,98,false,"livre")
	titre("16 PA     ✦     6 PM",1130,801,575,50,29,OR)

func choisir(id:String) -> void:
	profil.classe = id
	profil.teinte = Color.WHITE
	afficher("Personnages")

func feuille(delta:int) -> void:
	debut = clampi(debut+delta,0,maxi(CatalogueArena.CLASSES.size()-5,0))
	afficher("Personnages")

func enregistrer() -> void:
	if not profil.nom.strip_edges():
		_statut("Choisis un nom.")
	elif not CatalogueArena.fiche_valide(profil):
		_statut("Choisis quatre sorts communs dans Sorts.")
	else:
		sauver_profil()
		_statut("Personnage enregistré.")
		afficher("Personnages")

func personnages() -> void:
	titre("Choisir ton personnage",340,108,1240,94,62)
	titre("━━━━━━   ◆   ━━━━━━",540,190,840,35,23,OR)
	var ids := CatalogueArena.CLASSES
	if debut>0:
		action("‹",feuille.bind(-1),27,450,75,80)
	if debut+5<ids.size():
		action("›",feuille.bind(1),1818,450,75,80)
	for i in mini(5,ids.size()-debut):
		var id := ids[debut+i]
		var c := CatalogueArena.classe(id)
		var x := 130+334*i
		var actif:bool = profil.classe == id
		var fond := style(Color("2a1223"),18)
		fond.border_color = Color("ffda63") if actif else Color("be8254")
		fond.shadow_color = Color("ff9828") if actif else Color("160f20")
		fond.shadow_size = 16 if actif else 6
		fond.set_border_width_all(5)
		plaque(x,247,316,531).add_theme_stylebox_override("panel",fond)
		var pic := image_ui(c.portrait_selection if c.portrait_selection else c.portrait,x+8,255,300,403)
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		plaque(x+6,653,304,118)
		titre(c.nom,x+8,657,300,59,40,OR if actif else TEXTE)
		titre("♥  %s PV" % c.pv,x+8,716,300,44,27,OR)
		var b := bouton(interface,"",choisir.bind(id),316,531)
		b.position = Vector2(x,247)
		b.flat = true
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.add_theme_stylebox_override("hover",style(Color(1,0.8,0.4,0.11)))
		if actif:
			titre("◆",x-12,211,85,90,70,Color("ffda63"))
	plaque(111,815,1698,196,true)
	var fiche := CatalogueArena.classe(profil.classe)
	titre(fiche.nom+"    ◆    "+fiche.role,182,835,1560,60,32,OR).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var selection := OptionButton.new()
	interface.add_child(selection)
	placer(selection,179,909,390,64)
	selection.clip_text = true
	selection.add_item("Personnages enregistrés")
	for f in profils:
		selection.add_item(f.nom+" · "+f.classe)
	selection.disabled = profils.is_empty()
	selection.item_selected.connect(func(i):
		if i>0:
			charger_profil(profils[i-1])
			debut = maxi(0,ids.find(profil.classe)-4)
			afficher("Personnages"))
	nom_edit = entree(interface,"Nom du personnage",profil.nom,410)
	placer(nom_edit,590,908,410,66)
	nom_edit.max_length = 24
	nom_edit.text_changed.connect(func(t): profil.nom = t)
	nom_edit.text_submitted.connect(func(_t): enregistrer())
	action("Enregistrer",enregistrer,1026,903,270,77)
	action("Choisir les sorts",func(): sauver_profil(); afficher("Sorts"),1320,895,420,91,true)

func lancer(type: String,code := "",extra := {}) -> void:
	if not CatalogueArena.fiche_valide(profil):
		afficher("Personnages")
		_statut("Enregistre un nom et choisis exactement quatre sorts communs.")
		return
	sauver_profil()
	var d := {"fiche":profil.duplicate(true),"code":code}
	d.merge(extra)
	if not connecte:
		pending = type
		pending_data = d
		Reseau.port=port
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
				afficher("Accueil")
				_statut("Ta partie précédente n’existe plus.")
			else:
				_statut("Connecté au serveur")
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
			afficher("Salon")
		"combat":
			if is_instance_valid(combat) and combat.id_combat != d.id:
				retirer_combat()
			if not is_instance_valid(combat):
				combat = preload("res://main.tscn").instantiate()
				combat.configurer(CatalogueArena.CARTE,d,Reseau.identite)
				add_child(combat)
				interface.hide()
			else:
				combat.connexion_perdue = false
				combat.appliquer_instantane(d)
			_etat_connexion(Reseau.etat,Reseau.tentative)
		"presence":
			if is_instance_valid(combat):
				combat.appliquer_presence(d)
		"sortie":
			salon.clear()
			messages.clear()
			discussion=""
			retirer_combat()
			afficher("Accueil")
		"chat":
			messages.append(d.message)
			if messages.size()>80:
				messages.pop_front()
			if onglet == "Salon" and not is_instance_valid(combat):
				maj_chat()
		"refus":
			if is_instance_valid(combat):
				combat.afficher_refus(d.message)
			_statut(d.message)

func retirer_combat() -> void:
	if is_instance_valid(combat):
		remove_child(combat)
		combat.queue_free()
		combat=null

func _statut(t: String) -> void:
	statut=t
	if t.begins_with("Serveur déconnecté") or t.begins_with("Connexion impossible") \
			or t == Protocole.MESSAGE_INCOMPATIBLE:
		pending=""
	if is_instance_valid(statut_label):
		statut_label.text=t

## Suit l'état de Reseau : bandeau de reconnexion, blocage des actions en combat.
func _etat_connexion(etat: int,tentative: int) -> void:
	connecte = etat == Reseau.Connexion.CONNECTE
	if is_instance_valid(bandeau):
		bandeau.actualiser(etat,tentative,not is_instance_valid(combat))
	if etat == Reseau.Connexion.RECONNEXION and is_instance_valid(combat):
		combat.signaler_deconnexion()
	if etat == Reseau.Connexion.REMPLACEE:
		salon.clear()
		messages.clear()
		retirer_combat()
		afficher("Accueil")

## Bouton du bandeau hors combat : arrête les essais. Le serveur garde la place
## du joueur, qu'il retrouvera à sa prochaine connexion.
func _menu_hors_ligne() -> void:
	Reseau.interrompre_reconnexion()
	salon.clear()
	messages.clear()
	retirer_combat()
	afficher("Accueil")
	_statut("Hors ligne. Ta place est conservée sur le serveur.")

func choisir_adversaire() -> void:
	if not CatalogueArena.fiche_valide(profil):
		lancer("entrainement")
		return
	var voile := ColorRect.new()
	voile.color = Color(0.05,0.02,0.07,0.7)
	voile.mouse_filter = Control.MOUSE_FILTER_STOP
	interface.add_child(voile)
	placer(voile,0,0,1920,1080)
	var ids := CatalogueArena.CLASSES
	var par_ligne := mini(6,ids.size()+1)
	var lignes := ceili(float(ids.size()+1)/par_ligne)
	var largeur := 60+par_ligne*230
	var hauteur := 290+lignes*290
	var x0 := (1920-largeur)/2
	var y0 := maxi(100,(1080-hauteur)/2)
	plaque(x0,y0,largeur,hauteur,true)
	titre("Adversaire d’entraînement",x0,y0+40,largeur,80,50,OR)
	for i in ids.size()+1:
		var x := x0+40+(i%par_ligne)*230
		var y := y0+140+(i/par_ligne)*290
		var fond := style(Color("2a1223"),14)
		fond.set_border_width_all(3)
		plaque(x,y,210,270).add_theme_stylebox_override("panel",fond)
		if i < ids.size():
			var c := CatalogueArena.classe(ids[i])
			var pic := image_ui(c.portrait_selection if c.portrait_selection else c.portrait,x+6,y+6,198,200)
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			titre(c.nom,x,y+208,210,56,30,OR)
		else:
			titre("?",x,y+20,210,170,120,OR)
			titre("Aléatoire",x,y+208,210,56,30,OR)
		var cle: String = ids[i] if i < ids.size() else "aleatoire"
		var b := bouton(interface,"",func(): afficher(onglet); lancer("entrainement","",{"classe_ennemie":cle}),210,270)
		b.position = Vector2(x,y)
		b.flat = true
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.add_theme_stylebox_override("hover",style(Color(1,0.8,0.4,0.11)))
	action("Annuler",afficher.bind(onglet),x0+largeur/2-170,y0+hauteur-110,340,76)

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
	if not CatalogueArena.fiche_valide(profil):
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
			b.tooltip_text=s.nom+"\n"+s.description+"\n"+desc+"\n%d lancer(s)/tour · Relance %d · Portée "%[s.lancers_par_tour,s.relance]+("modifiable" if s.portee_flexible else "fixe")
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
		plaque(x,860,78,78)
		if i<liste.size():
			image_ui(liste[i].icone,x+2,862,74,74)
		titre(OS.get_keycode_string(Preferences.options.touches[i]),x,940,78,35,22,OR)
	action("Enregistrer",valider_sorts,1360,868,401,94,true).disabled=profil.communs.size()!=4

func equip(id:String):
	if id not in CatalogueArena.COMMUNS:
		return
	if id in profil.communs:
		profil.communs.erase(id)
	elif profil.communs.size()<4:
		profil.communs.append(id)
	else:
		_statut("Retire d’abord un sort commun.")
		return
	afficher("Sorts")

func valider_sorts():
	if not profil.nom.strip_edges():
		afficher("Personnages")
		_statut("Entre un nom pour enregistrer ces sorts.")
		return
	sauver_profil()
	afficher("Accueil")
	_statut("Sorts enregistrés.")

func guichet():
	art("guichet",0,108,1920,805)
	code_edit=entree(interface,"A B C D E F","",441)
	placer(code_edit,1121,665,447,76)
	code_edit.add_theme_font_size_override("font_size",32)
	code_edit.alignment=HORIZONTAL_ALIGNMENT_CENTER
	code_edit.max_length=6
	code_edit.text_submitted.connect(func(t): lancer("rejoindre",t))
	action("Créer",lancer.bind("creer"),383,758,397,101,true)
	action("Rejoindre",func(): lancer("rejoindre",code_edit.text),1140,758,405,101,true)
	action("Entraînement contre l’IA",choisir_adversaire,621,916,680,94,false,"ia")
	action("Paramètres réseau",func(): tab_options=3; afficher("Paramètres"),1500,934,351,68)

func salle():
	plaque(504,115,912,109)
	titre("Salon privé    ·    "+salon.code,526,123,620,92,44,OR)
	action("Copier le code",func(): DisplayServer.clipboard_set(salon.code); _statut("Code copié."),1145,133,250,72)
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
		var lancement := action("Lancer le combat",func(): Reseau.envoyer("demarrer"),984,844,824,92,true)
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
				var b := action(OS.get_keycode_string(brouillon.touches[i]),func(): touche=i; _statut("Appuie sur une touche. Les doublons seront échangés."),x+285,y,200,59)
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
			action("Tester la connexion",tester_reseau,1100,730,490,71)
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
	if not p.is_valid_int() or int(p)<1 or int(p)>65535 or brouillon.adresse.strip_edges().is_empty():
		_statut("Vérifie l’adresse et le port (1–65535).")
		return false
	brouillon.port=int(p)
	brouillon.adresse=brouillon.adresse.strip_edges()
	return true

func tester_reseau():
	if not valide_reseau():
		return
	var test := ENetMultiplayerPeer.new()
	if test.create_client(brouillon.adresse,brouillon.port)!=OK:
		_statut("Adresse inaccessible.")
		return
	_statut("Test de connexion…")
	var limite := Time.get_ticks_msec()+3500
	while test.get_connection_status()==MultiplayerPeer.CONNECTION_CONNECTING and Time.get_ticks_msec()<limite:
		test.poll()
		await get_tree().create_timer(0.08).timeout
	if onglet=="Paramètres":
		_statut("Serveur ENet joignable." if test.get_connection_status()==MultiplayerPeer.CONNECTION_CONNECTED else "Aucune réponse du serveur.")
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
	var ok := Preferences.appliquer(brouillon)
	_statut("Paramètres enregistrés." if ok else "Impossible d’enregistrer les paramètres.")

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
		_statut("Raccourci modifié. Clique sur Appliquer pour enregistrer.")
		return
	if get_viewport().gui_get_focus_owner() is LineEdit or not salon.is_empty() or has_node("Fiche"):
		return
	if e.keycode==Preferences.options.touches[13]:
		afficher("Sorts")
	elif e.keycode==KEY_ESCAPE:
		afficher("Accueil")
	elif e.keycode==Preferences.options.touches[12]:
		fiche_complete()

func fiche_complete():
	var c := CatalogueArena.classe(profil.classe)
	var e := c.creer_entite(Vector2i.ZERO,0)
	if profil.nom:
		e.nom=profil.nom
	preload("res://ui/rang/fiche.gd").ouvrir(self,e,c)
