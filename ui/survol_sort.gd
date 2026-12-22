extends InfobulleSort
var sort_actif: Sort
var acteur: Entite
var combat: EtatCombat
var alt := false

func _ready():
	super._ready()
	z_index = 100
	hide()

func lier(controle: Control, s: Sort, e: Entite, etat: EtatCombat = null):
	controle.mouse_entered.connect(ouvrir.bind(s,e,etat))
	controle.mouse_exited.connect(hide)
	controle.tree_exiting.connect(hide)

func ouvrir(s: Sort, e: Entite, etat: EtatCombat):
	if not Preferences.options.bulles:
		return
	sort_actif = s
	acteur = e
	combat = etat
	alt = Input.is_key_pressed(KEY_ALT)
	afficher(s,e,etat,alt)
	_process(0)

func _process(_delta):
	if not visible or not sort_actif:
		return
	if alt != Input.is_key_pressed(KEY_ALT):
		ouvrir(sort_actif,acteur,combat)
		return
	var p := get_global_mouse_position()
	var limite := get_viewport_rect().size - size - Vector2(8,8)
	global_position = Vector2(p.x+22 if p.x+22 < limite.x else p.x-size.x-22,p.y+16).clamp(Vector2(8,8),limite)
