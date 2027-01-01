extends "res://personnages/syro/modeles/modele_procedural.gd"
## Silhouettes provisoires des invocations de Syro, lisibles sur le plateau :
## Décongelé corpulent au poing énorme, Bonhomme de neige à écharpe,
## Grelottant squelettique encapuchonné qui tremble doucement.
## Clips : idle_combat, run, hit, cast_one_hand, death.

enum Forme { DECONGELE, BONHOMME, GRELOTTANT }

@export var forme := Forme.DECONGELE


func construire() -> void:
	var corps := pivot(self, "Corps", Vector3.ZERO)
	match forme:
		Forme.DECONGELE:
			_decongele(corps)
		Forme.BONHOMME:
			_bonhomme(corps)
		Forme.GRELOTTANT:
			_grelottant(corps)


func _decongele(corps: Node3D) -> void:
	var chair := materiau(Color("7f97a8"))
	var croute := glace(0.8)
	for cote in [-1.0, 1.0]:
		var jambe := pivot(corps, "JambeG" if cote < 0 else "JambeD", Vector3(0.17 * cote, 0.55, 0))
		piece(jambe, capsule(0.15, 0.58), Vector3(0, -0.27, 0), chair)
	var buste := pivot(corps, "Buste", Vector3(0, 0.6, 0))
	piece(buste, capsule(0.36, 0.86), Vector3(0, 0.36, 0), chair, Vector3.ZERO, Vector3(1, 1, 0.8))
	piece(buste, sphere(0.16), Vector3(0, 0.88, 0.06), chair)
	piece(buste, sphere(0.025), Vector3(0.06, 0.9, 0.2), materiau(Color("d7f4ff"), "", false, 1.5))
	piece(buste, sphere(0.025), Vector3(-0.06, 0.9, 0.2), materiau(Color("d7f4ff"), "", false, 1.5))
	for i in 6:
		eclat(buste, Vector3(-0.25 + i * 0.1, 0.72 - (i % 2) * 0.08, -0.22), 0.24, Vector3(-30, 0, (i - 2.5) * 14.0), 0.8)
	piece(buste, sphere(0.2, 0.2), Vector3(0, 0.55, 0.22), croute)
	# Bras gauche normal, bras droit terminé par un poing énorme.
	var bras_g := pivot(buste, "BrasG", Vector3(-0.38, 0.62, 0))
	piece(bras_g, capsule(0.1, 0.55), Vector3(-0.03, -0.25, 0), chair)
	var bras_d := pivot(buste, "BrasD", Vector3(0.4, 0.62, 0))
	piece(bras_d, capsule(0.13, 0.5), Vector3(0.04, -0.22, 0), chair)
	piece(bras_d, sphere(0.26), Vector3(0.06, -0.58, 0.04), chair)
	piece(bras_d, sphere(0.27, 0.3), Vector3(0.06, -0.55, 0.04), croute)
	repere(bras_d, "FX_Main", Vector3(0.06, -0.6, 0.2))


func _bonhomme(corps: Node3D) -> void:
	var neige := materiau(Color("f4f8fb"))
	var charbon := materiau(Color("1c1a1e"))
	var buste := pivot(corps, "Buste", Vector3(0, 0.0, 0))
	piece(buste, sphere(0.33), Vector3(0, 0.33, 0), neige)
	piece(buste, sphere(0.25), Vector3(0, 0.82, 0), neige)
	var tete := pivot(buste, "Tete", Vector3(0, 1.18, 0))
	piece(tete, sphere(0.19), Vector3.ZERO, neige)
	piece(tete, cylindre(0.0, 0.04, 0.2), Vector3(0, 0, 0.26), materiau(Color("e47a2a")), Vector3(90, 0, 0))
	for cote in [-1.0, 1.0]:
		piece(tete, sphere(0.025), Vector3(0.07 * cote, 0.06, 0.17), charbon)
	# Écharpe et boutons de charbon.
	var echarpe := materiau(Color("a33a3a"), "couleur_1")
	piece(buste, tore(0.17, 0.24), Vector3(0, 1.02, 0), echarpe, Vector3.ZERO, Vector3(1, 0.7, 1))
	piece(buste, boite(Vector3(0.09, 0.32, 0.04)), Vector3(0.12, 0.86, 0.2), echarpe, Vector3(8, 0, 6))
	for y in [0.72, 0.86]:
		piece(buste, sphere(0.03), Vector3(0, y, 0.24), charbon)
	# Bras en branches.
	for cote in [-1.0, 1.0]:
		var bras := pivot(buste, "BrasG" if cote < 0 else "BrasD", Vector3(0.22 * cote, 0.88, 0))
		piece(bras, cylindre(0.015, 0.02, 0.5), Vector3(0.22 * cote, 0.08, 0), materiau(Color("5a3c28")), Vector3(0, 0, -70 * cote))
	repere(buste, "FX_Main", Vector3(0, 0.6, 0.3))


func _grelottant(corps: Node3D) -> void:
	var os := materiau(Color("d9d4c8"))
	var capuche := materiau(Color("3a4150"), "couleur_1")
	var buste := pivot(corps, "Buste", Vector3(0, 0.0, 0))
	piece(buste, cylindre(0.12, 0.3, 1.05), Vector3(0, 0.52, 0), capuche)
	piece(buste, cylindre(0.0, 0.2, 0.36), Vector3(0, 1.25, -0.03), capuche)
	var tete := pivot(buste, "Tete", Vector3(0, 1.12, 0.04))
	piece(tete, sphere(0.13), Vector3.ZERO, os)
	for cote in [-1.0, 1.0]:
		piece(tete, sphere(0.03), Vector3(0.045 * cote, 0.01, 0.11), materiau(Color("a8e6ff"), "", false, 2.0))
	for cote in [-1.0, 1.0]:
		var bras := pivot(buste, "BrasG" if cote < 0 else "BrasD", Vector3(0.16 * cote, 0.95, 0))
		piece(bras, cylindre(0.02, 0.02, 0.55), Vector3(0.05 * cote, -0.26, 0.05), os, Vector3(-10, 0, 8 * cote))
		piece(bras, sphere(0.04), Vector3(0.09 * cote, -0.54, 0.08), os)
	for i in 4:
		eclat(buste, Vector3(-0.15 + i * 0.1, 0.05, 0.2), 0.14, Vector3(0, 0, (i - 1.5) * 20.0), 0.6)
	repere(buste, "FX_Main", Vector3(0, 0.9, 0.2))


func animer() -> void:
	var a := clip("idle_combat", 1.6 if forme != Forme.GRELOTTANT else 0.24)
	match forme:
		Forme.GRELOTTANT:
			# Tremblement doux et rapide.
			rotation_piste(a, "Corps/Buste", [[0.0, Vector3(0, 0, -1.2)], [0.12, Vector3(0, 0, 1.2)], [0.24, Vector3(0, 0, -1.2)]])
		Forme.BONHOMME:
			rotation_piste(a, "Corps/Buste/Tete", [[0.0, Vector3(0, -6, 0)], [0.8, Vector3(0, 6, 0)], [1.6, Vector3(0, -6, 0)]])
		_:
			rotation_piste(a, "Corps/Buste", [[0.0, Vector3(4, 0, 0)], [0.8, Vector3(7, 0, 0)], [1.6, Vector3(4, 0, 0)]])
	a = clip("run", 0.6)
	position_piste(a, "Corps", [[0.0, Vector3.ZERO], [0.15, Vector3(0, 0.05, 0)], [0.3, Vector3.ZERO], [0.45, Vector3(0, 0.05, 0)], [0.6, Vector3.ZERO]])
	if forme == Forme.DECONGELE:
		rotation_piste(a, "Corps/JambeG", [[0.0, Vector3(25, 0, 0)], [0.3, Vector3(-25, 0, 0)], [0.6, Vector3(25, 0, 0)]])
		rotation_piste(a, "Corps/JambeD", [[0.0, Vector3(-25, 0, 0)], [0.3, Vector3(25, 0, 0)], [0.6, Vector3(-25, 0, 0)]])
	else:
		rotation_piste(a, "Corps/Buste", [[0.0, Vector3(0, 0, -5)], [0.3, Vector3(0, 0, 5)], [0.6, Vector3(0, 0, -5)]])
	a = clip("hit", 0.4, false)
	rotation_piste(a, "Corps/Buste", [[0.0, Vector3.ZERO], [0.1, Vector3(-14, 0, 0)], [0.4, Vector3.ZERO]])
	a = clip("cast_one_hand", 0.55, false)
	rotation_piste(a, "Corps/Buste/BrasD", [[0.0, Vector3.ZERO], [0.2, Vector3(-80, 0, 0)], [0.3, Vector3(-20, 0, 0)], [0.55, Vector3.ZERO]])
	a = clip("death", 0.9, false)
	rotation_piste(a, "Corps", [[0.0, Vector3.ZERO], [0.9, Vector3(-85, 0, 0)]])
	position_piste(a, "Corps", [[0.0, Vector3.ZERO], [0.9, Vector3(0, 0.1, -0.15)]])
