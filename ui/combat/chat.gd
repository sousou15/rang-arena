extends Panel
const UI = preload("style.gd")
const COULEURS = {"tour":"ffdc91","actif":"ebc597","critique":"ffa34c","degats":"ff8081",
	"soin":"89ee95","pa":"86c8ff","pm":"95e984","bouclier":"ccabff","bonus":"ffb86a",
	"poison":"bcf188","mouvement":"72e6dd","mort":"ff5257","fin_effet":"bcafbf",
	"absence":"ffae58","retour":"7dec99","auto":"ffde74","fin":"ffd989"}
var entree := LineEdit.new()
var flux := RichTextLabel.new()
var onglets := []
var onglet := 0
var dernier := 0
var lignes := []
var outils
var reduire: Button
var envoyer: Button
var prise: Label
var revision := 0
var suivre := true
var glisse := 0
var debut: Vector2
var origine: Rect2

func _ready():
	outils = get_parent()
	for i in 3:
		onglets.append(UI.bouton(self,["Général","Équipe","Combat"][i],9+92*i,8,89,33,choisir.bind(i),17))
	reduire = UI.bouton(self,"–",300,8,32,33,plier)
	UI.poser(self,flux,11,48,320,190)
	flux.scroll_following = false
	flux.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_WHEEL_UP:
			suivre = false)
	var barre := flux.get_v_scroll_bar()
	barre.value_changed.connect(func(v):
		if v + barre.page >= barre.max_value-3:
			suivre = true
		elif Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and barre.get_global_rect().has_point(get_global_mouse_position()):
			suivre = false)
	flux.add_theme_font_size_override("normal_font_size",17)
	flux.add_theme_constant_override("line_separation",4)
	flux.meta_hover_started.connect(outils.survol)
	flux.meta_hover_ended.connect(func(_m): outils.effacer())
	UI.poser(self,entree,9,240,240,36)
	entree.max_length = 160
	entree.placeholder_text = "Écrire…  [Entrée]"
	entree.add_theme_stylebox_override("normal",UI.fond(Color("130f1d")))
	entree.text_submitted.connect(soumettre)
	envoyer = UI.bouton(self,"➤",270,240,42,36,func(): soumettre(entree.text))
	prise = UI.texte(self,"◢",320,260,24,24,18)
	prise.mouse_filter = Control.MOUSE_FILTER_PASS
	prise.mouse_default_cursor_shape = Control.CURSOR_FDIAGSIZE
	position = Preferences.options.chat_position
	disposer()
	choisir(0)

func disposer():
	var o = Preferences.options
	var s := UI.fond(Color(Color("201123"),o.chat_opacite/100.0))
	add_theme_stylebox_override("panel",s)
	size = o.chat_taille
	if o.chat_reduit:
		size.y = 48
	position = position.clamp(Vector2.ZERO,Vector2(1920,1080)-size)
	reduire.position.x = size.x-42
	reduire.text = "+" if o.chat_reduit else "–"
	flux.visible = not o.chat_reduit
	prise.visible = flux.visible
	entree.visible = flux.visible and onglet != 2
	envoyer.visible = entree.visible
	flux.size = Vector2(size.x-22,size.y-(99 if entree.visible else 60))
	entree.position.y = size.y-46
	entree.size.x = size.x-88
	envoyer.position = Vector2(size.x-72,size.y-46)
	prise.position = size-Vector2(25,26)

func _gui_input(e):
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			glisse = 2 if prise.get_rect().has_point(e.position) else 1
			debut = get_global_mouse_position()
			origine = get_rect()
		else:
			glisse = 0
			Preferences.options.chat_position = position
			Preferences.enregistrer()
	elif e is InputEventMouseMotion and glisse:
		var delta := get_global_mouse_position()-debut
		if glisse == 1:
			position = origine.position + delta
		else:
			Preferences.options.chat_taille = (origine.size+delta).clamp(Vector2(344,180),Vector2(800,720))
		disposer()

func plier():
	Preferences.options.chat_reduit = not Preferences.options.chat_reduit
	var bas := position.y+size.y
	disposer()
	position.y = maxf(0,bas-size.y)
	Preferences.options.chat_position = position
	Preferences.enregistrer()

func choisir(i):
	onglet = i
	suivre = true
	for k in 3:
		onglets[k].add_theme_stylebox_override("normal",UI.fond(Color("85206c") if k==i else Color("381e32")))
	disposer()
	redessiner()

func saisir():
	if Preferences.options.chat_reduit:
		plier()
	if onglet == 2:
		choisir(0)
	entree.grab_focus()

func soumettre(t):
	if not t.strip_edges().is_empty() and not outils.jeu.connexion_perdue:
		Reseau.envoyer("discussion",{"id":outils.jeu.id_combat,"canal":onglet,"texte":t})
		entree.clear()
	entree.release_focus()

func message(d):
	lignes.append(d)
	limiter()
	redessiner()

func oublier_messages():
	entree.release_focus()
	entree.clear()
	lignes = lignes.filter(func(d): return d.has("n"))
	redessiner()

func limiter():
	var conversations := 0
	var evenements := 0
	for i in range(lignes.size()-1,-1,-1):
		if lignes[i].has("n"):
			evenements += 1
			if evenements > 500:
				lignes.remove_at(i)
		else:
			conversations += 1
			if conversations > 200:
				lignes.remove_at(i)

func recevoir(liste):
	if liste.is_empty():
		return
	for d in liste:
		if d.n > dernier:
			dernier = d.n
			lignes.append(d)
	limiter()
	redessiner()

func morceau(t,c,meta=null):
	flux.push_color(c)
	if meta != null:
		flux.push_meta(meta,RichTextLabel.META_UNDERLINE_ON_HOVER)
	flux.add_text(t)
	if meta != null:
		flux.pop()
	flux.pop()

func redessiner():
	var barre := flux.get_v_scroll_bar()
	var avant := barre.value
	revision += 1
	var numero := revision
	outils.effacer()
	flux.clear()
	for d in lignes:
		var type: String = d.get("type","")
		var canal: int = d.get("canal",-1)
		if (onglet == 1 and canal != 1) or (onglet == 2 and canal >= 0):
			continue
		var e: Entite = outils.jeu.entites_reseau.get(d.a)
		if canal == 1:
			morceau("[Équipe] ",Color("87e4b7"))
		if e:
			morceau(e.nom,Color("98cdff") if e.equipe == outils.jeu.joueur_local.equipe else Color("ff9c99"),d.a)
		var t: String = d.texte
		match type:
			"": t = " : "+t
			"absence": t = " s’est déconnecté."
			"retour": t = " s’est reconnecté."
			"auto": t = " passe automatiquement son tour."
			"fin": t = "Victoire !" if int(t)==outils.jeu.joueur_local.equipe else "Défaite"
		morceau(t,Color(COULEURS.get(type,"fff6eb")))
		if d.get("sort","") != "":
			var s = outils.sort_de(d)
			if s:
				morceau(s.nom,UI.OR,d)
		flux.newline()
	# Le défilement dépend de la hauteur après retour à la ligne.
	await get_tree().process_frame
	if numero == revision and is_inside_tree():
		barre.value = barre.max_value if suivre else avant
