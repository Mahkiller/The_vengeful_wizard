class_name Joueur
extends CharacterBody2D
## Personnage contrôlé par le joueur (vue de dessus).
## Déplacement : flèches ou ZQSD. Interaction : E, Espace ou Entrée.
## L'AnimatedSprite2D doit avoir les animations : droite, gauche, derriere, face
## (si une animation manque, « default » est utilisée).

## Échelle de l'image pour laquelle les réglages ci-dessous ont été faits.
const ECHELLE_REFERENCE := 0.24

@export var vitesse := 240.0
@export var rebond_hauteur := 10.0   # hauteur du petit rebond à chaque pas (px)
@export var balancement := 0.05      # inclinaison du corps pendant la marche (radians)

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D

var _regard := "face"                # dernière direction regardée
var _marche_prete := false           # vrai si l'animation actuelle a plusieurs images
var _hauteur_saut := 0.0
var _position_base := Vector2.ZERO
var _decalage_applique := Vector2.ZERO
var _routes: Node = null             # réseau de routes de la scène (s'il existe)
var _routes_initialisees := false


func _ready() -> void:
	add_to_group("joueur")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_position_base = anim.position
	var zone: Area2D = $ZoneInteraction
	zone.area_entered.connect(_on_zone_area_entered)
	zone.area_exited.connect(_on_zone_area_exited)


func _physics_process(delta: float) -> void:
	if Dialogue.actif or Transition.occupe:
		velocity = Vector2.ZERO
	else:
		velocity = Input.get_vector("gauche", "droite", "haut", "bas") * vitesse
	_suivre_routes(delta)
	move_and_slide()
	_mettre_a_jour_animation()


## Si la scène contient un réseau de routes (groupe « routes »), les pieds du
## joueur restent collés à la route la plus proche. Sinon, déplacement libre.
func _suivre_routes(delta: float) -> void:
	if _routes == null:
		_routes = get_tree().get_first_node_in_group("routes")
		if _routes == null:
			return
	var pieds := Vector2(0.0, 178.0 * anim.scale.y * global_scale.y)
	if not _routes_initialisees:
		# Au tout début : on pose directement le joueur sur la route.
		_routes_initialisees = true
		global_position = _routes.projeter(global_position + pieds) - pieds
		velocity = Vector2.ZERO
		return
	if velocity == Vector2.ZERO:
		return
	var actuel := global_position + pieds
	var cible: Vector2 = _routes.projeter(actuel + velocity * delta)
	velocity = ((cible - actuel) / delta).limit_length(vitesse)


func _unhandled_input(event: InputEvent) -> void:
	if Dialogue.actif or Transition.occupe:
		return
	if event.is_action_pressed("interagir"):
		var zone: Area2D = $ZoneInteraction
		for cible in zone.get_overlapping_areas():
			if cible.has_method("interagir"):
				get_viewport().set_input_as_handled()
				cible.interagir()
				return


func _on_zone_area_entered(cible: Area2D) -> void:
	if cible.has_method("set_proche"):
		cible.set_proche(true)


func _on_zone_area_exited(cible: Area2D) -> void:
	if cible.has_method("set_proche"):
		cible.set_proche(false)


## Nom d'animation réellement disponible pour la direction donnée.
func _nom_animation(direction: String) -> String:
	if anim.sprite_frames.has_animation(direction):
		return direction
	return "default"


func _mettre_a_jour_animation() -> void:
	var ancien := _regard

	# Direction : on la change seulement quand le joueur bouge
	if velocity.x > 0.0:
		_regard = "droite"
	elif velocity.x < 0.0:
		_regard = "gauche"
	elif velocity.y < 0.0:
		_regard = "derriere"
	elif velocity.y > 0.0:
		_regard = "face"

	var nom := _nom_animation(_regard)
	_marche_prete = anim.sprite_frames.get_frame_count(nom) > 1

	var allure := clampf(velocity.length() / vitesse, 0.0, 1.0)
	var marche := _marche_prete and allure > 0.05

	if marche:
		anim.speed_scale = maxf(0.4, allure)
		if anim.animation != nom or not anim.is_playing() or ancien != _regard:
			anim.play(nom)
	else:
		# À l'arrêt : pose neutre (image 1 du cycle) dans la dernière direction.
		anim.animation = nom
		anim.pause()
		anim.frame = 1 if _marche_prete else 0

	# Rebond doux synchronisé avec les pas : le corps est le plus haut quand
	# les jambes se croisent (images 1 et 3), le plus bas quand un pied se pose.
	var rebond := 0.0
	var inclinaison := 0.0
	if marche:
		var t := float(anim.frame) + anim.frame_progress
		rebond = absf(sin(t * PI / 2.0))
		inclinaison = sin(t * PI / 2.0)
	var proportion := anim.scale.y / ECHELLE_REFERENCE
	_hauteur_saut = rebond * rebond_hauteur * allure * proportion
	# On retire le décalage de la frame précédente pour retrouver la position de
	# base, même si un minijeu a déplacé le sprite entre-temps.
	_position_base = anim.position - _decalage_applique
	_decalage_applique = Vector2(0.0, -_hauteur_saut)
	anim.position = _position_base + _decalage_applique
	anim.rotation = inclinaison * balancement * allure
	queue_redraw()


## Ombre au sol. Les mesures sont en pixels de l'image du personnage, puis
## multipliées par l'échelle réelle du sprite : elle reste donc juste sous lui
## quelle que soit sa taille (lieux, labyrinthe...).
## De face / de dos : sous les pieds. Vues de dessus (droite / gauche) : sous le corps.
func _draw() -> void:
	var echelle := anim.scale
	var de_dessus := _regard == "droite" or _regard == "gauche"
	var decalage := Vector2(8.0, 32.0) if de_dessus else Vector2(0.0, 178.0)
	var rayon := 134.0 if de_dessus else 100.0
	var aplatissement := 0.85 if de_dessus else 0.32
	var reduction := 1.0 - clampf(_hauteur_saut / (20.0 * echelle.y / ECHELLE_REFERENCE), 0.0, 0.3)
	var centre := _position_base + decalage * echelle
	draw_set_transform(centre, 0.0, echelle * Vector2(1.0, aplatissement))
	draw_circle(Vector2.ZERO, rayon * reduction, Color(0.0, 0.0, 0.0, 0.4))
