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
	print("REGLES : ", "OK" if erreurs==0 else "%d erreurs" % erreurs)
	quit(0 if erreurs==0 else 1)
