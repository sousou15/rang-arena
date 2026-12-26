extends Control
## Carte des effets actifs d'un combattant (v0.6.7) : fermée par défaut, elle
## s'ouvre au clic sur un portrait de la timeline ; un clic sur le même
## portrait ou sur × la ferme. Elle se cache pendant que la fiche de survol
## d'un combattant est affichée, pour ne pas la recouvrir.
const UI = preload("style.gd")
var outils
var suivi: Entite
var deplie := false
var groupes := {}
var carte: Panel
var detail: Panel
var ouverte := false

func _ready():
	outils = get_parent()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	suivi = outils.jeu.joueur_local
	outils.jeu.timeline.inspecter.connect(selection)

func _process(_delta):
	var survol = outils.jeu.get("infos_survol")
	visible = not (survol != null and survol.fiche_tactique.visible)

func selection(e):
	if ouverte and suivi==e:
		fermer()
		return
	suivi = e
	ouverte = true
	deplie = false
	actualiser()

func fermer():
	ouverte = false
	deplie = false
	actualiser()

func basculer():
	deplie = not deplie
	actualiser()

func fermer_detail():
	if is_instance_valid(detail):
		detail.hide()
		detail.queue_free()
	detail = null

func actualiser():
	if carte:
		carte.hide()
		carte.queue_free()
		carte = null
	fermer_detail()
	groupes.clear()
	if not Preferences.options.effets or not ouverte or suivi == null:
		return
	var jeu = outils.jeu
	for f in jeu.dernier_instantane.participants:
		if jeu.entites_reseau.get(f.id) != suivi:
			continue
		for d in f.get("effets",[]):
			var k := "%s/%d"%[d.sort,d.source]
			if not groupes.has(k):
				groupes[k] = []
			groupes[k].append(d)
	var n := groupes.size()
	if n<=7:
		deplie = false
	carte = UI.panneau(self,16,123,366,98 if n else 52)
	var titre := suivi.nom+"  ·  "+str(jeu.definitions_participants[suivi].nom)
	UI.texte(carte,titre,10,3,300,40,21)
	var fermer_b := UI.bouton(carte,"×",318,6,40,33,fermer)
	fermer_b.name = "Fermer"
	fermer_b.tooltip_text = "Fermer"
	for i in mini(n,7):
		if i==6 and n>7:
			UI.bouton(carte,"+"+str(n-6),301,46,54,43,basculer,17)
		else:
			case_effet(carte,i,11+49*i,46)
	if n>7:
		carte.gui_input.connect(roue)
	if deplie:
		var h := mini(208,ceili(n/7.0)*50+8)
		var barre := UI.panneau(carte,0,102,382,h+12)
		var zone := ScrollContainer.new()
		UI.poser(barre,zone,6,6,370,h)
		var contenu := Control.new()
		zone.add_child(contenu)
		contenu.custom_minimum_size = Vector2(347,ceili(n/7.0)*50+6)
		for i in n:
			case_effet(contenu,i,4+49*(i%7),4+50*(i/7))

func roue(e):
	if e is InputEventMouseButton and e.pressed and ((e.button_index==MOUSE_BUTTON_WHEEL_DOWN and not deplie) or (e.button_index==MOUSE_BUTTON_WHEEL_UP and deplie)):
		basculer()

func case_effet(parent,i,x,y):
	var pile: Array = groupes.values()[i]
	var d: Dictionary = pile[0]
	var s = outils.sort_de(d)
	var b := UI.panneau(parent,x,y,44,44)
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.add_theme_stylebox_override("panel",UI.fond(Color("190e21"),Color("fc655d") if d.malus else Color("84deb2")))
	if s:
		UI.icone(b,s,2,2,40)
	if Preferences.options.durees:
		var tours := UI.texte(b,str(d.duree),22,22,22,22,18,Color.WHITE)
		tours.add_theme_constant_override("outline_size",6)
	if pile.size()>1:
		UI.texte(b,"×"+str(pile.size()),0,-4,30,22,16).add_theme_constant_override("outline_size",5)
	b.mouse_entered.connect(details.bind(pile,b))
	b.mouse_exited.connect(fermer_detail)

func details(pile,b):
	fermer_detail()
	var d = pile[0]
	var s = outils.sort_de(d)
	var source = outils.jeu.entites_reseau.get(d.source)
	var p: Vector2 = b.global_position
	detail = UI.panneau(self,p.x+52,p.y,448,61+pile.size()*31)
	detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.texte(detail,(s.nom if s else d.sort)+"  ·  "+source.nom,10,5,428,39,22)
	for i in pile.size():
		var a = pile[i]
		UI.texte(detail,"%s  ·  %d tour(s)"%[a.valeur,a.duree],5,43+31*i,438,32,19,Color("ff9797") if a.malus else Color("95efc1"))
