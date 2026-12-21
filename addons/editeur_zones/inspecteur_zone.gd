@tool
extends EditorInspectorPlugin

const EDITEUR := preload(
	"res://addons/editeur_zones/editeur_zone.gd"
)

var annulation: EditorUndoRedoManager


func _init(p_annulation: EditorUndoRedoManager):
	annulation = p_annulation


func _can_handle(object: Object) -> bool:
	return object is ZoneEffet


func _parse_begin(object: Object) -> void:
	var zone := object as ZoneEffet

	var editeur := EDITEUR.new(zone, annulation)

	add_custom_control(editeur)
