extends "res://personnages/syro/vfx/glace/glace.gd"
## Attaques des trois créatures de Syro, avec la même glace 3D que ses sorts.
## Purement visuel : dégâts, portée et bouclier viennent des fiches .tres.

## Le sillage de glace.gd suit la pelle ; ici il suit le poing ou le nez.
const ARMES := {"morsure_decongele": "FX_Poing", "charge_bonhomme": "FX_Nez"}


func _os_repere(nom: String) -> Transform3D:
	return super(ARMES.get(cle, nom) if nom == "Pelle" else nom)


## Le froid est aspiré vers un os de la créature pendant qu'elle arme son coup.
func _froid(os: String, debut: float, fin: float, n: int, force := 1.0) -> void:
	var i := _lueur(la, HALO, debut, fin - debut + 0.06, Vector2(0.5, 1.5) * force, Vector3.ZERO, "foyer")
	var j := _lueur(la, ETOILE, lerpf(debut, fin, 0.45), (fin - debut) * 0.6, Vector2(0.4, 1.7) * force, Vector3.ZERO, "foyer")
	suivis.append(func():
		if temps <= fin + 0.1:
			var p := _os(os) + camera.global_basis.z * 0.3
			for k in [i, j]:
				lots.foyer.noeud.multimesh.set_instance_transform(k, Transform3D(Basis(), p)))
	for k in n:
		var g := k * TAU / n + hasard.randf() * 0.4
		var d := Vector3(cos(g), 0, sin(g))
		_lueur(la + d * 1.4 + Vector3.UP * hasard.randf_range(0.3, 1.8), FLOCON, debut + hasard.randf() * (fin - debut) * 0.5, 0.40,
			Vector2(0.26, 0.10), -d * 2.9 + Vector3.UP * 0.5)


## Décongelé : le poing de glace se charge, fend l'air et fait éclater le sol derrière la cible.
func _morsure_decongele() -> void:
	_froid("FX_Poing", im(fiche.charge), depart, 16, 1.15)
	_brume(la, 6, 0.5, im(fiche.charge), 0.7, Vector2(0.4, 1.0), Vector3.UP * 0.15, 0.5)
	_armer_sillage(im(19), im(27))
	var coup := ici - dir * 0.28 + Vector3.UP * 0.95
	_lueur(coup, ETOILE, impact - 0.02, 0.36, Vector2(2.0, 5.2))
	_lueur(coup, HALO, impact - 0.02, 0.50, Vector2(1.4, 3.6))
	_sol(ici + dir * 0.25, Vector2(4.2, 4.2), 2, impact - 0.01, impact + duree, {"rayon": 1.55, "vitesse": 11.0})
	_choc(ici, impact, 2.0, 1.25, 1.05)
	_gerbe(coup, 30, 4.4, 2.6, impact, 0.30, 0.95, 0.35)
	# Les pics jaillissent dans le sens du coup, en éventail derrière la cible.
	var cote := dir.cross(Vector3.UP)
	for i in 9:
		var g := lerpf(-1.15, 1.15, i / 8.0)
		var v := dir * cos(g) + cote * sin(g)
		var h := lerpf(1.75, 0.85, absf(g) / 1.15) * hasard.randf_range(0.85, 1.15) * (0.62 if v.dot(vers_oeil) > 0.35 else 1.0)
		_cristal(ici + v * hasard.randf_range(0.42, 0.56), Vector3.UP + v * hasard.randf_range(0.65, 0.95), h, h * 0.11 + 0.05,
			impact + 0.02 * absf(i - 4), impact + 0.72 + hasard.randf() * 0.15, {"lueur": 0.4})
	_bouquet(ici, 7, Vector2(0.62, 0.85), Vector2(0.30, 0.60), impact + 0.05, impact + 0.80, 0.9)
	_flocons(ici + Vector3.UP * 0.5, 28, 1.4, 1.8, impact + 0.05, 0.95, Vector2(0.30, 0.16), Vector3.DOWN * 0.6, 0.4)


## Bonhomme : il dévale en soulevant la neige, tape du nez, et tout explose en boule de neige.
func _charge_bonhomme() -> void:
	_brume(la - dir * 0.15 + Vector3.UP * 0.12, 6, 0.3, im(fiche.charge), 0.6, Vector2(0.35, 0.85), -dir * 0.9 + Vector3.UP * 0.4, 0.3, true)
	_armer_sillage(im(13), im(24))
	# La neige gicle de chaque côté de la glissade.
	var cote := dir.cross(Vector3.UP)
	for i in 7:
		var s := i / 6.0
		var quand := lerpf(depart, impact, s)
		for c in [-1.0, 1.0]:
			_brume(la + dir * s * 0.55 + cote * c * 0.18 + Vector3.UP * 0.10, 2, 0.08, quand, 0.55, Vector2(0.25, 0.75), cote * c * 1.5 + Vector3.UP * 0.9 - dir * 0.5, 0.2, true, 0.03)
			_gerbe(la + dir * s * 0.55 + cote * c * 0.15, 2, 1.3, 2.0, quand, 0.10, 0.5)
	_sol(la.lerp(ici, 0.5), Vector2(maxf(la.distance_to(ici), 1.0), 0.9), 4, depart, impact + 0.9, {"vitesse": 4.5})
	var coup := ici - dir * 0.20 + Vector3.UP * 0.72
	_lueur(coup, ETOILE, impact - 0.02, 0.32, Vector2(1.5, 4.0))
	_brume(coup, 12, 0.18, impact, 0.75, Vector2(0.45, 1.25), dir * 1.3 + Vector3.UP * 0.7, 1.6, true, 0.04)
	_gerbe(coup, 20, 3.0, 2.8, impact, 0.17, 0.8, 0.2)
	_choc(ici, impact, 1.5, 0.75, 0.6)
	_sol(ici, Vector2(2.8, 2.8), 0, impact, impact + duree, {"rayon": 1.0, "vitesse": 7.0})
	_bouquet(ici, 6, Vector2(0.40, 0.58), Vector2(0.35, 0.75), impact + 0.02, impact + 0.62, 0.85)
	_flocons(ici + Vector3.UP * 0.6, 26, 1.2, 1.6, impact + 0.04, 0.85, Vector2(0.30, 0.16), Vector3.DOWN * 0.8, 0.3)


## Grelottant : l'onde part de ses pieds et fait le tour exact du losange de rayon 3.
func _pulsation_grelottant() -> void:
	_froid("FX_Bouclier", im(fiche.charge), depart, 18, 0.9)
	const PORTEE := 3
	const RETARD := 0.085 # secondes par case
	_lueur(ici + Vector3.UP * 1.0, ETOILE, impact - 0.02, 0.38, Vector2(1.5, 4.6))
	_sol(ici, Vector2(8.0, 8.0), 0, impact, impact + duree, {"rayon": 3.2, "vitesse": 11.5})
	_voile(ici, 1, impact, impact + 0.50, 0.3, 3.4, 0.85)
	_voile(ici, 1, impact + 0.10, impact + 0.58, 0.2, 2.5, 0.55)
	_voile(ici, 2, impact - 0.03, impact + 0.45, 0.55, 0.35, 3.0)
	_gerbe(ici + Vector3.UP * 0.9, 20, 3.6, 2.6, impact, 0.17, 0.8, 0.3)
	_brume(ici + Vector3.UP * 0.15, 14, 0.4, impact, 0.85, Vector2(0.5, 1.3), Vector3.UP * 0.25, 3.4)
	for x in range(-PORTEE, PORTEE + 1):
		for z in range(-PORTEE, PORTEE + 1):
			var loin := absi(x) + absi(z)
			if loin == 0 or loin > PORTEE:
				continue
			var v := Vector3(x, 0, z)
			var quand := impact + RETARD * loin
			var bord := loin == PORTEE
			# Bas et brefs : les cases et les personnages restent lisibles.
			_bouquet(ici + v, 4 if bord else 2, Vector2(0.14, 0.34), Vector2(0.42, 0.78) if bord else Vector2(0.22, 0.42), quand, quand + 0.34, 0.45, {"casse": bord, "lueur": 0.35})
			if bord:
				_brume(ici + v + Vector3.UP * 0.1, 1, 0.15, quand, 0.6, Vector2(0.35, 0.9), v.normalized() * 0.5 + Vector3.UP * 0.4)
	_flocons(ici + Vector3.UP * 0.3, 44, 3.0, 1.2, impact + 0.12, 0.9, Vector2(0.28, 0.16), Vector3.UP * 0.5, 0.4)
	eclairs.append([impact, 2.8, ici])


## Grelottant : des plaques de givre sortent du sol et se referment sur lui comme une coquille.
func _carapace_grelottant() -> void:
	_froid("FX_Bouclier", im(fiche.charge), impact, 14, 0.8)
	var ouvre := impact + duree - 0.55
	_sol(ici, Vector2(3.0, 3.0), 0, depart, impact + duree, {"rayon": 1.15, "vitesse": 5.0})
	_brume(ici + Vector3.UP * 0.1, 9, 0.6, depart, 0.95, Vector2(0.4, 1.0), Vector3.UP * 0.35, 0.6)
	var lot := _lot("coquille", "cristal", "cristal", {"opacite": 0.62, "reflet": 2.0})
	for i in 14:
		var haut := i >= 8
		var n := 6.0 if haut else 8.0
		var g := i * TAU / n + (0.4 if haut else 0.0)
		var v := Vector3(cos(g), 0, sin(g))
		var h := (1.05 if haut else 1.25) * (0.80 if v.dot(vers_oeil) > 0.3 else 1.0)
		var j := _ajouter(lot, Transform3D(), Color(0.8, 0.0, 0.05, 0.6), Color(depart + 0.018 * i, 0.15, ouvre + 0.02 * i, hasard.randf()))
		suivis.append(func():
			var ferme := smoothstep(depart + 0.05, impact + 0.06, temps)
			var penche := lerpf(0.95, -0.62 if haut else -0.14, ferme) + 0.012 * sin(temps * 40.0 + i) * ferme
			var y := (Vector3.UP * cos(penche) + v * sin(penche)) * h
			var f := v * cos(penche) - Vector3.UP * sin(penche)
			var pied := ici + v * lerpf(0.95, 0.66, ferme) + Vector3.UP * (0.78 * ferme if haut else 0.0)
			lot.noeud.multimesh.set_instance_transform(j, Transform3D(Basis(y.normalized().cross(f) * 0.34, y, f * 0.08), pied)))
		_gerbe(ici + v * 0.7 + Vector3.UP * (1.1 if haut else 0.5), 3, 1.2, 1.5, ouvre + 0.02 * i, 0.15, 0.7, 0.2)
	_lueur(ici + Vector3.UP * 0.9, ETOILE, impact, 0.36, Vector2(1.2, 3.6))
	_lueur(ici + Vector3.UP * 0.8, HALO, impact, ouvre - impact, Vector2(1.2, 2.6))
	_voile(ici, 2, impact, ouvre + 0.1, 0.80, 0.62, 2.4)
	_choc(ici, impact, 1.25, 0.55, 0.45)
	_flocons(ici, 30, 0.95, 1.8, impact, 1.0, Vector2(0.28, 0.16), Vector3.UP * 0.5, 0.6)
	eclairs.append([impact, 1.8, ici])
