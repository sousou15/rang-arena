extends "res://arena/menu.gd"
var numero := 0
var taille := 10
var fichier := "/tmp/arena_5v5"
var test_discussion := false
var inscrit := false
var demarrage := false
var pret_envoi := false
func _ready() -> void:
	super._ready()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--agent="):
			numero=int(a.get_slice("=",1))
		if a.begins_with("--taille="):
			taille=int(a.get_slice("=",1))
		if a.begins_with("--code-file="):
			fichier=a.get_slice("=",1)
	profil.nom="Joueur"+str(numero)
	profil.classe=CatalogueArena.CLASSES[numero%5]
	profil.communs=CatalogueArena.COMMUNS.slice(0,4)
	if numero==0:
		lancer("creer")
	else:
		while not FileAccess.file_exists(fichier):
			await get_tree().create_timer(0.1).timeout
		lancer("rejoindre",FileAccess.get_file_as_string(fichier).strip_edges())
	get_tree().create_timer(50).timeout.connect(func(): push_error("TIMEOUT"); get_tree().quit(1))
func _message(type: String,d: Dictionary) -> void:
	super._message(type,d)
	if type=="salon":
		if not inscrit:
			inscrit=true
			if numero==0:
				var f := FileAccess.open(fichier,FileAccess.WRITE)
				f.store_string(d.code)
			Reseau.envoyer("pret")
		if numero==0 and d.membres.size()==taille and not demarrage:
			var prets := true
			for f in d.membres.values():
				prets = prets and f.pret
			if prets:
				demarrage=true
				Reseau.envoyer("demarrer")
	if type=="combat":
		if d.phase==EtatCombat.Phase.PLACEMENT and not pret_envoi:
			pret_envoi=true
			Reseau.envoyer_action_combat(d.id,"pret",Vector2i.ZERO,-1)
		if d.phase==EtatCombat.Phase.COMBAT:
			if d.participants.size()!=taille or d.ordre.size()!=taille or combat.etat.entites.size()!=taille:
				push_error("TAILLE INCORRECTE")
				get_tree().quit(1)
			else:
				if not test_discussion:
					test_discussion = true
					if numero==0:
						combat.outils.chat.soumettre("[b]Bonjour[/b]")
	if type=="discussion" and test_discussion:
		var lignes: Array = combat.outils.chat.lignes
		if d.texte != "[b]Bonjour[/b]" or lignes.back() != d:
			push_error("Discussion incorrecte")
			get_tree().quit(1)
			return
		print("PASS réseau ",taille," combattants, client ",numero," · discussion ENet")
		get_tree().quit()
