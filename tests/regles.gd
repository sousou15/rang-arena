extends SceneTree
var erreurs := 0
func verifie(ok: bool, texte: String) -> void:
	if not ok:
		erreurs += 1
		push_error(texte)
func _initialize() -> void:
	var total := 0
	var membres := {}
	for i in CatalogueArena.CLASSES.size():
		var id: String = CatalogueArena.CLASSES[i]
		var c := CatalogueArena.classe(id)
		# Silex est volontairement plus fragile : exactement 9 000 PV.
		var pv_ok: bool = c != null and (c.pv == 9000 if id == "silex" else c.pv >= 10000)
		verifie(c != null and c.pa==16 and c.pm==6 and pv_ok,"%s stats" % id)
		verifie(c.sorts.size()==6,"%s 6 sorts" % id)
		total += c.sorts.size()
		for sort in c.sorts:
			verifie(not sort.animation_lanceur.is_empty(),sort.nom)
		if i >= 5:
			continue
		for equipe in [0,1]:
			membres[10+i+5*equipe] = {"nom":c.nom,"classe":id,"communs":CatalogueArena.COMMUNS.slice(0,4),"equipe":equipe}
	for id in CatalogueArena.COMMUNS:
		var s := CatalogueArena.sort_id(id)
		verifie(s != null and s.effets.size()>0 and not s.animation_lanceur.is_empty(),"sort commun %s" % id)
		total += 1
	verifie(total==6*CatalogueArena.CLASSES.size()+6,"total sorts")
	verifie(not CatalogueArena.fiche_valide({"nom":"x","classe":"flambeur","communs":["pas","pas","pas","pas"]}),"doublons refusés")
	var instance := InstanceCombatMMO.new()
	instance.id=1
	verifie(instance.initialiser(membres,0),"5v5 initialisation")
	verifie(instance.etat.entites.size()==10,"10 combattants")
	var cellules := {}
	for e in instance.etat.entites:
		verifie(not cellules.has(e.cellule),"placements distincts")
		cellules[e.cellule]=true
		verifie(e.sorts.size()==10,"10 sorts équipés")
	for obs in instance.etat.grille.obstacles:
		verifie(Vector2i(20-obs.x,20-obs.y) in instance.etat.grille.obstacles,"symétrie obstacles")
	verifie(not instance.action(11,"placement",Vector2i(20,10),0,1),"placement ennemi refusé")
	for id in membres:
		verifie(instance.action(id,"pret",Vector2i.ZERO,-1,100),"prêt")
	verifie(instance.etat.phase==EtatCombat.Phase.COMBAT,"démarrage 5v5")
	var actif := instance.etat.entite_active()
	var id_actif: int = instance.ids[actif]
	verifie(not instance.action(999,"tour",Vector2i.ZERO,-1,1000),"inconnu refusé")
	verifie(not instance.action(id_actif,"sort",Vector2i(-1,-1),-1,1000),"sort invalide refusé")
	verifie(not instance.action(id_actif,"deplacer",Vector2i(20,20),-1,1000),"déplacement hors portée refusé")
	var accessibles := instance.etat.accessibles()
	verifie(not accessibles.is_empty(),"déplacement accessible")
	if not accessibles.is_empty():
		verifie(instance.action(id_actif,"deplacer",accessibles[0],-1,1000),"déplacement accepté")
	var f := CatalogueArena.classe("flambeur").creer_entite(Vector2i(1,1),0)
	var s := CatalogueArena.classe("siphon").creer_entite(Vector2i(2,1),1)
	var flambade := f.sorts[0].effets[0] as EffetDegats
	verifie(flambade.calculer_degats(f,s,36)==576,"dégâts multiplicateur")
	f.sorts[2].effets[0].appliquer(f,f)
	verifie(flambade.calculer_degats(f,s,36)==736,"aura +10 de base")
	f.pv=5000
	var rage := f.sorts[4].effets[0] as EffetDegats
	verifie(rage.calculer_degats(f,s,30)==1360,"rage sous moitié et aura")
	var l := CatalogueArena.classe("lieur").creer_entite(Vector2i(1,1),0)
	f.pv=5000
	l.sorts[1].effets[0].appliquer(l,f)
	verifie(f.pv>=5352 and f.pv<=5384,"soin intensité")
	var lump := CatalogueArena.classe("lumpen").creer_entite(Vector2i(1,1),0)
	lump.sorts[0].effets[0].appliquer(lump,s)
	verifie(s.poisons.size()==1 and s.poisons[0].tours_restants==2,"poison")
	lump.sorts[0].effets[0].appliquer(lump,s)
	verifie(s.poisons.size()==1,"poison non empilable")
	var farba := CatalogueArena.classe("farba").creer_entite(Vector2i(1,1),0)
	farba.sorts[0].effets[1].appliquer(farba,s)
	verifie(s.pa==14,"retrait PA")
	farba.sorts[2].effets[1].appliquer(farba,s)
	verifie(s.pm==5,"retrait PM")
	verifie(l.bilan[1]==f.pv-5000,"soins effectifs")
	verifie(s.retrait_pa==2 and s.retrait_pm==1,"entraves actives")
	instance.etat.declencher_poisons(s,s.poisons[0].moment)
	verifie(lump.bilan[0]>0 and lump.bilan[0]==s.bilan[2],"crédit des dégâts de poison")
	verifie(s.caracteristiques.emprise==2,"tank emprise")
	for id in membres:
		var c := CatalogueArena.classe(membres[id].classe)
		var e := c.creer_entite(Vector2i.ZERO,0)
		e.sorts = CatalogueArena.sorts(membres[id].classe,CatalogueArena.COMMUNS.slice(0,4))
		for sort in e.sorts:
			for effet in sort.effets:
				verifie(not effet.infos_infobulle(e).is_empty(),"infobulle "+sort.nom)
	zoeth()
	silex()
	kinnik()
	invocations()
	syro()
	mili()
	grand_theatre()
	vol_de_vie_et_apercus()
	video_ouverture()
	print("REGLES : ", "OK" if erreurs==0 else "%d erreurs" % erreurs)
	quit(0 if erreurs==0 else 1)


# --- Zoeth (hors du montage 5v5, qui ne prend que les cinq premières classes) ---

const CODEC := preload("res://combat_mmo/codec_combat.gd")

## Petite arène : mur en (3,2) et en (2,6).
func arene(entites: Array[Entite]) -> EtatCombat:
	var carte := Carte.new()
	carte.plan = """
.........
.........
...#.....
.........
.........
.........
..#......
"""
	var etat := EtatCombat.new(Grille.new(carte), entites)
	etat.phase = EtatCombat.Phase.COMBAT
	etat.entites.clear()
	etat.entites.append_array(entites)
	etat.index_tour = 0
	etat.mettre_a_jour_obstacles()
	return etat

func sort_de(e: Entite, id: String) -> Sort:
	for sort in e.sorts:
		if sort.identifiant == id:
			return sort
	return null

func zoeth() -> void:
	var c := CatalogueArena.classe("zoeth")
	verifie(c != null, "zoeth découverte")
	if c == null:
		return
	verifie("zoeth" in CatalogueArena.CLASSES and CatalogueArena.CLASSES[0] == "flambeur", "zoeth au catalogue, Flambeur par défaut")
	var ids := []
	for sort in c.sorts:
		ids.append(sort.identifiant)
	verifie(ids == ["flemme","en_roue_libre","faux_raccord","dans_ta_face","dans_le_viseur","derniere_prise"], "zoeth : ordre des sorts")
	verifie(c.nom == "Zoeth" and c.ordre == 60 and c.role == "Dégâts · Mobilité", "zoeth : fiche")
	verifie(c.pv == 10000 and c.pa == 16 and c.pm == 6, "zoeth : PV PA PM")
	var k := c.caracteristiques
	verifie(k.intensite == 1500 and k.critique == 10 and k.amplification == 25 and k.emprise == 1 and k.entrave == 1, "zoeth : caractéristiques")
	verifie(c.classe_fx == "zoeth" and ResourceLoader.exists(c.chemin_scene), "zoeth : modèle 3D")
	verifie(c.portrait != null and c.portrait_selection != null and c.illustration != null, "zoeth : trois images")
	var vue := c.creer_vue()
	verifie(not vue.find_children("*", "MeshInstance3D", true, false).is_empty(), "zoeth : modèle affiché")
	vue.free()
	for sort in c.sorts:
		verifie(sort.icone != null and sort.icone.get_width() == 160, "zoeth : icône 160 px " + sort.nom)
		for effet in sort.effets:
			verifie(not effet.infos_infobulle(c.creer_entite(Vector2i.ZERO, 0)).is_empty(), "zoeth : infobulle " + sort.nom)
	verifie(CatalogueArena.fiche_valide({"nom":"Zo","classe":"zoeth","communs":CatalogueArena.COMMUNS.slice(0,4)}), "zoeth : fiche valide")
	verifie(not CatalogueArena.fiche_valide({"nom":"Zo","classe":"zoeth","communs":["tir","tir","pas","souffle"]}), "zoeth : doublons refusés")

	# Dégâts effectifs (facteur 16 avec 1 500 d'intensité, puissance neutre).
	var z := c.creer_entite(Vector2i(1,2), 0)
	var cible := Entite.new("Cible", 10000, 16, 6, Vector2i(4,5), 1)
	var degats := {}
	for id in ["dans_ta_face","dans_le_viseur","derniere_prise"]:
		var e := sort_de(z, id).effets[0] as EffetDegats
		degats[id] = [e.calculer_degats(z, cible, e.degats_min), e.calculer_degats(z, cible, e.degats_max)]
	verifie(degats.dans_ta_face == [480, 544], "Dans ta face 480–544 (%s)" % [degats.dans_ta_face])
	verifie(degats.dans_le_viseur == [384, 432], "Dans le viseur 384–432 (%s)" % [degats.dans_le_viseur])
	verifie(degats.derniere_prise == [656, 752], "Dernière prise 656–752 (%s)" % [degats.derniere_prise])

	# 16 PA / 6 PM → Flemme → 22 / 0 → élan (3) et téléportation (2) → 17.
	z.caracteristiques.critique = 0
	var etat := arene([z, cible])
	var flemme := sort_de(z, "flemme")
	var elan := sort_de(z, "en_roue_libre")
	var raccord := sort_de(z, "faux_raccord")
	var prise := sort_de(z, "derniere_prise")
	var face := sort_de(z, "dans_ta_face")
	var viseur := sort_de(z, "dans_le_viseur")
	verifie(not etat.peut_lancer(z, prise) and not etat.lancer_sort(prise, cible.cellule) and z.pa == 16,
		"Dernière prise refusée avant Flemme, sans PA dépensé")
	verifie(not etat.ciblage_valide(elan, z, Vector2i(4,2)) and not etat.ciblage_valide(elan, z, Vector2i(3,2)),
		"élan bloqué par le mur")
	verifie(etat.lancer_sort(flemme, z.cellule) and z.pa == 22 and z.pm == 0, "Flemme : 22 PA, 0 PM (%d/%d)" % [z.pa, z.pm])
	verifie(not etat.peut_lancer(z, flemme) and not etat.lancer_sort(flemme, z.cellule), "Flemme une seule fois")
	verifie(etat.peut_lancer(z, elan) and etat.peut_lancer(z, raccord), "déplacements disponibles à 0 PM")
	verifie(etat.lancer_sort(elan, Vector2i(1,5)) and z.cellule == Vector2i(1,5) and z.pa == 19, "élan de 3 cases (%s, %d PA)" % [z.cellule, z.pa])
	verifie(not etat.ciblage_valide(raccord, z, Vector2i(2,6)), "téléportation refusée sur un mur")
	verifie(not etat.ciblage_valide(raccord, z, Vector2i(4,5)) or etat.grille.distance(z.cellule, Vector2i(4,5)) > 2,
		"téléportation refusée sur un occupant")
	verifie(etat.lancer_sort(raccord, Vector2i(3,5)) and z.cellule == Vector2i(3,5) and z.pa == 17, "téléportation : 17 PA (%d)" % z.pa)
	verifie(not etat.peut_lancer(z, elan) and not etat.peut_lancer(z, raccord), "déplacements : 1 par tour")
	# Cibles invalides.
	verifie(not etat.ciblage_valide(face, z, Vector2i(3,4)), "Dans ta face : case vide refusée")
	verifie(not etat.ciblage_valide(viseur, z, cible.cellule) or etat.grille.distance(z.cellule, cible.cellule) >= 2
		or cible.cellule not in etat.cellules_ciblables(viseur), "Dans le viseur : pas au contact")
	verifie(cible.cellule not in etat.cellules_ciblables(viseur), "Dans le viseur : portée 2–5")
	# Reconnexion : le marqueur (Flemme lancée ce tour) suit l'instantané.
	var copie := c.creer_entite(Vector2i.ZERO, 0)
	CODEC.appliquer(copie, CODEC.encoder(z, 1, "zoeth", 1))
	verifie(prise.condition_remplie(copie) and copie.pa == 17 and copie.pm == 0, "reconnexion : marqueur et PA conservés")
	var pv_avant := cible.pv
	verifie(etat.lancer_sort(prise, cible.cellule) and z.pa == 12, "Dernière prise après Flemme")
	verifie(pv_avant - cible.pv >= 656 and pv_avant - cible.pv <= 752, "Dernière prise : %d dégâts" % (pv_avant - cible.pv))
	# Fin de tour : rien n'est reporté, le marqueur expire.
	etat.fin_de_tour()
	etat.fin_de_tour()
	verifie(etat.entite_active() == z and z.pa == 16 and z.pm == 6, "tour suivant : 16 PA, 6 PM (%d/%d)" % [z.pa, z.pm])
	verifie(not prise.condition_remplie(z) and not etat.peut_lancer(z, prise), "marqueur expiré au tour suivant")
	verifie(not etat.peut_lancer(z, flemme), "Flemme en relance")

	# 2 PM retirés : 16 PA / 4 PM → 20 PA.
	var z2 := c.creer_entite(Vector2i(1,2), 0)
	var etat2 := arene([z2, Entite.new("Cible", 10000, 16, 6, Vector2i(7,5), 1)])
	z2.pm = 4
	z2.retrait_pm = 2
	verifie(etat2.lancer_sort(sort_de(z2, "flemme"), z2.cellule) and z2.pa == 20 and z2.pm == 0, "2 PM retirés : 20 PA (%d)" % z2.pa)
	var z3 := c.creer_entite(Vector2i(1,2), 0)
	var etat3 := arene([z3, Entite.new("Cible", 10000, 16, 6, Vector2i(7,5), 1)])
	z3.pm = 0
	verifie(not etat3.lancer_sort(sort_de(z3, "flemme"), z3.cellule) and z3.pa == 16, "Flemme refusée sans PM")
	verifie(z3.caracteristiques.densite(0) == 0 and z3.caracteristiques.densite(1) == 0, "zoeth : aucune réduction de dégâts")

	# Composition mixte de dix participants avec Zoeth.
	var membres := {}
	var mixte := [["zoeth","flambeur","lieur","siphon","lumpen"], ["farba","zoeth","flambeur","lieur","siphon"]]
	for equipe in [0, 1]:
		for i in 5:
			membres[100 + i + 5 * equipe] = {"nom":"P%d" % i, "classe":mixte[equipe][i],
				"communs":CatalogueArena.COMMUNS.slice(0,4), "equipe":equipe}
	var instance := InstanceCombatMMO.new()
	instance.id = 2
	verifie(instance.initialiser(membres, 0), "mixte : initialisation 10 participants avec Zoeth")
	verifie(instance.etat.entites.size() == 10, "mixte : 10 combattants")
	var zoeths := 0
	for e in instance.etat.entites:
		if e.sorts.size() == 10 and e.sorts[0].identifiant == "flemme":
			zoeths += 1
	verifie(zoeths == 2, "mixte : deux Zoeth équipés de 10 sorts")
	for id in membres:
		verifie(instance.action(id, "pret", Vector2i.ZERO, -1, 100), "mixte : prêt")
	verifie(instance.etat.phase == EtatCombat.Phase.COMBAT, "mixte : combat démarré")
	var tours := 0
	for n in 40:
		var actif := instance.etat.entite_active()
		if actif == null:
			break
		verifie(instance.action(instance.ids[actif], "tour", Vector2i.ZERO, -1, 1000 + n * 1000), "mixte : changement de tour")
		tours += 1
	verifie(tours == 40, "mixte : 40 changements de tour")

	# IA : à portée, elle convertit d'abord ; jamais Dernière prise avant
	# Flemme ; pas de boucle sur le sort gratuit.
	var bot := c.creer_entite(Vector2i(1,1), 0)
	bot.ia = IaTactique.new()
	var proie := Entite.new("Cible", 30000, 16, 6, Vector2i(1,4), 1)
	var etat4 := arene([bot, proie])
	var premiere: Dictionary = bot.ia.prochaine_action(etat4)
	verifie(premiere.get("type") == "sort" and premiere.sort.identifiant == "flemme", "IA : à portée, Flemme d'abord")
	var lances := _jouer_ia(etat4, bot)
	print("  IA Zoeth à portée : ", ", ".join(PackedStringArray(lances)))
	verifie(lances.count("flemme") == 1, "IA : une seule Flemme (%s)" % [lances])
	verifie(not lances.has("derniere_prise") or lances.find("derniere_prise") > lances.find("flemme"), "IA : Dernière prise après Flemme")
	verifie(lances.has("derniere_prise"), "IA : Dernière prise utilisée (%s)" % [lances])
	# Loin : la marche ne suffit pas, conversion puis élan/téléportation.
	var bot2 := c.creer_entite(Vector2i(0,0), 0)
	bot2.ia = IaTactique.new()
	var loin := Entite.new("Cible", 30000, 16, 6, Vector2i(8,6), 1)
	var etat5 := arene([bot2, loin])
	var lances2 := _jouer_ia(etat5, bot2)
	print("  IA Zoeth loin : ", ", ".join(PackedStringArray(lances2)))
	verifie(lances2.size() >= 1 and lances2.size() <= 12, "IA loin : agit et s'arrête (%s)" % [lances2])
	verifie(loin.pv < 30000, "IA loin : finit par frapper (%d PV)" % loin.pv)

## Joue le tour du bot comme le serveur (20 actions au plus) ; rend les sorts lancés.
func _jouer_ia(etat: EtatCombat, bot: Entite) -> Array:
	var lances := []
	for n in 20:
		var a: Dictionary = bot.ia.prochaine_action(etat)
		match a.get("type"):
			"sort":
				if not etat.lancer_sort(a.sort, a.cellule):
					break
				lances.append(a.sort.identifiant)
			"deplacer":
				if etat.deplacer(a.cellule).size() < 2:
					break
				lances.append("marche")
			_:
				break
	return lances


# --- Silex ---

func silex() -> void:
	var c := CatalogueArena.classe("silex")
	verifie(c != null, "silex découvert")
	if c == null:
		return
	var ids := []
	for sort in c.sorts:
		ids.append(sort.identifiant)
	verifie(ids == ["facette","prisme","ecrin","verriere","contre_jour","cristallisation"], "silex : ordre des sorts")
	verifie(c.nom == "Silex" and c.ordre == 70 and c.role == "Protection · Distance" and c.pv == 9000, "silex : fiche, 9 000 PV")
	var k := c.caracteristiques
	verifie(k.intensite == 1500 and k.critique == 10 and k.amplification == 25 and k.emprise == 1 and k.entrave == 1, "silex : caractéristiques")
	verifie(c.classe_fx == "silex" and ResourceLoader.exists(c.chemin_scene) and c.portrait != null and c.illustration != null, "silex : modèle 3D, trois images")
	var vue := c.creer_vue()
	verifie(not vue.find_children("*", "MeshInstance3D", true, false).is_empty(), "silex : modèle affiché")
	vue.free()
	var temoin := c.creer_entite(Vector2i.ZERO, 0)
	for sort in c.sorts:
		verifie(sort.icone != null and sort.icone.get_width() == 160, "silex : icône " + sort.nom)
		for effet in sort.effets:
			verifie(not effet.infos_infobulle(temoin).is_empty(), "silex : infobulle " + sort.nom)
	# Dégâts effectifs (× 16).
	var s := c.creer_entite(Vector2i(1,1), 0)
	var cible := Entite.new("Cible", 10000, 16, 6, Vector2i(5,1), 1)
	for ligne in [["facette", 320, 368], ["prisme", 416, 464]]:
		var e := sort_de(s, ligne[0]).effets[0] as EffetDegats
		var fourchette := [e.calculer_degats(s, cible, e.degats_min), e.calculer_degats(s, cible, e.degats_max)]
		verifie(fourchette == [ligne[1], ligne[2]], "%s %d–%d (%s)" % [ligne[0], ligne[1], ligne[2], fourchette])

	# Arène : Silex (1,1), alliés A (2,2) et B (1,4) derrière le mur (3,2) ? — voir le plan.
	var allie := Entite.new("Allié", 10000, 16, 6, Vector2i(2,2), 0)
	var loin := Entite.new("Loin", 10000, 16, 6, Vector2i(4,1), 0)
	var derriere := Entite.new("Derrière", 10000, 16, 6, Vector2i(4,2), 0)
	var ennemi := Entite.new("Ennemi", 10000, 16, 6, Vector2i(1,3), 1)
	var etat := arene([s, allie, loin, derriere, ennemi])
	var ecrin := sort_de(s, "ecrin")
	var verriere := sort_de(s, "verriere")
	var contre := sort_de(s, "contre_jour")
	var cristal := sort_de(s, "cristallisation")
	verifie(not etat.ciblage_valide(ecrin, s, ennemi.cellule), "Écrin : ennemi refusé")
	verifie(not etat.lancer_sort(cristal, s.cellule) and s.pa == 16, "Cristallisation sans bouclier : refusée sans dépense")
	verifie(not etat.ciblage_valide(contre, s, s.cellule), "Contre-jour : pas sur Silex")
	verifie(etat.lancer_sort(ecrin, s.cellule) and s.total_bouclier() == 800 and s.pa == 12, "Écrin sur Silex (portée 0) : 800")
	# Verrière centrée sur (1,2) : Silex (1,1) et l'allié (2,2) dedans, l'ennemi (1,3) aussi mais exclu,
	# l'allié en (4,1) hors du losange de rayon 2.
	var zone := etat.cellules_zone(verriere, s.cellule, Vector2i(1,2))
	verifie(s.cellule in zone and allie.cellule in zone and ennemi.cellule in zone and loin.cellule not in zone, "Verrière : losange de rayon 2")
	verifie(etat.lancer_sort(verriere, Vector2i(1,2)), "Verrière lancée")
	verifie(s.total_bouclier() == 1250 and allie.total_bouclier() == 450 and ennemi.total_bouclier() == 0 and loin.total_bouclier() == 0,
		"Verrière : 450 par allié couvert, rien aux ennemis ni hors zone")
	# Contre-jour derrière le mur (3,2), sans ligne de vue.
	verifie(Vector2i(4,2) in etat.cellules_ciblables(contre), "Contre-jour : allié derrière le mur")
	verifie(etat.lancer_sort(contre, derriere.cellule) and derriere.total_bouclier() == 500 and s.pa == 4, "Contre-jour : 500")
	etat.fin_de_tour()
	# Tour suivant de Silex : Cristallisation (une seule mesure par receveur).
	while etat.entite_active() != s:
		etat.fin_de_tour()
	derriere.boucliers.clear()
	derriere.ajouter_bouclier(600, 3)
	var bilan: int = s.bilan[3]
	var avant := {}
	for e in [s, allie, derriere]:
		avant[e] = e.total_bouclier()
	verifie(etat.lancer_sort(cristal, s.cellule), "Cristallisation lancée")
	verifie(derriere.total_bouclier() == 1200 and derriere.boucliers[0].cristal, "600 → 1 200, copie en tête")
	verifie(s.total_bouclier() == avant[s] * 2 and allie.total_bouclier() == avant[allie] * 2 and loin.total_bouclier() == 0,
		"tous les alliés doublés, sans bouclier rien")
	verifie(s.bilan[3] - bilan == avant[s] + avant[allie] + avant[derriere], "bouclier ajouté compté une fois")
	verifie(ennemi.total_bouclier() == 0, "Cristallisation : aucun ennemi")
	derriere.recevoir_degats(400)
	verifie(derriere.total_bouclier() == 800 and derriere.boucliers[0].cristal and derriere.boucliers[0].points == 200,
		"400 reçus : la copie part d'abord (800)")
	derriere.ajouter_bouclier(300, 2)
	verifie(derriere.total_bouclier() == 1100 and derriere.boucliers[0].points == 200, "bouclier posé ensuite : pas doublé")
	var copie := Entite.new("Copie", 10000, 16, 6, Vector2i.ZERO, 0)
	CODEC.appliquer(copie, CODEC.encoder(derriere, 4, "x", 1))
	verifie(copie.boucliers.size() == 3 and copie.boucliers[0].cristal and copie.total_bouclier() == 1100, "reconnexion : couche cristal conservée")
	derriere.diminuer_duree_boucliers()
	verifie(derriere.total_bouclier() == 900 and not derriere.a_couche_cristal(), "expiration : seul le reste de la copie part (600 + 300)")
	# Pas de cumul entre deux Silex, refus sans dépense ; mort.
	var s2 := c.creer_entite(Vector2i(6,1), 0)
	var etat2 := arene([s2, Entite.new("Ennemi", 10000, 16, 6, Vector2i(8,6), 1)])
	s2.ajouter_couche_cristal(500, 1)
	verifie(not etat2.lancer_sort(sort_de(s2, "cristallisation"), s2.cellule) and s2.pa == 16, "couche existante : pas de cumul, refus sans dépense")
	var mort := Entite.new("Mort", 10000, 16, 6, Vector2i(6,3), 0)
	mort.ajouter_bouclier(500, 2)
	mort.pv = 0
	verifie(not EffetCristallisation.eligible(mort), "allié mort : non éligible")

	# Composition mixte de dix participants avec Silex.
	var membres := {}
	var mixte := [["silex","flambeur","lieur","zoeth","lumpen"], ["farba","silex","flambeur","siphon","lieur"]]
	for equipe in [0, 1]:
		for i in 5:
			membres[200 + i + 5 * equipe] = {"nom":"S%d" % i, "classe":mixte[equipe][i],
				"communs":CatalogueArena.COMMUNS.slice(0,4), "equipe":equipe}
	var instance := InstanceCombatMMO.new()
	instance.id = 3
	verifie(instance.initialiser(membres, 0) and instance.etat.entites.size() == 10, "silex : mixte 10 participants")
	for e in instance.etat.entites:
		verifie(e.sorts.size() == 10, "silex mixte : 10 sorts")
		if e.sorts[0].identifiant == "facette":
			verifie(e.pv_max == 9000, "silex mixte : 9 000 PV")

	# IA : un allié exposé est protégé avant l'attaque.
	var bot := c.creer_entite(Vector2i(1,1), 0)
	bot.ia = IaTactique.new()
	var protege := Entite.new("Allié", 10000, 16, 6, Vector2i(2,4), 0)
	var menace := Entite.new("Ennemi", 30000, 16, 6, Vector2i(4,5), 1)
	var etat3 := arene([bot, protege, menace])
	var premiere: Dictionary = bot.ia.prochaine_action(etat3)
	verifie(premiere.get("type") == "sort" and IaTactique.role(premiere.sort) == IaTactique.Role.BOUCLIER, "IA Silex : protège d'abord")
	var lances := _jouer_ia(etat3, bot)
	print("  IA Silex : ", ", ".join(PackedStringArray(lances)))
	verifie(lances.size() <= 20 and (lances.has("facette") or lances.has("prisme")), "IA Silex : protège puis tire")
	mesurer_boucliers()


## Boucliers donnés par tour de Silex, combats entièrement joués par l'IA.
func mesurer_boucliers() -> void:
	for format in [["1v1", [["silex"], ["flambeur"]]], ["5v5", [["silex","flambeur","lieur","siphon","lumpen"], ["farba","flambeur","lieur","siphon","lumpen"]]]]:
		var membres := {}
		var n := 0
		for equipe in [0, 1]:
			for classe in format[1][equipe]:
				membres[300 + n] = {"nom":"M%d" % n, "classe":classe, "communs":CatalogueArena.COMMUNS.slice(0,4), "equipe":equipe}
				n += 1
		var instance := InstanceCombatMMO.new()
		instance.id = 9
		instance.initialiser(membres, 0)
		var silex_e: Entite = null
		for e in instance.etat.entites:
			e.ia = IaTactique.new()
			if e.sorts[0].identifiant == "facette":
				silex_e = e
		for id in membres:
			instance.action(id, "pret", Vector2i.ZERO, -1, 100)
		var t := 1000
		var tours_silex := 0
		var actif_avant: Entite = null
		while instance.etat.phase == EtatCombat.Phase.COMBAT and instance.etat.numero_tour <= 12 and t < 3000000:
			var actif := instance.etat.entite_active()
			if actif != actif_avant and actif == silex_e:
				tours_silex += 1
			actif_avant = actif
			instance.actualiser(t)
			t += 700
		var donnes: int = silex_e.bilan[3]
		print("  Boucliers de Silex en %s : %d en %d tours (%d par tour), fin au tour %d" % [format[0], donnes, tours_silex,
			donnes / maxi(1, tours_silex), instance.etat.numero_tour])
		verifie(tours_silex > 0 and donnes > 0, "mesure %s" % format[0])


# --- Kinnik ---

func zones_de(etat: EtatCombat, lanceur: Entite, type: int) -> Array:
	return etat.zones_persistantes.filter(func(z): return z.lanceur == lanceur and z.type == type)

## Fait jouer les tours jusqu'au début du tour de « qui ».
func jusqua(etat: EtatCombat, qui: Entite) -> void:
	etat.fin_de_tour()
	var n := 0
	while etat.entite_active() != qui and n < 20:
		etat.fin_de_tour()
		n += 1

func kinnik() -> void:
	var c := CatalogueArena.classe("kinnik")
	verifie(c != null, "kinnik découvert")
	if c == null:
		return
	var ids := []
	for sort in c.sorts:
		ids.append(sort.identifiant)
	verifie(ids == ["coup_de_pinceau","rouge_vif","bleu_profond","jaune_solaire","nature_morte","chef_d_oeuvre"], "kinnik : ordre des sorts")
	verifie(c.nom == "Kinnik" and c.ordre == 80 and c.role == "Contrôle · Glyphes et pièges" and c.pv == 10000, "kinnik : fiche")
	var k := c.caracteristiques
	verifie(k.intensite == 1500 and k.critique == 10 and k.amplification == 25 and k.emprise == 1 and k.entrave == 1, "kinnik : caractéristiques")
	verifie(c.classe_fx == "kinnik" and ResourceLoader.exists(c.chemin_scene) and c.portrait != null and c.illustration != null, "kinnik : modèle 3D, trois images")
	var temoin := c.creer_entite(Vector2i.ZERO, 0)
	for sort in c.sorts:
		verifie(sort.icone != null and sort.icone.get_width() == 160, "kinnik : icône " + sort.nom)
		for effet in sort.effets:
			verifie(not effet.infos_infobulle(temoin).is_empty(), "kinnik : infobulle " + sort.nom)

	# Arène : Kinnik K (1,1) équipe 0, allié A, ennemis E1 E2, Kinnik adverse K2.
	var kin := c.creer_entite(Vector2i(5,1), 0)
	kin.caracteristiques.critique = 0
	var e1 := Entite.new("E1", 10000, 16, 6, Vector2i(5,4), 1)
	var allie := Entite.new("A", 10000, 16, 6, Vector2i(4,4), 0)
	var etat := arene([kin, e1, allie])
	var pinceau := sort_de(kin, "coup_de_pinceau")
	var rouge := sort_de(kin, "rouge_vif")
	var bleu := sort_de(kin, "bleu_profond")
	var jaune := sort_de(kin, "jaune_solaire")
	var piege := sort_de(kin, "nature_morte")
	var chef := sort_de(kin, "chef_d_oeuvre")
	var d := pinceau.effets[0] as EffetDegats
	verifie([d.calculer_degats(kin, e1, d.degats_min), d.calculer_degats(kin, e1, d.degats_max)] == [304, 352], "Coup de pinceau 304–352")
	var dr := (rouge.effets[0] as EffetZonePersistante).effets_associes[0] as EffetDegats
	verifie(dr.calculer_degats(kin, e1, 25) == 400, "Rouge vif : 400")
	var dp := (piege.effets[0] as EffetZonePersistante).effets_associes[0] as EffetDegats
	verifie(dp.calculer_degats(kin, e1, 28) == 448, "Nature morte : 448")
	verifie(not etat.lancer_sort(chef, kin.cellule) and kin.pa == 16, "Chef-d'œuvre sans glyphe : refusé sans dépense")
	verifie(not etat.ciblage_valide(rouge, kin, Vector2i(3,2)), "glyphe : pas sur un mur")
	# Pose : aucun pulse.
	verifie(etat.lancer_sort(rouge, e1.cellule) and e1.pv == 10000 and allie.pv == 10000, "Rouge vif posé, pas de pulse à la pose")
	var zr: ZonePersistante = zones_de(etat, kin, ZonePersistante.Type.GLYPHE)[0]
	verifie(zr.cellules.size() == 5 and zr.centre == e1.cellule and zr.rayon == 1 and zr.id > 0 and zr.motif == 1, "glyphe : losange de rayon 1, centre, id, motif")
	# Glyphe au bord et contre le mur : cases hors carte et mur exclues.
	var kb := c.creer_entite(Vector2i(4,0), 0)
	var etat_b := arene([kb, Entite.new("X", 10000, 16, 6, Vector2i(8,6), 1)])
	verifie(etat_b.lancer_sort(sort_de(kb, "rouge_vif"), Vector2i(8,0)), "glyphe dans le coin")
	var zb: ZonePersistante = etat_b.zones_persistantes[0]
	verifie(zb.cellules.size() == 3 and Vector2i(8,0) in zb.cellules, "glyphe dans le coin : 3 cases (%d)" % zb.cellules.size())
	verifie(etat_b.lancer_sort(sort_de(kb, "bleu_profond"), Vector2i(4,2)), "glyphe contre le mur")
	verifie(Vector2i(3,2) not in etat_b.zones_persistantes[1].cellules and etat_b.zones_persistantes[1].cellules.size() == 4, "glyphe contre le mur : mur exclu")
	# Bleu sur E1 aussi (glyphes superposés), puis Chef-d'œuvre hors du tour d'E1.
	verifie(etat.lancer_sort(bleu, Vector2i(6,4)) and e1.cellule in zones_de(etat, kin, ZonePersistante.Type.GLYPHE)[1].cellules, "Bleu profond superposé")
	verifie(kin.pa == 9, "PA après deux glyphes (%d)" % kin.pa)
	verifie(etat.lancer_sort(chef, kin.cellule), "Chef-d'œuvre lancé")
	verifie(e1.pv == 9600 and allie.pv == 10000, "Chef-d'œuvre : 400 à l'ennemi, rien à l'allié (%d)" % e1.pv)
	verifie(e1.pm == 4, "Chef-d'œuvre : -2 PM, comptés pour le prochain tour d'E1 (%d)" % e1.pm)
	verifie(kin.bilan[0] == 400, "dégâts crédités au peintre")
	verifie(zones_de(etat, kin, ZonePersistante.Type.GLYPHE).size() == 2, "Chef-d'œuvre : rien n'est consommé")
	# Tour d'E1 : le rouge pulse, le bleu ne retire rien de plus ce tour-ci.
	etat.fin_de_tour()
	verifie(etat.entite_active() == e1 and e1.pv == 9200 and e1.pm == 4, "début du tour d'E1 : 400, PM non cumulés (%d PV, %d PM)" % [e1.pv, e1.pm])
	var pv_avant := e1.pv
	etat.deplacer(Vector2i(5,3))
	verifie(e1.pv == pv_avant, "traverser un glyphe : pas de pulse")
	etat.deplacer(Vector2i(5,4))
	# Tour de l'allié (dans le rouge) : rien.
	etat.fin_de_tour()
	verifie(allie.pv == 10000, "allié dans un glyphe ennemi : rien")
	# K : 2e tour. Jaune sur une case voisine (K blessé, dedans).
	etat.fin_de_tour()
	verifie(etat.entite_active() == kin, "retour de Kinnik")
	kin.pv = 5000
	verifie(etat.lancer_sort(jaune, Vector2i(5,0)) and kin.pv == 5000, "Jaune solaire posé, pas de soin à la pose")
	jusqua(etat, e1)
	verifie(e1.pv == 9200 - 400 and e1.pm == 4, "2e pulse d'E1 : rouge 400, bleu -2 PM (%d PV, %d PM)" % [e1.pv, e1.pm])
	jusqua(etat, kin)
	# 3e tour de K : les deux premiers glyphes expirent (après le pulse du
	# jaune, qui soigne K) ; le jaune reste un tour de plus.
	verifie(kin.pv == 5352, "Jaune : soin de 352 au début du tour de Kinnik (%d)" % kin.pv)
	verifie(zones_de(etat, kin, ZonePersistante.Type.GLYPHE).size() == 1, "rouge et bleu expirés au 2e tour suivant du peintre")
	jusqua(etat, kin)
	verifie(kin.pv == 5704 and zones_de(etat, kin, ZonePersistante.Type.GLYPHE).is_empty(), "jaune : 2e soin puis expiration (%d)" % kin.pv)

	# Deux Kinnik d'équipes différentes : Chef-d'œuvre n'active que les siens.
	var ka := c.creer_entite(Vector2i(4,1), 0)
	var kb2 := c.creer_entite(Vector2i(6,5), 1)
	var cible_a := Entite.new("CibleA", 10000, 16, 6, Vector2i(4,4), 1)
	var cible_b := Entite.new("CibleB", 10000, 16, 6, Vector2i(4,5), 0)
	ka.caracteristiques.critique = 0
	kb2.caracteristiques.critique = 0
	var etat2 := arene([ka, kb2, cible_a, cible_b])
	etat2.lancer_sort(sort_de(ka, "rouge_vif"), Vector2i(4,4))
	etat2.fin_de_tour()
	etat2.lancer_sort(sort_de(kb2, "rouge_vif"), Vector2i(4,5))
	etat2.fin_de_tour()
	etat2.fin_de_tour()
	etat2.fin_de_tour()
	verifie(etat2.entite_active() == ka, "tour de Kinnik A")
	var pv_a := cible_a.pv
	var pv_b := cible_b.pv
	verifie(etat2.lancer_sort(sort_de(ka, "chef_d_oeuvre"), ka.cellule), "Chef-d'œuvre de A")
	verifie(cible_a.pv == pv_a - 400 and cible_b.pv == pv_b, "glyphe de l'autre Kinnik non activé")
	# Mort du lanceur : ses zones disparaissent.
	kb2.pv = 0
	etat2.retirer_entites_mortes()
	verifie(zones_de(etat2, kb2, ZonePersistante.Type.GLYPHE).is_empty(), "mort du peintre : zones nettoyées")

	# Piège : case libre, un seul par case et par lanceur, visible de l'équipe.
	var kp := c.creer_entite(Vector2i(5,3), 0)
	var proie := Entite.new("Proie", 10000, 16, 6, Vector2i(4,6), 1)
	var kp2 := c.creer_entite(Vector2i(8,4), 1)
	kp.caracteristiques.critique = 0
	var etat3 := arene([kp, proie, kp2])
	var np := sort_de(kp, "nature_morte")
	verifie(not etat3.ciblage_valide(np, kp, proie.cellule), "piège : case occupée refusée")
	verifie(etat3.lancer_sort(np, Vector2i(5,6)), "piège posé en (5,6)")
	var zp: ZonePersistante = zones_de(etat3, kp, ZonePersistante.Type.PIEGE)[0]
	verifie(not etat3.ciblage_valide(np, kp, Vector2i(5,6)), "piège : pas deux sur la même case")
	verifie(zp.visible_pour(0) and not zp.visible_pour(1), "piège : visible de son équipe seulement")
	etat3.fin_de_tour()
	# L'autre équipe peut poser sur la même case sans rien apprendre.
	etat3.fin_de_tour()
	verifie(etat3.entite_active() == kp2 and etat3.lancer_sort(sort_de(kp2, "nature_morte"), Vector2i(5,6)), "superposition entre équipes permise")
	verifie(zones_de(etat3, kp, ZonePersistante.Type.PIEGE).size() == 1 and zones_de(etat3, kp2, ZonePersistante.Type.PIEGE).size() == 1, "deux pièges sur la case")
	while etat3.entite_active() != proie:
		etat3.fin_de_tour()
	# La proie traverse le piège à mi-chemin et continue (elle survit).
	var trajet := etat3.deplacer(Vector2i(7,6))
	verifie(proie.pv == 10000 - 448 and zones_de(etat3, kp, ZonePersistante.Type.PIEGE).is_empty(), "piège traversé : 448, consommé")
	verifie(proie.cellule == Vector2i(7,6) and trajet.size() == 4, "proie vivante : trajet poursuivi")
	verifie(kp.bilan[0] == 448, "dégâts du piège crédités au poseur")
	# Le piège de K2 (même équipe que la proie) ne la touche pas.
	verifie(zones_de(etat3, kp2, ZonePersistante.Type.PIEGE).size() == 1, "piège allié non déclenché")
	# Piège mortel : le trajet s'arrête.
	jusqua(etat3, kp)
	verifie(etat3.lancer_sort(np, Vector2i(6,6)), "second piège en (6,6)")
	jusqua(etat3, proie)
	proie.pv = 300
	etat3.deplacer(Vector2i(5,6))
	verifie(proie.pv <= 0 or proie not in etat3.entites, "piège mortel : la proie meurt")
	verifie(proie.cellule == Vector2i(6,6), "trajet arrêté sur le piège (%s)" % proie.cellule)
	# Poussée et téléportation vérifiées à l'arrivée.
	var kq := c.creer_entite(Vector2i(6,3), 0)
	var cible_q := Entite.new("Q", 10000, 16, 6, Vector2i(4,5), 1)
	kq.caracteristiques.critique = 0
	var etat4 := arene([kq, cible_q])
	verifie(etat4.lancer_sort(sort_de(kq, "nature_morte"), Vector2i(5,5)) and etat4.lancer_sort(sort_de(kq, "nature_morte"), Vector2i(4,3)),
		"deux pièges posés")
	etat4.deplacer_en_ligne(cible_q, Vector2i(1,0), 1)
	verifie(cible_q.pv == 10000 - 448, "piège : déclenché par une poussée")
	etat4.deplacer_force(cible_q, Vector2i(4,3), true)
	verifie(cible_q.pv == 10000 - 896, "piège : déclenché par une téléportation")
	# Durée : 3 tours du poseur.
	var kr := c.creer_entite(Vector2i(1,1), 0)
	var etat5 := arene([kr, Entite.new("R", 10000, 16, 6, Vector2i(8,6), 1)])
	etat5.lancer_sort(sort_de(kr, "nature_morte"), Vector2i(3,4))
	for i in 2:
		jusqua(etat5, kr)
	verifie(zones_de(etat5, kr, ZonePersistante.Type.PIEGE).size() == 1, "piège encore là au 2e tour suivant")
	jusqua(etat5, kr)
	verifie(zones_de(etat5, kr, ZonePersistante.Type.PIEGE).is_empty(), "piège expiré au 3e tour du poseur")

	# Paquets : la case du piège n'est envoyée qu'à l'équipe du poseur.
	var membres := {700: {"nom":"Kin","classe":"kinnik","communs":CatalogueArena.COMMUNS.slice(0,4),"equipe":0},
		701: {"nom":"Riv","classe":"flambeur","communs":CatalogueArena.COMMUNS.slice(0,4),"equipe":1},
		702: {"nom":"Ami","classe":"lieur","communs":CatalogueArena.COMMUNS.slice(0,4),"equipe":0}}
	var inst := InstanceCombatMMO.new()
	inst.id = 7
	verifie(inst.initialiser(membres, 0), "kinnik : instance")
	for id in membres:
		inst.action(id, "pret", Vector2i.ZERO, -1, 100)
	var t := 1000
	while inst.ids[inst.etat.entite_active()] != 700:
		inst.action(inst.ids[inst.etat.entite_active()], "tour", Vector2i.ZERO, -1, t)
		t += 1000
	var poseur: Entite = inst.entites[700]
	var case_libre := Vector2i(-1, -1)
	for cellule in inst.etat.cellules_ciblables(poseur.sorts[4]):
		case_libre = cellule
		break
	verifie(case_libre.x >= 0 and inst.action(700, "sort", case_libre, 4, t), "piège posé par le serveur")
	var d0 := inst.instantane(t)
	var vu_rival := inst.pour_joueur(d0, 701)
	var vu_ami := inst.pour_joueur(d0, 702)
	var a_la_case := func(dd: Dictionary) -> bool:
		for z in dd.zones:
			if case_libre in z.cellules:
				return true
		return false
	verifie(a_la_case.call(vu_ami) and inst.pour_joueur(d0, 700).zones.size() == 1, "équipe du poseur : piège reçu")
	verifie(not a_la_case.call(vu_rival) and not a_la_case.call(d0), "rival et diffusion commune : aucun piège")
	verifie(vu_ami.lancement.cellule == case_libre and vu_rival.lancement.cellule == poseur.cellule, "lancer masqué pour le rival")
	verifie(not var_to_str(vu_rival).contains(var_to_str(case_libre)) or poseur.cellule == case_libre, "aucune trace de la case chez le rival")
	# Reconnexion : renvoyer l'état ne rejoue aucun pulse.
	var pv_rival: int = inst.entites[701].pv
	inst.pour_joueur(inst.instantane(t, false), 701)
	verifie(inst.entites[701].pv == pv_rival, "resynchronisation sans effet")

	# Composition mixte de dix participants avec Kinnik.
	var dix := {}
	var mixte := [["kinnik","silex","flambeur","zoeth","lumpen"], ["farba","kinnik","lieur","siphon","flambeur"]]
	for equipe in [0, 1]:
		for i in 5:
			dix[400 + i + 5 * equipe] = {"nom":"K%d" % i, "classe":mixte[equipe][i], "communs":CatalogueArena.COMMUNS.slice(0,4), "equipe":equipe}
	var inst10 := InstanceCombatMMO.new()
	inst10.id = 8
	verifie(inst10.initialiser(dix, 0) and inst10.etat.entites.size() == 10, "kinnik : mixte 10 participants")

	# IA : peint sur les ennemis groupés, pose un piège, active ses glyphes.
	var bot := c.creer_entite(Vector2i(1,1), 0)
	bot.ia = IaTactique.new()
	var g1 := Entite.new("G1", 30000, 16, 6, Vector2i(4,4), 1)
	var g2 := Entite.new("G2", 30000, 16, 6, Vector2i(5,4), 1)
	var etat6 := arene([bot, g1, g2])
	var premiere: Dictionary = bot.ia.prochaine_action(etat6)
	verifie(premiere.get("type") == "sort" and IaTactique.zone_du_sort(premiere.sort) != null, "IA Kinnik : glyphe d'abord")
	var lances := _jouer_ia(etat6, bot)
	print("  IA Kinnik : ", ", ".join(PackedStringArray(lances)))
	verifie(lances.size() <= 20 and lances.has("rouge_vif"), "IA Kinnik : joue ses glyphes sans boucler")
	jusqua(etat6, bot)
	var lances2 := _jouer_ia(etat6, bot)
	print("  IA Kinnik (tour 2) : ", ", ".join(PackedStringArray(lances2)))
	verifie(lances2.size() <= 20, "IA Kinnik : tour 2 sans boucle")


# --- Invocations (créature d'essai, tests/donnees/) ---

const INVOCATION_PERMANENTE := preload("res://tests/donnees/invocation_test_0.tres")
const INVOCATION_2_TOURS := preload("res://tests/donnees/invocation_test_2.tres")

func invocations() -> void:
	var a := Entite.new("Invocateur", 10000, 16, 6, Vector2i(1,1), 0)
	a.sorts.append_array([INVOCATION_PERMANENTE, INVOCATION_2_TOURS])
	var e := Entite.new("Ennemi", 10000, 16, 6, Vector2i(3,1), 1)
	var b := Entite.new("Allié", 10000, 16, 6, Vector2i(7,5), 0)
	var etat := arene([a, e, b])
	var invoquees := []
	etat.entite_invoquee.connect(func(x): invoquees.append(x))
	verifie(not etat.ciblage_valide(INVOCATION_PERMANENTE, a, e.cellule), "invocation : case occupée refusée")
	verifie(etat.lancer_sort(INVOCATION_PERMANENTE, Vector2i(2,1)) and a.pa == 14, "invocation lancée")
	var c1: Entite = etat.entites[1]
	verifie(c1.invocateur == a and c1.nom == "Créature d’essai" and c1.ia is IaTactique and c1.equipe == 0, "créature : invocateur, IA, équipe")
	verifie(invoquees == [c1] and c1 in etat.participants and etat.est_pret(c1), "créature : signal, participants, prête")
	verifie(etat.lancer_sort(INVOCATION_PERMANENTE, Vector2i(1,2)), "deuxième invocation (pas de limite)")
	var c2: Entite = etat.entites[2]
	verifie(etat.entites == [a, c1, c2, e, b] and etat.entite_active() == a, "ordre : invocateur, créatures (plus anciennes d'abord), puis les autres")
	verifie(c1.sorts.size() == 1 and c1.pv == 800 and c1.expire_invocation == 0, "créature : ses sorts, ses PV, permanente")

	# Dégâts fixes stricts : ni stats (1 500 d'intensité, 100 % de critique
	# dans la fiche), ni renfort, ni résistance.
	var morsure := c1.sorts[0].effets[0] as EffetDegats
	verifie(morsure.calculer_degats(c1, e, 300) == 300 and morsure.calculer_degats(c1, e, 300, true) == 300, "dégâts fixes : 300")
	c1.etats.append(Etat.new("Renfort", 2, -1, 80))
	c1.caracteristiques.rouge = 500
	e.caracteristiques.densite_rouge = 200
	verifie(morsure.calculer_degats(c1, e, 300) == 300, "renfort, puissance et résistance ignorés")
	c1.bonus_fixe = 100
	verifie(morsure.calculer_degats(c1, e, 300) == 400 and not morsure.infos_infobulle(c1).texte.contains("300 à"), "bonus fixe : +100 (400)")
	c1.bonus_fixe = 0
	c1.etats.clear()
	e.caracteristiques.densite_rouge = 0

	# Tour de la créature : l'IA mord l'ennemi au contact ; dégâts crédités à l'invocateur.
	etat.fin_de_tour()
	verifie(etat.entite_active() == c1 and c1.pa == 6, "tour de la créature juste après l'invocateur")
	var pv := e.pv
	var lances := _jouer_ia(etat, c1)
	print("  IA créature : ", ", ".join(PackedStringArray(lances)))
	verifie(lances.count("morsure_test") == 2 and pv - e.pv == 600, "créature : deux morsures de 300 (%d)" % (pv - e.pv))
	verifie(a.bilan[0] == 600 and c1.bilan[0] == 0, "dégâts crédités à l'invocateur")
	etat.fin_de_tour()
	verifie(etat.entite_active() == c2, "puis la deuxième créature")
	etat.fin_de_tour()
	verifie(etat.entite_active() == e, "puis le joueur suivant")
	# Mort de l'invocateur : ses créatures disparaissent.
	a.pv = 0
	etat.retirer_entites_mortes()
	verifie(c1 not in etat.entites and c2 not in etat.entites and c1.pv <= 0, "mort de l'invocateur : créatures retirées")
	verifie(not etat.combat_termine(), "l'allié vivant garde le combat ouvert")
	b.pv = 0
	etat.retirer_entites_mortes()
	verifie(etat.phase == EtatCombat.Phase.TERMINE and etat.entites == [e], "victoire : les créatures ne comptent pas")

	# Durée : 2 tours de l'invocateur ; la permanente reste.
	var a2 := Entite.new("Invocateur", 10000, 16, 6, Vector2i(1,1), 0)
	a2.sorts.append_array([INVOCATION_PERMANENTE, INVOCATION_2_TOURS])
	var e2 := Entite.new("Ennemi", 10000, 16, 6, Vector2i(8,6), 1)
	var etat2 := arene([a2, e2])
	etat2.lancer_sort(INVOCATION_2_TOURS, Vector2i(2,1))
	etat2.lancer_sort(INVOCATION_PERMANENTE, Vector2i(1,2))
	var courte: Entite = etat2.entites[1]
	var longue: Entite = etat2.entites[2]
	verifie(courte.expire_invocation == 2 and longue.expire_invocation == 0, "durées : 2 tours et permanente")
	jusqua(etat2, a2)
	verifie(courte in etat2.entites, "tour suivant : encore là")
	jusqua(etat2, a2)
	verifie(courte not in etat2.entites and longue in etat2.entites and etat2.entite_active() == a2, "2e tour suivant : la courte disparaît")
	for i in 4:
		jusqua(etat2, a2)
	verifie(longue in etat2.entites, "la permanente reste")

	# Une créature déclenche les pièges ennemis comme tout le monde.
	var k := CatalogueArena.classe("kinnik").creer_entite(Vector2i(6,4), 1)
	k.caracteristiques.critique = 0
	var a3 := Entite.new("Invocateur", 10000, 16, 6, Vector2i(1,4), 0)
	a3.sorts.append(INVOCATION_PERMANENTE)
	var etat3 := arene([a3, k])
	etat3.lancer_sort(INVOCATION_PERMANENTE, Vector2i(2,4))
	var c3: Entite = etat3.entites[1]
	jusqua(etat3, k)
	verifie(etat3.lancer_sort(sort_de(k, "nature_morte"), Vector2i(4,4)), "piège posé devant la créature")
	jusqua(etat3, c3)
	etat3.deplacer(Vector2i(5,4))
	verifie(c3.pv == 800 - 448, "la créature déclenche le piège (%d)" % c3.pv)

	# Réseau : identifiant dynamique, instantané, reconnexion, résultat officiel.
	var membres := {900: {"nom":"Inv","classe":"flambeur","communs":CatalogueArena.COMMUNS.slice(0,4),"equipe":0},
		901: {"nom":"Riv","classe":"lieur","communs":CatalogueArena.COMMUNS.slice(0,4),"equipe":1}}
	var inst := InstanceCombatMMO.new()
	inst.id = 11
	verifie(inst.initialiser(membres, 0), "invocation : instance")
	var joueur: Entite = inst.entites[900]
	joueur.sorts.append(INVOCATION_PERMANENTE)
	for id in membres:
		inst.action(id, "pret", Vector2i.ZERO, -1, 100)
	var t := 1000
	while inst.ids[inst.etat.entite_active()] != 900:
		inst.action(inst.ids[inst.etat.entite_active()], "tour", Vector2i.ZERO, -1, t)
		t += 1000
	var case_libre := Vector2i(-1, -1)
	for cellule in inst.etat.cellules_ciblables(INVOCATION_PERMANENTE):
		case_libre = cellule
		break
	verifie(inst.action(900, "sort", case_libre, joueur.sorts.size() - 1, t), "invocation par le serveur")
	var cle_creature := -1
	for cle in inst.entites:
		if inst.entites[cle].invocateur == joueur:
			cle_creature = cle
	verifie(cle_creature <= InstanceCombatMMO.PREMIER_ID_INVOCATION and inst.ids[inst.entites[cle_creature]] == cle_creature, "identifiant réseau dynamique")
	var d := inst.instantane(t)
	var fiche := {}
	for p in d.participants:
		if p.id == cle_creature:
			fiche = p
	verifie(fiche.get("reference") == "res://tests/donnees/creature_test.tres" and fiche.get("invocateur") == 900, "instantané : fiche de créature et invocateur")
	verifie(d.ordre.find(cle_creature) == d.ordre.find(900) + 1, "instantané : ordre de jeu")
	verifie(inst.pour_joueur(inst.instantane(t, false), 901).participants.any(func(p): return p.id == cle_creature), "reconnexion : créature présente")
	inst.action(900, "tour", Vector2i.ZERO, -1, t + 1000)
	verifie(inst.etat.entite_active() == inst.entites[cle_creature], "serveur : tour de la créature")
	var avant_ia := inst.revision
	for n in 30:
		t += 700
		inst.actualiser(t + 1000)
	verifie(inst.etat.entite_active() != inst.entites[cle_creature], "serveur : l'IA joue puis passe")
	var resultat := ResultatCombat.construire(inst, "completed", Time.get_unix_time_from_system())
	verifie(resultat.participants.size() == 2, "résultat officiel : créature exclue")
	var client := CatalogueArena.classe("flambeur").creer_entite(Vector2i.ZERO, 0)
	fiche["bonus_fixe"] = 50
	CODEC.appliquer(client, fiche)
	verifie(client.bonus_fixe == 50, "bonus fixe transmis")


# --- Syro, « Le Fossoyeur des Neiges » ---

const SORTS_SYRO := ["invocation_decongele", "invocation_bonhomme", "invocation_grelottant", "faux_de_glace", "conservation", "debout_les_morts"]

func creature_de(etat: EtatCombat, invocateur: Entite, nom: String) -> Entite:
	for e in etat.entites:
		if e.invocateur == invocateur and e.nom == nom:
			return e
	return null

func syro() -> void:
	var c := CatalogueArena.classe("syro")
	verifie(c != null, "syro découvert")
	if c == null:
		return
	var ids := []
	for sort in c.sorts:
		ids.append(sort.identifiant)
	verifie(ids == SORTS_SYRO, "syro : ordre des sorts")
	verifie(c.nom == "Syro" and c.role == "Invocation · Soutien" and c.ordre == 90 and c.classe_fx == "syro", "syro : fiche")
	verifie(c.pv == 10000 and c.pa == 16 and c.pm == 6, "syro : PV PA PM")
	var k := c.caracteristiques
	verifie(k.intensite == 1500 and k.critique == 10 and k.amplification == 25 and k.emprise == 1 and k.entrave == 1, "syro : caractéristiques")
	verifie(CatalogueArena.CLASSES.size() == 10 and CatalogueArena.CLASSES[0] == "flambeur" and CatalogueArena.CLASSES[-2] == "syro" and CatalogueArena.CLASSES[-1] == "mili", "10 classes, Flambeur par défaut, Mili en dernier")
	# Images fournies, liées aux bons champs.
	verifie(c.portrait.resource_path.ends_with("syro/illustrations/miniature.webp") and c.portrait.get_size() == Vector2(192, 192), "miniature 192 × 192")
	verifie(c.portrait_selection.resource_path.ends_with("syro/illustrations/portrait.webp") and c.portrait_selection.get_size() == Vector2(244, 340), "portrait 244 × 340")
	verifie(c.illustration.resource_path.ends_with("syro/illustrations/illustration.webp") and c.illustration.get_image().detect_alpha() != Image.ALPHA_NONE, "illustration en pied avec alpha")
	for sort in c.sorts:
		verifie(sort.icone != null and sort.icone.resource_path == "res://personnages/syro/icones/%s.png" % sort.identifiant
			and sort.icone.get_size() == Vector2(160, 160), "icône fournie : " + sort.identifiant)
		for effet in sort.effets:
			verifie(not effet.infos_infobulle(c.creer_entite(Vector2i.ZERO, 0)).is_empty(), "infobulle : " + sort.nom)
	var noms := []
	for sort in c.sorts:
		noms.append(sort.nom)
	verifie(noms == ["Invocation : Décongelé", "Invocation : Bonhomme", "Invocation : Grelottant", "Faux de glace", "Conservation", "Debout les morts !"], "noms visibles")
	# Modèle 3D : clips, taille, zones de couleur.
	verifie(c.chemin_scene == "res://personnages/syro/modeles/Syro_Arena.glb" and ResourceLoader.exists(c.chemin_scene), "syro : modèle 3D")
	var menu := c.modele(true)
	var lecteurs := menu.find_children("*", "AnimationPlayer", true, false)
	verifie(not lecteurs.is_empty() and lecteurs[0].has_animation("idle_classe"), "menu : AnimationPlayer dès l'instanciation")
	menu.free()
	var vue := c.creer_vue()
	var ap: AnimationPlayer = vue.find_children("*", "AnimationPlayer", true, false)[0]
	for clip in ["idle_classe", "idle_combat", "walking", "hit", "cast_one_hand", "death", "victory"]:
		verifie(ap.has_animation(clip), "clip " + clip)
	var os: Skeleton3D = vue.find_children("*", "Skeleton3D", true, false)[0]
	for nom in ["Pelle", "FX_Oeil", "FX_Paume_L", "FX_Paume_R"]:
		verifie(os.find_bone(nom) >= 0, "os de Syro : " + nom)
	verifie(vue.find_child("Pelle_Maillage", true, false) != null, "pelle accrochée à son os")
	for id in SORTS_SYRO:
		verifie(ap.has_animation(preload("res://rang_fx/repere.gd").CATALOGUE.data[id].clip), "clip du sort " + id)
	var boite := AABB()
	var premier := true
	for m in vue.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (m as MeshInstance3D).get_aabb()
		var t: Transform3D = vue.global_transform.affine_inverse() * (m as MeshInstance3D).global_transform if m.is_inside_tree() else _transform_relatif(vue, m)
		b = t * b
		boite = b if premier else boite.merge(b)
		premier = false
	print("  Syro : %.2f m de haut (bas %.2f), %.2f × %.2f au sol" % [boite.end.y, boite.position.y, boite.size.x, boite.size.z])
	verifie(boite.end.y > 1.6 and boite.end.y < 2.3 and boite.position.y > -0.05, "hauteur ~1,9 m, origine aux semelles")
	verifie(boite.size.x < 1.7 and boite.size.z < 1.4, "pelle en garde : déborde peu de sa case")
	for masque in ["syro", "syro_pelle"]:
		verifie(ResourceLoader.exists("res://rang_fx/%s.png" % masque), "masque de couleurs : " + masque)
	vue.palette = {"color_1": Color.RED}
	vue.peindre_zones(vue.palette)
	vue.free()
	# Créatures : hors du catalogue, silhouettes et clips.
	for nom in ["decongele", "bonhomme", "grelottant"]:
		var fiche := load("res://personnages/syro/invocations/%s.tres" % nom) as ClassePersonnage
		verifie(fiche != null and nom not in CatalogueArena.CLASSES, "créature hors catalogue : " + nom)
		var v := fiche.creer_vue()
		verifie(not v.find_children("*", "MeshInstance3D", true, false).is_empty() and v.find_children("*", "AnimationPlayer", true, false)[0].has_animation("idle_combat"), "silhouette : " + nom)
		v.free()

	# Chiffres effectifs (× 16).
	var s := c.creer_entite(Vector2i(1,1), 0)
	var cible := Entite.new("Cible", 10000, 16, 6, Vector2i(3,1), 1)
	var faux := sort_de(s, "faux_de_glace")
	var d := faux.effets[0] as EffetDegats
	verifie([d.calculer_degats(s, cible, 18), d.calculer_degats(s, cible, 20)] == [288, 320], "Faux de glace 288–320")
	verifie(sort_de(s, "conservation").effets[0].infos_infobulle(s).texte == "+144 à 160 PV", "Conservation +144 à 160 PV")

	# Trois invocations en un tour pour 15 PA, dans l'ordre d'apparition.
	var e1 := Entite.new("E1", 20000, 16, 6, Vector2i(6,4), 1)
	var etat := arene([s, e1])
	verifie(not etat.lancer_sort(sort_de(s, "invocation_decongele"), Vector2i(3,2)) and s.pa == 16, "case invalide (mur) : refus sans dépense")
	verifie(not etat.lancer_sort(sort_de(s, "invocation_decongele"), s.cellule) and s.pa == 16, "case occupée : refus sans dépense")
	verifie(etat.lancer_sort(sort_de(s, "invocation_decongele"), Vector2i(2,1)), "Décongelé invoqué")
	verifie(etat.lancer_sort(sort_de(s, "invocation_bonhomme"), Vector2i(1,2)), "Bonhomme invoqué")
	verifie(etat.lancer_sort(sort_de(s, "invocation_grelottant"), Vector2i(1,0)), "Grelottant invoqué")
	verifie(s.pa == 1, "trois invocations pour 15 PA (%d)" % s.pa)
	var dec := creature_de(etat, s, "Décongelé")
	var bon := creature_de(etat, s, "Bonhomme")
	var gre := creature_de(etat, s, "Grelottant")
	verifie(etat.entites == [s, dec, bon, gre, e1], "ordre : Syro, Décongelé, Bonhomme, Grelottant, puis l'ennemi")
	verifie(dec.pv == 1500 and dec.pm == 4 and bon.pv == 650 and bon.pm == 10 and gre.pv == 800 and gre.pm == 6, "PV et PM des créatures")
	verifie((bon.ia as IaTactique).preference_cible == "fragile", "Bonhomme : cibles fragiles")
	verifie(not etat.peut_lancer(s, sort_de(s, "invocation_bonhomme")), "relance : pas deux fois")
	verifie(sort_de(dec, "morsure_decongele").effets[0].calculer_degats(dec, e1, 800) == 800, "morsure : 800 fixes")
	# Tours des créatures (IA) : dégâts crédités à Syro une seule fois.
	var bilan_avant: int = s.bilan[0]
	var pv_avant := e1.pv
	var total := 0
	for creature in [dec, bon, gre]:
		etat.fin_de_tour()
		verifie(etat.entite_active() == creature, "tour de " + creature.nom)
		var lances := _jouer_ia(etat, creature)
		print("  IA %s : %s" % [creature.nom, ", ".join(PackedStringArray(lances))])
		verifie(lances.size() <= 20, "IA %s sans blocage" % creature.nom)
		verifie(lances.count("carapace_grelottant") <= 1, "pas de carapace en boucle")
	total = pv_avant - e1.pv
	verifie(s.bilan[0] - bilan_avant == total and dec.bilan[0] == 0 and bon.bilan[0] == 0 and gre.bilan[0] == 0, "dégâts crédités à Syro (%d)" % total)
	# La relance passée, Bonhomme se relance.
	for i in 3:
		jusqua(etat, s)
	verifie(etat.peut_lancer(s, sort_de(s, "invocation_bonhomme")), "après la relance, Bonhomme de nouveau disponible")

	# Faux de glace : croix sans diagonales, centre vide permis, 4 lancers à 16 PA.
	var s2 := c.creer_entite(Vector2i(1,4), 0)
	s2.caracteristiques.critique = 0
	var diag := Entite.new("Diag", 10000, 16, 6, Vector2i(6,5), 1)
	var ortho := Entite.new("Ortho", 10000, 16, 6, Vector2i(5,3), 1)
	var etat2 := arene([s2, diag, ortho])
	var zone := etat2.cellules_zone(faux, s2.cellule, Vector2i(5,4))
	verifie(zone.size() == 5 and Vector2i(5,3) in zone and Vector2i(6,5) not in zone, "croix de rayon 1, sans diagonales")
	for i in 4:
		verifie(etat2.lancer_sort(faux, Vector2i(5,4)), "Faux de glace %d/4 (centre vide)" % (i + 1))
	verifie(s2.pa == 0 and not etat2.peut_lancer(s2, faux), "16 PA : quatre lancers")
	verifie(diag.pv == 10000 and ortho.pv <= 10000 - 4 * 288, "la diagonale n'est jamais touchée")
	# Conservation : 3 par tour, y compris sur soi et sur une invocation.
	var s3 := c.creer_entite(Vector2i(1,1), 0)
	var etat3 := arene([s3, Entite.new("E", 10000, 16, 6, Vector2i(8,6), 1)])
	etat3.lancer_sort(sort_de(s3, "invocation_bonhomme"), Vector2i(2,1))
	var b3 := creature_de(etat3, s3, "Bonhomme")
	s3.pv = 9000
	b3.pv = 600
	var cons := sort_de(s3, "conservation")
	verifie(etat3.lancer_sort(cons, s3.cellule) and s3.pv >= 9144 and s3.pv <= 9160, "soin sur Syro")
	verifie(etat3.lancer_sort(cons, b3.cellule) and b3.pv == 650, "soin sur une invocation, plafonné aux PV max")
	verifie(etat3.lancer_sort(cons, s3.cellule), "troisième soin")
	verifie(not etat3.peut_lancer(s3, cons) and not etat3.lancer_sort(cons, s3.cellule), "quatrième soin refusé")
	# Debout les morts ! : Syro seul, 16 → 15 PA, +2 sur deux recharges, un bouclier.
	var s4 := c.creer_entite(Vector2i(1,1), 0)
	var allie := Entite.new("Allié", 10000, 16, 6, Vector2i(2,1), 0)
	var etat4 := arene([s4, allie, Entite.new("E", 10000, 16, 6, Vector2i(8,6), 1)])
	var debout := sort_de(s4, "debout_les_morts")
	verifie(not etat4.ciblage_valide(debout, s4, allie.cellule), "bénéfice : jamais sur un allié")
	verifie(etat4.lancer_sort(debout, s4.cellule) and s4.pa == 15 and s4.total_bouclier() == 200 and s4.boucliers.size() == 1, "16 → 15 PA, 200 de bouclier")
	verifie(allie.pa == 16 and allie.total_bouclier() == 0, "l'allié ne reçoit rien")
	var pa_tours := []
	for i in 4:
		jusqua(etat4, s4)
		pa_tours.append(s4.pa)
	verifie(pa_tours == [18, 18, 16, 16], "+2 PA sur les deux recharges suivantes puis fin (%s)" % [pa_tours])
	verifie(s4.total_bouclier() == 0, "bouclier expiré, jamais rechargé")
	var copie := c.creer_entite(Vector2i.ZERO, 0)
	CODEC.appliquer(copie, CODEC.encoder(s4, 1, "syro", 1))
	verifie(copie.pa == s4.pa, "reconnexion : PA non doublés")

	# Mort de Syro : créatures retirées, combat clos normalement.
	var s5 := c.creer_entite(Vector2i(1,1), 0)
	var e5 := Entite.new("E", 10000, 16, 6, Vector2i(8,6), 1)
	var etat5 := arene([s5, e5])
	etat5.lancer_sort(sort_de(s5, "invocation_decongele"), Vector2i(2,1))
	etat5.lancer_sort(sort_de(s5, "invocation_bonhomme"), Vector2i(1,2))
	s5.pv = 0
	etat5.retirer_entites_mortes()
	verifie(etat5.entites == [e5] and etat5.phase == EtatCombat.Phase.TERMINE, "mort de Syro : créatures retirées, victoire adverse")

	# 5v5 avec Syro et ses invocations : plus de dix entités, réseau, résultat.
	var membres := {}
	var mixte := [["syro","flambeur","lieur","silex","kinnik"], ["zoeth","farba","siphon","lumpen","syro"]]
	for equipe in [0, 1]:
		for i in 5:
			membres[600 + i + 5 * equipe] = {"nom":"Y%d" % i, "classe":mixte[equipe][i], "communs":CatalogueArena.COMMUNS.slice(0,4), "equipe":equipe}
	var inst := InstanceCombatMMO.new()
	inst.id = 12
	verifie(inst.initialiser(membres, 0), "syro : 5v5")
	for id in membres:
		inst.action(id, "pret", Vector2i.ZERO, -1, 100)
	var t := 1000
	var invoque := false
	for n in 60:
		var actif := inst.etat.entite_active()
		if actif == null or inst.termine():
			break
		var cle: int = inst.ids[actif]
		if cle == 600 and not invoque:
			for index in 3:
				var cases := inst.etat.cellules_ciblables(actif.sorts[index])
				if not cases.is_empty():
					t = maxi(t, inst.prochaine_action)
					verifie(inst.action(600, "sort", cases[0], index, t), "5v5 : invocation %d de Syro" % index)
			invoque = true
		if cle > 0:
			inst.action(cle, "tour", Vector2i.ZERO, -1, t + 500)
		else:
			inst.actualiser(t + 800)
		t += 1500
	verifie(inst.etat.entites.size() > 10, "plus de dix entités (%d)" % inst.etat.entites.size())
	var d0 := inst.instantane(t)
	var refs: Array = d0.participants.filter(func(p): return str(p.reference).begins_with("res://personnages/syro/invocations/"))
	verifie(refs.size() >= 3 and refs.all(func(p): return p.get("invocateur") in [600, 609]), "instantané : créatures de Syro et leur invocateur")
	verifie(ResultatCombat.construire(inst, "completed", Time.get_unix_time_from_system()).participants.size() == 10, "résultat : dix participants, sans créature")

	# IA de Syro : bénéfice d'abord, puis invocations, sans blocage.
	var bot := c.creer_entite(Vector2i(1,1), 0)
	bot.ia = IaTactique.new()
	var etat6 := arene([bot, Entite.new("E", 20000, 16, 6, Vector2i(5,3), 1)])
	var lances := _jouer_ia(etat6, bot)
	print("  IA Syro : ", ", ".join(PackedStringArray(lances)))
	verifie(lances.size() <= 20 and lances[0] == "debout_les_morts" and lances.has("invocation_decongele"), "IA Syro : bénéfice puis invocations")

	# Mesure (sans limite ajoutée) : créatures vivantes sur une longue partie IA
	# contre un ennemi très résistant qui ne fait que passer.
	var long_bot := c.creer_entite(Vector2i(0,0), 0)
	long_bot.ia = IaTactique.new()
	var mur := Entite.new("Mur", 10000000, 16, 6, Vector2i(8,6), 1)
	var etat7 := arene([long_bot, mur])
	var pic := 0
	var par_tour := []
	for tour in 120:
		if etat7.phase != EtatCombat.Phase.COMBAT:
			break
		var actif := etat7.entite_active()
		if actif.ia != null and actif.equipe == 0:
			_jouer_ia(etat7, actif)
		if actif == long_bot:
			var vivantes := etat7.entites.filter(func(e): return e.invocateur == long_bot).size()
			par_tour.append(vivantes)
			pic = maxi(pic, vivantes)
		etat7.fin_de_tour()
	print("  Cumul d'invocations (IA, partie longue) : ", par_tour, ", pic ", pic)
	verifie(pic >= 3, "les invocations permanentes s'accumulent (mesure)")


# --- Mili, le fennec du vent ---

const SORTS_MILI := ["mirage","sirocco","bourrasque","pas_des_dunes","tempete_de_sable","peau_de_gres"]

## Terrain nu de 14 × 9, obstacles donnés (ils coupent la ligne de vue).
func terrain(entites: Array[Entite], obstacles: Array = []) -> EtatCombat:
	var carte := Carte.new()
	var plan := "\n"
	for y in 9:
		for x in 14:
			plan += "#" if Vector2i(x, y) in obstacles else "."
		plan += "\n"
	carte.plan = plan
	var etat := EtatCombat.new(Grille.new(carte), entites)
	etat.phase = EtatCombat.Phase.COMBAT
	etat.entites.clear()
	etat.entites.append_array(entites)
	etat.index_tour = 0
	etat.mettre_a_jour_obstacles()
	return etat

func cible_en(c: Vector2i, equipe := 1, pv := 10000) -> Entite:
	return Entite.new("E%d_%d" % [c.x, c.y], pv, 16, 6, c, equipe)

func mili() -> void:
	var c := CatalogueArena.classe("mili")
	verifie(c != null, "mili découvert")
	if c == null:
		return
	verifie(c.nom == "Mili" and c.role == "Placement · Distance" and c.ordre == 100 and c.classe_fx == "mili", "mili : fiche")
	verifie(c.pv == 10000 and c.pa == 16 and c.pm == 6, "mili : PV PA PM")
	var k := c.caracteristiques
	verifie(k.intensite == 1500 and k.critique == 10 and k.amplification == 25 and k.entrave == 1, "mili : caractéristiques")
	verifie(c.sorts.map(func(s): return s.identifiant) == SORTS_MILI, "mili : ordre des sorts")
	# [PA, portée max, portée modifiable, lancers par tour, en ligne, dégâts ×16]
	var table := {"mirage":[4, 5, false, 1, false, 192, 224], "sirocco":[3, 7, false, 2, false, 160, 192],
		"bourrasque":[2, 9, true, 3, true, 96, 128], "pas_des_dunes":[3, 4, false, 1, true, 0, 0],
		"tempete_de_sable":[4, 6, true, 3, true, 272, 320], "peau_de_gres":[4, 5, false, 2, false, 64, 80]}
	for sort in c.sorts:
		var t: Array = table[sort.identifiant]
		verifie([sort.cout_pa, sort.portee_max, sort.portee_flexible, sort.lancers_par_tour, sort.lancer_en_ligne] == t.slice(0, 5)
			and sort.portee_min == 1 and sort.ligne_de_vue, "mili : " + sort.nom)
		verifie(sort.icone != null and sort.icone.resource_path == "res://personnages/mili/icones/%s.png" % sort.identifiant, "mili : icône de " + sort.nom)
		verifie(load("res://rang_fx/repere.gd").CATALOGUE.data.has(sort.identifiant), "mili : effet de " + sort.nom)
		verifie(sort.son_lancement == null and sort.son_impact == null, "mili : sons laissés vides")

	# Modèle, squelette, animations, masque, îlot, illustrations.
	verifie(c.chemin_scene == "res://personnages/mili/modeles/Mili_Arena.glb" and ResourceLoader.exists(c.chemin_scene), "mili : modèle 3D")
	var modele: Node3D = load(c.chemin_scene).instantiate()
	var os: Skeleton3D = modele.find_children("*", "Skeleton3D", true, false)[0]
	var lecteur: AnimationPlayer = modele.find_children("*", "AnimationPlayer", true, false)[0]
	for nom in ["mixamorig_Head", "mixamorig_LeftForeArm", "Eventail", "Queue4", "FX_Eventail", "FX_Sol", "FX_Paume_L", "FX_Paume_R"]:
		verifie(os.find_bone(nom) >= 0, "os de Mili : " + nom)
	for clip in ["idle_combat", "idle_classe", "walking", "running", "hit", "pushed", "pulled", "victory", "defeat", "death", "cast_one_hand",
			"cast_mirage", "cast_sirocco", "cast_bourrasque", "cast_dunes", "cast_tempete", "cast_gres"]:
		verifie(lecteur.has_animation(clip), "animation de Mili : " + clip)
	modele.free()
	verifie(ResourceLoader.exists("res://rang_fx/mili.png") and ResourceLoader.exists("res://ui/rang/ilots/ilot_mili.scn"), "mili : masque et îlot")
	verifie(c.portrait.get_size() == Vector2(192, 192) and c.portrait_selection.get_size() == Vector2(244, 340)
		and c.illustration.get_image().detect_alpha() != Image.ALPHA_NONE, "mili : illustrations")

	# Portées exactes et une case au-delà ; le bonus de portée ne sert qu'à deux sorts.
	for id in SORTS_MILI:
		if id == "pas_des_dunes":
			continue
		for bonus in [0, 2]:
			var p: int = table[id][1] + (bonus if table[id][2] else 0)
			var m := c.creer_entite(Vector2i(1, 4), 0)
			m.caracteristiques.portee = bonus
			var pres := cible_en(Vector2i(1 + p, 4))
			var etat := terrain([m, pres])
			verifie(pres.cellule in etat.cellules_ciblables(sort_de(m, id)), "%s : %d PO, bonus %d" % [id, p, bonus])
			if 2 + p < 14:
				var loin := cible_en(Vector2i(2 + p, 4))
				etat = terrain([m, loin])
				verifie(not etat.lancer_sort(sort_de(m, id), loin.cellule) and m.pa == 16, "%s : refusé à %d PO, bonus %d" % [id, p + 1, bonus])
	# Ligne de vue : un obstacle entre les deux refuse chaque sort sans rien coûter.
	for id in SORTS_MILI:
		var m := c.creer_entite(Vector2i(1, 4), 0)
		var e := cible_en(Vector2i(4, 4))
		var etat := terrain([m, e], [Vector2i(3, 4)])
		verifie(not etat.lancer_sort(sort_de(m, id), Vector2i(4, 4)) and m.pa == 16 and e.pv == 10000, "%s : obstacle sur la ligne de vue" % id)

	mili_deplacements(c)
	mili_tempete(c)
	mili_gres(c)
	mili_reseau_et_ia(c)


func mili_deplacements(c: ClassePersonnage) -> void:
	# Mirage : places échangées, puis dégâts ; refusé sur un allié, soi ou le vide.
	var m := c.creer_entite(Vector2i(2, 2), 0)
	var e := cible_en(Vector2i(4, 3))
	var allie := cible_en(Vector2i(2, 4), 0)
	var etat := terrain([m, e, allie])
	var mirage := sort_de(m, "mirage")
	for refus in [allie.cellule, m.cellule, Vector2i(3, 2)]:
		verifie(not etat.lancer_sort(mirage, refus) and m.pa == 16 and m.cellule == Vector2i(2, 2), "Mirage refusé sans coût en %s" % [refus])
	verifie(etat.lancer_sort(mirage, e.cellule) and m.cellule == Vector2i(4, 3) and e.cellule == Vector2i(2, 2) and m.pa == 12, "Mirage : places échangées, 12 PA")
	verifie(e.pv < 10000 and m.pv == 10000, "Mirage : dégâts à l'ennemi seul (%d)" % (10000 - e.pv))
	verifie(not etat.lancer_sort(mirage, e.cellule) and m.pa == 12, "Mirage : un seul lancer par tour")
	# Coup mortel : l'échange a bien eu lieu avant.
	m = c.creer_entite(Vector2i(2, 2), 0)
	e = cible_en(Vector2i(5, 2), 1, 1)
	etat = terrain([m, e, cible_en(Vector2i(13, 8))])
	verifie(etat.lancer_sort(sort_de(m, "mirage"), e.cellule) and e.pv <= 0 and m.cellule == Vector2i(5, 2), "Mirage mortel : Mili prend la place")

	# Sirocco : [Mili, ennemi, arrivée, obstacles]. Règle de Dofus en diagonale.
	for cas in [
			[Vector2i(1, 4), Vector2i(6, 4), Vector2i(4, 4), [], "en ligne, 2 cases"],
			[Vector2i(1, 4), Vector2i(2, 4), Vector2i(2, 4), [], "au contact, ne bouge pas"],
			[Vector2i(1, 4), Vector2i(3, 4), Vector2i(2, 4), [], "s'arrête devant Mili"],
			[Vector2i(1, 1), Vector2i(4, 4), Vector2i(3, 3), [], "diagonale, 1 case"],
			[Vector2i(4, 1), Vector2i(1, 4), Vector2i(2, 3), [], "autre diagonale, 1 case"],
			[Vector2i(1, 1), Vector2i(2, 2), Vector2i(2, 2), [], "diagonale au contact"],
			[Vector2i(1, 1), Vector2i(4, 4), Vector2i(4, 4), [Vector2i(4, 3)], "case voisine de la diagonale occupée"],
			[Vector2i(1, 1), Vector2i(6, 3), Vector2i(4, 3), [], "ni ligne ni diagonale : axe le plus long"],
			[Vector2i(1, 1), Vector2i(2, 5), Vector2i(2, 3), [], "axe vertical"]]:
		m = c.creer_entite(cas[0], 0)
		e = cible_en(cas[1])
		etat = terrain([m, e], cas[3])
		verifie(etat.lancer_sort(sort_de(m, "sirocco"), e.cellule) and e.cellule == cas[2] and e.pv < 10000 and m.pa == 13,
			"Sirocco %s (arrivée %s)" % [cas[4], e.cellule])
	# Un combattant gêne comme un mur.
	m = c.creer_entite(Vector2i(1, 4), 0)
	e = cible_en(Vector2i(6, 4))
	etat = terrain([m, e, cible_en(Vector2i(5, 3), 0)])
	etat.lancer_sort(sort_de(m, "sirocco"), e.cellule)
	verifie(e.cellule == Vector2i(4, 4), "Sirocco : un allié à côté ne gêne pas en ligne")

	# Bourrasque : 1 case, en ligne seulement, arrêtée par un mur ou un bord.
	m = c.creer_entite(Vector2i(1, 4), 0)
	e = cible_en(Vector2i(4, 4))
	etat = terrain([m, e], [Vector2i(6, 4)])
	var souffle := sort_de(m, "bourrasque")
	verifie(etat.lancer_sort(souffle, e.cellule) and e.cellule == Vector2i(5, 4), "Bourrasque : pousse d'une case")
	verifie(etat.lancer_sort(souffle, e.cellule) and e.cellule == Vector2i(5, 4) and e.pv < 9900, "Bourrasque contre un mur : blesse sans déplacer")
	verifie(etat.lancer_sort(souffle, e.cellule) and not etat.lancer_sort(souffle, e.cellule) and m.pa == 10, "Bourrasque : trois lancers par tour")
	m = c.creer_entite(Vector2i(1, 1), 0)
	e = cible_en(Vector2i(3, 3))
	etat = terrain([m, e])
	verifie(not etat.lancer_sort(sort_de(m, "bourrasque"), e.cellule) and m.pa == 16, "Bourrasque : refusée en diagonale")
	# La mécanique est commune : une poussée de 2 et de 3 cases en diagonale.
	for cas in [[2, Vector2i(4, 4)], [3, Vector2i(5, 5)], [1, Vector2i(4, 4)]]:
		var poussee := EffetDeplacement.new()
		poussee.nombre_cases = cas[0]
		m = c.creer_entite(Vector2i(1, 1), 0)
		e = cible_en(Vector2i(3, 3))
		etat = terrain([m, e])
		poussee.appliquer_en_combat(etat, m, e)
		verifie(e.cellule == cas[1], "diagonale : poussée de %d, moitié arrondie au supérieur" % cas[0])

	# Pas des dunes : ligne droite et cases libres jusqu'au bout.
	m = c.creer_entite(Vector2i(2, 4), 0)
	etat = terrain([m, cible_en(Vector2i(4, 4)), cible_en(Vector2i(13, 8))], [Vector2i(2, 2)])
	var dunes := sort_de(m, "pas_des_dunes")
	for refus in [Vector2i(4, 4), Vector2i(5, 4), Vector2i(3, 5), Vector2i(2, 2), Vector2i(2, 1)]:
		verifie(not etat.lancer_sort(dunes, refus) and m.pa == 16 and m.cellule == Vector2i(2, 4), "Pas des dunes refusé en %s" % [refus])
	verifie(etat.lancer_sort(dunes, Vector2i(2, 8)) and m.cellule == Vector2i(2, 8) and m.pa == 13 and m.pm == 6, "Pas des dunes : 4 cases, sans PM")
	verifie(not etat.lancer_sort(dunes, Vector2i(3, 8)), "Pas des dunes : un seul par tour")


func mili_tempete(c: ClassePersonnage) -> void:
	# Trois couloirs de trois cases, tournés dans les quatre sens, centre vide permis.
	for sens in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
		var m := c.creer_entite(Vector2i(6, 4), 0)
		var etat := terrain([m, cible_en(Vector2i(13, 8))])
		var sort := sort_de(m, "tempete_de_sable")
		var attendu := []
		for a in [1, 2, 3]:
			for b in [-1, 0, 1]:
				attendu.append(m.cellule + sens * a + Vector2i(-sens.y, sens.x) * b)
		var zone := etat.cellules_zone(sort, m.cellule, m.cellule + sens)
		verifie(zone.size() == 9 and attendu.all(func(x): return x in zone), "Tempête vers %s : neuf cases" % [sens])
		verifie(etat.lancer_sort(sort, m.cellule + sens) and m.pa == 12, "Tempête sur un centre vide, vers %s" % [sens])
	# L'exemple de la fiche : depuis (0,0) vers (2,0).
	var brut := sort_de(c.creer_entite(Vector2i.ZERO, 0), "tempete_de_sable").zone_effective().cellules(Vector2i(0, 0), Vector2i(2, 0))
	verifie(brut.size() == 9 and Vector2i(2, -1) in brut and Vector2i(4, 1) in brut and Vector2i(1, 0) not in brut, "Tempête : x de 2 à 4, y de -1 à 1")
	# Un coup par ennemi, alliés et Mili épargnés ; une cible hors zone aussi.
	var m := c.creer_entite(Vector2i(1, 4), 0)
	var touches: Array[Entite] = [cible_en(Vector2i(4, 4)), cible_en(Vector2i(5, 3)), cible_en(Vector2i(6, 5))]
	var allie := cible_en(Vector2i(5, 4), 0)
	var dehors := cible_en(Vector2i(7, 4))
	var tous: Array[Entite] = [m, allie, dehors]
	tous.append_array(touches)
	var etat := terrain(tous)
	m.caracteristiques.critique = 0
	var prevus: Array = etat.previsualiser_degats(sort_de(m, "tempete_de_sable"), Vector2i(4, 4)).keys()
	verifie(prevus.size() == 3 and touches.all(func(x): return x in prevus), "Tempête : l'aperçu annonce les trois mêmes ennemis")
	verifie(etat.lancer_sort(sort_de(m, "tempete_de_sable"), Vector2i(4, 4)), "Tempête lancée")
	for e in touches:
		verifie(10000 - e.pv >= 272 and 10000 - e.pv <= 320, "Tempête : un seul coup de 272 à 320 (%d)" % (10000 - e.pv))
	verifie(allie.pv == 10000 and m.pv == 10000 and dehors.pv == 10000, "Tempête : alliés et cases voisines épargnés")
	# Au bord : la zone est coupée, sans case ni coup en double.
	m = c.creer_entite(Vector2i(8, 0), 0)
	var coin := cible_en(Vector2i(12, 1))
	etat = terrain([m, coin])
	m.caracteristiques.critique = 0
	var bord := etat.cellules_zone(sort_de(m, "tempete_de_sable"), m.cellule, Vector2i(12, 0))
	verifie(bord.size() == 4 and etat.lancer_sort(sort_de(m, "tempete_de_sable"), Vector2i(12, 0)) and 10000 - coin.pv <= 320, "Tempête au bord : quatre cases, un coup")
	# Un mur arrête son couloir, pas les deux autres.
	m = c.creer_entite(Vector2i(1, 4), 0)
	etat = terrain([m, cible_en(Vector2i(13, 8))], [Vector2i(5, 3)])
	var coupe := etat.cellules_zone(sort_de(m, "tempete_de_sable"), m.cellule, Vector2i(4, 4))
	verifie(coupe.size() == 7 and Vector2i(4, 3) in coupe and Vector2i(6, 3) not in coupe and Vector2i(6, 5) in coupe, "Tempête : couloir arrêté par le mur")


func mili_gres(c: ClassePersonnage) -> void:
	var m := c.creer_entite(Vector2i(2, 4), 0)
	var e := cible_en(Vector2i(5, 4))
	var etat := terrain([m, e])
	var gres := sort_de(m, "peau_de_gres")
	var base := m.caracteristiques.densite_generale
	verifie(etat.lancer_sort(gres, e.cellule) and m.caracteristiques.densite_generale == base + 5 and e.caracteristiques.densite_generale == 0, "Peau de grès : +5 sur Mili seul")
	verifie(etat.lancer_sort(gres, e.cellule) and m.pa == 8 and m.caracteristiques.densite_generale == base + 10, "Peau de grès : deux lancers, 8 PA, +10")
	verifie(not etat.lancer_sort(gres, e.cellule) and m.pa == 8 and m.caracteristiques.densite_generale == base + 10, "Peau de grès : troisième refusé sans coût")
	# Charges indépendantes : lancées à un tour d'écart, elles partent à un tour d'écart.
	m = c.creer_entite(Vector2i(2, 4), 0)
	e = cible_en(Vector2i(5, 4))
	etat = terrain([m, e])
	gres = sort_de(m, "peau_de_gres")
	var suivi := []
	for tour in 5:
		if tour < 2:
			etat.lancer_sort(gres, e.cellule)
		suivi.append(m.caracteristiques.densite_generale - base)
		jusqua(etat, m)
	verifie(suivi[0] == 5 and suivi[1] == 10 and suivi[-1] == 0 and 5 in suivi.slice(2), "Peau de grès : expirations décalées (%s)" % [suivi])
	# Au plafond, la plus ancienne charge laisse sa place.
	m = c.creer_entite(Vector2i(2, 4), 0)
	e = cible_en(Vector2i(5, 4))
	etat = terrain([m, e])
	gres = sort_de(m, "peau_de_gres")
	etat.lancer_sort(gres, e.cellule)
	etat.lancer_sort(gres, e.cellule)
	jusqua(etat, m)
	etat.lancer_sort(gres, e.cellule)
	var restes: Array = m.modificateurs_caracteristiques.map(func(x): return x.tours_restants)
	verifie(m.caracteristiques.densite_generale == base + 10 and restes.size() == 2 and restes[0] != restes[1], "Peau de grès : plafond de deux, la plus ancienne remplacée (%s)" % [restes])
	# Reconnexion : mêmes charges, mêmes durées, mêmes PA.
	var copie := c.creer_entite(Vector2i.ZERO, 0)
	CODEC.appliquer(copie, CODEC.encoder(m, 1, "mili", 1))
	verifie(copie.caracteristiques.densite_generale == m.caracteristiques.densite_generale and copie.pa == m.pa
		and copie.modificateurs_caracteristiques.map(func(x): return x.tours_restants) == restes, "reconnexion : densité ni perdue ni doublée")


func mili_reseau_et_ia(c: ClassePersonnage) -> void:
	# Deux clients : la même partie décodée des deux côtés après chaque sort.
	var inst := InstanceCombatMMO.new()
	inst.id = 31
	verifie(inst.initialiser({1:{"nom":"A", "classe":"mili", "communs":CatalogueArena.COMMUNS.slice(0, 4), "equipe":0},
		2:{"nom":"B", "classe":"mili", "communs":CatalogueArena.COMMUNS.slice(0, 4), "equipe":1}}, 0), "mili contre mili")
	for id in [1, 2]:
		inst.action(id, "pret", Vector2i.ZERO, -1, 100)
	var actif: Entite = inst.etat.entite_active()
	var autre: Entite = inst.entites[2 if inst.ids[actif] == 1 else 1]
	var place := Vector2i(-1, -1)
	for cellule in inst.etat.grille.cellules if "cellules" in inst.etat.grille else []:
		if inst.etat.cellule_libre(cellule) and range(1, 6).all(func(i): return inst.etat.cellule_libre(cellule + Vector2i(i, 0))):
			place = cellule
			break
	if place == Vector2i(-1, -1):
		for y in 21:
			for x in 15:
				if place == Vector2i(-1, -1) and range(0, 6).all(func(i): return inst.etat.cellule_libre(Vector2i(x + i, y))):
					place = Vector2i(x, y)
	actif.cellule = place
	autre.cellule = place + Vector2i(3, 0)
	var t := 5000
	for index in [1, 0, 5, 2]: # sirocco, mirage, peau de grès, bourrasque
		t = maxi(t, inst.prochaine_action) + 1
		verifie(inst.action(inst.ids[actif], "sort", autre.cellule, index, t), "serveur : %s accepté" % actif.sorts[index].nom)
	t = maxi(t, inst.prochaine_action) + 1
	verifie(not inst.action(inst.ids[autre], "sort", actif.cellule, 1, t), "serveur : hors de son tour, refusé")
	verifie(not inst.action(inst.ids[actif], "sort", autre.cellule, 0, t), "serveur : second Mirage refusé")
	var d := inst.instantane(t)
	for client in 2:
		for p in d.participants:
			var vrai: Entite = inst.entites[int(p.id)]
			var lu := c.creer_entite(Vector2i.ZERO, 0)
			CODEC.appliquer(lu, p)
			verifie(lu.cellule == vrai.cellule and lu.pv == vrai.pv and lu.pa == vrai.pa
				and lu.caracteristiques.densite_generale == vrai.caracteristiques.densite_generale, "client %d : même état pour %s" % [client + 1, vrai.nom])

	# IA : attaque, aligne avant la tempête, ne se jette pas au milieu des ennemis.
	var bot := c.creer_entite(Vector2i(1, 4), 0)
	bot.ia = IaTactique.new()
	var e1 := cible_en(Vector2i(5, 4), 1, 30000)
	var etat := terrain([bot, e1])
	var lances := _jouer_ia(etat, bot)
	print("  IA Mili, un ennemi : ", ", ".join(PackedStringArray(lances)))
	verifie("tempete_de_sable" in lances and bot.pa <= 3 and e1.pv < 29200, "IA Mili : dépense ses PA en frappant")
	# Deux ennemis : un souffle ou une attraction les met dans la même zone.
	bot = c.creer_entite(Vector2i(1, 4), 0)
	bot.ia = IaTactique.new()
	e1 = cible_en(Vector2i(4, 4), 1, 30000)
	var e2 := cible_en(Vector2i(7, 3), 1, 30000)
	etat = terrain([bot, e1, e2])
	var zone_max := 0
	for n in 20:
		var a: Dictionary = bot.ia.prochaine_action(etat)
		if a.get("type") == "sort":
			if a.sort.identifiant == "tempete_de_sable":
				var z := etat.cellules_zone(a.sort, bot.cellule, a.cellule)
				zone_max = maxi(zone_max, [e1, e2].filter(func(x): return x.cellule in z).size())
			if not etat.lancer_sort(a.sort, a.cellule): break
		elif a.get("type") == "deplacer":
			if etat.deplacer(a.cellule).size() < 2: break
		else: break
	verifie(zone_max == 2, "IA Mili : la tempête prend les deux ennemis (%d)" % zone_max)
	# Mirage vers un groupe : refusé par l'IA.
	bot = c.creer_entite(Vector2i(1, 4), 0)
	bot.ia = IaTactique.new()
	var groupe: Array[Entite] = [bot, cible_en(Vector2i(6, 4)), cible_en(Vector2i(7, 4)), cible_en(Vector2i(6, 5)), cible_en(Vector2i(6, 3))]
	etat = terrain(groupe)
	verifie("mirage" not in _jouer_ia(etat, bot), "IA Mili : pas d'échange au milieu d'un groupe")
	# Aucun sort possible : elle passe sans répéter une action refusée.
	bot = c.creer_entite(Vector2i(0, 0), 0)
	bot.ia = IaTactique.new()
	etat = terrain([bot, cible_en(Vector2i(9, 8))], [Vector2i(1, 0), Vector2i(0, 1)])
	verifie(_jouer_ia(etat, bot).size() <= 4, "IA Mili enfermée : s'arrête")
	# Un entraînement complet contre chaque classe, sans blocage.
	for adverse in CatalogueArena.CLASSES:
		var a := c.creer_entite(Vector2i(1, 4), 0)
		var b := CatalogueArena.classe(adverse).creer_entite(Vector2i(10, 4), 1)
		for x in [a, b]:
			x.ia = IaTactique.new()
		etat = terrain([a, b], [Vector2i(5, 2), Vector2i(6, 6)])
		var tours := 0
		while etat.phase == EtatCombat.Phase.COMBAT and tours < 200:
			tours += 1
			if etat.entite_active().ia != null:
				_jouer_ia(etat, etat.entite_active())
			if etat.phase == EtatCombat.Phase.COMBAT:
				etat.fin_de_tour()
		print("  Mili contre %s : %d tours, %d PV à %d" % [adverse, tours, a.pv, b.pv])
		verifie(etat.phase == EtatCombat.Phase.TERMINE, "entraînement complet contre " + adverse)


func _transform_relatif(racine: Node3D, noeud: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var courant: Node = noeud
	while courant != null and courant != racine:
		if courant is Node3D:
			t = (courant as Node3D).transform * t
		courant = courant.get_parent()
	return t


# --- Grand Théâtre : vue redessinée, données de jeu inchangées ---

func grand_theatre() -> void:
	var carte: Carte = CatalogueArena.CARTE
	var grille := Grille.new(carte)
	verifie(carte.largeur() == 21 and carte.hauteur() == 21 and grille.obstacles.size() == 29
		and grille.toutes_les_cellules().size() - grille.obstacles.size() == 412, "théâtre : 21 × 21, 29 obstacles, 412 cases libres")
	verifie(DecorTheatre.pour(carte), "théâtre : branche redessinée pour le Grand Théâtre")
	var autre := Carte.new()
	autre.plan = ".....\n..#..\n....."
	verifie(not DecorTheatre.pour(autre), "autre carte : Decor d'origine")
	var compte := {"sol": 0, "mascara": 0, "fanal": 0}
	for c in grille.obstacles:
		compte[DecorTheatre.motif(c)] += 1
	verifie(compte == {"sol": 17, "mascara": 10, "fanal": 2} and DecorTheatre.motif(Vector2i(2, 9)) == "fanal"
		and DecorTheatre.motif(Vector2i(18, 11)) == "fanal", "théâtre : 17 soleils, 10 masques, Fanaux en (2,9) et (18,11)")
	verifie(DecorTheatre.uv_image(0, 0, 21).is_equal_approx(Vector2(836.0 / 1672.0, 110.0 / 941.0))
		and DecorTheatre.uv_image(21, 21, 21).is_equal_approx(Vector2(836.0 / 1672.0, 869.0 / 941.0)), "théâtre : UV des pointes (Alineacion.md)")
	var b := DecorTheatre.maillage_relief().get_aabb()
	verifie(b.size.distance_to(Vector3(1.0, DecorTheatre.HAUTEUR_RELIEF, 1.0)) < 0.001 and b.position.y == 0.0, "relief : une case exactement, canton bas")
	# Sans caméra dans l'arbre (script de règles) : fond et reliefs construits
	# à partir d'une caméra posée à la main ; la sélection à l'écran est
	# vérifiée en partie réelle sous Xvfb (README).
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	var decor := DecorTheatre.new()
	decor.camera_theatre = camera
	decor.preparer(camera)
	decor.construire(grille)
	verifie(decor.reliefs.get_child_count() == 30 and decor.fond_theatre.mesh.get_faces().size() / 3 == 21 * 21 * 2 + 4 * 21 + 4, "théâtre : 29 modules + une ombre, fond 882 + 88 triangles")
	verifie(decor.fond_3d == null, "théâtre : aucun fond qui suit la caméra (pas de parallaxe)")
	decor.free()
	camera.free()


# --- Vol de vie (règle inchangée) : soin visible et prévisualisé ---

func vol_de_vie_et_apercus() -> void:
	var siphon := CatalogueArena.classe("siphon")
	var s := siphon.creer_entite(Vector2i(1, 1), 0)
	s.caracteristiques.critique = 0
	var ennemi := Entite.new("E", 10000, 16, 6, Vector2i(2, 1), 1)
	var etat := arene([s, ennemi])
	var ponction := sort_de(s, "ponction")
	var degats := ponction.effets[0] as EffetDegats
	verifie(degats.vol_vie == 50, "Ponction : vol de vie 50 %")
	var infos := degats.infos_infobulle(s)
	var mini_deg := degats.calculer_degats(s, null, degats.degats_min)
	var maxi_deg := degats.calculer_degats(s, null, degats.degats_max)
	verifie(infos.vol_vie.pourcentage == 50 and infos.vol_vie.minimum == roundi(mini_deg * 0.5)
		and infos.vol_vie.maximum == roundi(maxi_deg * 0.5), "infobulle : vol de vie +%d à %d PV" % [infos.vol_vie.minimum, infos.vol_vie.maximum])
	var sans_vol := (load("res://personnages/siphon/sorts/etau.tres") as Sort).effets[0].infos_infobulle(s)
	verifie(not sans_vol.has("vol_vie"), "sort sans vol de vie : pas de ligne")
	# Aperçu : le lanceur blessé voit ce qu'il récupère ; plein, rien.
	verifie(not etat.previsualiser_degats(ponction, ennemi.cellule).has(s), "lanceur à PV max : pas d'aperçu de vol")
	s.pv = s.pv_max - 100
	var apercu := etat.previsualiser_degats(ponction, ennemi.cellule)
	verifie(apercu.has(s) and apercu[s].vol_vie and apercu[s].soin_max == 100 and apercu[s].soin_min == 100
		and apercu[s].lignes.is_empty(), "aperçu : vol plafonné aux PV manquants (+100)")
	s.pv = 1000
	apercu = etat.previsualiser_degats(ponction, ennemi.cellule)
	verifie(apercu[s].soin_min == degats.soin_vol_vie(apercu[ennemi].total_min)
		and apercu[s].soin_max == degats.soin_vol_vie(apercu[ennemi].total_max), "aperçu : vol = 50 %% de la perte prévue (%d à %d)" % [apercu[s].soin_min, apercu[s].soin_max])
	# Bouclier : la part absorbée ne rend rien.
	ennemi.boucliers.append(Bouclier.new(100, 2))
	apercu = etat.previsualiser_degats(ponction, ennemi.cellule)
	verifie(apercu[s].soin_max == degats.soin_vol_vie(maxi_deg - 100), "aperçu : bouclier déduit du vol")
	ennemi.boucliers.clear()
	# Lancer : un coup de soin sur le lanceur suit le coup de dégâts.
	var recus: Array[Coup] = []
	etat.coups_infliges.connect(func(liste): recus.append_array(liste))
	var avant := s.pv
	verifie(etat.lancer_sort(ponction, ennemi.cellule), "Ponction lancée")
	var soin := recus.filter(func(c): return c.cible == s and c.soin)
	var coup_degats := recus.filter(func(c): return c.cible == ennemi and not c.soin)
	verifie(soin.size() == 1 and coup_degats.size() == 1 and soin[0].valeur == s.pv - avant
		and soin[0].valeur == degats.soin_vol_vie(coup_degats[0].valeur), "lancer : +%d PV affichés sur le lanceur" % (s.pv - avant))
	verifie(recus.find(soin[0]) == recus.find(coup_degats[0]) + 1, "le soin suit le coup de dégâts")
	# Soin classique prévisualisé sur l'allié (Conservation de Syro).
	var syro := CatalogueArena.classe("syro").creer_entite(Vector2i(1, 3), 0)
	var allie := Entite.new("Allié", 10000, 16, 6, Vector2i(2, 3), 0)
	allie.pv = 9000
	var etat2 := arene([syro, allie, Entite.new("E", 10000, 16, 6, Vector2i(8, 6), 1)])
	var conservation := sort_de(syro, "conservation")
	var apercu_soin := etat2.previsualiser_degats(conservation, allie.cellule)
	var effet_soin := conservation.effets[0] as EffetSoin
	verifie(apercu_soin.has(allie) and apercu_soin[allie].soin_min == effet_soin.soin_effectif(syro, effet_soin.soins_min)
		and apercu_soin[allie].soin_max == effet_soin.soin_effectif(syro, effet_soin.soins_max)
		and not apercu_soin[allie].fatal and not apercu_soin[allie].critique, "aperçu : soin de l'allié (+%d à +%d)" % [apercu_soin[allie].soin_min, apercu_soin[allie].soin_max])
	allie.pv = allie.pv_max - 50
	verifie(etat2.previsualiser_degats(conservation, allie.cellule)[allie].soin_max == 50, "aperçu : soin plafonné aux PV manquants")
	# Préférence de la barre : position par défaut « en bas à droite ».
	verifie(Preferences.DEFAUT.barre_position == Vector2(-1, -1), "barre : position par défaut (en bas à droite) en préférences")


# --- Vidéo d'ouverture : masquage propre à chaque vidéo ---

func video_ouverture() -> void:
	var id: String = VideoOuverture.ACTUELLE.id
	var defaut: Dictionary = preload("res://arena/preferences.gd").DEFAUT
	verifie(defaut.videos_masquees == [] and id.begins_with("ouverture_"), "ouverture : rien de masqué par défaut")
	verifie(ResourceLoader.exists(VideoOuverture.ACTUELLE.fichier), "ouverture : fichier présent (%s)" % VideoOuverture.ACTUELLE.fichier)
	verifie(load(VideoOuverture.ACTUELLE.fichier) is VideoStreamTheora, "ouverture : Ogg Theora lisible par Godot")
	var liste := VideoOuverture.liste_apres([], id, true)
	verifie(id in liste and "ouverture_v9" not in liste and "autre_animation" not in liste, "ouverture : « Ne plus afficher » ne masque que cette vidéo")
	verifie(VideoOuverture.liste_apres(liste, id, true).count(id) == 1, "ouverture : pas de doublon")
	verifie(VideoOuverture.liste_apres(["autre_animation", id], id, false) == ["autre_animation"], "ouverture : réactivée (Paramètres), les autres restent masquées")
