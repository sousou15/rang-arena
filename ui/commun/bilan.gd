extends CanvasLayer
## Tableau dimensionné pour les salons de 1 à 5 joueurs par équipe.
const TETES := preload("res://ui/portraits/portraits.gd")
const STATS := ["Dégâts infligés","Soins","Dégâts reçus","Boucliers"]
const SIGNES := ["epee","croix_soin","brise","bouclier"]
const TEINTES := [Color("ff525c"),Color("92e74d"),Color("ffa43d"),Color("4ad6ff")]
const CENTRE := HORIZONTAL_ALIGNMENT_CENTER

func afficher(carte: String, tour: int, secondes: int, vainqueur: int, moi: Entite,
		joueurs: Array, definitions: Dictionary, retour: Callable) -> void:
	layer = 14
	var voile := ColorRect.new()
	voile.color = Color("100716c9")
	add_child(voile)
	voile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var pas := mini(78, 550 / maxi(1,joueurs.size()))
	var hauteur := 440 + pas * joueurs.size()
	var victoire := vainqueur == moi.equipe
	var teinte := Color("ffdb83") if victoire else Color("debef4")
	var haut := Color("4b2130") if victoire else Color("30203f")
	var p := StyleModerne.panneau_jeu(voile,480,(1080-hauteur)/2.0,960,hauteur,24,teinte,haut,teinte)
	var coupe := TextureRect.new()
	coupe.texture = preload("res://ui/rang/art/coupe.webp")
	coupe.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coupe.position = Vector2(90,14)
	coupe.size = Vector2(298,137)
	coupe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://ui/commun/trophee.gdshader")
	mat.set_shader_parameter("doree", victoire)
	coupe.material = mat
	p.add_child(coupe)
	var titre := "MATCH NUL" if vainqueur < 0 else ("VICTOIRE" if victoire else "DÉFAITE")
	StyleModerne.libelle(p,titre,385,20,510,118,74,teinte,true,CENTRE)
	var resume := "%s   ·   %d %s   ·   %02d:%02d" % [carte,tour,"tour" if tour == 1 else "tours",secondes/60,secondes%60]
	StyleModerne.libelle(p,resume,24,150,912,40,23,Color("f6e5ec"),false,CENTRE)
	var y := 202
	for eq in 2:
		_entete(p,y,eq,vainqueur == eq)
		y += 52
		for e: Entite in joueurs:
			if e.equipe != eq:
				continue
			var fiche: ClassePersonnage = definitions.get(e)
			var portrait: Texture2D
			if fiche:
				var id := fiche.resource_path.get_base_dir().get_file()
				portrait = TETES.pour(id,fiche.portrait)
			_ligne(p,y,pas,e,e == moi,portrait)
			y += pas
		y += 12
	var b := BoutonJouer.new("Retour au salon",true)
	b.espacement = 0.6
	b.taille_texte = 30
	b.pressed.connect(retour)
	p.add_child(b)
	b.position = Vector2(106,hauteur-96)
	b.size = Vector2(748,72)


func _bande(p: Control, y: int, h: int, fond: Color, bord: Color) -> Panel:
	var ligne := Panel.new()
	ligne.add_theme_stylebox_override("panel",StyleModerne.boite(fond,bord,10))
	p.add_child(ligne)
	ligne.position = Vector2(30,y)
	ligne.size = Vector2(900,h-2)
	return ligne


func _entete(p: Control, y: int, equipe: int, gagne: bool) -> void:
	var ligne := _bande(p,y,52,Color("19264c") if equipe == 0 else Color("52142b"),Color("ffffff22"))
	if gagne:
		var couronne := IconeVectorielle.creer("couronne", Color("ffce56"),Vector2(36,36))
		ligne.add_child(couronne)
		couronne.position = Vector2(18,6)
	StyleModerne.libelle(ligne,"Équipe azur" if equipe == 0 else "Équipe carmin",66,0,320,50,25,Color.WHITE,true)
	for j in 4:
		var icone := IconeVectorielle.creer(SIGNES[j],TEINTES[j],Vector2(38,38),3)
		ligne.add_child(icone)
		icone.position = Vector2(443+j*124,6)
		icone.mouse_filter = Control.MOUSE_FILTER_STOP
		icone.tooltip_text = STATS[j]
		if j == 0:
			var autre := IconeVectorielle.creer("epee",TEINTES[j],Vector2(38,38),3)
			autre.position.x = 38
			autre.scale.x = -1
			icone.add_child(autre)


func _ligne(p: Control, y: int, h: int, e: Entite, local: bool, portrait: Texture2D) -> void:
	var ligne := _bande(p,y,h,Color("422138") if local else Color("211324"),Color("fac65c") if local else Color("ffffff10"))
	var image := TextureRect.new()
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.texture = portrait
	ligne.add_child(image)
	image.size = Vector2(78,h-4)
	image.position = Vector2(6,1)
	var nom := StyleModerne.libelle(ligne,e.nom,96,0,298,h-2,23,Color.WHITE,true)
	nom.tooltip_text = e.nom
	nom.mouse_filter = Control.MOUSE_FILTER_PASS
	for j in 4:
		StyleModerne.libelle(ligne,str(e.bilan[j]),400+j*124,0,124,h-2,23,Color.WHITE,true,CENTRE)
