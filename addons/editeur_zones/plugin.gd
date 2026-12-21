@tool
extends EditorPlugin

const INSPECTEUR := preload(
	"res://addons/editeur_zones/inspecteur_zone.gd"
)

var inspecteur: EditorInspectorPlugin


func _enter_tree() -> void:
	inspecteur = INSPECTEUR.new(get_undo_redo())

	add_inspector_plugin(inspecteur)


func _exit_tree() -> void:
	if inspecteur != null:
		remove_inspector_plugin(inspecteur)
		inspecteur = null
