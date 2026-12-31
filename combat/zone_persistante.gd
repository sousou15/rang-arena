class_name ZonePersistante
extends RefCounted

enum Type {
	PIEGE,
	GLYPHE
}

enum Visibilite {
	AUTOMATIQUE,
	TOUS,
	ALLIES
}

enum Declencheur {
	ENTREE = 1,
	SORTIE = 2,
	DEBUT_TOUR = 4,
	FIN_TOUR = 8,
	SORT_RECU = 16
}

enum Cibles {
	DECLENCHEUR,
	ZONE_ENTIERE
}

var nom := ""
var type: Type = Type.PIEGE
var visibilite: Visibilite = Visibilite.AUTOMATIQUE

var lanceur: Entite
var cellules: Array[Vector2i] = []

var round_expiration := 0

var declencheurs: int = Declencheur.ENTREE

var cibles: Cibles = Cibles.ZONE_ENTIERE

var filtre: Effet.Filtre = Effet.Filtre.ENNEMIS

var effets: Array[Effet] = []

var en_declenchement := false

## Identité et affichage (Kinnik) : numéro propre au combat, case centrale,
## rayon, couleur et motif du tracé (0 contour simple, 1 spirale, 2 ondes,
## 3 soleil, 4 piège).
var id := 0
var centre := Vector2i(-1, -1)
var rayon := 0
var couleur := Color(0, 0, 0, 0)
var motif := 0
## Expiration au début du Nième tour suivant du lanceur (0 : par manche,
## via round_expiration). Compteur Entite.tours_commences du lanceur.
var expire_lanceur := 0
## Serveur seulement : entité → tour de l'entité où ce glyphe lui a déjà
## retiré des PM (pas de cumul dans un même tour du touché).
var retraits_pm := {}


func visible_pour(equipe: int) -> bool:
	match visibilite:
		Visibilite.TOUS:
			return true

		Visibilite.ALLIES:
			return equipe == lanceur.equipe

		Visibilite.AUTOMATIQUE:
			return (
				type == Type.GLYPHE
				or equipe == lanceur.equipe
			)

	return false


func reagit_a(declencheur: int) -> bool:
	return (declencheurs & declencheur) != 0


func concerne(entite: Entite) -> bool:
	match filtre:
		Effet.Filtre.ENNEMIS:
			return entite.equipe != lanceur.equipe

		Effet.Filtre.ALLIES:
			return entite.equipe == lanceur.equipe

	return true


func nom_type() -> String:
	return "Piège" if type == Type.PIEGE else "Glyphe"
