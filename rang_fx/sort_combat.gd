extends Node2D
## Une instance par lancer. Coordonnées locales en pixels de l'atelier, à
## l'échelle de la caméra courante. Aucun accès en écriture à l'état réseau.
const SHADER = preload("res://rang_fx/reference.gdshader")
const IDS = ["jugement","chaos","ponction","eclat","grace","rayon","halo","lueur",
	"dissonance","pesanteur","echo","distorsion","voile","aspiration","carapace","onde",
	"etau","garde","rondache","pas","souffle","bandage","tir","vigilance",
	"dard","bave","peau","miasmes","venin","crachat",
	"flambade","sang_brulant","aura_sang","ruee","rage","fournaise"]
# Classes qui ont leur propre shader (rang_fx/<classe>.gdshader) : l'index du sort suit cet ordre.
const PROPRES = {
	"zoeth": ["flemme","en_roue_libre","faux_raccord","dans_ta_face","dans_le_viseur","derniere_prise"],
	"kinnik": ["coup_de_pinceau","rouge_vif","bleu_profond","jaune_solaire","nature_morte","chef_d_oeuvre"],
	"silex": ["facette","prisme","ecrin","verriere","contre_jour","cristallisation"],
	# Syro : vraie glace 3D, dans personnages/syro/vfx/glace.
	"syro": ["invocation_decongele","invocation_bonhomme","invocation_grelottant","faux_de_glace","conservation","debout_les_morts"],
	# Mili : sable et vent en 3D, dans personnages/mili/vfx/sable.
	"mili": ["mirage","sirocco","bourrasque","pas_des_dunes","tempete_de_sable","peau_de_gres"],
	"decongele": ["morsure_decongele"],
	"bonhomme": ["charge_bonhomme"],
	"grelottant": ["pulsation_grelottant","carapace_grelottant"],
}
# Effets dessinés plus grands que ceux des premières classes.
const GRANDS = ["farba","zoeth","kinnik","silex"]
const SOI = ["flemme","chef_d_oeuvre","cristallisation","aura_sang","fournaise","carapace","onde","vigilance","rondache","bandage","peau"]
const TEINTES = {"lieur":"ffac24","farba":"9634ff","siphon":"ff1878","lumpen":"a8ef74","flambeur":"ff8033","commun":"42cdd4",
	"zoeth":"20d9cf","kinnik":"ffb43c","silex":"7a5cff"}
var camera: Camera3D
var lanceur: EntiteVue
var cible: EntiteVue
var fiche: Dictionary
var cle: String
var point_case: Vector3
var source: Vector3
var depart: Vector3
var destination: Vector3
var sol: Vector3
var temps := 0.0
var duree := 1.0
var impact := 0.0
var vitesse := 1.0
var parti := false
var surface: ColorRect
var mat := ShaderMaterial.new()
var lampe: OmniLight3D

func installer(cam: Camera3D, acteur: EntiteVue, vise: EntiteVue, position_case: Vector3,
		origine: Vector3, id: String, donnees: Dictionary, cadence: float) -> void:
	camera = cam
	lanceur = acteur
	cible = acteur if id in SOI else vise
	point_case = position_case
	source = origine
	cle = id
	fiche = donnees
	vitesse = cadence
	impact = fiche.impact / 30.0
	duree = 1.32 if id in ["garde","carapace","rondache","vigilance","echo","miasmes","peau","aura_sang"] or donnees.classe == "farba" else 1.08
	duree = donnees.get("duree",duree)
	surface = ColorRect.new()
	lampe = OmniLight3D.new()
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var propre := PROPRES.has(fiche.classe)
	mat.shader = load("res://rang_fx/%s.gdshader" % fiche.classe) if propre else SHADER
	surface.material = mat
	add_child(surface)
	add_child(lampe)
	lampe.light_color = Color("ff2846" if cle in ["sang_brulant","aura_sang"] else fiche.get("lumiere",TEINTES[fiche.classe]))
	lampe.omni_range = 2.4 if fiche.classe in GRANDS else 1.55
	lampe.light_energy = 0.0
	mat.set_shader_parameter("spell",PROPRES[fiche.classe].find(cle) if propre else IDS.find(cle))
	mat.set_shader_parameter("start_time",fiche.charge/30.0-impact)
	mat.set_shader_parameter("release_time",fiche.depart/30.0-impact)
	mat.set_shader_parameter("return_time",(fiche.get("retour",fiche.impact+8)-fiche.impact)/30.0)
	process_priority = 80
	hide()

func _ancre(v: EntiteVue, nom: String, repli: Vector3) -> Vector3:
	if not is_instance_valid(v) or not v.is_inside_tree():
		return repli
	if v.rig and v.rig.points.has(nom):
		return v.rig.points[nom].global_position
	var haut := {"Tete":0.86,"Sol":0.0,"Bassin":0.38}.get(nom,0.61) as float
	return v.global_position + Vector3.UP * maxf(1.0,v.hauteur()) * haut

func _process(delta: float) -> void:
	if not is_instance_valid(camera):
		queue_free()
		return
	# Grands effets : le geste suit la cadence du combat, puis l'effet prend son temps après l'impact.
	var allure := minf(vitesse,1.15) if fiche.classe in GRANDS and temps >= impact else vitesse
	temps += delta * allure
	if temps < fiche.charge/30.0:
		return
	var age := temps - impact
	if age >= duree:
		queue_free()
		return
	# Le lien de Sang brûlant et la traînée de la Ruée suivent le corps jusqu'au bout.
	if not parti or cle in ["sang_brulant","ruee"]:
		depart = source if cle == "pas" else _ancre(lanceur,fiche.origine,source+Vector3.UP)
		parti = temps >= fiche.depart/30.0
	if not visible or age < 0.0 or cle == "sang_brulant":
		sol = point_case
		destination = point_case
		if cle != "pas" and is_instance_valid(cible):
			sol = _ancre(cible,"Sol",point_case)
			destination = _ancre(cible,fiche.destination,sol)
		elif fiche.destination != "Sol":
			destination += Vector3.UP
	show()
	var a := camera.unproject_position(depart)
	var b := camera.unproject_position(destination)
	var c := camera.unproject_position(sol)
	var echelle := maxf(0.06,camera.unproject_position(sol + camera.global_basis.x).distance_to(c)/243.59)
	# Effets dessinés plus grands que ceux des premières classes.
	if fiche.classe in GRANDS:
		echelle *= 1.35
	var zone := Rect2(a,Vector2.ZERO).expand(b).expand(c)
	if cle == "ruee":
		zone = zone.expand(camera.unproject_position(source))
	var propre := PROPRES.has(fiche.classe)
	zone = zone.grow((700.0 if propre else 460.0 if fiche.classe == "farba" else 315.0)*echelle)
	zone = zone.expand(c + Vector2.UP * (980.0 if propre else 690.0 if fiche.classe == "farba" else 470.0)*echelle)
	surface.position = zone.position
	surface.size = zone.size
	mat.set_shader_parameter("dimensions",zone.size/echelle)
	mat.set_shader_parameter("hand",(a-zone.position)/echelle)
	mat.set_shader_parameter("goal",(b-zone.position)/echelle)
	mat.set_shader_parameter("ground",(c-zone.position)/echelle)
	for nom in ["Reservoir","ReservoirD"]:
		var p := _ancre(lanceur,nom,source+Vector3.UP)
		mat.set_shader_parameter("tank" if nom=="Reservoir" else "tank2",(camera.unproject_position(p)-zone.position)/echelle)
	if cle == "ruee": # case de départ, d'où part la traînée
		mat.set_shader_parameter("tank",(camera.unproject_position(source)-zone.position)/echelle)
	mat.set_shader_parameter("age",age)
	lampe.global_position = (depart if age<0 else destination)+Vector3.UP*0.24
	lampe.light_energy = 0.48 if age<0 else maxf(0,1.35-age*3.1)
