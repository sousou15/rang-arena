extends RefCounted
const OR = Color("ffda93")
const POLICE = preload("res://ui/rang/LiberationSerif-Bold.ttf")

static func poser(parent, objet, x,y,w,h):
	parent.add_child(objet)
	objet.position = Vector2(x,y)
	objet.size = Vector2(w,h)
	return objet

static func fond(c := Color("241324ef"), bord := Color("c58b50")) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.border_color = bord
	s.set_corner_radius_all(8)
	s.set_border_width_all(2)
	s.shadow_size = 5
	s.shadow_color = Color("10061882")
	return s

static func panneau(p,x,y,w,h,grand := false) -> Panel:
	var o := Panel.new()
	if grand:
		var s := StyleBoxTexture.new()
		s.texture = preload("res://ui/rang/cadre.png")
		s.set_texture_margin_all(70)
		o.add_theme_stylebox_override("panel",s)
	else:
		o.add_theme_stylebox_override("panel",fond())
	return poser(p,o,x,y,w,h)

static func texte(p,t,x,y,w,h,n := 22,c := OR) -> Label:
	var o := Label.new()
	o.text = t
	o.clip_text = true
	o.mouse_filter = Control.MOUSE_FILTER_IGNORE
	o.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	o.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	o.add_theme_font_override("font",POLICE)
	o.add_theme_font_size_override("font_size",n)
	o.add_theme_color_override("font_color",c)
	o.add_theme_color_override("font_shadow_color",Color.BLACK)
	return poser(p,o,x,y,w,h)

static func bouton(p,t,x,y,w,h,cb: Callable,n := 19) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.text = t
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size",n)
	b.add_theme_color_override("font_color",Color("ffebc4"))
	b.add_theme_stylebox_override("normal",fond(Color("391e34"),Color("925832")))
	b.add_theme_stylebox_override("hover",fond(Color("78265f"),OR))
	b.add_theme_stylebox_override("pressed",fond(Color("a22192")))
	b.pressed.connect(cb)
	return poser(p,b,x,y,w,h)

static func icone(p,s: Sort,x,y,w):
	var o := TextureRect.new()
	o.texture = s.icone
	o.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	o.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return poser(p,o,x,y,w,w)
