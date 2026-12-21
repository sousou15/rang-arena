class_name InfobulleEntite
extends PanelContainer

var equipe_locale := 0
var definitions := {}
const LARGEUR := 435.0
const FOND := InfobulleSort.FOND
const CUIVRE := InfobulleSort.CUIVRE
const DORE := InfobulleSort.DORE
const TEXTE := InfobulleSort.TEXTE
const SECONDAIRE := InfobulleSort.SECONDAIRE
const COULEURS := InfobulleSort.COULEURS

const COULEUR_BONUS := Color("#82dc65")
const COULEUR_MALUS := Color("#ff8888")
const COULEUR_BOUCLIER := Color("#db91ef")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.x = LARGEUR
	z_index = 100

	var style := StyleBoxFlat.new()
	style.bg_color = FOND
	style.border_color = CUIVRE
	style.set_border_width_all(2)
	style.set_corner_radius_all(7)
	style.set_content_margin_all(12)

	style.shadow_color = Color(0, 0, 0, 0.6)
	style.shadow_size = 8
	style.shadow_offset = Vector2(0, 4)

	var cadre := StyleBoxTexture.new()
	cadre.texture=preload("res://ui/rang/cadre.png")
	cadre.set_texture_margin_all(70)
	cadre.set_content_margin_all(25)
	add_theme_stylebox_override("panel",cadre)

	hide()


func afficher(entite: Entite) -> void:
	for enfant in get_children():
		remove_child(enfant)
		enfant.queue_free()

	var contenu := VBoxContainer.new()
	contenu.add_theme_constant_override("separation", 7)
	add_child(contenu)

	creer_entete(contenu, entite)
	ajouter_separateur(contenu)
	creer_effets(contenu, entite)

	ignorer_souris(self)

	show()
	reset_size()


func creer_entete(
	parent: VBoxContainer,
	entite: Entite
) -> void:
	var def=definitions.get(entite)
	var haut:=HBoxContainer.new()
	parent.add_child(haut)
	if def and def.portrait:
		var photo:=TextureRect.new()
		photo.texture=def.portrait
		photo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		photo.custom_minimum_size=Vector2(62,62)
		haut.add_child(photo)
	var nom:=ajouter_texte(haut,entite.nom+(" · "+def.nom if def else ""),DORE,23)
	nom.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	nom.size_flags_horizontal=Control.SIZE_EXPAND_FILL

	var allie := entite.equipe == equipe_locale

	ajouter_texte(
		parent,
		"Allié" if allie else "Ennemi",
		Color("#70baff") if allie else COULEUR_MALUS,
		12
	)

	var ligne_vie := HBoxContainer.new()
	parent.add_child(ligne_vie)

	var pv := ajouter_texte(
		ligne_vie,
		"%d / %d PV" % [entite.pv, entite.pv_max],
		TEXTE,
		16
	)

	pv.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var bouclier := entite.total_bouclier()

	if bouclier > 0:
		ajouter_embleme(
			ligne_vie,
			Embleme.Forme.BOUCLIER,
			COULEUR_BOUCLIER
		)

		ajouter_texte(
			ligne_vie,
			str(bouclier),
			COULEUR_BOUCLIER,
			16
		)

	creer_barre_vie(parent, entite)

	var ligne_points := HBoxContainer.new()
	ligne_points.add_theme_constant_override("separation", 8)
	parent.add_child(ligne_points)

	ajouter_embleme(
		ligne_points,
		Embleme.Forme.ETOILE,
		InfobulleSort.COULEUR_PA
	)

	ajouter_texte(
		ligne_points,
		"%d / %d PA" % [entite.pa, entite.pa_max],
		InfobulleSort.COULEUR_PA,
		15
	)

	var espace := Control.new()
	espace.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ligne_points.add_child(espace)

	ajouter_embleme(
		ligne_points,
		Embleme.Forme.BOTTE,
		InfobulleSort.COULEUR_PM
	)

	ajouter_texte(
		ligne_points,
		"%d / %d PM" % [entite.pm, entite.pm_max],
		InfobulleSort.COULEUR_PM,
		15
	)


func creer_barre_vie(
	parent: VBoxContainer,
	entite: Entite
) -> void:
	var barre := ProgressBar.new()

	barre.max_value = maxi(1, entite.pv_max)
	barre.value = entite.pv
	barre.show_percentage = false
	barre.custom_minimum_size.y = 9

	var fond := StyleBoxFlat.new()
	fond.bg_color = Color("#47384f")
	fond.set_corner_radius_all(3)

	var remplissage := StyleBoxFlat.new()
	remplissage.bg_color = Color("#a35bbd")
	remplissage.set_corner_radius_all(3)

	barre.add_theme_stylebox_override("background", fond)
	barre.add_theme_stylebox_override("fill", remplissage)

	parent.add_child(barre)


func creer_effets(
	parent: VBoxContainer,
	entite: Entite
) -> void:
	var nombre := (
		entite.etats.size()
		+ entite.boucliers.size()
		+ entite.modificateurs_caracteristiques.size()
		+ entite.poisons.size()
		+ int(entite.retrait_pa>0)+int(entite.retrait_pm>0)
	)

	ajouter_texte(
		parent,
		"Effets actifs (%d)" % nombre,
		DORE,
		16
	)

	if nombre == 0:
		ajouter_texte(
			parent,
			"Aucun effet actif",
			SECONDAIRE,
			13
		)
		return

	if entite.retrait_pa>0:
		ajouter_effet(parent,"Entrave   −%d PA"%entite.retrait_pa,COULEUR_MALUS,1)
	if entite.retrait_pm>0:
		ajouter_effet(parent,"Entrave   −%d PM"%entite.retrait_pm,COULEUR_MALUS,1)
	for etat in entite.etats:
		var couleur: Color = COULEURS[
			clampi(etat.couleur, 0, 4)
		]

		var signe := "+" if etat.bonus_degats >= 0 else "-"

		ajouter_effet(
			parent,
			"%s : %s%d dégâts %s" % [
				etat.nom,
				signe,
				absi(etat.bonus_degats),
				"de base" if etat.couleur==-1 else Effet.NOMS_COULEURS[
					clampi(etat.couleur, 0, 4)
				]
			],
			couleur,
			etat.tours_restants
		)

	# Boucliers encore actifs.
	for bouclier in entite.boucliers:
		ajouter_effet(
			parent,
			"%d Bouclier" % bouclier.points,
			COULEUR_BOUCLIER,
			bouclier.tours_restants,
			true
		)

	# Bonus et malus temporaires.
	for modificateur in entite.modificateurs_caracteristiques:
		var variation := modificateur.variation

		var signe := "+" if variation >= 0 else "-"

		var couleur := (
			COULEUR_BONUS if variation >= 0
			else COULEUR_MALUS
		)

		var nom := Caracteristiques.nom_caracteristique(
			modificateur.caracteristique
		)

		var unite := ""

		if modificateur.caracteristique in [
			Caracteristiques.Type.CRITIQUE,
			Caracteristiques.Type.AMPLIFICATION
		]:
			unite = " %"

		ajouter_effet(
			parent,
			"%s%d%s %s" % [
				signe,
				absi(variation),
				unite,
				nom
			],
			couleur,
			modificateur.tours_restants
		)

	# Poisons actifs.
	for poison in entite.poisons:
		var couleur: Color = COULEURS[
			clampi(poison.couleur, 0, 4)
		]

		var densite := entite.caracteristiques.densite(
			poison.couleur
		)

		var coefficient := (
			EffetDegats.multiplicateur_densite(densite)
		)

		var minimum := poison.calculer_degats(
			poison.degats_min,
			coefficient
		)

		var maximum := poison.calculer_degats(
			poison.degats_max,
			coefficient
		)

		ajouter_effet(
			parent,
			"%s : %d–%d / tour\n%s" % [
				poison.nom,
				minimum,
				maximum,
				poison.nom_moment()
			],
			couleur,
			poison.tours_restants
		)

func ajouter_effet(
	parent: VBoxContainer,
	texte: String,
	couleur: Color,
	tours: int,
	bouclier: bool = false
) -> void:
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 6)
	parent.add_child(ligne)

	if bouclier:
		ajouter_embleme(
			ligne,
			Embleme.Forme.BOUCLIER,
			couleur
		)
	else:
		ajouter_texte(ligne, "◆", couleur, 13)

	var effet := ajouter_texte(ligne, texte, couleur, 17)
	effet.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var duree := "%d tour" % tours

	if tours > 1:
		duree += "s"

	ajouter_texte(ligne, duree, SECONDAIRE, 12)


func ajouter_texte(
	parent: Control,
	texte: String,
	couleur: Color,
	taille: int
) -> Label:
	var etiquette := Label.new()

	etiquette.text = texte
	etiquette.add_theme_font_size_override("font_size", taille)
	etiquette.add_theme_color_override("font_color", couleur)

	parent.add_child(etiquette)

	return etiquette


func ajouter_embleme(
	parent: Control,
	forme: Embleme.Forme,
	couleur: Color
) -> void:
	var support := Control.new()
	support.custom_minimum_size = Vector2(23, 23)
	parent.add_child(support)

	var embleme := Embleme.new(forme)
	embleme.teinte = couleur
	embleme.scale = Vector2.ONE * 0.043
	embleme.position = Vector2(11.5, 11.5)

	support.add_child(embleme)


func ajouter_separateur(parent: Control) -> void:
	var separateur := HSeparator.new()

	var style := StyleBoxLine.new()
	style.color = CUIVRE.darkened(0.3)
	style.thickness = 1

	separateur.add_theme_stylebox_override("separator", style)
	parent.add_child(separateur)


func ignorer_souris(noeud: Node) -> void:
	var controle := noeud as Control

	if controle != null:
		controle.mouse_filter = Control.MOUSE_FILTER_IGNORE

	for enfant in noeud.get_children():
		ignorer_souris(enfant)
