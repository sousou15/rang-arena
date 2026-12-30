class_name ZoomCamera
extends Node
## Zoom du combat (v0.8.3), comme dans Dofus ou WoW : la molette zoome sous la
## souris (de 100 à 200 %), le bouton central maintenu déplace la vue quand on
## a zoomé. La vue ne dépasse jamais le cadre de départ (le plateau entier) et
## revient à la vue entière à 100 %. Le fond du théâtre zoome moins vite que le
## plateau, pour donner de la profondeur. Aucun bouton ni indicateur à l'écran.

const ZOOM_MAX := 2.0
## Facteur d'un cran de molette.
const CRAN := 1.15
## Part du zoom appliquée au fond (0 = fond fixe, 1 = comme le plateau).
const PROFONDEUR_FOND := 0.35
## Vitesse de la transition douce (plus grand = plus rapide).
const DOUCEUR := 14.0

var camera: Camera3D
var decor: Decor
var taille_base := 0.0
var centre_base := Vector2.ZERO
var zoom := 1.0
var zoom_vise := 1.0
## Décalage de la caméra (h_offset, v_offset), en unités du monde.
var centre := Vector2.ZERO
var centre_vise := Vector2.ZERO
var glisse := false


func preparer(cam: Camera3D, d: Decor) -> void:
	camera = cam
	decor = d
	taille_base = cam.size
	centre_base = Vector2(cam.h_offset, cam.v_offset)
	centre = centre_base
	centre_vise = centre_base
	# Avant les nœuds qui projettent des positions à l'écran (barres, socles).
	process_priority = -10


func _unhandled_input(e: InputEvent) -> void:
	if camera == null:
		return
	if e is InputEventMouseButton:
		if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var crans: float = e.factor if e.factor > 0.0 else 1.0
			var facteur := pow(CRAN, crans)
			zoomer(zoom_vise * (facteur if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / facteur), e.position)
			get_viewport().set_input_as_handled()
		elif e.button_index == MOUSE_BUTTON_MIDDLE:
			glisse = e.pressed
			get_viewport().set_input_as_handled()
	elif e is InputEventMouseMotion and glisse:
		if zoom_vise > 1.0:
			var hauteur: float = get_viewport().get_visible_rect().size.y
			var unite := (taille_base / zoom) / hauteur
			centre_vise = borner(centre_vise - Vector2(e.relative.x, -e.relative.y) * unite, zoom_vise)
			centre = borner(centre - Vector2(e.relative.x, -e.relative.y) * unite, zoom)
			_appliquer()
		get_viewport().set_input_as_handled()


## Change le zoom en gardant sous la souris le même point du plateau.
func zoomer(nouveau: float, souris: Vector2) -> void:
	nouveau = clampf(nouveau, 1.0, ZOOM_MAX)
	if is_equal_approx(nouveau, zoom_vise):
		return
	var ecran := get_viewport().get_visible_rect().size
	var p := (souris - ecran * 0.5) / ecran.y
	var avant := taille_base / zoom_vise
	var apres := taille_base / nouveau
	centre_vise = borner(centre_vise + Vector2(p.x, -p.y) * (avant - apres), nouveau)
	zoom_vise = nouveau


## La vue zoomée reste dans le cadre de la vue entière.
func borner(c: Vector2, z: float) -> Vector2:
	var ecran := get_viewport().get_visible_rect().size
	var demi_h := taille_base * 0.5
	var demi_l := demi_h * ecran.x / maxf(1.0, ecran.y)
	var marge := Vector2(demi_l, demi_h) * (1.0 - 1.0 / z)
	return Vector2(
		clampf(c.x, centre_base.x - marge.x, centre_base.x + marge.x),
		clampf(c.y, centre_base.y - marge.y, centre_base.y + marge.y))


func _process(delta: float) -> void:
	if camera == null:
		return
	if is_equal_approx(zoom, zoom_vise) and centre.is_equal_approx(centre_vise):
		return
	var t := 1.0 - exp(-delta * DOUCEUR)
	zoom = lerpf(zoom, zoom_vise, t)
	centre = centre.lerp(centre_vise, t)
	if absf(zoom - zoom_vise) < 0.001:
		zoom = zoom_vise
	if centre.distance_to(centre_vise) < 0.001:
		centre = centre_vise
	_appliquer()


func _appliquer() -> void:
	camera.size = taille_base / zoom
	camera.h_offset = centre.x
	camera.v_offset = centre.y
	if decor and is_instance_valid(decor.fond_3d):
		# Le fond suit la caméra (il reste derrière la vue) et grandit moins.
		decor.fond_3d.position = Vector3(centre.x, centre.y, -200)
		decor.fond_3d.scale = Vector3.ONE * pow(zoom, PROFONDEUR_FOND) / zoom
