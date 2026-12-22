extends Node
# Scénarios serveur en mémoire : ServeurArena sans ENet, horloge simulée.
# Lancement : godot --headless --path . res://tests/reseau_logique.tscn
# (une scène plutôt qu'un --script pour disposer des autoloads, utiles au test
# d'affichage d'un personnage mort).

const PAS_MS := 500
const SCENARIOS := [
	"journal_et_discussion", "combat_complet_1v1", "combat_complet_equipes", "deconnexion_placement",
	"deconnexion_combat", "reconnexion_tour_propre", "reconnexion_plusieurs_tours",
	"reconnexion_mort", "poisons_buffs_absent", "hote_deconnecte", "reconnexion_salon",
	"abandon_refuse", "resultats_independants", "nettoyage_sessions_salons",
	"classes_ennemies", "ia_par_classe", "versions_incompatibles", "session_locale",
]

var erreurs := 0
var verifications := 0
var t := 1000
var srv: ServeurArena
var config: ConfigServeur
var boites := {}
var expulses: Array[int] = []


func _ready() -> void:
	var filtre := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--scenario="):
			filtre = a.get_slice("=", 1)
	for nom in liste_scenarios():
		if filtre and nom != filtre:
			continue
		_reinitialiser()
		var avant := erreurs
		await call(nom)
		print("%s %s" % ["PASS" if erreurs == avant else "FAIL", nom])
	print("%s : %s (%d vérifications, %d échecs)" % [titre_rapport(),
		"OK" if erreurs == 0 else "ÉCHEC", verifications, erreurs])
	get_tree().quit(1 if erreurs else 0)


func liste_scenarios() -> Array:
	return SCENARIOS


func titre_rapport() -> String:
	return "LOGIQUE"


func verifie(ok: bool, texte: String) -> void:
	verifications += 1
	if not ok:
		erreurs += 1
		printerr("  ÉCHEC : " + texte)


# --- Outils -----------------------------------------------------------------

func _reinitialiser() -> void:
	config = ConfigServeur.new()
	srv = ServeurArena.new(config, _envoyer, _expulser)
	boites.clear()
	expulses.clear()
	t = 1000
	seed(7)


func _envoyer(pair: int, type: String, d: Dictionary) -> void:
	if not boites.has(pair):
		boites[pair] = []
	boites[pair].append([type, d.duplicate(true)])


func _expulser(pair: int) -> void:
	expulses.append(pair)


func bonjour(jeton := "") -> Dictionary:
	var d := {"jeton": jeton}
	d.merge(Protocole.descripteur())
	return d


func connecter(pair: int, jeton := "") -> int:
	srv.recevoir(pair, "bonjour", bonjour(jeton), t)
	return dernier(pair, "bonjour").get("id", 0)


func jeton(pair: int) -> String:
	return dernier(pair, "bonjour").get("jeton", "")


func dernier(pair: int, type: String) -> Dictionary:
	var liste: Array = boites.get(pair, [])
	for i in range(liste.size() - 1, -1, -1):
		if liste[i][0] == type:
			return liste[i][1]
	return {}


func compter(pair: int, type: String) -> int:
	var n := 0
	for m in boites.get(pair, []):
		n += int(m[0] == type)
	return n


func envoyer(pair: int, type: String, d := {}) -> void:
	srv.recevoir(pair, type, d, t)


func action(pair: int, type: String, cellule := Vector2i.ZERO, index := -1) -> void:
	envoyer(pair, "action", {"action": type, "cellule": cellule, "index": index})


func avancer(ms: int) -> void:
	var fin := t + ms
	while t < fin:
		t = mini(fin, t + PAS_MS)
		srv.actualiser(t)


func fiche(classe: String, nom: String) -> Dictionary:
	return {"nom": nom, "classe": classe, "communs": CatalogueArena.COMMUNS.slice(0, 4),
		"teinte": Color.WHITE}


## Crée un salon : le premier joueur le crée, les autres le rejoignent
## (équipes alternées). Renvoie {"pairs", "ids", "code"}.
func salon(classes: Array) -> Dictionary:
	var g := {"pairs": [], "ids": [], "code": ""}
	for i in classes.size():
		var pair := 2 + i
		g.ids.append(connecter(pair))
		g.pairs.append(pair)
		if i == 0:
			envoyer(pair, "creer", {"fiche": fiche(classes[i], "J0")})
			g.code = dernier(pair, "salon").get("code", "")
		else:
			envoyer(pair, "rejoindre", {"fiche": fiche(classes[i], "J%d" % i), "code": g.code})
	return g


func s_de(g: Dictionary) -> Dictionary:
	return srv.salons.get(g.code, {})


func instance(g: Dictionary) -> InstanceCombatMMO:
	var s := s_de(g)
	return s.combat if not s.is_empty() else null


func lancer(g: Dictionary) -> void:
	for p in g.pairs:
		envoyer(p, "pret")
	envoyer(g.pairs[0], "demarrer")


func combat(g: Dictionary) -> InstanceCombatMMO:
	lancer(g)
	for p in g.pairs:
		action(p, "pret")
	var c := instance(g)
	verifie(c != null and c.etat.phase == EtatCombat.Phase.COMBAT, "combat démarré")
	return c


func pair_de(g: Dictionary, id: int) -> int:
	return g.pairs[g.ids.find(id)]


func id_actif(c: InstanceCombatMMO) -> int:
	return c.ids.get(c.etat.entite_active(), 0)


## Aligne les combattants (ordre donné) sur une colonne libre, espacés de "pas" cases.
func aligner(c: InstanceCombatMMO, ordre: Array, pas := 1) -> void:
	var g := c.etat.grille
	for x in range(4, 17):
		for y0 in range(2, 19):
			var cellules: Array[Vector2i] = []
			var ok := true
			for k in (ordre.size() - 1) * pas + 1:
				var cellule := Vector2i(x, y0 + k)
				if not g.cellule_existe(cellule) or g.est_infranchissable(cellule):
					ok = false
					break
				if k % pas == 0:
					cellules.append(cellule)
			if not ok:
				continue
			for e in c.etat.entites:
				g.bloquer(e.cellule, false)
			for i in ordre.size():
				c.entites[ordre[i]].cellule = cellules[i]
			c.etat.mettre_a_jour_obstacles()
			return
	verifie(false, "colonne libre introuvable")


## Lance le premier sort offensif de "id" qui atteint "cible".
func frapper(g: Dictionary, c: InstanceCombatMMO, id: int, cible: int) -> bool:
	var e: Entite = c.entites[id]
	var visee: Entite = c.entites[cible]
	t += 1000
	for i in e.sorts.size():
		var sort: Sort = e.sorts[i]
		var degats := false
		for effet in sort.effets:
			degats = degats or effet is EffetDegats or effet is EffetPoison
		if not degats or IaTactique.role(sort) != IaTactique.Role.AUCUN:
			continue
		if c.etat.peut_lancer(e, sort) and visee.cellule in c.etat.cellules_ciblables(sort):
			var revision := c.revision
			action(pair_de(g, id), "sort", visee.cellule, i)
			return c.revision > revision
	return false


## Joue l'acteur actif : attaque si possible, sinon se rapproche, sinon fin de tour.
func jouer(g: Dictionary) -> void:
	var c := instance(g)
	var e := c.etat.entite_active()
	var id := id_actif(c)
	if id < 0 or not g.ids.has(id) or not srv.sessions.est_connecte(id):
		avancer(1000)
		return
	for ennemi in c.etat.entites:
		if ennemi.equipe != e.equipe and frapper(g, c, id, c.ids[ennemi]):
			srv.actualiser(t)
			return
	var cible: Entite = null
	for ennemi in c.etat.entites:
		if ennemi.equipe != e.equipe and (cible == null
				or c.etat.grille.distance(e.cellule, ennemi.cellule) < c.etat.grille.distance(e.cellule, cible.cellule)):
			cible = ennemi
	var meilleure := e.cellule
	for cellule in c.etat.accessibles():
		if cible != null and c.etat.grille.distance(cellule, cible.cellule) < c.etat.grille.distance(meilleure, cible.cellule):
			meilleure = cellule
	t += 2000
	if meilleure != e.cellule and e.pm > 0:
		action(pair_de(g, id), "deplacer", meilleure)
	else:
		action(pair_de(g, id), "tour")
	srv.actualiser(t)


func jouer_jusqua_fin(g: Dictionary, limite := 600) -> bool:
	for k in limite:
		if s_de(g).combat == null:
			return true
		jouer(g)
	return s_de(g).combat == null


func affaiblir(c: InstanceCombatMMO, pv: int) -> void:
	for e in c.etat.entites:
		e.pv = mini(e.pv, pv)


## Fait passer les tours jusqu'à ce que "id" soit actif (les absents passent par la grâce).
func attendre_tour(g: Dictionary, c: InstanceCombatMMO, id: int) -> void:
	for k in 20:
		if id_actif(c) == id:
			return
		var actif := id_actif(c)
		if srv.sessions.est_connecte(actif):
			t += 1000
			action(pair_de(g, actif), "tour")
		else:
			avancer(config.grace_tour_absent_ms + PAS_MS)
	verifie(false, "tour de %d jamais atteint" % id)


# --- Scénarios ----------------------------------------------------------------

func combat_complet_1v1() -> void:
	var g := salon(["flambeur", "siphon"])
	var c := combat(g)
	affaiblir(c, 1500)
	aligner(c, [g.ids[0], g.ids[1]])
	verifie(jouer_jusqua_fin(g), "1v1 joué jusqu'à la victoire")
	var s := s_de(g)
	verifie(s.combat == null and not s.resultats.is_empty(), "instance libérée, résultats conservés")
	verifie(s.resultats.get("phase") == EtatCombat.Phase.TERMINE, "résultats en phase terminée")
	for i in 2:
		verifie(dernier(g.pairs[i], "combat").get("phase") == EtatCombat.Phase.TERMINE, "fin reçue par J%d" % i)
		verifie(s.membres[g.ids[i]].etape == ServeurArena.ETAPE_RESULTATS, "J%d sur les résultats" % i)


func combat_complet_equipes() -> void:
	var g := salon(["lieur", "farba", "lumpen", "siphon"])
	var c := combat(g)
	verifie(c.etat.entites.size() == 4, "2v2 : quatre combattants")
	affaiblir(c, 1200)
	aligner(c, [g.ids[0], g.ids[1], g.ids[2], g.ids[3]])
	verifie(jouer_jusqua_fin(g, 900), "2v2 joué jusqu'à la victoire")
	var fin := dernier(g.pairs[0], "combat")
	var equipes := {}
	for id in fin.get("ordre", []):
		for p in fin.participants:
			if p.id == id:
				equipes[p.equipe] = true
	verifie(equipes.size() == 1, "une seule équipe survivante")


func deconnexion_placement() -> void:
	var g := salon(["flambeur", "lieur"])
	lancer(g)
	var c := instance(g)
	var b: int = g.ids[1]
	var cellule: Vector2i = c.entites[b].cellule
	srv.connexion_perdue(g.pairs[1], t)
	verifie(c.etat.phase == EtatCombat.Phase.PLACEMENT, "la déconnexion ne lance pas le combat")
	action(g.pairs[0], "pret")
	verifie(c.etat.phase == EtatCombat.Phase.PLACEMENT, "un seul prêt ne suffit pas")
	avancer(InstanceCombatMMO.PREPARATION_MS - 2000)
	verifie(c.etat.phase == EtatCombat.Phase.PLACEMENT, "minuterie normale de placement")
	avancer(3000)
	verifie(c.etat.phase == EtatCombat.Phase.COMBAT, "combat lancé à l'échéance")
	verifie(c.entites[b] in c.etat.entites and c.entites[b].pv > 0, "personnage absent toujours en jeu")
	verifie(c.entites[b].cellule == cellule, "position de placement conservée")
	verifie(s_de(g).membres.has(b), "toujours membre du salon")


func deconnexion_combat() -> void:
	var g := salon(["flambeur", "siphon"])
	var c := combat(g)
	var a: int = g.ids[0]
	var b: int = g.ids[1]
	aligner(c, [a, b])
	srv.connexion_perdue(g.pairs[1], t)
	verifie(c.est_absent(b), "absent noté par l'instance")
	verifie(dernier(g.pairs[0], "presence").get("absents", []).has(b), "présence diffusée aux autres")
	attendre_tour(g, c, a)
	var pv: int = c.entites[b].pv
	verifie(frapper(g, c, a, b), "l'absent peut être ciblé")
	verifie(c.entites[b].pv < pv, "l'absent subit les dégâts")
	t += 1000
	action(g.pairs[0], "tour")
	var tour_absent := t
	verifie(id_actif(c) == b, "tour de l'absent")
	avancer(config.grace_tour_absent_ms - 1000)
	verifie(id_actif(c) == b, "grâce respectée")
	avancer(1500)
	verifie(id_actif(c) == a, "tour de l'absent passé par le serveur (%d ms)" % (t - tour_absent))
	for k in 6:
		attendre_tour(g, c, a)
		t += 1000
		action(g.pairs[0], "tour")
	verifie(c.etat.phase == EtatCombat.Phase.COMBAT, "pas de fin automatique")
	verifie(c.entites[b] in c.etat.entites, "ni retiré ni tué")


func reconnexion_tour_propre() -> void:
	var g := salon(["lieur", "farba"])
	var c := combat(g)
	var b: int = g.ids[1]
	attendre_tour(g, c, b)
	var debut := c.debut_tour
	srv.connexion_perdue(g.pairs[1], t)
	avancer(3000)
	var ancien := jeton(g.pairs[1])
	var id := connecter(20, ancien)
	verifie(id == b, "identité retrouvée")
	var snap := dernier(20, "combat")
	verifie(not snap.is_empty(), "état complet envoyé")
	verifie(snap.ordre[snap.index_tour] == b, "toujours son tour")
	var attendu := InstanceCombatMMO.TOUR_MS - (t - debut)
	verifie(absi(int(snap.restant_ms) - attendu) <= PAS_MS, "temps restant non réinitialisé (%d / %d)" % [snap.restant_ms, attendu])
	verifie(not snap.absents.has(b), "plus marqué absent")
	avancer(config.grace_tour_absent_ms + 2000)
	verifie(id_actif(c) == b, "tour conservé après la grâce une fois revenu")
	t += 1000
	var trajet := c.etat.accessibles()
	g.pairs[1] = 20
	if not trajet.is_empty():
		action(20, "deplacer", trajet[0])
		verifie(c.entites[b].cellule == trajet[0], "peut jouer après reconnexion")
	t += 2000
	action(20, "tour")
	verifie(id_actif(c) != b, "fin de tour acceptée")


func reconnexion_plusieurs_tours() -> void:
	var g := salon(["flambeur", "lumpen"])
	var c := combat(g)
	var a: int = g.ids[0]
	var b: int = g.ids[1]
	var tour := c.etat.numero_tour
	srv.connexion_perdue(g.pairs[1], t)
	for k in 3:
		attendre_tour(g, c, a)
		t += 1000
		action(g.pairs[0], "tour")
		avancer(config.grace_tour_absent_ms + PAS_MS)
	verifie(c.etat.numero_tour >= tour + 3, "plusieurs tours écoulés")
	verifie(connecter(21, jeton(g.pairs[1])) == b, "identité retrouvée")
	var snap := dernier(21, "combat")
	verifie(snap.numero_tour == c.etat.numero_tour, "numéro de tour synchronisé")
	for p in snap.participants:
		var e: Entite = c.entites[p.id]
		verifie(p.pv == e.pv and p.pa == e.pa and p.pm == e.pm and p.cellule == e.cellule,
			"état de %s synchronisé" % e.nom)
	verifie(dernier(g.pairs[0], "presence").get("absents", [b]).is_empty(), "retour signalé aux autres")


func reconnexion_mort() -> void:
	var g := salon(["flambeur", "lieur", "siphon", "farba"])
	var c := combat(g)
	var a: int = g.ids[0]
	var b: int = g.ids[1]
	aligner(c, [a, b, g.ids[2], g.ids[3]])
	srv.connexion_perdue(g.pairs[1], t)
	attendre_tour(g, c, a)
	c.entites[b].pv = 1
	verifie(frapper(g, c, a, b), "coup sur l'absent")
	verifie(c.entites[b].pv <= 0 and c.entites[b] not in c.etat.entites, "absent mort pendant sa déconnexion")
	verifie(c.etat.phase == EtatCombat.Phase.COMBAT, "le combat continue en équipe")
	verifie(connecter(22, jeton(g.pairs[1])) == b, "reconnexion du mort")
	var snap := dernier(22, "combat")
	verifie(not snap.ordre.has(b), "absent de l'ordre de jeu")
	var present := false
	for p in snap.participants:
		present = present or (p.id == b and p.pv <= 0)
	verifie(present, "toujours listé parmi les participants (spectateur)")
	# La scène client accepte un joueur local mort et affiche le combat.
	var scene: SceneCombatMMO = preload("res://main.tscn").instantiate()
	scene.configurer(CatalogueArena.CARTE, snap, b)
	add_child(scene)
	await get_tree().process_frame
	verifie(scene.joueur_local != null and scene.etat != null, "scène spectateur initialisée")
	verifie(not scene.tour_du_joueur(), "le mort ne joue plus")
	scene.queue_free()
	await get_tree().process_frame


func poisons_buffs_absent() -> void:
	var g := salon(["lumpen", "flambeur"])
	var c := combat(g)
	var a: int = g.ids[0]
	var b: int = g.ids[1]
	aligner(c, [a, b], 3)
	attendre_tour(g, c, b)
	var eb: Entite = c.entites[b]
	var aura := -1
	for i in eb.sorts.size():
		if eb.sorts[i].identifiant == "aura_sang":
			aura = i
	t += 1000
	action(g.pairs[1], "sort", eb.cellule, aura)
	verifie(not eb.etats.is_empty(), "buff posé")
	var effets := c.journal.fiche(eb)
	verifie(effets.any(func(d): return d.sort=="aura_sang" and d.source==b), "source de l’aura")
	t += 1000
	action(g.pairs[1], "tour")
	verifie(id_actif(c) == a, "tour de A")
	var ea: Entite = c.entites[a]
	var dard := -1
	for i in ea.sorts.size():
		if ea.sorts[i].identifiant == "dard":
			dard = i
	t += 1000
	action(g.pairs[0], "sort", eb.cellule, dard)
	verifie(not eb.poisons.is_empty(), "poison posé")
	srv.connexion_perdue(g.pairs[1], t)
	t += 1000
	action(g.pairs[0], "tour")
	verifie(id_actif(c) == b, "tour de l'absent")
	verifie(eb.etats.is_empty(), "buff expiré au début du tour de l'absent")
	var pv := eb.pv
	var restants: int = eb.poisons[0].tours_restants
	avancer(config.grace_tour_absent_ms + PAS_MS)
	verifie(id_actif(c) == a, "tour passé")
	verifie(eb.pv < pv, "poison de fin de tour appliqué (%d -> %d)" % [pv, eb.pv])
	verifie(eb.poisons.is_empty() or eb.poisons[0].tours_restants < restants, "durée du poison décomptée")


func hote_deconnecte() -> void:
	var g := salon(["flambeur", "lieur"])
	var a: int = g.ids[0]
	var b: int = g.ids[1]
	srv.connexion_perdue(g.pairs[0], t)
	var s := s_de(g)
	verifie(s.hote == b, "rôle d'hôte transmis")
	verifie(s.membres.has(a), "l'hôte reste dans le salon")
	verifie(dernier(g.pairs[1], "salon").membres[a].connecte == false, "déconnexion affichée")
	envoyer(g.pairs[1], "pret")
	envoyer(g.pairs[1], "demarrer")
	verifie(s.combat == null, "lancement refusé avec un absent")
	verifie(str(dernier(g.pairs[1], "refus").get("message")).contains("déconnecté"), "message explicite")
	verifie(connecter(23, jeton(g.pairs[0])) == a, "retour de l'ancien hôte")
	verifie(dernier(23, "bonjour").engage == true, "session engagée")
	verifie(dernier(23, "salon").membres[a].connecte == true, "salon renvoyé")
	verifie(s.hote == b, "l'hôte reste le nouveau")
	envoyer(23, "pret")
	envoyer(g.pairs[1], "demarrer")
	verifie(s.combat != null, "lancement possible au retour")


func reconnexion_salon() -> void:
	var g := salon(["flambeur", "lieur"])
	var b: int = g.ids[1]
	var ancien := jeton(g.pairs[1])
	srv.connexion_perdue(g.pairs[1], t)
	avancer(300000)
	verifie(s_de(g).membres.has(b), "place conservée après 5 min")
	verifie(connecter(24, ancien) == b, "même identité")
	var m: Dictionary = dernier(24, "salon").membres[b]
	verifie(m.equipe == 1 and m.classe == "lieur" and m.connecte, "équipe et personnage conservés")
	# Ancienne connexion encore enregistrée (coupure non détectée) : la plus récente gagne.
	verifie(connecter(25, ancien) == b, "reprise malgré une connexion fantôme")
	verifie(24 in expulses and not dernier(24, "remplace").is_empty(), "ancienne connexion remplacée")
	srv.connexion_perdue(24, t)
	verifie(srv.sessions.est_connecte(b) and srv.sessions.pair_de(b) == 25, "une seule connexion par identité")
	envoyer(25, "creer", {"fiche": fiche("siphon", "X")})
	verifie(str(dernier(25, "refus").get("message")).contains("Quitte"), "pas de seconde partie avec la même session")


func abandon_refuse() -> void:
	var g := salon(["flambeur", "siphon"])
	lancer(g)
	envoyer(g.pairs[1], "quitter")
	verifie(s_de(g).membres.has(g.ids[1]), "pas d'abandon au placement")
	verifie(str(dernier(g.pairs[1], "refus").get("message")).contains("Impossible"), "refus au placement")
	for p in g.pairs:
		action(p, "pret")
	envoyer(g.pairs[1], "quitter")
	verifie(s_de(g).membres.has(g.ids[1]) and instance(g).entites[g.ids[1]].pv > 0, "pas d'abandon en combat")
	verifie(compter(g.pairs[1], "sortie") == 0, "aucune sortie envoyée")
	affaiblir(instance(g), 1500)
	aligner(instance(g), [g.ids[0], g.ids[1]])
	jouer_jusqua_fin(g)
	envoyer(g.pairs[1], "quitter")
	verifie(compter(g.pairs[1], "sortie") == 1 and not s_de(g).membres.has(g.ids[1]), "sortie libre après le combat")


func resultats_independants() -> void:
	var g := salon(["farba", "lumpen"])
	var c := combat(g)
	affaiblir(c, 1500)
	aligner(c, [g.ids[0], g.ids[1]])
	verifie(jouer_jusqua_fin(g), "combat terminé")
	var s := s_de(g)
	var salons_b := compter(g.pairs[1], "salon")
	envoyer(g.pairs[0], "retour")
	verifie(not dernier(g.pairs[0], "salon").is_empty(), "A revient au salon")
	verifie(compter(g.pairs[1], "salon") == salons_b, "B reste sur ses résultats")
	verifie(s.membres[g.ids[1]].etape == ServeurArena.ETAPE_RESULTATS, "B consulte ses résultats")
	verifie(not s.resultats.is_empty(), "statistiques conservées")
	envoyer(g.pairs[0], "pret")
	envoyer(g.pairs[0], "demarrer")
	verifie(s.combat == null, "pas de nouvelle partie pendant les résultats de B")
	srv.connexion_perdue(g.pairs[1], t)
	verifie(connecter(26, jeton(g.pairs[1])) == g.ids[1], "B revient")
	verifie(dernier(26, "combat").get("phase") == EtatCombat.Phase.TERMINE, "B retrouve ses résultats")
	envoyer(26, "retour")
	verifie(s.resultats.is_empty(), "résultats libérés quand tous sont revenus")
	var mb: Dictionary = s.membres[g.ids[1]]
	verifie(not mb.pret and mb.etape == ServeurArena.ETAPE_SALON, "prêt réinitialisé au retour")
	verifie(s.membres[g.ids[0]].etape == ServeurArena.ETAPE_SALON, "A toujours au salon")
	envoyer(26, "pret")
	envoyer(g.pairs[0], "demarrer")
	verifie(s.combat != null and s.combat.id == 2, "nouvelle partie")


func nettoyage_sessions_salons() -> void:
	var seul := connecter(30)
	srv.connexion_perdue(30, t)
	avancer(config.expiration_session_ms + 1500)
	verifie(not srv.sessions.existe(seul), "session inactive oubliée")
	verifie(srv.sessions._par_jeton.size() == srv.sessions.nombre(), "jetons libérés")
	var g := salon(["flambeur", "lieur"])
	srv.connexion_perdue(g.pairs[1], t)
	avancer(config.expiration_session_ms + 1500)
	verifie(srv.sessions.existe(g.ids[1]), "session engagée conservée")
	envoyer(g.pairs[0], "quitter")
	verifie(srv.salons.has(g.code), "le salon garde le joueur absent")
	avancer(config.delai_tous_absents_ms + 1500)
	verifie(not srv.salons.has(g.code) and srv.salon_par_joueur.is_empty(), "salon sans personne de connecté supprimé")
	avancer(2000)
	verifie(not srv.sessions.existe(g.ids[1]), "session libérée ensuite")
	verifie(srv.sessions.nombre() == 1, "seul le joueur connecté reste")
	envoyer(g.pairs[0], "creer", {"fiche": fiche("flambeur", "A")})
	var code: String = dernier(g.pairs[0], "salon").code
	envoyer(g.pairs[0], "quitter")
	verifie(not srv.salons.has(code), "salon vide supprimé")
	# Combat sans aucun humain connecté : gel puis dissolution.
	_reinitialiser()
	g = salon(["siphon", "farba"])
	var c := combat(g)
	var tour := c.etat.numero_tour
	var actif := id_actif(c)
	srv.connexion_perdue(g.pairs[0], t)
	srv.connexion_perdue(g.pairs[1], t)
	var restant: int = c.echeance - t
	avancer(180000)
	verifie(c.etat.numero_tour == tour and id_actif(c) == actif, "combat gelé")
	var revenant: int = actif if actif > 0 else g.ids[0]
	verifie(connecter(31, jeton(pair_de(g, revenant))) == revenant, "retour avant le délai")
	var snap := dernier(31, "combat")
	verifie(absi(int(snap.restant_ms) - restant) <= PAS_MS, "minuterie reprise sans réinitialisation (%d / %d)" % [snap.restant_ms, restant])
	srv.connexion_perdue(31, t)
	avancer(config.delai_tous_absents_ms + 1500)
	verifie(not srv.salons.has(g.code) and srv.salon_par_joueur.is_empty(), "combat abandonné dissous")
	connecter(32, jeton(g.pairs[1]))
	verifie(dernier(32, "bonjour").engage == false, "plus engagé au retour")


func classes_ennemies() -> void:
	for classe in CatalogueArena.CLASSES + ["aleatoire"]:
		_reinitialiser()
		var id := connecter(40)
		envoyer(40, "entrainement", {"fiche": fiche("siphon", "H"), "classe_ennemie": classe})
		var s := srv.salon_de(id)
		verifie(not s.is_empty() and s.combat != null, "entraînement contre %s" % classe)
		if s.is_empty() or s.combat == null:
			continue
		var choisie: String = s.membres[ServeurArena.ID_IA].classe
		verifie(choisie == classe or (classe == "aleatoire" and choisie in CatalogueArena.CLASSES), "classe %s" % classe)
		verifie(s.combat.references[ServeurArena.ID_IA] == choisie, "adversaire instancié")
		verifie(s.combat.entites[ServeurArena.ID_IA].ia is IaTactique, "IA tactique")
	_reinitialiser()
	connecter(41)
	envoyer(41, "entrainement", {"fiche": fiche("siphon", "H"), "classe_ennemie": "dragon"})
	verifie(srv.salons.is_empty() and str(dernier(41, "refus").get("message")).contains("inconnue"), "classe inconnue refusée")
	envoyer(41, "entrainement", {"fiche": fiche("siphon", "H")})
	verifie(srv.salon_de(srv.sessions.id_de_pair(41)).membres[ServeurArena.ID_IA].classe == "flambeur",
		"compatibilité : Flambeur par défaut")


func ia_par_classe() -> void:
	for classe in CatalogueArena.CLASSES:
		_reinitialiser()
		var id := connecter(50)
		envoyer(50, "entrainement", {"fiche": fiche("siphon", "H"), "classe_ennemie": classe})
		var c: InstanceCombatMMO = srv.salon_de(id).combat
		action(50, "pret")
		aligner(c, [id, ServeurArena.ID_IA], 3)
		var ia: Entite = c.entites[ServeurArena.ID_IA]
		ia.pv = int(ia.pv_max * 0.45)
		var roles := {}
		for sort in ia.sorts:
			roles[IaTactique.role(sort)] = true
		for k in 400:
			if srv.salon_de(id).combat == null:
				break
			if id_actif(c) == id:
				t += 500
				action(50, "tour")
			avancer(PAS_MS)
		var utilises := {}
		var soutien := {}
		for m in boites.get(50, []):
			if m[0] == "combat" and m[1].lancement.get("acteur") == ServeurArena.ID_IA:
				var sort: Sort = ia.sorts[m[1].lancement.sort]
				utilises[sort.identifiant] = true
				soutien[IaTactique.role(sort)] = true
		print("  IA %s : %s" % [classe, ", ".join(PackedStringArray(utilises.keys()))])
		verifie(soutien.has(IaTactique.Role.AUCUN), "%s attaque" % classe)
		verifie(utilises.size() >= 2, "%s varie ses sorts" % classe)
		if roles.has(IaTactique.Role.SOIN):
			verifie(soutien.has(IaTactique.Role.SOIN), "%s se soigne" % classe)


func versions_incompatibles() -> void:
	srv.recevoir(60, "bonjour", {"jeton": Protocole.nouveau_jeton()}, t)
	var refus := dernier(60, "refus")
	verifie(refus.get("raison") == "version" and refus.get("message") == Protocole.MESSAGE_INCOMPATIBLE,
		"client 0.3 refusé avec message")
	verifie(60 in expulses and dernier(60, "bonjour").is_empty() and srv.sessions.nombre() == 0, "aucune session ouverte")
	srv.recevoir(61, "bonjour", {"jeton": "", "protocole": Protocole.VERSION_PROTOCOLE - 1}, t)
	verifie(61 in expulses, "ancien protocole refusé")
	connecter(62)
	verifie(Protocole.compatible(dernier(62, "bonjour")), "réponse compatible")
	verifie(not Protocole.compatible({"id": 10}), "réponse d'un serveur 0.3 détectée par le client")


func session_locale() -> void:
	var dossier := "user://sessions_test"
	DirAccess.make_dir_recursive_absolute(dossier)
	for f in DirAccess.get_files_at(dossier):
		DirAccess.remove_absolute(dossier + "/" + f)
	var a := SessionLocale.new()
	a.dossier = dossier
	var b := SessionLocale.new()
	b.dossier = dossier
	verifie(a.reserver() and b.reserver() and a.emplacement != b.emplacement, "deux clients, deux emplacements")
	var ja := Protocole.nouveau_jeton()
	var jb := Protocole.nouveau_jeton()
	a.enregistrer(ja, "127.0.0.1", 7777, true)
	b.enregistrer(jb, "127.0.0.1", 7777, false)
	a.liberer()
	var c := SessionLocale.new()
	c.dossier = dossier
	verifie(c.reserver() and c.emplacement == 0, "client relancé : premier emplacement libre")
	verifie(c.charger().get("jeton") == ja and c.charger().get("engage") == true, "session reprise après fermeture")
	verifie(b.charger().get("jeton") == jb, "l'autre client garde la sienne")
	var f := FileAccess.open(dossier + "/emplacement_5.verrou", FileAccess.WRITE)
	f.store_string("999999;%f;mort" % Time.get_unix_time_from_system())
	f = null
	verifie(c._libre(5) or OS.get_name() != "Linux", "verrou d'un processus disparu libéré")
	b.liberer()
	c.liberer()
	for fichier in DirAccess.get_files_at(dossier):
		DirAccess.remove_absolute(dossier + "/" + fichier)

func journal_et_discussion():
	var g := salon(["flambeur","lieur","siphon","farba"])
	var c := combat(g)
	var p: int = g.pairs[0]
	var msg := {"id":c.id,"canal":1,"texte":"secret","a":g.ids[1]}
	envoyer(p,"discussion",msg)
	for i in 4:
		var recu := dernier(g.pairs[i],"discussion")
		if c.entites[g.ids[i]].equipe == c.entites[g.ids[0]].equipe:
			verifie(recu.get("a")==g.ids[0],"identité serveur et équipe")
		else:
			verifie(recu.is_empty(),"confidentialité du canal équipe")
	envoyer(p,"discussion",msg)
	verifie(compter(p,"discussion")==1,"limitation de fréquence")
	t += 800
	envoyer(p,"discussion",{"id":c.id,"canal":0,"texte":"z".repeat(161)})
	verifie(compter(p,"discussion")==1,"longueur")
	msg.canal = 0
	envoyer(p,"discussion",msg)
	verifie(dernier(g.pairs[1],"discussion").get("canal")==0,"général")
	var ticket := jeton(p)
	srv.connexion_perdue(p,t)
	connecter(82,ticket)
	var reprise := dernier(82,"combat")
	var historique: Array = reprise.get("journal",[])
	verifie(historique.any(func(d): return d.type=="absence"),"absence récupérée")
	verifie(historique.any(func(d): return d.type=="retour"),"retour récupéré")
	verifie(not str(reprise).contains("secret") and compter(82,"discussion")==0,"aucune conversation rejouée")
	verifie(c.instantane(t).journal.is_empty(),"aucune répétition")
