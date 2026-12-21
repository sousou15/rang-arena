extends EffetDegats
@export var soins := 20
func appliquer_en_combat(etat: EtatCombat, lanceur: Entite, cible: Entite) -> Coup:
	var coup := appliquer(lanceur, cible)
	for allie in etat.entites:
		if allie.equipe == lanceur.equipe and etat.grille.distance(allie.cellule, cible.cellule) == 1:
			var soin := EffetSoin.new()
			soin.soins_min = soins
			soin.soins_max = soins
			var resultat := soin.appliquer(lanceur, allie)
			if resultat != null:
				var liste: Array[Coup] = [resultat]
				etat.coups_infliges.emit(liste)
	return coup
func infos_infobulle(lanceur: Entite) -> Dictionary:
	var d := super.infos_infobulle(lanceur)
	d.texte += "\nSoins aux alliés adjacents : %d" % roundi(soins * (1.0 + lanceur.caracteristiques.intensite / 100.0))
	return d
