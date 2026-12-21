extends ControleurJoueur
# Le contrôleur conserve les prévisualisations du moteur de combat,
# mais toutes les mutations sont des demandes au serveur.

func lancer_sort(cellule: Vector2i):
	if sort_selectionne == null or not scene.tour_du_joueur():
		return
	if cellule not in etat.cellules_ciblables(sort_selectionne):
		return
	var index := joueur_local.sorts.find(sort_selectionne)
	if index < 0:
		return
	scene.call("envoyer_action", "sort", cellule, index)
	sort_selectionne = null
	calculer_cases()


func placer_joueur(cellule: Vector2i) -> void:
	if not etat.est_pret(joueur_local) and cellule in etat.cases_placement_equipe(joueur_local.equipe) \
			and etat.cellule_libre(cellule):
		scene.call("envoyer_action", "placement", cellule)
