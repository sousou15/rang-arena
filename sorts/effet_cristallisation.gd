class_name EffetCristallisation
extends Effet
## Cristallisation (Silex) : pour chaque allié vivant touché (la zone du sort
## couvre toute la carte), une couche temporaire égale aux boucliers qui lui
## restent, prise en une seule mesure au lancer. Les couches de Cristallisation
## ne comptent pas et ne se cumulent pas (même entre deux Silex). Les boucliers
## posés ensuite ne sont pas doublés, et la durée des originaux ne change pas.
## Sans allié éligible, la case est invalide : lancer refusé sans dépense.

@export_range(1, 20, 1, "or_greater")
var duree := 1


func _init():
	filtre = Filtre.ALLIES


static func eligible(entite: Entite) -> bool:
	return entite.pv > 0 and not entite.a_couche_cristal() and entite.total_bouclier_hors_cristal() > 0


func appliquer(lanceur: Entite, cible: Entite) -> Coup:
	if not eligible(cible):
		return null
	var gain := cible.ajouter_couche_cristal(cible.total_bouclier_hors_cristal(), duree)
	if gain <= 0:
		return null
	lanceur.bilan[3] += gain
	return Coup.variation(cible, Coup.Nature.BOUCLIER, gain)


func case_valide(etat: EtatCombat, lanceur: Entite, _cellule: Vector2i) -> bool:
	for entite in etat.entites:
		if entite.equipe == lanceur.equipe and eligible(entite):
			return true
	return false


func infos_infobulle(_lanceur: Entite) -> Dictionary:
	return {
		"type": "bouclier",
		"texte": "Double les boucliers restants des alliés (%d tour(s))" % duree,
		"detail": "Une couche temporaire, consommée en premier ; les boucliers posés ensuite ne sont pas doublés"
	}
