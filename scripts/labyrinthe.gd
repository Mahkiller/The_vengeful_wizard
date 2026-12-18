extends Minijeu
## Labyrinthe : Fond, Masque et Joueur sont posés à la main dans la scène.
## Le script ne place pas le joueur : il règle seulement sa taille et gère les murs
## (pixel opaque du masque = mur, transparent = passage) et le temps.

const DUREE := 45.0
const RAYON := 6.0

# Coordonnées en pixels DANS l'image du masque (1344 x 756)
const SORTIE := Rect2(1290, 320, 54, 90)
const MUSIQUE := preload("res://sons/labyrinthe.mp3")
@onready var _masque: Sprite2D = $Masque
@onready var _joueur: Joueur = $Joueur

var _image_masque: Image
var _derniere := Vector2.ZERO
var _temps := DUREE
var _actif := true
var _label_info: Label


func _ready() -> void:
	Musique.jouer(MUSIQUE)      
	RenderingServer.set_default_clear_color(Color("1B1B3A"))
	process_physics_priority = 1   # s'exécute APRÈS le joueur

	# Lecture du masque
	_image_masque = _masque.texture.get_image()
	if _image_masque.is_compressed():
		_image_masque.decompress()

	# Entrée de gauche et haie du milieu : zones rendues transparentes (= passage)
	_image_masque.fill_rect(Rect2i(110, 335, 60, 60), Color(0, 0, 0, 0))
	_image_masque.fill_rect(Rect2i(955, 325, 60, 40), Color(0, 0, 0, 0))

	# Taille du personnage (corridors d'environ 40 px)
	var sprite: AnimatedSprite2D = _joueur.get_node("AnimatedSprite2D")
	sprite.scale = Vector2(0.09, 0.09)
	sprite.position = Vector2(0, -6)

	# Dernière position libre = position de départ posée à la main
	_derniere = _vers_pixel(_joueur.global_position)
	if not _libre(_derniere):
		push_warning("Le joueur est posé dans un mur du masque : déplace-le dans un couloir.")

	# Texte du temps (au premier plan)
	_label_info = Label.new()
	_label_info.position = Vector2(24, 6)
	_label_info.add_theme_font_size_override("font_size", 26)
	_label_info.add_theme_color_override("font_color", Color.WHITE)
	add_child(_label_info)

func _process(delta: float) -> void:
	if not _actif:
		return
	_temps -= delta
	_label_info.text = "Labyrinthe     Temps : %d" % ceili(_temps)
	if _temps <= 0.0:
		_fin(false, 0)


func _physics_process(_delta: float) -> void:
	if not _actif:
		return
	var p := _vers_pixel(_joueur.global_position)
	if not _libre(p):
		var essai_x := Vector2(p.x, _derniere.y)
		var essai_y := Vector2(_derniere.x, p.y)
		if _libre(essai_x):
			p = essai_x
		elif _libre(essai_y):
			p = essai_y
		else:
			p = _derniere
		_joueur.global_position = _vers_global(p)
	_derniere = p
	if SORTIE.has_point(p):
		_fin(true, ceili(_temps))


func _fin(reussi: bool, score: int) -> void:
	_actif = false
	_joueur.velocity = Vector2.ZERO
	_joueur.set_physics_process(false)
	terminer(reussi, score)


# Position écran -> pixel du masque (que Centered soit coché ou non)
func _vers_pixel(pos_globale: Vector2) -> Vector2:
	var p := _masque.to_local(pos_globale) - _masque.offset
	if _masque.centered:
		p += Vector2(_masque.texture.get_size()) / 2.0
	return p


# Pixel du masque -> position écran
func _vers_global(pixel: Vector2) -> Vector2:
	var p := pixel + _masque.offset
	if _masque.centered:
		p -= Vector2(_masque.texture.get_size()) / 2.0
	return _masque.to_global(p)


func _est_mur(p: Vector2) -> bool:
	var x := int(p.x)
	var y := int(p.y)
	if x < 0 or y < 0 or x >= _image_masque.get_width() or y >= _image_masque.get_height():
		return true
	return _image_masque.get_pixel(x, y).a > 0.5   # opaque = mur, transparent = passage


func _libre(p: Vector2) -> bool:
	var points: Array[Vector2] = [
		Vector2.ZERO, Vector2(RAYON, 0), Vector2(-RAYON, 0),
		Vector2(0, RAYON), Vector2(0, -RAYON),
	]
	for decalage in points:
		if _est_mur(p + decalage):
			return false
	return true
