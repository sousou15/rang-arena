class_name Ia
extends RefCounted


# Renvoie une action : {"type": "passer"}
# (les autres types viendront avec IaAggressive)
func prochaine_action(_etat: EtatCombat) -> Dictionary:
	return {"type": "passer"}
