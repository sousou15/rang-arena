class_name EffetInvocation
extends Effet
## Invoque une créature sur la case libre ciblée. La créature est jouée par
## l'IA, agit juste après son invocateur, frappe à dégâts fixes (jet + bonus
## fixe, aucun multiplicateur) et disparaît à la mort de son invocateur ou au
## terme de sa durée. Pas de limite de nombre : l'équilibrage passe par la
## relance du sort.

## Fiche de la créature (une ClassePersonnage rangée hors de
## personnages/<classe>/classe.tres, donc absente du catalogue des classes).
@export var creature: DefinitionCombattant
## Tours de l'invocateur avant disparition ; 0 : permanente.
@export_range(0, 20) var duree := 0


func _init():
	filtre = Filtre.TOUS


func appliquer_sur_case(etat: EtatCombat, lanceur: Entite, cellule: Vector2i) -> void:
	etat.invoquer(lanceur, creature, cellule, duree)


func case_valide(etat: EtatCombat, _lanceur: Entite, cellule: Vector2i) -> bool:
	return creature != null and etat.cellule_libre(cellule)


func infos_infobulle(_lanceur: Entite) -> Dictionary:
	var nom := creature.nom if creature != null else "?"
	var pv := creature.pv if creature != null else 0
	return {
		"type": "neutre",
		"texte": "Invoque %s (%d PV)" % [nom, pv],
		"afficher_filtre": false,
		"detail": ("Permanente" if duree <= 0 else "%d tour(s)" % duree) + " ; jouée par l'IA, dégâts fixes"
	}
