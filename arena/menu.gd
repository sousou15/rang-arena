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

func _ready() -> void:
	if Reseau.serveur:
		hide()
		return
	port = Reseau.port
	Reseau.message_recu.connect(_message)
	Reseau.statut.connect(_statut)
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
	var voile := ColorRect.new()
	voile.color = Color(0.10,0.05,0.16,0.74)
	interface.add_child(voile)
	voile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var cadre := VBoxContainer.new()
	interface.add_child(cadre)
	cadre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cadre.offset_left = 72
	cadre.offset_right = -72
	cadre.offset_top = 34
	cadre.offset_bottom = -38
	cadre.add_theme_constant_override("separation",18)
	var haut := HBoxContainer.new()
	cadre.add_child(haut)
	var logo := texte(haut,"RANG  /  ARENA",42,OR)
	logo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if salon.is_empty():
		for tab in ["Accueil","Personnages","Sorts","Salons","Paramètres"]:
			bouton(haut,tab,func(): afficher(tab),165,56)
	else:
		bouton(haut,"Quitter le salon",func(): Reseau.envoyer("quitter"),230,56)
	bouton(haut,"Quitter",func(): get_tree().quit(),125,56)
	var line := HSeparator.new()
	cadre.add_child(line)
	page = VBoxContainer.new()
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation",18)
	cadre.add_child(page)
	match nom:
		"Accueil": accueil()
		"Personnages": personnages()
		"Sorts": sorts_page()
		"Salons","Paramètres": connexion_page(nom == "Paramètres")
		"Salon": salle()
	statut_label = texte(cadre,statut if not statut.is_empty() else ("Connecté au serveur" if connecte else "Serveur local · non connecté"),21,OR)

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

func accueil() -> void:
	texte(page,"Le Grand Théâtre",60,OR)
	texte(page,"Cinq classes. Deux équipes. Une seule scène.",29)
	var h := HBoxContainer.new()
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_theme_constant_override("separation",24)
	page.add_child(h)
	var gauche := panneau(h)
	texte(gauche,"Ton combattant",31,OR)
	texte(gauche,profil.nom if not profil.nom.is_empty() else "Crée ton personnage",34)
	texte(gauche,CatalogueArena.classe(profil.classe).nom,27)
	illustration(gauche,CatalogueArena.classe(profil.classe).portrait,446)
	bouton(gauche,"Choisir un personnage",func(): afficher("Personnages"))
	var droite := panneau(h)
	texte(droite,"Entrer dans l’arène",38,OR)
	texte(droite,"Combat tactique  ·  1 contre 1 à 5 contre 5",25)
	bouton(droite,"Jouer avec des amis",func(): afficher("Salons"),480,80)
	bouton(droite,"Entraînement contre l’IA",func(): lancer("entrainement"),480,80)
	bouton(droite,"Préparer mes sorts",func(): afficher("Sorts"),480,66)
	texte(droite,"16 PA  ·  6 PM  ·  Aucun niveau de puissance",22,OR)

func personnages() -> void:
	texte(page,"Choisir ton personnage",43,OR)
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation",14)
	page.add_child(ligne)
	for id in CatalogueArena.CLASSES:
		var v := panneau(ligne)
		illustration(v,CatalogueArena.classe(id).portrait,340)
		var c := CatalogueArena.classe(id)
		var b := bouton(v,c.nom,func(): profil.classe = id; profil.teinte=Color.WHITE; afficher("Personnages"),180,60)
		if profil.classe == id:
			b.add_theme_stylebox_override("normal",style(Color("#714757")))
		texte(v,"%d PV" % c.pv,21,OR)
	var c := CatalogueArena.classe(profil.classe)
	texte(page,"%s  —  %s" % [c.nom,CatalogueArena.ROLES[CatalogueArena.CLASSES.find(profil.classe)]],30,OR)
	var formulaire := HBoxContainer.new()
	page.add_child(formulaire)
	nom_edit = entree(formulaire,"Nom du personnage",profil.nom)
	nom_edit.max_length = 24
	nom_edit.text_changed.connect(func(t): profil.nom = t)
	texte(formulaire,"Couleur",23)
	var color := ColorPickerButton.new()
	color.color = profil.teinte
	color.edit_alpha = false
	color.custom_minimum_size = Vector2(90,60)
	formulaire.add_child(color)
	color.color_changed.connect(func(t): profil.teinte = t)
	bouton(formulaire,"Enregistrer",func(): sauver_profil(); _statut("Personnage enregistré.") if CatalogueArena.fiche_valide(profil) else _statut("Choisis un nom."),200)
	bouton(formulaire,"Choisir les sorts",func(): sauver_profil(); afficher("Sorts"),240)
	if not profils.is_empty():
		var selection := OptionButton.new()
		selection.custom_minimum_size.x = 280
		selection.add_item("Personnages enregistrés",-1)
		for f in profils:
			selection.add_item(f.nom+" · "+f.classe)
		page.add_child(selection)
		selection.item_selected.connect(func(i): if i > 0: charger_profil(profils[i-1]); afficher("Personnages"))

func sorts_page() -> void:
	texte(page,"Grimoire — "+CatalogueArena.classe(profil.classe).nom,43,OR)
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation",24)
	ligne.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(ligne)
	var classe_v := panneau(ligne)
	texte(classe_v,"Sorts de classe · 6",30,OR)
	for s in CatalogueArena.classe(profil.classe).sorts:
		ligne_sort(classe_v,s,false)
	var communs_v := panneau(ligne)
	choix_sorts = texte(communs_v,"Sorts communs · %d / 4" % profil.communs.size(),30,OR)
	for id in CatalogueArena.COMMUNS:
		ligne_sort(communs_v,CatalogueArena.sort_id(id),true)
	bouton(page,"Enregistrer et revenir",func():
		if profil.communs.size()==4:
			sauver_profil()
			afficher("Accueil")
		else:
			_statut("Équipe exactement quatre sorts communs."),360,64)

func ligne_sort(parent: Node,s: Sort,commun: bool) -> void:
	var h := HBoxContainer.new()
	h.custom_minimum_size.y = 90
	h.add_theme_constant_override("separation",12)
	parent.add_child(h)
	var img := TextureRect.new()
	img.texture = s.icone
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.custom_minimum_size = Vector2(70,70)
	h.add_child(img)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	texte(v,s.nom+"   ·   %d PA   ·   %d–%d PO%s" % [s.cout_pa,s.portee_min,s.portee_max," +" if s.portee_flexible else ""],23,OR)
	var acteur := CatalogueArena.classe(profil.classe).creer_entite(Vector2i.ZERO,0)
	var effets := PackedStringArray()
	for effet in s.effets:
		var infos := effet.infos_infobulle(acteur)
		effets.append(str(infos.get("texte","")).replace("\n"," · "))
	var resume := "  ·  ".join(effets)
	if resume.length() > 135:
		resume=resume.substr(0,132)+"…"
	var l := texte(v,resume,18)
	h.tooltip_text = s.description + "\n" + "  ·  ".join(effets) + "\n%d lancer(s)/tour · Relance %d · %s" % [s.lancers_par_tour,s.relance,"Portée modifiable" if s.portee_flexible else "Portée fixe"]
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 480
	if commun:
		var chk := CheckBox.new()
		chk.button_pressed = s.identifiant in profil.communs
		chk.text = "Équiper"
		h.add_child(chk)
		chk.toggled.connect(func(active):
			if active:
				if profil.communs.size() >= 4:
					chk.set_pressed_no_signal(false)
					_statut("Retire d’abord un sort commun.")
					return
				profil.communs.append(s.identifiant)
			else:
				profil.communs.erase(s.identifiant)
			choix_sorts.text = "Sorts communs · %d / 4" % profil.communs.size())

func connexion_page(parametres: bool) -> void:
	texte(page,"Paramètres" if parametres else "Salons privés",44,OR)
	var v := panneau(page)
	texte(v,"Serveur",28,OR)
	var h := HBoxContainer.new()
	v.add_child(h)
	var e := entree(h,"Adresse IP",adresse)
	e.text_changed.connect(func(t): adresse=t)
	var p := entree(h,"Port",str(port),145)
	p.text_changed.connect(func(t): port=clampi(int(t),1,65535))
	bouton(h,"Connecter",func(): Reseau.port=port; Reseau.rejoindre(adresse))
	if parametres:
		texte(v,"F1 : fin du tour / prêt  ·  Échap : annuler un sort",24)
		texte(v,"Fenêtre ou plein écran",25)
		bouton(v,"Basculer plein écran",func(): DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN))
	else:
		texte(v,"Inviter tes amis avec un code de salon.",28)
		bouton(v,"Créer un salon",func(): lancer("creer"),420,78)
		var j := HBoxContainer.new()
		v.add_child(j)
		code_edit = entree(j,"Code du salon","",280)
		code_edit.max_length=6
		bouton(j,"Rejoindre",func(): lancer("rejoindre",code_edit.text),260,60)
		bouton(v,"Entraînement",func(): lancer("entrainement"),420,70)

func lancer(type: String,code := "") -> void:
	if not CatalogueArena.fiche_valide(profil):
		afficher("Personnages")
		_statut("Enregistre un nom et choisis exactement quatre sorts communs.")
		return
	sauver_profil()
	var d := {"fiche":profil.duplicate(true),"code":code}
	if not connecte:
		pending = type
		pending_data = d
		Reseau.port=port
		Reseau.rejoindre(adresse)
	else:
		Reseau.envoyer(type,d)

func salle() -> void:
	var en_tete := HBoxContainer.new()
	page.add_child(en_tete)
	texte(en_tete,"Salon  "+str(salon.code),42,OR)
	bouton(en_tete,"Copier le code",func(): DisplayServer.clipboard_set(salon.code),230)
	var h := HBoxContainer.new()
	h.size_flags_vertical=Control.SIZE_EXPAND_FILL
	h.add_theme_constant_override("separation",24)
	page.add_child(h)
	for equipe in [0,1]:
		var v := panneau(h)
		texte(v,"Équipe azur" if equipe==0 else "Équipe carmin",32,Color("#8ac8ff") if equipe==0 else Color("#ff8b89"))
		var n := 0
		for id in salon.membres:
			var f: Dictionary = salon.membres[id]
			if f.equipe != equipe:
				continue
			n += 1
			texte(v,"%s  ·  %s  ·  %s" % [f.nom,CatalogueArena.classe(f.classe).nom,"Prêt" if f.pret else "En attente"],24)
		for i in range(n,5):
			texte(v,"Place libre",22,Color("#aa91aa"))
	var actions := HBoxContainer.new()
	page.add_child(actions)
	bouton(actions,"Changer d’équipe",func(): Reseau.envoyer("equipe"),270)
	var pret_local: bool = salon.membres.get(Reseau.identite,{}).get("pret",false)
	bouton(actions,"Annuler prêt" if pret_local else "Je suis prêt",func(): Reseau.envoyer("pret"),280)
	if salon.hote == Reseau.identite:
		bouton(actions,"Lancer le combat",func(): Reseau.envoyer("demarrer"),280)
	var chat := texte(page,"\n".join(messages.slice(maxi(0,messages.size()-4))),19)
	chat.custom_minimum_size.y = 100
	var chat_ligne := HBoxContainer.new()
	page.add_child(chat_ligne)
	var msg := entree(chat_ligne,"Message…","",700)
	msg.max_length = 160
	var envoi := func():
		Reseau.envoyer("chat",{"message":msg.text})
		msg.clear()
	msg.text_submitted.connect(func(_t): envoi.call())
	bouton(chat_ligne,"Envoyer",envoi,180)

func _message(type: String,d: Dictionary) -> void:
	match type:
		"bonjour":
			connecte = true
			if not pending.is_empty():
				Reseau.envoyer(pending,pending_data)
				pending=""
		"salon":
			salon = d
			retirer_combat()
			afficher("Salon")
		"combat":
			if not is_instance_valid(combat):
				combat = preload("res://main.tscn").instantiate()
				combat.configurer(CatalogueArena.CARTE,d,Reseau.identite)
				add_child(combat)
				interface.hide()
			else:
				combat.connexion_perdue = false
				combat.appliquer_instantane(d)
		"sortie":
			salon.clear()
			messages.clear()
			retirer_combat()
			afficher("Accueil")
		"chat":
			messages.append(d.message)
			if onglet == "Salon" and not is_instance_valid(combat):
				afficher("Salon")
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
	if t.begins_with("Serveur déconnecté") or t.begins_with("Connexion impossible"):
		connecte=false
		if is_instance_valid(combat):
			combat.signaler_deconnexion()
			# Reconnexion au même serveur avec le jeton de session.
			get_tree().create_timer(2.0).timeout.connect(func(): if not connecte: Reseau.rejoindre(adresse))
	if is_instance_valid(statut_label):
		statut_label.text=t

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
