class_name InfobulleSort
extends PanelContainer

const LARGEUR := 406.0

const FOND := Color("#281122")
const CUIVRE := Color("#d79353")
const DORE := Color("#ffd890")
const TEXTE := Color("#eee5f5")
const SECONDAIRE := Color("#b5a2c6")
const COULEUR_PA := Color("#70baff")
const COULEUR_PM := Color("#82dc65")
const COULEUR_SOIN := Color("#82dc65")

const COULEURS := [
	Color("#ff7777"),
	Color("#70baff"),
	Color("#f2d85f"),
	Color("#82dc65"),
	Color("#db91ef")
]


func _ready():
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

	# Style plat classique partout (v0.6.6) : grimoire, barre de combat, fiche.
	add_theme_stylebox_override("panel",style)

	hide()


func afficher(
	sort: Sort,
	lanceur: Entite,
	etat: EtatCombat,
	details: bool
) -> void:
	for enfant in get_children():
		remove_child(enfant)
		enfant.queue_free()

	var contenu := VBoxContainer.new()
	contenu.add_theme_constant_override("separation", 7)
	add_child(contenu)

	creer_entete(contenu, sort)
	ajouter_separateur(contenu)

	creer_restrictions(
		contenu, sort, lanceur, etat
	)

	ajouter_separateur(contenu)

	creer_effets(
		contenu, sort, lanceur, details
	)

	ajouter_separateur(contenu)

	creer_zone(contenu, sort)

	if details:
		ajouter_separateur(contenu)
		creer_details(
			contenu, sort, lanceur, etat
		)

	ajouter_separateur(contenu)

	var aide := ajouter_texte(
		contenu,
		"Détails avancés — ALT" if details
			else "Maintenir ALT pour plus de détails",
		SECONDAIRE,
		11
	)

	aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	ignorer_souris(self)

	show()
	reset_size()


func creer_entete(
	parent: VBoxContainer,
	sort: Sort
) -> void:
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 10)
	parent.add_child(ligne)

	if sort.icone != null:
		var icone := TextureRect.new()
		icone.texture = sort.icone
		icone.custom_minimum_size = Vector2(54, 54)

		icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE

		icone.stretch_mode = (
			TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		)

		ligne.add_child(icone)

	var titres := VBoxContainer.new()
	titres.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titres.alignment = BoxContainer.ALIGNMENT_CENTER
	ligne.add_child(titres)

	ajouter_texte(titres, sort.nom, DORE, 22)

	ajouter_texte(
		titres,
		"Portée modifiable" if sort.portee_flexible
			else "Portée fixe",
		SECONDAIRE,
		12
	)

	var cout := HBoxContainer.new()
	cout.alignment = BoxContainer.ALIGNMENT_CENTER
	ligne.add_child(cout)

	ajouter_texte(cout, str(sort.cout_pa), COULEUR_PA, 25)

	ajouter_embleme(
		cout, Embleme.Forme.ETOILE, COULEUR_PA
	)


func creer_restrictions(
	parent: VBoxContainer,
	sort: Sort,
	lanceur: Entite,
	etat: EtatCombat
) -> void:
	var portee_max := etat.portee_max_effective(sort,lanceur) if etat else sort.portee_max

	var grille := GridContainer.new()
	grille.columns = 2
	grille.add_theme_constant_override("h_separation", 12)
	grille.add_theme_constant_override("v_separation", 5)

	parent.add_child(grille)

	ajouter_info(
		grille,
		"Portée : %d–%d PO" % [
			sort.portee_min, portee_max
		]
	)

	ajouter_info(
		grille,
		"Ligne de vue : %s" % (
			"Oui" if sort.ligne_de_vue else "Non"
		)
	)

	ajouter_info(
		grille,
		"Lancers : %d / tour" % sort.lancers_par_tour
			if sort.lancers_par_tour > 0
			else "Lancers : illimités"
	)

	ajouter_info(
		grille,
		"En ligne : %s" % (
			"Oui" if sort.lancer_en_ligne else "Non"
		)
	)

	ajouter_info(
		grille,
		"Relance : %d tours" % sort.relance
			if sort.relance > 0
			else "Relance : aucune"
	)

	if not sort.apres_sort.is_empty():
		ajouter_info(
			grille,
			"Condition : après %s ce tour" % nom_sort_requis(sort, lanceur),
			Color("#ffd27a")
		)

	if etat and not etat.peut_lancer(lanceur, sort):
		ajouter_info(
			grille,
			"Indisponible",
			Color("#ff8888")
		)


func creer_effets(
	parent: VBoxContainer,
	sort: Sort,
	lanceur: Entite,
	details: bool
) -> void:
	ajouter_texte(parent, "Effets", DORE, 16)

	var contient_degats := false

	for effet in sort.effets:
		if effet == null:
			continue

		var infos := effet.infos_infobulle(lanceur)

		var type_effet: String = infos.get(
			"type", "neutre"
		)

		var texte: String = infos.get(
			"texte", "Effet"
		)

		var couleur := couleur_effet(infos)

		var ligne := HBoxContainer.new()
		ligne.add_theme_constant_override("separation", 5)
		parent.add_child(ligne)

		match type_effet:
			"pa":
				ajouter_embleme(
					ligne,
					Embleme.Forme.ETOILE,
					couleur
				)

			"pm":
				ajouter_embleme(
					ligne,
					Embleme.Forme.BOTTE,
					couleur
				)

			"bouclier":
				ajouter_embleme(
					ligne,
					Embleme.Forme.BOUCLIER,
					couleur
				)

			_:
				ajouter_texte(ligne, "◆", couleur, 13)

		ajouter_texte(ligne, texte, couleur, 15)

		# Vol de vie : ce que le lanceur récupère, à la couleur des soins.
		var vol: Dictionary = infos.get("vol_vie", {})
		if not vol.is_empty():
			var ligne_vol := HBoxContainer.new()
			ligne_vol.add_theme_constant_override("separation", 5)
			parent.add_child(ligne_vol)
			ajouter_embleme(ligne_vol, Embleme.Forme.COEUR, COULEUR_SOIN)
			ajouter_texte(ligne_vol, "Vol de vie %d %% : %s PV" % [
				vol.pourcentage, intervalle_soin(vol.minimum, vol.maximum)], COULEUR_SOIN, 15)

		if infos.get("afficher_filtre", true):
			ajouter_texte(
				parent,
				"Cibles : " + effet.nom_filtre(),
				SECONDAIRE,
				11
			)

		if details:
			var detail: String = infos.get("detail", "")

			if not detail.is_empty():
				ajouter_texte(
					parent, detail, SECONDAIRE, 12
				)

			var vol_detail: Dictionary = infos.get("vol_vie", {})
			if not vol_detail.is_empty():
				ajouter_texte(parent, "Vol sur les dégâts après bouclier, jusqu'aux PV max", SECONDAIRE, 12)
				ajouter_texte(parent, "Vol de vie critique : %s PV" % intervalle_soin(vol_detail.critique_min, vol_detail.critique_max), SECONDAIRE, 12)

		if type_effet == "degats":
			contient_degats = true

	if contient_degats:
		ajouter_texte(
			parent,
			"Dégâts estimés avant résistances de la cible",
			SECONDAIRE,
			11
		)


func creer_zone(
	parent: VBoxContainer,
	sort: Sort
) -> void:
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 12)
	parent.add_child(ligne)

	var informations := VBoxContainer.new()

	informations.size_flags_horizontal = (
		Control.SIZE_EXPAND_FILL
	)

	informations.alignment = (
		BoxContainer.ALIGNMENT_CENTER
	)

	ligne.add_child(informations)

	ajouter_texte(informations, "Ciblage", DORE, 15)

	ajouter_texte(
		informations,
		nom_ciblage(sort.ciblage),
		TEXTE,
		14
	)

	ajouter_texte(
		informations,
		"Zone d'effet",
		DORE,
		15
	)

	var zone := sort.zone_effective()
	var cases := zone.decalages()

	var nom := zone.nom_forme()

	if cases.size() == 1 and cases.has(Vector2i.ZERO):
		nom = "Monocible"

	ajouter_texte(
		informations,
		nom,
		TEXTE,
		14
	)

	ajouter_texte(
		informations,
		"%d case(s)" % cases.size(),
		SECONDAIRE,
		12
	)

	ajouter_texte(
		informations,
		"Origine : lanceur"
			if zone.origine == ZoneEffet.Origine.LANCEUR
			else "Origine : cible",
		SECONDAIRE,
		12
	)

	ligne.add_child(ApercuZone.new(cases))


func creer_details(
	parent: VBoxContainer,
	sort: Sort,
	lanceur: Entite,
	etat: EtatCombat
) -> void:
	ajouter_texte(
		parent, "Informations avancées", DORE, 15
	)

	ajouter_info(
		parent,
		"Critique : %d %%" % clampi(
			lanceur.caracteristiques.critique, 0, 100
		)
	)

	ajouter_info(
		parent,
		"Amplification critique : +%d %%" % maxi(
			0, lanceur.caracteristiques.amplification
		)
	)

	ajouter_info(
		parent,
		"Portée de base : %d–%d" % [
			sort.portee_min, sort.portee_max
		]
	)

	if not etat:
		return
	if sort.portee_flexible:
		ajouter_info(
			parent,
			"Portée effective : %d–%d" % [
				sort.portee_min,
				etat.portee_max_effective(sort, lanceur)
			]
		)

	var lances: int = lanceur.lancers_ce_tour.get(
		sort, 0
	)

	if sort.lancers_par_tour > 0:
		ajouter_info(
			parent,
			"Lancers restants : %d / %d" % [
				maxi(0, sort.lancers_par_tour - lances),
				sort.lancers_par_tour
			]
		)

	var relance_restante: int = lanceur.relances.get(
		sort, 0
	)

	if relance_restante > 0:
		ajouter_info(
			parent,
			"Relance restante : %d tour(s)" % relance_restante
		)

	ajouter_info(
		parent,
		"PA disponibles : %d" % lanceur.pa,
		COULEUR_PA
	)


## Nom du sort exigé par « apres_sort », pris dans le grimoire du lanceur.
func nom_sort_requis(sort: Sort, lanceur: Entite) -> String:
	if lanceur != null:
		for autre in lanceur.sorts:
			if autre != null and autre.identifiant == sort.apres_sort:
				return autre.nom
	return sort.apres_sort.capitalize()


func nom_ciblage(ciblage: Sort.Ciblage) -> String:
	match ciblage:
		Sort.Ciblage.TOUTES_CASES:
			return "Toutes les cases"
		Sort.Ciblage.CASE_LIBRE:
			return "Case libre"
		Sort.Ciblage.CASE_OCCUPEE:
			return "Case occupée"
		Sort.Ciblage.ENNEMI:
			return "Ennemi"
		Sort.Ciblage.ALLIE:
			return "Allié"
		Sort.Ciblage.LANCEUR:
			return "Lanceur"
		Sort.Ciblage.ALLIE_AUTRE:
			return "Autre allié"

	return ""


func couleur_effet(infos: Dictionary) -> Color:
	var type_effet: String = infos.get(
		"type", "neutre"
	)

	match type_effet:
		"pa":
			return COULEUR_PA

		"pm":
			return COULEUR_PM

		"soin":
			return COULEUR_SOIN

		"bouclier":
			return COULEURS[4]

		"degats", "etat", "poison":
			var index: int = infos.get("couleur", 0)

			return COULEURS[
				clampi(index, 0, 4)
			]

	return TEXTE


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


func ajouter_texte(
	parent: Control,
	texte: String,
	couleur: Color = TEXTE,
	taille: int = 14
) -> Label:
	var label := Label.new()

	label.text = texte

	label.add_theme_font_size_override(
		"font_size", taille
	)

	label.add_theme_color_override(
		"font_color", couleur
	)

	parent.add_child(label)

	return label


func ajouter_info(
	parent: Control,
	texte: String,
	couleur: Color = SECONDAIRE
) -> void:
	var label := ajouter_texte(
		parent, texte, couleur, 12
	)

	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func ajouter_separateur(parent: Control) -> void:
	var separateur := HSeparator.new()

	var style := StyleBoxLine.new()
	style.color = CUIVRE.darkened(0.3)
	style.thickness = 1

	separateur.add_theme_stylebox_override(
		"separator", style
	)

	parent.add_child(separateur)


func ignorer_souris(noeud: Node) -> void:
	var controle := noeud as Control

	if controle != null:
		controle.mouse_filter = Control.MOUSE_FILTER_IGNORE

	for enfant in noeud.get_children():
		ignorer_souris(enfant)


func intervalle_soin(minimum: int, maximum: int) -> String:
	if minimum == maximum:
		return "+%d" % minimum
	return "+%d à %d" % [minimum, maximum]
