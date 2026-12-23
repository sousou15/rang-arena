class_name IndicateurChargement
extends RefCounted
## Met un bouton en état de chargement (v0.6.5), réutilisable partout :
##
##     IndicateurChargement.demarrer(bouton, "Création…")
##     var r = await Api.creer_personnage(...)
##     IndicateurChargement.arreter(bouton)
##
## Le bouton est grisé (pas de double clic), affiche le texte donné et une
## petite fiole blanche ; arreter() lui rend son texte et son état d'origine.

const META := "_chargement"

static func demarrer(b: Button, texte_attente: String) -> void:
	if not is_instance_valid(b) or b.has_meta(META):
		return
	b.set_meta(META, {"texte": b.text, "desactive": b.disabled})
	b.disabled = true
	b.text = "      " + texte_attente
	var cote := clampf(b.size.y * 0.5, 22.0, 40.0)
	var fiole := FioleChargement.new()
	fiole.name = "FioleChargement"
	fiole.size = Vector2(cote, cote)
	var police := b.get_theme_font("font")
	var taille := b.get_theme_font_size("font_size")
	var largeur := police.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
	fiole.position = Vector2(maxf(8.0, (b.size.x - largeur) / 2.0), (b.size.y - cote) / 2.0)
	b.add_child(fiole)

static func arreter(b: Button) -> void:
	if not is_instance_valid(b) or not b.has_meta(META):
		return
	var etat: Dictionary = b.get_meta(META)
	b.remove_meta(META)
	b.text = etat.texte
	b.disabled = etat.desactive
	var fiole := b.get_node_or_null("FioleChargement")
	if fiole:
		fiole.queue_free()

static func en_cours(b: Button) -> bool:
	return is_instance_valid(b) and b.has_meta(META)
