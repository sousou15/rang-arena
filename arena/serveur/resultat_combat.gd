class_name ResultatCombat
extends RefCounted
# Résultat officiel d'un combat au format de POST /api/v1/internal/matches.
# Le serveur de jeu est seul à le produire : le client n'en voit jamais le contenu.


static func construire(c: InstanceCombatMMO, statut: String, fin_unix: float) -> Dictionary:
	var participants: Array = []
	var cles: Array = c.entites.keys()
	cles.sort_custom(func(a, b):
		var ea: Entite = c.entites[a]
		var eb: Entite = c.entites[b]
		return a < b if ea.equipe == eb.equipe else ea.equipe < eb.equipe)
	for cle in cles:
		var e: Entite = c.entites[cle]
		# Les invocations ne sont pas des participants : leurs dégâts sont déjà
		# crédités à leur invocateur.
		if e.invocateur != null:
			continue
		var p := {"team": e.equipe, "damage_dealt": int(e.bilan[0]), "healing_done": int(e.bilan[1]),
			"damage_taken": int(e.bilan[2]), "shields_given": int(e.bilan[3])}
		if cle < 0:
			p.bot_class = c.references[cle]
		else:
			p.character_id = c.personnages.get(cle, "")
		participants.append(p)
	var gagnant: Variant = null
	if statut == "completed" and not c.etat.entites.is_empty():
		gagnant = c.etat.entites[0].equipe
	return {"id": c.uuid, "mode": "training" if c.entites.has(ServeurArena.ID_IA) else "private",
		"status": statut, "map_id": c.carte.resource_path.get_file().get_basename(),
		"started_at": Protocole.date_utc(c.debut_unix), "ended_at": Protocole.date_utc(maxf(fin_unix, c.debut_unix)),
		"turns": maxi(0, c.etat.numero_tour), "winner_team": gagnant, "participants": participants,
		"_debut_unix": c.debut_unix}
