extends Panel
## Une seule transition active même en parcourant la liste très vite.
var transition: Tween

func installer(cible: Control, ligne := false) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	cible.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var style := StyleModerne.boite(Color("35182e") if ligne else Color("66391e"), Color("ffcb69"), 11, 2)
	style.shadow_color = Color("ed9c3133")
	style.shadow_size = 7
	add_theme_stylebox_override("panel", style)
	if ligne:
		var reflet := TextureRect.new()
		reflet.mouse_filter = Control.MOUSE_FILTER_IGNORE
		reflet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		var rampe := GradientTexture2D.new()
		rampe.gradient = Gradient.new()
		rampe.gradient.colors = PackedColorArray([Color("fe899536"), Color.TRANSPARENT])
		reflet.texture = rampe
		add_child(reflet)
		reflet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		reflet.offset_left = 4
		reflet.offset_top = 4
		reflet.offset_bottom = -4
	modulate.a = 0
	cible.mouse_entered.connect(_animer.bind(1.0))
	cible.mouse_exited.connect(_animer.bind(0.0))

func _animer(valeur: float) -> void:
	if transition:
		transition.kill()
	transition = create_tween()
	transition.tween_property(self, "modulate:a", valeur, 0.15).set_trans(Tween.TRANS_SINE)
