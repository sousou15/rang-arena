extends MeshInstance3D
## Une géométrie par image à 30 i/s. Les maillages sont partagés entre les
## lancers, le matériau, la portée et l'éclairage appartiennent à cette instance.
const FEU = preload("res://rang_fx/flambeur/feu.gdshader")
const LUMIERES = {
	"flambade": Vector3(0,1,.75), "sang_brulant": Vector3(-.25,1,1.05),
	"aura_sang": Vector3(0,1,.35), "ruee": Vector3(0,.66,-.48),
	"rage": Vector3(0,.35,.76), "fournaise": Vector3(0,.48,.3)
}
static var ressources := {}
var images: Array
var lumiere := OmniLight3D.new()
var mobile := false
var origine: EntiteVue
var derniere := -1

func installer(id: String, acteur: EntiteVue, but: Vector3) -> void:
	origine = acteur
	mobile = id == "ruee"
	global_transform = acteur.get_child(0).global_transform
	if not ressources.has(id):
		ressources[id] = load("res://rang_fx/flambeur/%s.res" % id)
	images = ressources[id].get_meta("images")
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var materiau := ShaderMaterial.new()
	materiau.shader = FEU
	if id == "sang_brulant":
		materiau.set_shader_parameter("portee", clampf(global_position.distance_to(but),1.0,3.0))
		custom_aabb = AABB(Vector3(-2,-1,-1),Vector3(4,4,6))
	material_override = materiau
	add_child(lumiere)
	lumiere.position = LUMIERES[id]
	lumiere.light_color = Color("ff2846" if id in ["sang_brulant","aura_sang"] else "ff8033")
	lumiere.omni_range = 2.15
	lumiere.light_energy = 0.0

func avancer(image: float) -> bool:
	if mobile and is_instance_valid(origine):
		global_position = origine.global_position
	var index := floori(image) - 1
	if index >= images.size():
		return false
	if index >= 0 and index != derniere:
		derniere = index
		mesh = images[index]
		lumiere.light_energy = 1.6 * sin(PI * (index + 1.0) / (images.size() + 1))
	return true
