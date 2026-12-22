extends "res://arena/menu.gd"
# Démonstration locale. Les effets empilés sont simulés pour vérifier le débordement.

var dossier := OS.get_environment("RANG_CAPTURES")
func capture(nom: String) -> void:
	await get_tree().create_timer(0.55).timeout
	await RenderingServer.frame_post_draw
	var fichier := dossier.path_join(nom+".png")
	var resultat := get_viewport().get_texture().get_image().save_png(fichier)
	print(nom,": ",resultat)

func _ready() -> void:
	super._ready()
	if dossier.is_empty():
		dossier = "user://"
	profil.nom = "Youssef"
	profil.classe = "flambeur"
	get_viewport().warp_mouse(Vector2(1890,1000))
	afficher("Sorts")
	get_viewport().warp_mouse(Vector2(214,336))
	await capture("Bulle")
	var classes: Array[String] = CatalogueArena.CLASSES
	var membres := {}
	var noms := ["Youssef","Ariel","Brann","Milo","Orvan","Ignis","Luna","Boros","Nox","Eldran"]
	for i in 10:
		membres[10+i] = {"nom":noms[i],"classe":classes[i%5],"communs":CatalogueArena.COMMUNS.slice(0,4),"equipe":0 if i<5 else 1,"pret":i!=6,"teinte":Color.WHITE}
	Reseau.identite = 10
	connecte = true
	_statut("Connecté au serveur")
	_message("salon",{"code":"A7B3E2","hote":10,"membres":{10:membres[10],16:membres[16]}})
	messages.assign(["Youssef : Salut !","Luna : Prête pour le combat."])
	afficher("Salon")
	await capture("04_Salon_2_joueurs")
	var c := InstanceCombatMMO.new()
	c.id=1
	var now := Time.get_ticks_msec()
	c.initialiser(membres,now)
	c.demarrer(now,true)
	c.etat.numero_tour = 1
	var moi: Entite = c.entites[10]
	for cle in ["aura_sang","rondache"]:
		var s: Sort = load("res://personnages/flambeur/sorts/aura_sang.tres") if cle=="aura_sang" else CatalogueArena.sort_id(cle)
		c.journal._sort(moi,s)
		s.effets[0].appliquer(moi,moi)
		c.journal._effets(moi,moi,cle)
	c.definir_connexion(11,false,now)
	_message("combat",c.instantane(now+10000))
	var o = combat.outils
	o.chat.message({"a":10,"canal":1,"texte":"Bien joué !"})
	await capture("Combat")
	var total: int = o.chat.lignes.size()
	o.chat.recevoir(combat.dernier_instantane.journal)
	assert(o.chat.lignes.size() == total)
	o.chat.choisir(1)
	await get_tree().process_frame
	assert(o.chat.flux.get_parsed_text().contains("Bien joué"))
	o.chat.choisir(2)
	await get_tree().process_frame
	assert(not o.chat.flux.get_parsed_text().contains("Bien joué"))
	o.chat.choisir(0)
	o.chat.saisir()
	assert(o.chat.entree.has_focus())
	var echap := InputEventKey.new()
	echap.keycode = KEY_ESCAPE
	echap.pressed = true
	o._input(echap)
	assert(not o.chat.entree.has_focus())
	var fiche = combat.dernier_instantane.participants[0]
	var avant: Array = fiche.effets.duplicate()
	for j in 10:
		fiche.effets.append({"source":10+j,"sort":"rondache","duree":1,"malus":false,"valeur":"500 bouclier"})
	o.effets.actualiser()
	assert(o.effets.groupes.size()>7 and o.effets.carte.size.y==98)
	o.effets.basculer()
	await capture("Pile")
	fiche.effets = avant
	o.effets.actualiser()
	o.chat.oublier_messages()
	assert(o.chat.lignes.size() == total-1)
	print("PASS HUD")
	o.ouvrir("Menu")
	await capture("Menu")
	o.ouvrir("Grimoire")
	await capture("Grimoire")
	o.ouvrir("Paramètres")
	for i in 4:
		o.options(i)
		await capture("Opt"+str(i))
	o.fermer()
	o.ouvrir("Caractéristiques")
	await capture("Stats")
	get_tree().quit()
