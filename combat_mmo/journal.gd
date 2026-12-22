extends RefCounted
## Journal éphémère. Aucun message libre ne passe par ce flux.
const LIMITE := 500
var lignes := []
var sequence := 0
var dernier := 0
var ids := {}
var actifs := {}
var vie := {}
var morts := {}
var manche := -1
var retraits := {}

func brancher(etat: EtatCombat, participants: Dictionary):
	ids = participants
	for e in ids:
		vie[e] = e.pv
	etat.retrait_applique.connect(_retrait)
	etat.sort_joue.connect(_sort)
	etat.tour_commence.connect(_tour)
	etat.deplacement_force.connect(_mouvement)
	etat.effets_modifies.connect(_effets)
	etat.poison_declenche.connect(_poison)

func ajout(type: String, a: int, texte := "", sort := "", source := 0):
	sequence += 1
	lignes.append({"n":sequence,"type":type,"a":a,"texte":texte,"sort":sort,"source":source})
	if lignes.size() > LIMITE:
		lignes.pop_front()

func diffusion() -> Array:
	var suite := lignes.slice(maxi(0,lignes.size() - (sequence-dernier)))
	dernier = sequence
	return suite

func _sort(e: Entite, s: Sort):
	ajout("sort",ids[e]," lance ",s.identifiant,ids[e])

func _tour(e: Entite, numero: int):
	actualiser()
	if numero != manche:
		manche = numero
		ajout("tour",0,"◆  Tour %d"%numero)
	ajout("actif",ids[e]," commence son tour.")

func _mouvement(e: Entite, de: Vector2i, vers: Vector2i, instant: bool):
	ajout("mouvement",ids[e]," se téléporte." if instant else " est déplacé de %d case(s)."%roundi(vers.distance_to(de)))

func _poison(e: Entite, p: Poison):
	if not ids.has(e):
		return
	var f: Dictionary = actifs.get(p.get_instance_id(),{})
	ajout("poison",ids[e]," subit le poison ",f.get("sort",""),f.get("source",0))

func impacts(coups: Array[Coup]):
	for c in coups:
		if not vie.has(c.cible):
			continue
		var gain := c.soin or c.gain
		var type: String = ["soin" if gain else "degats","pa","pm","bouclier"][c.nature]
		var nombre := c.valeur
		if c.nature == Coup.Nature.PV:
			nombre = mini(nombre,c.cible.pv_max-vie[c.cible] if gain else vie[c.cible])
			vie[c.cible] += nombre if gain else -nombre
		if c.critique and (c.nature != Coup.Nature.BOUCLIER or c.gain):
			ajout("critique",0,"Coup critique !")
		var unite: String = ["PV","PA","PM","bouclier"][c.nature]
		if nombre:
			ajout(type,ids[c.cible],"  %+d %s"%[nombre if gain else -nombre,unite])
		if c.points_resistes:
			ajout(type,ids[c.cible]," résiste à %d %s"%[c.points_resistes,unite])

func _retrait(a: Entite, e: Entite, origine: String, c: Coup):
	if not retraits.has(e):
		retraits[e] = []
	var unite := "PA" if c.nature == Coup.Nature.PA else "PM"
	for s in a.sorts:
		if s.nom == origine:
			origine = s.identifiant
	retraits[e].append({"source":ids[a],"sort":origine,"malus":true,"duree":1,
		"valeur":"-%d %s"%[c.valeur,unite],"stat":unite})

func _effets(a: Entite, e: Entite, origine: String):
	var cle := origine
	for s in a.sorts:
		if s.nom == origine or s.identifiant == origine:
			cle = s.identifiant
			break
	for liste in [e.etats,e.boucliers,e.poisons,e.modificateurs_caracteristiques]:
		for effet in liste:
			var id: int = effet.get_instance_id()
			if actifs.has(id):
				continue
			var f := {"sort":cle,"source":ids[a],"cible":ids[e],"malus":false,"objet":effet}
			actifs[id] = f
			var d := _details(f)
			ajout("poison" if effet is Poison else "bonus",ids[e],"  %s · %d tour(s) "%[d.valeur,d.duree],cle,ids[a])

func _details(f: Dictionary) -> Dictionary:
	var o = f.objet
	var d := {"sort":f.sort,"source":f.source,"duree":o.tours_restants,"malus":false}
	if o is Poison:
		d.malus = true
		d.valeur = "Poison %d–%d · %s"%[o.calculer_degats(o.degats_min),o.calculer_degats(o.degats_max),o.nom_moment()]
	elif o is Bouclier:
		d.valeur = "%d bouclier"%o.points
	elif o is Etat:
		d.valeur = "%+d dégâts de base"%o.bonus_degats
	else:
		d.stat = Caracteristiques.LIBELLES[o.caracteristique]
		d.malus = o.variation < 0
		d.valeur = "%+d %s"%[o.variation,Caracteristiques.LIBELLES[o.caracteristique]]
	return d

func actualiser():
	for e in ids:
		if retraits.has(e) and e.retrait_pa==0 and e.retrait_pm==0:
			for r in retraits[e]:
				ajout("fin_effet",ids[e]," · Fin de ",r.sort,r.source)
			retraits.erase(e)
		if e.pv != vie[e]:
			ajout("soin" if e.pv > vie[e] else "degats",ids[e],"  %+d PV"%(e.pv-vie[e]))
			vie[e] = e.pv
		if e.pv <= 0 and not morts.has(e):
			morts[e] = true
			ajout("mort",ids[e]," est hors combat.")
		for id in actifs.keys():
			var f: Dictionary = actifs[id]
			if f.cible != ids[e]:
				continue
			var o = f.objet
			if (o is Etat and o not in e.etats) or (o is Bouclier and o not in e.boucliers) or (o is Poison and o not in e.poisons) or (o is ModificateurCaracteristique and o not in e.modificateurs_caracteristiques):
				ajout("fin_effet",ids[e]," · Fin de ",f.sort,f.source)
				actifs.erase(id)

func fiche(e: Entite) -> Array:
	var effets: Array = retraits.get(e,[]).duplicate()
	for f in actifs.values():
		if f.cible == ids[e]:
			effets.append(_details(f))
	return effets
