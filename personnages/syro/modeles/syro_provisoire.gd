extends "res://personnages/syro/modeles/modele_procedural.gd"
## Syro provisoire (« Le Fossoyeur des Neiges ») en géométrie Godot, d'après
## referencias/00_Original.png et 01_Vistas.png : carrure large, bras nus
## gris bleuté, oreilles en feuille, cheveux blancs terminés en glace, col de
## fourrure sombre, frac à basques, détails cuivre, pelle à œil détachable.
## Pas de queue ni de museau. Environ 1,9 m, origine aux semelles.
##
## Couleurs : couleur_1 frac, couleur_2 pantalon, couleur_3 bottes,
## couleur_4 cuivre, couleur_5 fourrure. Peau, cheveux et glace : jamais.
##
## Clips (noms de ClassePersonnage) : idle_classe (appuyé sur la pelle),
## idle_combat, run, hit, cast_one_hand, death, victory.

const PEAU := Color("8c9dab")
const PEAU_SOMBRE := Color("6f8090")
const CHEVEUX := Color("eef3f6")
const CHEMISE := Color("e6dac4")
const FRAC := Color("3b2532")
const PANTALON := Color("3a2b2f")
const BOTTES := Color("5b3a28")
const CUIVRE := Color("b8733f")
const FOURRURE := Color("2f2535")
const ROUILLE := Color("7b4c33")


func construire() -> void:
	var corps := pivot(self, "Corps", Vector3.ZERO)
	var frac := materiau(FRAC, "couleur_1")
	var pantalon := materiau(PANTALON, "couleur_2")
	var bottes := materiau(BOTTES, "couleur_3")
	var cuivre := materiau(CUIVRE, "couleur_4")
	var fourrure := materiau(FOURRURE, "couleur_5")
	var peau := materiau(PEAU)
	var chemise := materiau(CHEMISE)

	# Jambes : pantalon ample et bottes à revers, boucles cuivre.
	for cote in [-1.0, 1.0]:
		var jambe := pivot(corps, "JambeG" if cote < 0 else "JambeD", Vector3(0.14 * cote, 0.9, 0.0))
		piece(jambe, capsule(0.13, 0.62), Vector3(0, -0.3, 0), pantalon)
		piece(jambe, cylindre(0.13, 0.12, 0.26), Vector3(0, -0.62, 0.01), bottes)
		piece(jambe, boite(Vector3(0.23, 0.13, 0.36)), Vector3(0, -0.83, 0.05), bottes)
		piece(jambe, cylindre(0.135, 0.135, 0.04), Vector3(0, -0.56, 0.01), cuivre)

	# Buste : chemise, frac ouvert, basques, ceinture.
	var buste := pivot(corps, "Buste", Vector3(0, 0.92, 0))
	piece(buste, boite(Vector3(0.44, 0.52, 0.24)), Vector3(0, 0.3, 0), chemise)
	for cote in [-1.0, 1.0]:
		piece(buste, boite(Vector3(0.2, 0.56, 0.28)), Vector3(0.16 * cote, 0.3, -0.005), frac, Vector3(0, 0, -4 * cote))
		piece(buste, boite(Vector3(0.025, 0.5, 0.02)), Vector3(0.065 * cote, 0.3, 0.14), cuivre)
		# Basques du frac.
		piece(buste, boite(Vector3(0.2, 0.58, 0.04)), Vector3(0.13 * cote, -0.22, -0.12), frac, Vector3(12, 0, 6 * cote))
		piece(buste, boite(Vector3(0.2, 0.03, 0.045)), Vector3(0.13 * cote, -0.5, -0.18), cuivre, Vector3(12, 0, 6 * cote))
	for y in [0.42, 0.3]:
		piece(buste, boite(Vector3(0.13, 0.025, 0.02)), Vector3(0, y, 0.15), cuivre)
	piece(buste, boite(Vector3(0.47, 0.07, 0.27)), Vector3(0, 0.05, 0), materiau(BOTTES.darkened(0.2)))
	piece(buste, boite(Vector3(0.08, 0.06, 0.02)), Vector3(0, 0.05, 0.14), cuivre)
	# Médaillon et clé à la ceinture.
	piece(buste, cylindre(0.035, 0.035, 0.015), Vector3(-0.1, -0.03, 0.15), cuivre, Vector3(90, 0, 0))
	piece(buste, boite(Vector3(0.02, 0.1, 0.01)), Vector3(0.12, -0.04, 0.15), cuivre)

	# Col de fourrure et éclats de glace aux épaules.
	for i in 9:
		var a := -PI * 0.9 + i * PI * 1.8 / 8.0
		piece(buste, sphere(0.1), Vector3(sin(a) * 0.25, 0.6, cos(a) * 0.15 - 0.02), fourrure)
	for cote in [-1.0, 1.0]:
		piece(buste, sphere(0.12), Vector3(0.27 * cote, 0.58, -0.02), fourrure)
		eclat(buste, Vector3(0.33 * cote, 0.66, -0.04), 0.22, Vector3(0, 0, -55 * cote))
		eclat(buste, Vector3(0.3 * cote, 0.7, -0.1), 0.18, Vector3(-20, 0, -35 * cote))

	# Tête : oreilles en feuille, cheveux blancs en pointes de glace, anneau à
	# l'oreille droite, deux agrafes au coin droit de la bouche.
	var tete := pivot(buste, "Tete", Vector3(0, 0.78, 0.0))
	piece(tete, capsule(0.055, 0.14), Vector3(0, -0.08, 0), materiau(PEAU_SOMBRE))
	piece(tete, sphere(0.15, 0.32), Vector3(0, 0.08, 0.01), peau)
	piece(tete, boite(Vector3(0.18, 0.08, 0.14)), Vector3(0, -0.01, 0.06), peau)
	for cote in [-1.0, 1.0]:
		piece(tete, cylindre(0.0, 0.05, 0.26, 4), Vector3(0.2 * cote, 0.09, 0), peau, Vector3(0, 0, 80 * cote), Vector3(1, 1, 0.35))
		piece(tete, sphere(0.018), Vector3(0.055 * cote, 0.1, 0.14), materiau(Color("1f1a22")))
	piece(tete, tore(0.018, 0.028), Vector3(0.16, 0.02, 0.0), cuivre, Vector3(0, 0, 90))
	for k in 2:
		piece(tete, boite(Vector3(0.012, 0.03, 0.008)), Vector3(0.055 + 0.018 * k, -0.02, 0.13), cuivre)
	var cheveux := materiau(CHEVEUX)
	for i in 7:
		var a := i * TAU / 7.0
		piece(tete, sphere(0.075), Vector3(sin(a) * 0.09, 0.2 + 0.02 * (i % 2), cos(a) * 0.07 - 0.03), cheveux)
	for i in 5:
		eclat(tete, Vector3(-0.12 + i * 0.06, 0.3, -0.04), 0.2, Vector3(-25, 0, (i - 2) * 22.0))

	# Bras nus, gris bleuté, éclats de glace sur les avant-bras.
	for cote in [-1.0, 1.0]:
		var bras := pivot(buste, "BrasG" if cote < 0 else "BrasD", Vector3(0.33 * cote, 0.52, 0))
		piece(bras, capsule(0.085, 0.4), Vector3(0.02 * cote, -0.18, 0), peau)
		var avant := pivot(bras, "AvantBras", Vector3(0.02 * cote, -0.38, 0))
		piece(avant, capsule(0.075, 0.36), Vector3(0, -0.16, 0), peau)
		piece(avant, sphere(0.075), Vector3(0, -0.36, 0.01), peau)
		piece(avant, sphere(0.09), Vector3(0, -0.04, 0), fourrure)
		eclat(avant, Vector3(0.07 * cote, -0.12, -0.02), 0.2, Vector3(0, 0, -70 * cote))
		eclat(avant, Vector3(0.07 * cote, -0.2, 0.02), 0.16, Vector3(10, 0, -75 * cote))
		if cote > 0:
			repere(avant, "FX_Main", Vector3(0, -0.38, 0.05))
			_pelle(avant, cuivre)
		else:
			repere(avant, "FX_MainG", Vector3(0, -0.38, 0.05))
	repere(buste, "FX_Poitrine", Vector3(0, 0.36, 0.16))
	repere(buste, "FX_Dos", Vector3(0, 0.45, -0.3))


## Pelle détachable : manche torsadé, poignée en cœur, lame rouillée à œil.
func _pelle(main: Node3D, cuivre: StandardMaterial3D) -> void:
	var pelle := pivot(main, "Pelle", Vector3(0, -0.38, 0.04))
	var bois := materiau(Color("6e4a34"))
	piece(pelle, cylindre(0.022, 0.022, 1.05), Vector3(0, -0.2, 0), bois)
	piece(pelle, tore(0.03, 0.05), Vector3(0, 0.36, 0), cuivre, Vector3(90, 0, 0))
	var lame := piece(pelle, boite(Vector3(0.22, 0.27, 0.018)), Vector3(0, -0.83, 0), materiau(ROUILLE))
	lame.name = "Lame"
	piece(pelle, cylindre(0.0, 0.11, 0.1, 3), Vector3(0, -1.01, 0), materiau(ROUILLE), Vector3(180, 0, 0), Vector3(1, 1, 0.16))
	piece(pelle, tore(0.03, 0.045), Vector3(0, -0.82, 0.012), cuivre, Vector3(90, 0, 0), Vector3(1.4, 1, 0.8))
	piece(pelle, sphere(0.018), Vector3(0, -0.82, 0.014), cuivre)
	repere(pelle, "FX_Pelle", Vector3(0, -0.85, 0.02))
	# Pose de repos = garde de combat : la lame ne traverse jamais le sol.
	pelle.rotation_degrees = Vector3(70, 0, 35)


func animer() -> void:
	# Repos du menu : appuyé sur la pelle plantée au sol.
	var a := clip("idle_classe", 2.6)
	rotation_piste(a, "Corps/Buste", [[0.0, Vector3(0, 0, 2)], [1.3, Vector3(-2, 0, 3)], [2.6, Vector3(0, 0, 2)]])
	rotation_piste(a, "Corps/Buste/Tete", [[0.0, Vector3(0, -8, 0)], [1.3, Vector3(3, -6, 0)], [2.6, Vector3(0, -8, 0)]])
	rotation_piste(a, "Corps/Buste/BrasD", [[0.0, Vector3(-18, 0, 12)], [2.6, Vector3(-18, 0, 12)]])
	rotation_piste(a, "Corps/Buste/BrasD/AvantBras", [[0.0, Vector3(-35, 0, 0)], [2.6, Vector3(-35, 0, 0)]])
	rotation_piste(a, "Corps/Buste/BrasD/AvantBras/Pelle", [[0.0, Vector3(50, 0, -8)], [2.6, Vector3(50, 0, -8)]])
	rotation_piste(a, "Corps/Buste/BrasG", [[0.0, Vector3(0, 0, -25)], [2.6, Vector3(0, 0, -25)]])
	rotation_piste(a, "Corps/Buste/BrasG/AvantBras", [[0.0, Vector3(-60, 0, 20)], [2.6, Vector3(-60, 0, 20)]])

	# Repos de combat : pelle en travers, prêt.
	a = clip("idle_combat", 1.8)
	position_piste(a, "Corps", [[0.0, Vector3.ZERO], [0.9, Vector3(0, -0.02, 0)], [1.8, Vector3.ZERO]])
	rotation_piste(a, "Corps/Buste", [[0.0, Vector3(6, 0, 0)], [0.9, Vector3(8, 0, 0)], [1.8, Vector3(6, 0, 0)]])
	rotation_piste(a, "Corps/Buste/BrasD", [[0.0, Vector3(-40, 0, 14)], [1.8, Vector3(-40, 0, 14)]])
	rotation_piste(a, "Corps/Buste/BrasD/AvantBras", [[0.0, Vector3(-45, 0, 0)], [1.8, Vector3(-45, 0, 0)]])
	rotation_piste(a, "Corps/Buste/BrasD/AvantBras/Pelle", [[0.0, Vector3(70, 0, 35)], [1.8, Vector3(70, 0, 35)]])
	rotation_piste(a, "Corps/Buste/BrasG", [[0.0, Vector3(-20, 0, -12)], [0.9, Vector3(-24, 0, -12)], [1.8, Vector3(-20, 0, -12)]])
	rotation_piste(a, "Corps/Buste/BrasG/AvantBras", [[0.0, Vector3(-40, 0, 0)], [1.8, Vector3(-40, 0, 0)]])

	# Marche.
	a = clip("run", 0.8)
	position_piste(a, "Corps", [[0.0, Vector3.ZERO], [0.2, Vector3(0, 0.04, 0)], [0.4, Vector3.ZERO], [0.6, Vector3(0, 0.04, 0)], [0.8, Vector3.ZERO]])
	rotation_piste(a, "Corps/JambeG", [[0.0, Vector3(30, 0, 0)], [0.4, Vector3(-30, 0, 0)], [0.8, Vector3(30, 0, 0)]])
	rotation_piste(a, "Corps/JambeD", [[0.0, Vector3(-30, 0, 0)], [0.4, Vector3(30, 0, 0)], [0.8, Vector3(-30, 0, 0)]])
	rotation_piste(a, "Corps/Buste", [[0.0, Vector3(10, 0, 0)], [0.8, Vector3(10, 0, 0)]])
	rotation_piste(a, "Corps/Buste/BrasG", [[0.0, Vector3(-30, 0, -8)], [0.4, Vector3(25, 0, -8)], [0.8, Vector3(-30, 0, -8)]])
	rotation_piste(a, "Corps/Buste/BrasD", [[0.0, Vector3(-30, 0, 12)], [0.8, Vector3(-30, 0, 12)]])
	rotation_piste(a, "Corps/Buste/BrasD/AvantBras/Pelle", [[0.0, Vector3(70, 0, 35)], [0.8, Vector3(70, 0, 35)]])

	# Coup reçu.
	a = clip("hit", 0.45, false)
	rotation_piste(a, "Corps/Buste", [[0.0, Vector3(6, 0, 0)], [0.1, Vector3(-16, 0, 4)], [0.45, Vector3(6, 0, 0)]])
	rotation_piste(a, "Corps/Buste/Tete", [[0.0, Vector3.ZERO], [0.1, Vector3(-12, 0, 0)], [0.45, Vector3.ZERO]])

	# Lancer : main gauche vers l'avant, la pelle reste dans la droite.
	a = clip("cast_one_hand", 0.7, false)
	rotation_piste(a, "Corps/Buste", [[0.0, Vector3(6, 0, 0)], [0.3, Vector3(10, 12, 0)], [0.7, Vector3(6, 0, 0)]])
	rotation_piste(a, "Corps/Buste/BrasG", [[0.0, Vector3(-20, 0, -12)], [0.3, Vector3(-95, 0, -5)], [0.7, Vector3(-20, 0, -12)]])
	rotation_piste(a, "Corps/Buste/BrasG/AvantBras", [[0.0, Vector3(-40, 0, 0)], [0.3, Vector3(-5, 0, 0)], [0.7, Vector3(-40, 0, 0)]])
	rotation_piste(a, "Corps/Buste/BrasD/AvantBras/Pelle", [[0.0, Vector3(70, 0, 35)], [0.7, Vector3(70, 0, 35)]])

	# Chute.
	a = clip("death", 1.1, false)
	rotation_piste(a, "Corps", [[0.0, Vector3.ZERO], [0.35, Vector3(-15, 0, 0)], [1.1, Vector3(-88, 0, 0)]])
	position_piste(a, "Corps", [[0.0, Vector3.ZERO], [1.1, Vector3(0, 0.12, -0.2)]])

	# Victoire : pelle levée.
	a = clip("victory", 1.4)
	position_piste(a, "Corps", [[0.0, Vector3.ZERO], [0.35, Vector3(0, 0.1, 0)], [0.7, Vector3.ZERO], [1.4, Vector3.ZERO]])
	rotation_piste(a, "Corps/Buste/BrasD", [[0.0, Vector3(-150, 0, 10)], [1.4, Vector3(-150, 0, 10)]])
	rotation_piste(a, "Corps/Buste/BrasD/AvantBras", [[0.0, Vector3(-10, 0, 0)], [1.4, Vector3(-10, 0, 0)]])
	rotation_piste(a, "Corps/Buste/BrasD/AvantBras/Pelle", [[0.0, Vector3(0, 0, 0)], [1.4, Vector3(0, 0, 0)]])
	rotation_piste(a, "Corps/Buste/BrasG", [[0.0, Vector3(-10, 0, -35)], [1.4, Vector3(-10, 0, -35)]])
