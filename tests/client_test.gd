extends "res://arena/menu.gd"
var mode := ""
var code_path := "/tmp/arena_room"
var premier := true
var demarre := false
var joue := false
var autre_joue := false
var termine := false
var tours := 0
var agent := 0
func _ready() -> void:
	super._ready()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--client="):
			mode = a.get_slice("=",1)
		if a.begins_with("--agent="):
			agent = int(a.get_slice("=",1))
		if a.begins_with("--code-file="):
			code_path = a.get_slice("=",1)
	profil.nom = "Test"+mode+str(agent)
	profil.classe = CatalogueArena.CLASSES[agent%5]
	profil.communs = CatalogueArena.COMMUNS.slice(0,4)
	afficher("Personnages")
	await get_tree().process_frame
	afficher("Sorts")
	await get_tree().process_frame
	afficher("Salons")
	await get_tree().process_frame
	if mode == "host":
		lancer("creer")
	elif mode == "bot":
		lancer("entrainement")
	else:
		while not FileAccess.file_exists(code_path):
			await get_tree().create_timer(0.25).timeout
		lancer("rejoindre",FileAccess.get_file_as_string(code_path).strip_edges())
	get_tree().create_timer(75).timeout.connect(func(): if not termine: push_error("TIMEOUT "+mode); get_tree().quit(1))

func _message(type: String,d: Dictionary) -> void:
	super._message(type,d)
	if type == "refus":
		print("REFUS ",d.message)
	if type == "salon":
		if premier:
			premier=false
			if mode == "host":
				var f := FileAccess.open(code_path,FileAccess.WRITE)
				f.store_string(d.code)
			Reseau.envoyer("pret")
		if mode == "host" and d.membres.size() == 2:
			var tous := true
			for f in d.membres.values():
				tous = tous and f.pret
			if tous and not demarre:
				demarre=true
				Reseau.envoyer("demarrer")
	if type == "combat":
		print("SNAP ",mode," phase=",d.phase," rev=",d.revision," tour=",d.numero_tour," coups=",d.coups.size())
		if d.phase == EtatCombat.Phase.PLACEMENT and not demarre:
			demarre=true
		if d.phase == EtatCombat.Phase.PLACEMENT and Reseau.identite not in d.prets:
			Reseau.envoyer_action_combat(d.id,"pret",Vector2i.ZERO,-1)
		if d.coups.size()>0 and d.numero_tour>=2:
			var infliges := 0
			var recus := 0
			for fiche in d.participants:
				infliges += int(fiche.bilan[0])
				recus += int(fiche.bilan[2])
			if recus == 0:
				return
			assert(infliges == recus)
			print("PASS DAMAGE ",mode," ",infliges)
			termine=true
			if mode == "bot":
				get_tree().quit(0)
			else:
				await get_tree().create_timer(1.0).timeout
				get_tree().quit(0)
			return
		if d.phase == EtatCombat.Phase.COMBAT and combat.tour_du_joueur():
			if d.acteur_marche == Reseau.identite:
				joue=true
				if mode == "host":
					print("PASS MOVE HOST")
			await get_tree().create_timer(maxf(0.15,float(d.action_ms)/1000.0+0.12)).timeout
			if not is_instance_valid(combat) or combat.revision!=d.revision:
				return
			var actif := combat.joueur_local
			var c := combat.etat
			var ennemis := []
			for e in c.entites:
				if e.equipe != actif.equipe:
					ennemis.append(e)
			if not joue:
				var access := c.accessibles()
				if not access.is_empty():
					var meilleure := access[0]
					for x in access:
						if c.grille.distance(x,ennemis[0].cellule)<c.grille.distance(meilleure,ennemis[0].cellule):
							meilleure=x
					Reseau.envoyer_action_combat(d.id,"deplacer",meilleure,-1)
					return
			for i in actif.sorts.size():
				var s := actif.sorts[i]
				if c.peut_lancer(actif,s):
					for ennemi in ennemis:
						if ennemi.cellule in c.cellules_ciblables(s):
							Reseau.envoyer_action_combat(d.id,"sort",ennemi.cellule,i)
							return
			joue=false
			Reseau.envoyer_action_combat(d.id,"tour",Vector2i.ZERO,-1)
