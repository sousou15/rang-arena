extends CanvasLayer
const UI = preload("style.gd")
const FICHE = preload("res://ui/rang/fiche.gd")
var jeu: SceneCombatMMO
var chat := preload("chat.gd").new()
var bulle := preload("res://ui/survol_sort.gd").new()
var effets := preload("effets.gd").new()
var fenetre: Panel
var page := ""
var chrono: Label
var alerte: Label
var ping: Label
var marque: Label
var cible: Entite
var fin_alerte := 0
var dernier_tour := -1
var averti := false
var touche := -1
var brouillon := {}
var onglet := 0
var engrenage: Button

func _ready():
	layer = 5
	jeu = get_parent()
	add_child(bulle)
	add_child(chat)
	add_child(effets)
	chrono = UI.texte(UI.panneau(self,1615,15,207,56),"",2,3,202,50,25)
	engrenage = UI.bouton(self,"",1832,15,64,56,ouvrir.bind("Menu"))
	engrenage.icon = preload("res://ui/rang/reglages.png")
	engrenage.expand_icon = true
	engrenage.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	alerte = UI.texte(self,"À votre tour !",680,80,560,68,46)
	alerte.hide()
	ping = UI.texte(self,"",1600,73,290,38,21)
	ping.hide()
	marque = UI.texte(self,"",0,0,320,44,26)
	marque.hide()

func sort_de(d):
	var e = jeu.entites_reseau.get(d.source)
	if e:
		for s in e.sorts:
			if s.identifiant == d.sort:
				return s
	return null

func survol(meta):
	if meta is int:
		cible = jeu.entites_reseau.get(meta)
	elif sort_de(meta):
		bulle.ouvrir(sort_de(meta),jeu.entites_reseau[meta.source],jeu.etat)

func effacer():
	cible = null
	bulle.hide()
	if marque:
		marque.hide()

func recevoir(d):
	chat.recevoir(d.get("journal",[]))
	if jeu.etat.phase == EtatCombat.Phase.TERMINE:
		fermer()
		hide()
		return
	effets.actualiser()
	if jeu.tour_du_joueur() and dernier_tour != jeu.etat.numero_tour:
		dernier_tour = jeu.etat.numero_tour
		fin_alerte = Time.get_ticks_msec()+1700
		averti = false
		if Preferences.options.son_tour:
			son(true)

func son(debut):
	var stream = Preferences.BANQUE.tour if debut else Preferences.BANQUE.notification
	if not stream:
		stream = AudioStreamWAV.new()
		stream.mix_rate = 22050
		stream.format = AudioStreamWAV.FORMAT_16_BITS
		var donnees := PackedByteArray()
		donnees.resize(22050)
		for i in 11025:
			var t := i/22050.0
			var f := (660 if i<4410 else 990) if debut else (880 if i<4410 else 587)
			var u := t if i<4410 else t-0.2
			donnees.encode_s16(i*2,int(11500*sin(TAU*f*u)*exp(-14*u)*minf(1,u*180)))
		stream.data = donnees
	Preferences.jouer(stream,"Interface")

func _process(_delta):
	if not visible:
		return
	var now := Time.get_ticks_msec()
	var sec := maxi(0,ceili((jeu.echeance_locale-now)/1000.0))
	chrono.text = ("Tour %d"%jeu.etat.numero_tour if jeu.etat.phase==EtatCombat.Phase.COMBAT else "Prêts %d/%d"%[jeu.etat.nombre_prets(),jeu.etat.entites.size()])+"  ·  %d s"%sec
	chrono.modulate = Color("de95ff") if sec<=10 else Color.WHITE
	alerte.visible = jeu.tour_du_joueur() and now<fin_alerte and not jeu.connexion_perdue
	if jeu.tour_du_joueur() and not averti and sec<=10 and not jeu.connexion_perdue:
		averti = true
		if sec and Preferences.options.son_fin:
			son(false)
	if ping.visible:
		var peer := multiplayer.multiplayer_peer as ENetMultiplayerPeer
		ping.text = "— ms"
		if peer and peer.get_connection_status()==MultiplayerPeer.CONNECTION_CONNECTED:
			var h := peer.get_peer(1)
			if h:
				ping.text = "%d ms"%h.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)
	if cible and cible.pv>0 and jeu.noeuds.has(cible):
		marque.position = jeu.camera.unproject_position(jeu.noeuds[cible].global_position)-Vector2(160,118)
		marque.text = "▼  "+cible.nom
		marque.show()

func fermer():
	if is_instance_valid(fenetre):
		fenetre.hide()
		fenetre.queue_free()
	fenetre = null
	page = ""
	touche = -1
	Preferences.volume(Preferences.options)
	effacer()

func ouvrir(nom):
	var meme: bool = page == nom
	fermer()
	if meme:
		return
	chat.entree.release_focus()
	if nom == "Caractéristiques":
		FICHE.ouvrir(jeu,jeu.joueur_local,jeu.definitions_participants[jeu.joueur_local])
		return
	page = nom
	if nom == "Menu":
		fenetre = UI.panneau(self,1568,85,328,254)
		for i in 4:
			var t = ["Caractéristiques","Grimoire","Paramètres","Quitter le jeu"][i]
			UI.bouton(fenetre,t,14,13+58*i,300,52,ouvrir.bind(t),22)
		return
	if nom == "Quitter le jeu":
		fenetre = UI.panneau(self,640,420,640,230,true)
		UI.texte(fenetre,"Fermer le jeu ? Le combat continue.",25,42,590,60,29)
		UI.bouton(fenetre,"Annuler",68,125,236,54,fermer)
		UI.bouton(fenetre,"Quitter le jeu",336,125,236,54,func(): get_tree().quit())
		return
	if nom == "Grimoire":
		fenetre = UI.panneau(self,345,205,1230,670,true)
		UI.texte(fenetre,"Grimoire  ·  "+jeu.joueur_local.nom,80,30,1070,72,42)
		UI.bouton(fenetre,"×",1130,42,52,48,fermer,26)
		for i in 2:
			UI.texte(fenetre,["Sorts de classe","Sorts communs"][i],62+571*i,107,530,48,28)
		for i in jeu.joueur_local.sorts.size():
			var s: Sort = jeu.joueur_local.sorts[i]
			var ligne := UI.panneau(fenetre,62+571*int(i>=6),162+(i%6)*76,535,69)
			UI.icone(ligne,s,6,5,59)
			UI.texte(ligne,s.nom,74,6,278,54,24,Color("fff0da"))
			UI.texte(ligne,"%d PA   %d–%d PO"%[s.cout_pa,s.portee_min,jeu.etat.portee_max_effective(s,jeu.joueur_local)],349,6,180,54,20)
			bulle.lier(ligne,s,jeu.joueur_local,jeu.etat)
	else:
		brouillon = Preferences.options.duplicate(true)
		options(0)

func options(i):
	onglet = i
	touche = -1
	if fenetre:
		fenetre.hide()
		fenetre.queue_free()
	fenetre = UI.panneau(self,478,157,964,766,true)
	UI.texte(fenetre,"Paramètres",100,29,764,66,42)
	UI.bouton(fenetre,"×",858,45,48,45,fermer)
	for j in 4:
		var b := UI.bouton(fenetre,["Audio","Graphismes","Commandes","Combat"][j],52+j*216,109,210,56,options.bind(j),22)
		if i==j:
			b.add_theme_stylebox_override("normal",UI.fond(Color("84286c")))
	match i:
		0:
			for j in 5:
				curseur(["Général","Musique","Ambiances","Effets","Interface"][j],195+67*j,j)
			case_option("Couper le son","muet",546)
		1:
			var k := 0
			for cle in ["resolution","qualite","fps"]:
				var liste := OptionButton.new()
				UI.texte(fenetre,["Résolution","Anticrénelage","Images / seconde"][k],80,200+k*80,340,50,26)
				var valeurs = [Preferences.TAILLES,["Désactivé","2×","4×"],[30,60,90,120,144,0]][k]
				for v in valeurs:
					liste.add_item("Illimité" if str(v)=="0" else str(v))
				liste.select(valeurs.find(brouillon.fps) if k==2 else brouillon[cle])
				liste.item_selected.connect(func(idx): brouillon[cle] = valeurs[idx] if cle=="fps" else idx)
				UI.poser(fenetre,liste,452,200+k*80,356,50)
				k+=1
			case_option("Plein écran","plein",456)
			case_option("Synchronisation verticale","vsync",526)
		2:
			for j in 14:
				var x := 68+430*int(j>=7)
				var y := 189+61*(j%7)
				UI.texte(fenetre,"Sort %d"%(j+1) if j<10 else ["Fin du tour","Annuler","Caractéristiques","Grimoire"][j-10],x,y,222,48,22)
				var b := UI.bouton(fenetre,OS.get_keycode_string(brouillon.touches[j]),x+224,y,150,48,attendre.bind(j))
				b.name = "T"+str(j)
		3:
			curseur("Opacité du chat",205,-1)
			var noms := ["Effets actifs","Durées des effets","Infobulles de sorts","Son de début de tour","Alerte à 10 secondes"]
			for j in 5:
				case_option(noms[j],["effets","durees","bulles","son_tour","son_fin"][j],273+j*67)
	UI.bouton(fenetre,"Annuler",183,643,274,62,fermer,24)
	UI.bouton(fenetre,"Appliquer",509,643,274,62,appliquer,24)

func attendre(j):
	if touche>=0:
		fenetre.get_node("T"+str(touche)).text = OS.get_keycode_string(brouillon.touches[touche])
	touche = j
	fenetre.get_node("T"+str(j)).text = "…"

func appliquer():
	Preferences.appliquer(brouillon)
	chat.disposer()
	effets.actualiser()
	fermer()

func case_option(t,cle,y):
	var c := CheckButton.new()
	c.text = t
	c.add_theme_font_size_override("font_size",22)
	c.button_pressed = brouillon[cle]
	c.toggled.connect(func(v): brouillon[cle]=v)
	UI.poser(fenetre,c,165,y,624,54)

func curseur(nom,y,j):
	UI.texte(fenetre,nom,68,y,260,52,24)
	var c := HSlider.new()
	c.min_value = 15 if j<0 else 0
	c.value = brouillon.chat_opacite if j<0 else brouillon.volumes[j]
	var l := UI.texte(fenetre,"%d %%"%c.value,760,y,120,52,23)
	c.value_changed.connect(func(v):
		l.text = "%d %%"%v
		if j<0:
			brouillon.chat_opacite = int(v)
		else:
			brouillon.volumes[j] = int(v)
			Preferences.volume(brouillon))
	UI.poser(fenetre,c,338,y,414,52)

func _input(e):
	if not visible or jeu.connexion_perdue or jeu.has_node("Fiche"):
		return
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		if fenetre and not fenetre.get_global_rect().has_point(e.position) and not engrenage.get_global_rect().has_point(e.position):
			fermer()
			get_viewport().set_input_as_handled()
		elif chat.entree.has_focus() and not chat.get_global_rect().has_point(e.position):
			chat.entree.release_focus()
		return
	if not e is InputEventKey or not e.pressed or e.echo:
		return
	var k = e.keycode
	var touches = Preferences.options.touches
	if chat.entree.has_focus():
		if k != KEY_ESCAPE:
			return
		chat.entree.release_focus()
	elif touche>=0:
		if k!=KEY_ESCAPE and k not in [KEY_ENTER,KEY_KP_ENTER,KEY_ALT,KEY_CTRL,KEY_SHIFT]:
			var autre = brouillon.touches.find(k)
			if autre>=0:
				brouillon.touches[autre]=brouillon.touches[touche]
			brouillon.touches[touche]=k
		options(2)
	elif k==KEY_F and e.ctrl_pressed:
		ping.visible = not ping.visible
	elif k==KEY_ESCAPE or k==touches[11]:
		if jeu.controleur.sort_selectionne:
			jeu.controleur.annuler_sort()
		elif fenetre:
			fermer()
		elif effets.deplie:
			effets.basculer()
		else:
			ouvrir("Menu")
	elif k==touches[12]:
		ouvrir("Caractéristiques")
	elif k==touches[13]:
		ouvrir("Grimoire")
	elif k in [KEY_ENTER,KEY_KP_ENTER] and not fenetre:
		chat.saisir()
	else:
		return
	get_viewport().set_input_as_handled()
