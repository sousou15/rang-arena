class_name CatalogueArena
extends RefCounted
const CLASSES := ["flambeur","lieur","siphon","lumpen","farba"]
const COMMUNS := ["rondache","pas","souffle","bandage","tir","vigilance"]
const ROLES := ["Dégâts · Mobilité · Placement","Soins · Distance","Tank · Vol de vie · Placement","Poison · Distance","Entrave · Distance"]
const CARTE = preload("res://donnees/grand_theatre.tres")
static func classe(id: String) -> ClassePersonnage:
	if id not in CLASSES:
		return null
	var c: ClassePersonnage = load("res://donnees/classes/%s.tres" % id)
	if c.portrait == null:
		c.portrait = portrait(id)
	return c
static func sort_id(id: String) -> Sort:
	if id not in COMMUNS:
		return null
	return load("res://donnees/sorts/%s.tres" % id)
static func sorts(id: String, communs: Array) -> Array[Sort]:
	var liste: Array[Sort] = []
	var c := classe(id)
	if c == null or communs.size() != 4:
		return liste
	liste.assign(c.sorts)
	var vus := {}
	for cle in communs:
		if cle not in COMMUNS or vus.has(cle):
			return []
		vus[cle] = true
		liste.append(sort_id(cle))
	return liste
static func fiche_valide(f: Dictionary) -> bool:
	return f.get("teinte",Color.WHITE) is Color and f.get("nom") is String and f.nom.strip_edges().length() in range(1,25) and f.get("classe") is String and f.get("communs") is Array and sorts(f.classe,f.communs).size() == 10

static func portrait(id: String) -> Texture2D:
	var texture: Texture2D = preload("res://assets/classes.png")
	var index := CLASSES.find(id)
	if index < 0:
		return null
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	var limites := [0,450,840,1332,1720,2172]
	atlas.region = Rect2(limites[index],0,limites[index+1]-limites[index],texture.get_height())
	return atlas
