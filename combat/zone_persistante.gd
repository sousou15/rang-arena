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
