extends RefCounted

const TETES := {
	"farba": preload("res://ui/portraits/farba.png"),
	"flambeur": preload("res://ui/portraits/flambeur.png"),
	"lieur": preload("res://ui/portraits/lieur.png"),
	"lumpen": preload("res://ui/portraits/lumpen.png"),
	"siphon": preload("res://ui/portraits/siphon.png"),
	"zoeth": preload("res://ui/portraits/zoeth.png")
}

static func pour(id: String, secours: Texture2D = null) -> Texture2D:
	return TETES.get(id, secours)
