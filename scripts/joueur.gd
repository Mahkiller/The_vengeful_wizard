class_name Joueur
extends CharacterBody2D
## Personnage contrôlé par le joueur (vue de dessus).
## Déplacement : flèches ou ZQSD. Interaction : E, Espace ou Entrée.
##
## Marche : chaque direction joue un cycle de 4 images
##   pas A -> pose neutre -> pas B -> pose neutre
## Les images de pas sont dans res://images/images_perso/marche/
## (droite_a, droite_b, gauche_a, ... ). Si elles manquent, le personnage
## reste sur son image fixe (avec seulement le rebond).

@export var vitesse := 200.0
## Vitesse de mise en mouvement (pixels/s²).
@export var acceleration := 1500.0
## Vitesse d'arrêt (pixels/s²). Plus c'est petit, plus il glisse en s'arrêtant.
@export var freinage := 2200.0
## Images par seconde de l'animation de marche, à pleine vitesse.
@export var cadence_marche := 10.0
## Petit rebond du corps à chaque pas (pixels). 0 = aucun.
@export var rebond_hauteur := 1.0
## Balancement du corps pendant la marche (radians). 0 = aucun.
@export var balancement := 0.02

const DOSSIER_MARCHE := "res://images/images_perso/marche/"
const DIRECTIONS := ["droite", "gauche", "face", "derriere"]
## Échelle normale du sprite (les lieux). Le labyrinthe le réduit : les effets suivent.
const ECHELLE_REFERENCE := 0.246

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D

var _position_base := Vector2.ZERO
var _regard := "face"
var _hauteur_saut := 0.0
var _decalage_applique := Vector2.ZERO
var _marche_prete := false


func _ready() -> void:
	add_to_group("joueur")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_position_base = anim.position
	_preparer_animations_marche()
	var zone: Area2D = $ZoneInteraction
	zone.area_entered.connect(_on_zone_area_entered)
	zone.area_exited.connect(_on_zone_area_exited)


## Remplace l'image unique de chaque direction par un cycle de 4 images.
func _preparer_animations_marche() -> void:
	var frames := anim.sprite_frames
	for nom: String in DIRECTIONS:
		var pas_a: String = DOSSIER_MARCHE + nom + "_a.png"
		var pas_b: String = DOSSIER_MARCHE + nom + "_b.png"
		if not frames.has_animation(nom) or not ResourceLoader.exists(pas_a) \
				or not ResourceLoader.exists(pas_b):
			return
		if frames.get_frame_count(nom) != 1:
			_marche_prete = true  # déjà préparé (scène rechargée)
			continue
		var neutre: Texture2D = frames.get_frame_texture(nom, 0)
		frames.clear(nom)
		frames.add_frame(nom, load(pas_a))
		frames.add_frame(nom, neutre)
		frames.add_frame(nom, load(pas_b))
		frames.add_frame(nom, neutre)
		frames.set_animation_loop(nom, true)
		frames.set_animation_speed(nom, cadence_marche)
	_marche_prete = true


func _physics_process(delta: float) -> void:
	var direction := Vector2.ZERO
	if not (Dialogue.actif or Transition.occupe):
		direction = Input.get_vector("gauche", "droite", "haut", "bas")

	if direction != Vector2.ZERO:
		velocity = velocity.move_toward(direction * vitesse, acceleration * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, freinage * delta)
	move_and_slide()

	_mettre_a_jour_animation(direction)


func _mettre_a_jour_animation(direction: Vector2) -> void:
	# Le regard change seulement quand le joueur appuie sur une touche.
	var ancien := _regard
	if direction.x > 0.0:
		_regard = "droite"
	elif direction.x < 0.0:
		_regard = "gauche"
	elif direction.y < 0.0:
		_regard = "derriere"
	elif direction.y > 0.0:
		_regard = "face"

	var allure := clampf(velocity.length() / vitesse, 0.0, 1.0)
	var marche := _marche_prete and allure > 0.05

	if marche:
		anim.speed_scale = maxf(0.4, allure)
		if anim.animation != _regard or not anim.is_playing() or ancien != _regard:
			anim.play(_regard)
	else:
		# À l'arrêt : pose neutre (image 1 du cycle) dans la dernière direction.
		anim.animation = _regard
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
## quel que soit sa taille (lieux, labyrinthe...).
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
