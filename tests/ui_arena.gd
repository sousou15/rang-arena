extends "res://arena/menu.gd"
## Démo sans réseau. En mode graphique, Espace passe à l’écran suivant.
## godot --headless res://tests/ui_arena.tscn -- --sans-compte
signal suite
var retours := 0

func _input(event) -> void:
	if event is InputEventKey and event.is_pressed() and not event.is_echo() and event.keycode == KEY_SPACE:
		get_viewport().set_input_as_handled()
		suite.emit()

func pause_demo() -> void:
	await get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		await suite

func lire_profils() -> void:
	pass

func sauver_profil() -> void:
	pass

func valider_creation() -> void:
	pass

func _ready() -> void:
	Api.actif = false
	super._ready()
	profil.nom = "Milo"
	profil.classe = "flambeur"
	profils = [profil]
	modifier_couleurs()
	await get_tree().process_frame
	assert(creation_bouton is BoutonJouer)
	# v0.8.6 : infobulle de sort au survol des sorts de classe.
	Preferences.options.bulles = true
	var bulle_c: InfobulleSort = interface.get_node("InfobulleSort")
	var lignes_c := interface.find_children("SortCreation*","Panel",true,false)
	assert(lignes_c.size() == 6)
	lignes_c[1].mouse_entered.emit()
	assert(bulle_c.visible and bulle_c.sort_actif == CatalogueArena.classe("flambeur").sorts[1])
	assert(lignes_c[1].get_theme_stylebox("panel").bg_color.a > 0.0)
	lignes_c[1].mouse_exited.emit()
	assert(not bulle_c.visible)
	print("PASS INFOBULLE SORTS CREATION")
	assert(creation_picker.position.y + creation_picker.size.y <= 884)
	interface.get_node("Couleur aléatoire").pressed.emit()
	interface.get_node("Réinitialiser la couleur").pressed.emit()
	assert(creation.couleurs == creation.initiales)
	await pause_demo()
	afficher("Accueil",true)
	var amis := PanneauAmis.new(self)
	add_child(amis)
	amis.ouvert = true
	amis.presences = {"1":"en_salon","2":"en_ligne"}
	amis.donnees.friends = [
		{"account_id":"1","class_id":"lieur","display_name":"Milo#0500"},
		{"account_id":"2","class_id":"flambeur","display_name":"Kael#2104"},
		{"account_id":"3","class_id":"farba","display_name":"Nyx#3521"},
		{"account_id":"4","class_id":"lumpen","display_name":"Iris#8702"}]
	var avant := Reseau.etat
	Reseau.etat = Reseau.Connexion.CONNECTE
	amis.reconstruire()
	Reseau.etat = avant
	await get_tree().process_frame
	var liste := amis._cadre.find_children("*","ScrollContainer",true,false)[0].get_child(0)
	assert(liste.get_child_count() == 4)
	var groupe := liste.get_child(1)
	assert(groupe.get_child_count() == 2)
	liste.get_child(0).pressed.emit()
	assert(not groupe.visible)
	liste.get_child(0).pressed.emit()
	assert(groupe.visible)
	var ligne := groupe.get_child(0)
	ligne.mouse_entered.emit()
	await get_tree().create_timer(0.25).timeout
	assert(ligne.get_child(0).modulate.a > 0.99)
	ligne.mouse_exited.emit()
	await pause_demo()
	amis.queue_free()
	var membres := {}
	for i in 4:
		membres[10+i] = {"nom":["Milo","Kael","Nyx","Iris"][i],"classe":CatalogueArena.CLASSES[i],
			"communs":CatalogueArena.COMMUNS.slice(0,4),"equipe":i%2,"pret":i!=1,"teinte":Color.WHITE}
	Reseau.identite = 10
	_message("salon",{"code":"A7B3E2","hote":10,"membres":membres})
	afficher("Salon", true)
	var vs := interface.find_child("VS",true,false) as MedaillonVS
	assert(vs != null and vs.format == "2 v 2")
	await pause_demo()
	assert(vs.get_child(0).size == vs.size)
	# v0.8.5 : sans menu Amis (mode local), les places libres restent inertes.
	var libres := interface.find_children("PlaceLibre*","Button",true,false)
	assert(libres.size() == 6 and libres.all(func(b): return b.disabled))
	# Avec le menu Amis : survol blanc, clic = menu Amis ouvert, on reste au salon.
	amis_panneau = PanneauAmis.new(self)
	add_child(amis_panneau)
	afficher("Salon", true)
	libres = interface.find_children("PlaceLibre*","Button",true,false)
	var place: Button = libres[0]
	assert(not place.disabled and place.tooltip_text == "Inviter un ami")
	var survol: StyleBoxFlat = place.get_theme_stylebox("hover")
	assert(survol.border_width_top == 2 and survol.border_color.v > 0.9)
	place.mouse_entered.emit()
	var etiquette_libre: Label = place.find_children("*","Label",true,false)[0]
	assert(etiquette_libre.get_theme_color("font_color") == Color.WHITE)
	place.mouse_exited.emit()
	place.pressed.emit()
	assert(amis_panneau.ouvert and onglet == "Salon")
	place.pressed.emit()
	assert(amis_panneau.ouvert)
	await pause_demo()
	amis_panneau.queue_free()
	amis_panneau = null
	print("PASS PLACES LIBRES")
	for n in [2,4,10]:
		var participants := []
		var fiches := {}
		for i in n:
			var fiche := CatalogueArena.classe(CatalogueArena.CLASSES[i%5])
			var e := fiche.creer_entite(Vector2i(i,0),i%2)
			e.bilan = [4200+i,1850,2410,600]
			participants.append(e)
			fiches[e] = fiche
		var f := preload("res://ui/commun/bilan.gd").new()
		add_child(f)
		f.afficher("Grand Théâtre",8,272,0 if n==4 else (1 if n==10 else -1),participants[0],
			participants,fiches,func(): retours += 1)
		await pause_demo()
		var p := f.get_child(0).get_child(0)
		assert(p.position.y >= 0 and p.position.y+p.size.y <= 1080)
		var boutons := p.find_children("*","Button",true,false)
		assert(boutons.size() == 1 and boutons[0].text == "Retour au salon")
		boutons[0].pressed.emit()
		var tetes := 0
		for image in p.find_children("*","TextureRect",true,false):
			if image.texture and image.texture.resource_path.begins_with("res://ui/portraits/"):
				tetes += 1
				assert(image.get_parent().position.y + image.size.y < boutons[0].position.y)
		assert(tetes == n)
		f.queue_free()
	assert(retours == 3)
	print("UI ARENA : OK")
	get_tree().quit()
