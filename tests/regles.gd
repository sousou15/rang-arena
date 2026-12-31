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
		verifie(c != null and c.pa==16 and c.pm==6 and c.pv>=10000,"%s stats" % id)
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
	verifie(c.chemin_scene.is_empty() and c.scene == null and c.modele(true) == null, "zoeth : pas de modèle 3D")
	verifie(c.portrait != null and c.portrait_selection != null and c.illustration != null, "zoeth : trois images")
	var vue := c.creer_vue()
	verifie(vue.hauteur_manuelle > 1.0 and not vue.find_children("*", "MeshInstance3D", true, false).is_empty(), "zoeth : figure provisoire")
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
