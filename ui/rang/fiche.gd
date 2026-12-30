extends CanvasLayer
const OR = Color("ffce81")
const CLAIR = Color("ffedd4")
var fond := ColorRect.new()

func _ready():
	layer=14
	add_child(fond)
	fond.color=Color("120916bf")
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func cadre(x,y,w,h):
	var p := Panel.new()
	fond.add_child(p)
	p.position=Vector2(x,y)
	p.size=Vector2(w,h)
	var s := StyleBoxTexture.new()
	s.texture=preload("res://ui/rang/cadre.png")
	s.set_texture_margin_all(70)
	p.add_theme_stylebox_override("panel",s)

func image(tex,x,y,w,h):
	var p := TextureRect.new()
	fond.add_child(p)
	p.texture=tex
	p.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p.position=Vector2(x,y)
	p.size=Vector2(w,h)
	p.mouse_filter=Control.MOUSE_FILTER_IGNORE

func texte(t,x,y,w,h,taille,c:=CLAIR,gauche:=false):
	var p := Label.new()
	fond.add_child(p)
	p.text=str(t)
	p.clip_text=true
	p.add_theme_font_override("font",preload("res://ui/rang/LiberationSerif-Bold.ttf"))
	p.add_theme_font_size_override("font_size",taille)
	p.add_theme_color_override("font_color",c)
	p.position=Vector2(x,y)
	p.size=Vector2(w,h)
	p.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT if gauche else HORIZONTAL_ALIGNMENT_CENTER
	p.vertical_alignment=VERTICAL_ALIGNMENT_CENTER

func bouton(t,x,y,w,h,cb,principal:=false):
	var b := Button.new()
	fond.add_child(b)
	b.text=t
	b.position=Vector2(x,y)
	b.size=Vector2(w,h)
	b.pressed.connect(cb)
	b.add_theme_font_size_override("font_size",26)
	for k in ["normal","pressed","hover","focus"]:
		var s := StyleBoxTexture.new()
		s.texture=preload("res://ui/rang/primaire.png") if principal else preload("res://ui/rang/secondaire.png")
		s.set_texture_margin_all(31)
		s.set_content_margin_all(2)
		if k=="hover":
			s.modulate_color=Color(1.3,1.3,1.3)
		b.add_theme_stylebox_override(k,s)

## Fiche de caractéristiques (v0.6.7, option B) : en-tête avec le portrait
## rond, le nom, la classe, les rôles et les PV ; une tuile par
## caractéristique, rangée en Ressources, Offensive, Défense et contrôle :
## le total en grand, la base en dessous, et le bonus en pastille verte ou
## rouge dont l'infobulle donne l'origine (sort · lanceur · valeur).
## Les fonctions cadre(), image(), texte() et bouton() restent pour l'écran
## de résultats du combat.
const NOMS := ["Vitalité","PA","PM","Portée","Intensité","Critique","Amplification","Résistances","Emprise","Entrave","Ténacité","Concentration"]
const ICONES := ["vitalite","pa","pm","portee","intensite","critique","amplification","resistances","emprise","entrave","tenacite","concentration"]
const SECTIONS := [["Ressources",[0,1,2,3]],["Offensive",[4,5,6]],["Défense et contrôle",[7,8,9,10,11]]]
## Infobulles des tuiles (v0.8.3), d'après les règles du combat.
const AIDES := [
	"Tes points de vie. À 0, tu es éliminé du combat.",
	"Points d’action : chaque sort en coûte. Ils reviennent au début de ton tour.",
	"Points de mouvement : 1 PM = 1 case. Ils reviennent au début de ton tour.",
	"Cases ajoutées à la portée des sorts dont la portée est modifiable.",
	"Chaque point ajoute 1 % aux dégâts et aux soins de base de tes sorts.",
	"Chance de faire un coup critique en lançant un sort.",
	"Dégâts en plus quand tu fais un coup critique.",
	"Réduisent tous les dégâts reçus. À 100, tu prends deux fois moins de dégâts.",
	"Un ennemi qui quitte une case collée à toi paie autant de PM en plus.",
	"Augmente tes chances de retirer des PA et des PM : 100 + Entrave − Ténacité de la cible (entre 5 et 100 %).",
	"Réduit les chances qu’on te retire des PA ou des PM.",
	"Décide de l’ordre de jeu : les plus hautes valeurs jouent en premier.",
]
const LARGEUR_AIDE := 340.0
const FENETRE := Rect2(240,130,1440,820)

static func ouvrir(parent,e:Entite,c:ClassePersonnage):
	var f := new()
	f.name="Fiche"
	parent.add_child(f)
	var sources := {}
	if parent is SceneCombatMMO:
		f.fond.color = Color.TRANSPARENT
		for fiche in parent.dernier_instantane.participants:
			if fiche.id != parent.id_local:
				continue
			for info in fiche.get("effets",[]):
				var s = parent.outils.sort_de(info)
				if s and info.has("stat"):
					var k: String = info.stat
					sources[k] = str(sources.get(k,"")) + s.nom+" · "+parent.entites_reseau[info.source].nom+" · "+info.valeur+"\n"
		f.fond.gui_input.connect(func(event):
			if event is InputEventMouseButton and event.pressed and not FENETRE.has_point(event.position):
				f.queue_free())
	f._construire(e,c,sources)

static func _cle_classe(c: ClassePersonnage) -> String:
	return c.resource_path.get_base_dir().get_file()

func _placer(n: Control,x: float,y: float,w: float,h: float) -> void:
	n.position = Vector2(x,y)
	n.size = Vector2(w,h)

func _construire(e: Entite,c: ClassePersonnage,sources: Dictionary) -> void:
	var accent := StyleModerne.accent(_cle_classe(c))
	var p := StyleModerne.panneau_jeu(fond,FENETRE.position.x,FENETRE.position.y,FENETRE.size.x,FENETRE.size.y)
	p.name = "Caracteristiques"
	p.clip_contents = true
	# Illustration estompée en haut à droite.
	var illu := TextureRect.new()
	illu.texture = c.illustration if c.illustration else c.portrait
	illu.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	illu.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	illu.modulate = Color(1,1,1,0.32)
	illu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(illu)
	_placer(illu,1440-70-240,-30,240,330)
	var fondu := TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.set_color(0,Color(0.1,0.04,0.11,0.0))
	g.gradient.set_color(1,Color(0.08,0.03,0.09,1.0))
	g.fill_from = Vector2(0,0.3)
	g.fill_to = Vector2(0,1)
	fondu.texture = g
	fondu.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fondu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(fondu)
	_placer(fondu,1440-70-260,0,280,300)
	# En-tête : portrait rond, nom, classe, rôles, PV.
	var anneau := Panel.new()
	anneau.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s_anneau := StyleModerne.boite(accent,Color("ffd9a8"),52,2)
	s_anneau.shadow_color = Color(accent,0.45)
	s_anneau.shadow_size = 16
	anneau.add_theme_stylebox_override("panel",s_anneau)
	p.add_child(anneau)
	_placer(anneau,32,32,104,104)
	var tete := TextureRect.new()
	tete.texture = c.portrait
	tete.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tete.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var masque := ShaderMaterial.new()
	masque.shader = Shader.new()
	masque.shader.code = "shader_type canvas_item;\nvoid fragment() {\n\tCOLOR = texture(TEXTURE, UV);\n\tCOLOR.a *= 1.0 - smoothstep(0.47, 0.5, length(UV - vec2(0.5)));\n}\n"
	tete.material = masque
	tete.mouse_filter = Control.MOUSE_FILTER_IGNORE
	anneau.add_child(tete)
	_placer(tete,3,3,98,98)
	StyleModerne.surtitre(p,"Caractéristiques",158,40,400)
	var nom := StyleModerne.libelle(p,e.nom,158,60,700,48,38,Color("ffe1a6"),true)
	nom.add_theme_color_override("font_shadow_color",Color("7a4316"))
	nom.add_theme_constant_override("shadow_offset_y",2)
	var largeur_nom := minf(700.0,StyleModerne.police_grasse().get_string_size(e.nom,HORIZONTAL_ALIGNMENT_LEFT,-1,38).x)
	StyleModerne.libelle(p," ".join(c.nom.to_upper().split("")).replace("   ","  "),158+largeur_nom+14,74,300,28,15,accent,true)
	var x := 158.0
	for role in c.role.split(" · "):
		var pill := StyleModerne.pastille(p,role,x,112,Color(1,1,1,0.07),Color(1,1,1,0.14),Color("f1dfe9"),13)
		x += pill.size.x+8
	var pv := StyleModerne.pastille(p,"     %s PV" % _milliers(e.pv_max),x,112,Color(1,0.35,0.47,0.08),Color(1,0.47,0.55,0.35),Color("ffd0d8"),13)
	var coeur := IconeVectorielle.creer("coeur",Color("ff6f8a"),Vector2(13,13))
	pv.add_child(coeur)
	coeur.position = Vector2(12,8)
	var fermer := Button.new()
	fermer.name = "Fermer"
	p.add_child(fermer)
	_placer(fermer,1440-26-44,24,44,44)
	StyleModerne.bouton_icone(fermer,"Fermer (Échap)",true)
	StyleModerne.libelle(fermer,"×",0,-2,44,44,26,Color("e6d6e1"),true,HORIZONTAL_ALIGNMENT_CENTER)
	fermer.pressed.connect(queue_free)
	# Tuiles.
	var base := c.creer_entite(Vector2i.ZERO,0)
	var va: Array = valeurs(base)
	var vb: Array = valeurs(e)
	var y := 166.0
	var largeur := (1440.0-64.0-4*14.0)/5.0
	for section in SECTIONS:
		StyleModerne.surtitre(p,section[0],32,y,500)
		y += 22
		var indices: Array = section[1]
		for j in indices.size():
			var i: int = indices[j]
			var stat = {6:"Amplification critique",7:"Densité générale"}.get(i,NOMS[i])
			var origine := str(sources.get(stat,"")).strip_edges()
			var tuile := _tuile(i,int(va[i]),int(vb[i]),accent,origine)
			p.add_child(tuile)
			_placer(tuile,32+j*(largeur+14),y,largeur,150)
			var au_dessus: bool = section == SECTIONS[-1]
			var a_droite := j >= 3
			tuile.mouse_entered.connect(_montrer_aide.bind(p,tuile,i,au_dessus,a_droite))
			tuile.mouse_exited.connect(_cacher_aide.bind(p))
		y += 150+18

## Tuile d'une caractéristique.
func _tuile(i: int,a: int,b: int,accent: Color,origine: String) -> Panel:
	var u := " %" if i in [5,6] else ""
	var t := Panel.new()
	t.name = "Stat_"+ICONES[i]
	t.mouse_filter = Control.MOUSE_FILTER_PASS
	var normal := StyleModerne.boite(Color(1,1,1,0.035),Color(1,1,1,0.08),16)
	var survol := StyleModerne.boite(Color(1,1,1,0.05),Color(1,0.84,0.55,0.7),16)
	t.add_theme_stylebox_override("panel",normal)
	t.mouse_entered.connect(func(): t.add_theme_stylebox_override("panel",survol))
	t.mouse_exited.connect(func(): t.add_theme_stylebox_override("panel",normal))
	var rond := Panel.new()
	rond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rond.add_theme_stylebox_override("panel",StyleModerne.boite(Color(accent,0.12),Color(accent,0.35),17,1))
	t.add_child(rond)
	_placer(rond,18,16,34,34)
	var icone := IconeVectorielle.creer(ICONES[i],accent,Vector2(18,18),1.8)
	rond.add_child(icone)
	icone.position = Vector2(8,8)
	StyleModerne.libelle(t,NOMS[i],62,16,150,34,15,Color("e6d6e1"),true)
	var couleur_total := Color("ffe1a6")
	if b != a:
		var positif := b > a
		couleur_total = Color("b8f5ae") if positif else Color("ffa3a3")
		var texte_bonus := ("+" if positif else "−")+_milliers(absi(b-a))+u
		var bonus := StyleModerne.pastille(t,texte_bonus,0,20,Color(0.47,0.9,0.47,0.12) if positif else Color(1,0.39,0.39,0.12),
			Color(0.47,0.9,0.47,0.4) if positif else Color(1,0.43,0.43,0.45),Color("90ee85") if positif else Color("ff7373"),13)
		bonus.name = "Bonus"
		bonus.position.x = t.size.x
		# L'origine du bonus est dans l'infobulle de la tuile (v0.8.3).
		bonus.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.set_meta("bonus","Bonus : "+(origine.replace("\n"," / ") if origine else texte_bonus+" (effet actif)"))
		t.set_meta("couleur_bonus",Color("90ee85") if positif else Color("ff7373"))
		t.resized.connect(func(): bonus.position.x = t.size.x-16-bonus.size.x)
	var total := StyleModerne.libelle(t,_milliers(b)+u,18,70,240,48,40,couleur_total,true)
	total.name = "Total"
	StyleModerne.libelle(t,"base "+_milliers(a)+u,18,118,240,20,13,Color("a8949f"))
	return t

## 11000 → « 11 000 ».
static func _milliers(n: int) -> String:
	var t := str(absi(n))
	var sortie := ""
	while t.length() > 3:
		sortie = " "+t.substr(t.length()-3)+sortie
		t = t.substr(0,t.length()-3)
	return ("-" if n < 0 else "")+t+sortie

static func valeurs(e):
	var c=e.caracteristiques
	return [e.pv_max,e.pa_max-e.retrait_pa,e.pm_max-e.retrait_pm,c.portee,c.intensite,c.critique,c.amplification,c.densite_generale,c.emprise,c.entrave,c.tenacite,c.concentration]

func _input(e):
	if name=="Fiche" and e is InputEventKey and e.pressed:
		get_viewport().set_input_as_handled()
		if e.keycode in [KEY_ESCAPE,Preferences.options.touches[12]]:
			queue_free()


## Infobulle de la tuile survolée : nom, à quoi sert la caractéristique, et
## l'origine du bonus s'il y en a un. Sous la tuile, au-dessus pour la
## dernière rangée, alignée à droite pour les deux dernières colonnes.
func _montrer_aide(p: Control,tuile: Control,i: int,au_dessus: bool,a_droite: bool) -> void:
	_cacher_aide(p)
	var aide := PanelContainer.new()
	aide.name = "Aide"
	aide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleModerne.boite(Color(0.15,0.06,0.16,0.99),Color(0.94,0.72,0.35,0.55),14)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	style.shadow_color = Color(0,0,0,0.6)
	style.shadow_size = 20
	aide.add_theme_stylebox_override("panel",style)
	var colonne := VBoxContainer.new()
	colonne.mouse_filter = Control.MOUSE_FILTER_IGNORE
	colonne.add_theme_constant_override("separation",6)
	aide.add_child(colonne)
	var titre := Label.new()
	titre.text = NOMS[i]
	titre.add_theme_font_override("font",StyleModerne.police_grasse())
	titre.add_theme_font_size_override("font_size",16)
	titre.add_theme_color_override("font_color",Color("ffe1a6"))
	colonne.add_child(titre)
	var texte := Label.new()
	texte.name = "Texte"
	texte.text = AIDES[i]
	texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texte.custom_minimum_size.x = LARGEUR_AIDE-32
	texte.add_theme_font_size_override("font_size",14)
	texte.add_theme_color_override("font_color",Color("e6d6e1"))
	colonne.add_child(texte)
	if tuile.has_meta("bonus"):
		var bonus := Label.new()
		bonus.name = "Bonus"
		bonus.text = tuile.get_meta("bonus")
		bonus.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bonus.custom_minimum_size.x = LARGEUR_AIDE-32
		bonus.add_theme_font_override("font",StyleModerne.police_grasse())
		bonus.add_theme_font_size_override("font_size",13)
		bonus.add_theme_color_override("font_color",tuile.get_meta("couleur_bonus"))
		colonne.add_child(bonus)
	p.add_child(aide)
	aide.size = Vector2(LARGEUR_AIDE,0)
	aide.reset_size()
	var hauteur := aide.get_combined_minimum_size().y
	var x := tuile.position.x+tuile.size.x-LARGEUR_AIDE if a_droite else tuile.position.x
	var y := tuile.position.y-10-hauteur if au_dessus else tuile.position.y+tuile.size.y+10
	aide.position = Vector2(x,y)

func _cacher_aide(p: Control) -> void:
	var ancienne := p.get_node_or_null("Aide")
	if ancienne:
		p.remove_child(ancienne)
		ancienne.queue_free()
