class_name ClassePersonnage
extends DefinitionCombattant

@export var teinte := Color("#a72c38")

func creer_vue() -> EntiteVue:
	var vue := super.creer_vue()
	if vue != null:
		return vue
	vue = EntiteVue.new()
	vue.hauteur_manuelle = 1.65
	var corps := CapsuleMesh.new()
	corps.radius = 0.26
	corps.height = 1.04
	ajouter_piece(vue, corps, Vector3(0,0.65,0), teinte)
	var tete := SphereMesh.new()
	tete.radius = 0.30
	tete.height = 0.60
	ajouter_piece(vue, tete, Vector3(0,1.34,0), teinte.lightened(0.35))
	for x in [-0.19,0.19]:
		var botte := BoxMesh.new()
		botte.size = Vector3(0.29,0.26,0.39)
		ajouter_piece(vue, botte, Vector3(x,0.14,0.06), Color("#302237"))
	var ceinture := CylinderMesh.new()
	ceinture.top_radius = 0.27
	ceinture.bottom_radius = 0.27
	ceinture.height = 0.14
	ajouter_piece(vue,ceinture,Vector3(0,0.57,0),Color("#c48b51"))
	for x in [-0.11,0.11]:
		var oeil := SphereMesh.new()
		oeil.radius = 0.035
		oeil.height = 0.07
		ajouter_piece(vue,oeil,Vector3(x,1.38,0.28),Color("#261928"))
	return vue

func ajouter_piece(vue: Node3D, mesh: Mesh, pos: Vector3, couleur: Color) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = couleur
	if mesh is CapsuleMesh:
		mat.resource_name = "personnalisable"
	m.material_override = mat
	vue.add_child(m)
	m.position = pos
