extends Node3D
# À instancier une fois sous le modèle GLB, après son entrée dans l'arbre.
signal evenement(sort_id:String, phase:String, fiche:Dictionary)
const CATALOGUE=preload("res://rang_fx/sorts.json")
const TEINTE=preload("res://rang_fx/teinte.gdshader")
const PHASES=["charge","depart","impact","depart_2","impact_2","retour","secondaire"]
const ZONES={
 "flambeur":["Écharpe et étoffes","Cheveux","Veste et pantalon","Ornements","Marques des bras"],
 "lieur":["Peau turquoise","Cheveux","Foulard","Pantalon","Intérieur des oreilles"],
 "siphon":["Combinaison","Cheveux","Cuir sombre","Laiton","Réservoirs"],
 "lumpen":["Peau","Capuche et cape","Tunique et pantalon","Étoffes ocre","Cuir"],
 "farba":["Robe","Barbe et cheveux","Cornes","Broderies dorées","Peau"],
 "zoeth":["Peau","Crête","Gilet","Pantalon et col","Caméra et cuir"],
 "kinnik":["Peau","Poncho","Bande","Pantalon","Barbe et queue"],
 "silex":["Pierre","Redingote","Doublure","Chaudière","Bottes"],
 "syro":["Frac et pantalon","Chemise","Fourrure","Cuir","Cuivre et broderies"],
 "mili":["Djellaba","Broderies et éventail","Turban","Cuir et bois","Pelage"],
 # Créatures de Syro : aucune zone à teinter, seulement la lueur des yeux et du froid.
 "decongele":[],
 "bonhomme":[],
 "grelottant":[]
}
# Lueur des marques pendant un sort : [creux, vif, lueur de repos].
const LUEURS={
 "zoeth":[Vector3(0.03,0.5,0.52),Vector3(0.35,1.5,1.45),0.0],
 "kinnik":[Vector3(0.55,0.3,0.02),Vector3(1.5,1.15,0.35),0.0],
 "silex":[Vector3(0.03,0.36,0.5),Vector3(0.42,1.5,1.7),0.35],
 "syro":[Vector3(0.05,0.55,0.75),Vector3(0.50,1.55,1.75),0.15],
 "mili":[Vector3(0.75,0.30,0.05),Vector3(1.75,1.10,0.45),0.0],
 "decongele":[Vector3(0.10,0.45,0.75),Vector3(0.65,1.20,1.50),0.45],
 "grelottant":[Vector3(0.05,0.50,0.80),Vector3(0.45,1.35,1.70),0.45]
}
var points={}
var attaches={}
var lecteur:AnimationPlayer
var squelette:Skeleton3D
var mat:ShaderMaterial
var classe:String
var actif:=""
var passage:=-1.0
var fiche:Dictionary
var clips={}

func installer(id:String)->void:
 classe=id
 var modele=get_parent()
 squelette=modele.find_children("*","Skeleton3D",true,false)[0]
 lecteur=modele.find_children("*","AnimationPlayer",true,false)[0]
 mat=peindre(modele,id,{})
 if id=="farba" and mat: # tatouages et runes : lueur mauve du Void
  mat.set_shader_parameter("braise_creux",Vector3(.36,.05,.90))
  mat.set_shader_parameter("braise_vive",Vector3(1.0,.44,1.6))
  mat.set_shader_parameter("braise_coeur",.85)
 if LUEURS.has(id):
  for m in matieres(mat):
   m.set_shader_parameter("braise_creux",LUEURS[id][0])
   m.set_shader_parameter("braise_vive",LUEURS[id][1])
 var z=0.21 if id=="lieur" else 0.0
 _point("Sol","",Vector3(0,0,z))
 _point("Bassin","Hips",Vector3.ZERO)
 _point("Poitrine","Spine2",Vector3(0,.05,.31 if id=="farba" else .15))
 _point("Tete","Head",Vector3(0,.12,.14))
 var v=Vector3(.058,-.053,.02)
 if id=="flambeur":v=Vector3(.072,-.068,.02) # les poings, à hauteur des phalanges
 if id=="farba":v=Vector3(.023,-.07,.002) # le creux des paumes
 _point("Gauche","LeftHand",v)
 _point("Droite","RightHand",Vector3(-v.x,v.y,v.z))
 _point("EntreMains","",Vector3.ZERO)
 # Outils et accessoires : les effets partent d'un os du modèle.
 if id=="zoeth":_os("EntreMains","FX_Objetivo")
 if id=="kinnik":
  _os("EntreMains","FX_Trazo")
  _os("Droite","FX_Trazo")
 if id=="silex":
  _os("Gauche","FX_Paume_L")
  _os("Droite","FX_Paume_R")
  _point("Valvula","",Vector3.ZERO)
  _os("Valvula","FX_Valvula")
 if id=="syro": # la glace part de la paume, de l'œil de la pelle et du sol
  _os("Gauche","FX_Paume_L")
  _os("Droite","FX_Paume_R")
  _point("Pelle","",Vector3.ZERO)
  _os("Pelle","FX_Oeil")
 if id=="mili": # le vent part du bord de l’éventail, la roche de l’avant-bras
  _os("Gauche","FX_Paume_L")
  _os("Droite","FX_Paume_R")
  _os("EntreMains","FX_Eventail")
  _point("Coude","LeftForeArm",Vector3.ZERO)
 if id=="grelottant":_os("EntreMains","FX_Bouclier")
 if id=="lumpen":
  _point("Bouche","Head",Vector3(0,.1,.24))
 if id=="siphon":
  _point("Reservoir","Spine2",Vector3(.26,.17,-.22))
  _point("ReservoirD","Spine2",Vector3(-.26,.17,-.22))
 # Copies locales, aucun changement dans les animations partagées du GLB.
 var lib=lecteur.get_animation_library("").duplicate() as AnimationLibrary
 lecteur.remove_animation_library("")
 lecteur.add_animation_library("",lib)
 for sort_id in CATALOGUE.data:
  var d:Dictionary=CATALOGUE.data[sort_id]
  if d.classe!=id and d.classe!="commun":continue
  if not lecteur.has_animation(d.get("source",d.clip)):continue # une créature n'a pas les sorts communs
  var anim=lecteur.get_animation(d.get("source",d.clip)).duplicate() as Animation
  for phase in PHASES:
   if d.has(phase):anim.add_marker(phase,float(d[phase])/30.0)
  if lib.has_animation(d.clip):lib.remove_animation(d.clip)
  lib.add_animation(d.clip,anim)
  clips[d.clip]=sort_id
 lecteur.animation_started.connect(_demarrer)
 process_priority=50
 actualiser()

func _point(nom:String,os:String,decalage:Vector3)->void:
 var m=Marker3D.new()
 m.name=nom
 add_child(m)
 points[nom]=m
 m.position=decalage
 if os.is_empty():return
 var i=squelette.find_bone("mixamorig_"+os)
 assert(i>=0,os)
 var repos=squelette.get_bone_global_rest(i)
 attaches[nom]=[i,repos.basis.inverse()*decalage]

func _os(nom:String,os:String)->void:
 var i=squelette.find_bone(os)
 assert(i>=0,os)
 attaches[nom]=[i,Vector3.ZERO]

func actualiser()->void:
 for nom in attaches:
  var a=attaches[nom]
  var t=squelette.global_transform*squelette.get_bone_global_pose(a[0])
  points[nom].global_transform=Transform3D(t.basis.orthonormalized(),t*a[1])
 if not attaches.has("EntreMains"):points.EntreMains.global_position=(points.Gauche.global_position+points.Droite.global_position)*.5

# Les ressources GLB sont partagées. Seule la surface de cette instance change.
static func peindre(modele:Node, id:String, couleurs:Dictionary) -> ShaderMaterial:
 if not ZONES.has(id):return null
 var meshes=modele.find_children("*","MeshInstance3D",true,false)
 if meshes.is_empty():return null
 # Le corps d'abord, puis les accessoires accrochés à un os (la pelle de Syro).
 var accroche=func(m):return m.get_parent() is BoneAttachment3D
 meshes=meshes.filter(func(m):return not accroche.call(m))+meshes.filter(accroche)
 var mesh=meshes[0] as MeshInstance3D
 var source=mesh.get_active_material(0)
 var local:ShaderMaterial = mesh.get_meta("palette_rang") if mesh.has_meta("palette_rang") else null
 if local==null:
  if not source is StandardMaterial3D or source.albedo_texture==null:return null
  local=ShaderMaterial.new()
  local.shader=TEINTE
  local.set_shader_parameter("base",source.albedo_texture)
  local.set_shader_parameter("zones",load("res://rang_fx/"+id+".png"))
  local.set_shader_parameter("relief",source.normal_texture)
  local.set_shader_parameter("matiere",source.roughness_texture if source.roughness_texture else source.metallic_texture)
  mesh.set_meta("palette_rang",local)
  if DisplayServer.get_name()!="headless":
   mesh.set_surface_override_material(0,local)
   # Un visage séparé du corps mais peint avec la même matière suit la palette.
   for i in range(1,meshes.size()):
    if meshes[i].get_active_material(0)==source:meshes[i].set_surface_override_material(0,local)
    # Un accessoire avec sa propre matière (la pelle de Syro) a son propre masque.
    elif ResourceLoader.exists("res://rang_fx/"+id+"_pelle.png"):meshes[i].set_surface_override_material(0,_accessoire(local,meshes[i].get_active_material(0),"res://rang_fx/"+id+"_pelle.png"))
 palette(local,couleurs)
 return local

static func _accessoire(local:ShaderMaterial,source:StandardMaterial3D,masque:String)->ShaderMaterial:
 var m=ShaderMaterial.new()
 m.shader=TEINTE
 m.set_shader_parameter("base",source.albedo_texture)
 m.set_shader_parameter("zones",load(masque))
 m.set_shader_parameter("relief",source.normal_texture)
 m.set_shader_parameter("matiere",source.roughness_texture)
 local.set_meta("accessoires",local.get_meta("accessoires",[])+[m])
 return m

# La matière du corps, puis celles de ses accessoires.
static func matieres(local:ShaderMaterial)->Array:
 return [] if not local else [local]+local.get_meta("accessoires",[])

static func palette(local:ShaderMaterial,couleurs:Dictionary):
 for m in matieres(local):
  for i in range(1,6):
   var cle="color_"+str(i)
   var c=couleurs.get(cle,Color.WHITE)
   m.set_shader_parameter(cle,c if c is Color else Color.from_string(str(c),Color.WHITE))

func appliquer(couleurs:Dictionary)->void:
 palette(mat,couleurs)

func _demarrer(clip:StringName)->void:
 actif=clips.get(str(clip),"")
 passage=-1.0
 if actif!="":fiche=CATALOGUE.data[actif]

func _process(_delta:float)->void:
 if not is_instance_valid(squelette):return
 actualiser()
 if classe in ["flambeur","farba"] or LUEURS.has(classe):
  var braise=maxf(_braise(),LUEURS[classe][2] if LUEURS.has(classe) else 0.0)
  for m in matieres(mat):m.set_shader_parameter("braise",braise)
 if actif=="":return
 if lecteur.current_animation!=fiche.clip:
  actif=""
  return
 var temps=lecteur.current_animation_position
 var anim=lecteur.get_animation(fiche.clip)
 for phase in anim.get_marker_names():
  var instant=anim.get_marker_time(phase)
  if passage<instant and instant<=temps:evenement.emit(actif,str(phase),fiche)
 passage=temps

# Les marques s'allument pendant la charge et s'éteignent à la fin du clip.
func _braise()->float:
 if actif=="" or fiche.classe!=classe or lecteur.current_animation!=fiche.clip:return 0.0
 var t=lecteur.current_animation_position
 var fin=lecteur.current_animation_length
 var avance=6.0 if classe=="farba" else 0.0 # ses runes s'éveillent avant la charge
 return smoothstep((fiche.charge-avance)/30.0,fiche.depart/30.0,t)*(1.0-smoothstep(fin-.43,fin-.1,t))
