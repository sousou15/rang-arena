class_name Caracteristiques
extends Resource

enum Type {
	VITALITE,
	CONCENTRATION,
	PORTEE,
	BONUS_PA,
	BONUS_PM,
	EMPRISE,
	ROUGE,
	BLEU,
	JAUNE,
	VERT,
	MAUVE,
	INTENSITE,
	DENSITE_ROUGE,
	DENSITE_BLEU,
	DENSITE_JAUNE,
	DENSITE_VERT,
	DENSITE_MAUVE,
	CRITIQUE,
	AMPLIFICATION,
	DENSITE_GENERALE,
	ENTRAVE,
	TENACITE
}

const PROPRIETES := [
	&"vitalite",
	&"concentration",
	&"portee",
	&"bonus_pa",
	&"bonus_pm",
	&"emprise",
	&"rouge",
	&"bleu",
	&"jaune",
	&"vert",
	&"mauve",
	&"intensite",
	&"densite_rouge",
	&"densite_bleu",
	&"densite_jaune",
	&"densite_vert",
	&"densite_mauve",
	&"critique",
	&"amplification",
	&"densite_generale",
	&"entrave",
	&"tenacite"
]

const LIBELLES := [
	"Vitalité",
	"Concentration",
	"Portée",
	"PA max",
	"PM max",
	"Emprise",
	"Puissance rouge",
	"Puissance bleue",
	"Puissance jaune",
	"Puissance verte",
	"Puissance mauve",
	"Intensité",
	"Densité rouge",
	"Densité bleue",
	"Densité jaune",
	"Densité verte",
	"Densité mauve",
	"Critique",
	"Amplification critique",
	"Densité générale",
	"Entrave",
	"Ténacité"
]

@export_group("Caractéristiques secondaires")
@export var vitalite := 0
@export var concentration := 0
@export var portee := 0
@export var bonus_pa := 0
@export var bonus_pm := 0
@export_range(0, 10, 1, "or_greater") var emprise := 1

@export_group("Entraves")
@export var entrave := 0
@export var tenacite := 0

@export_group("Couleurs")
@export var rouge := 0
@export var bleu := 0
@export var jaune := 0
@export var vert := 0
@export var mauve := 0

@export_group("Puissance générale")
@export var intensite := 0

@export_group("Densités")
@export var densite_generale := 0
@export var densite_rouge := 0
@export var densite_bleu := 0
@export var densite_jaune := 0
@export var densite_vert := 0
@export var densite_mauve := 0

@export_group("Critiques")
@export_range(0, 100) var critique := 5
@export var amplification := 50


func puissance(_couleur: int) -> int:
	return 0


func densite(_couleur: int) -> int:
	return densite_generale


func valeur(type: Type) -> int:
	var propriete: StringName = PROPRIETES[type]
	return int(get(propriete))


func modifier(type: Type, variation: int) -> void:
	var propriete: StringName = PROPRIETES[type]
	set(propriete, valeur(type) + variation)


static func nom_caracteristique(type: Type) -> String:
	return LIBELLES[type]
