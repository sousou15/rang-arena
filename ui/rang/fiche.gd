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
			if event is InputEventMouseButton and event.pressed and not Rect2(215,115,1490,803).has_point(event.position):
				f.queue_free())
	f.cadre(215,115,1490,803)
	f.texte("Caractéristiques",440,145,1040,78,56,OR)
	f.bouton("×",1570,161,76,66,f.queue_free)
	f.image(c.illustration if c.illustration else c.portrait,260,226,475,482)
	f.texte(e.nom+" · "+c.nom,256,719,480,60,32,OR)
	f.texte(c.role,256,785,480,55,22)
	for x in [171,1612]:
		Fiole.ornement(f.fond,x,811,129)
	var base := c.creer_entite(Vector2i.ZERO,0)
	var noms := ["Vitalité","PA","PM","Portée","Intensité","Critique","Amplification","Résistances","Emprise","Entrave","Ténacité","Concentration"]
	for i in 4:
		f.texte(["Caractéristique","Base","Bonus","Total"][i],[760,1120,1290,1460][i],223,350 if i==0 else 156,54,30,OR,i==0)
	for i in noms.size():
		var a:int=valeurs(base)[i]
		var b:int=valeurs(e)[i]
		var u := " %" if i in [5,6] else ""
		var y := 285+i*48
		f.texte(noms[i],760,y,352,45,27,CLAIR,true)
		f.texte(str(a)+u,1120,y,156,45,26)
		f.texte("—" if b==a else "%+d"%[b-a]+u,1290,y,156,45,26,CLAIR if a==b else (Color("90ee85") if b>a else Color("ff7373")))
		var stat = {6:"Amplification critique",7:"Densité générale"}.get(i,noms[i])
		if sources.has(stat):
			var bonus = f.fond.get_child(-1)
			bonus.mouse_filter = Control.MOUSE_FILTER_STOP
			bonus.tooltip_text = sources[stat].strip_edges()
		f.texte(str(b)+u,1460,y,156,45,27,OR)

static func valeurs(e):
	var c=e.caracteristiques
	return [e.pv_max,e.pa_max-e.retrait_pa,e.pm_max-e.retrait_pm,c.portee,c.intensite,c.critique,c.amplification,c.densite_generale,c.emprise,c.entrave,c.tenacite,c.concentration]

func _input(e):
	if name=="Fiche" and e is InputEventKey and e.pressed:
		get_viewport().set_input_as_handled()
		if e.keycode in [KEY_ESCAPE,Preferences.options.touches[12]]:
			queue_free()
