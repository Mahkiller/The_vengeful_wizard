extends Minijeu
## Minijeu 3 : esquive de sortilèges.

const DUREE := 25.0
const VIES := 3
const VITESSE := 420.0
const RAYON_JOUEUR := 18.0
const RAYON_SORT := 14.0

var _joueur := Vector2(640, 600)
var _sorts_pos: Array[Vector2] = []
var _sorts_vit: Array[float] = []
var _temps := 0.0
var _vies := VIES
var _delai := 0.0
var _invincible := 0.0
var _actif := true
var _label_info: Label


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("1B1B3A"))
	_label_info = Label.new()
	_label_info.position = Vector2(24, 16)
	_label_info.add_theme_font_size_override("font_size", 26)
	_label_info.add_theme_color_override("font_color", Color.WHITE)
	add_child(_label_info)


func _process(delta: float) -> void:
	if not _actif:
		return
	_temps += delta
	_invincible = maxf(_invincible - delta, 0.0)

	# Déplacement du sorcier
	var dir := Input.get_vector("gauche", "droite", "haut", "bas")
	_joueur += dir * VITESSE * delta
	_joueur.x = clampf(_joueur.x, 30.0, 1250.0)
	_joueur.y = clampf(_joueur.y, 90.0, 690.0)

	# Apparition des sortilèges : de plus en plus nombreux et rapides
	_delai -= delta
	if _delai <= 0.0:
		_delai = maxf(0.25, 0.8 - _temps * 0.02)
		_sorts_pos.append(Vector2(randf_range(30.0, 1250.0), -20.0))
		_sorts_vit.append(randf_range(220.0, 340.0) + _temps * 6.0)

	# Chute et collisions (on parcourt à l'envers pour pouvoir supprimer)
	for i in range(_sorts_pos.size() - 1, -1, -1):
		var p := _sorts_pos[i]
		p.y += _sorts_vit[i] * delta
		_sorts_pos[i] = p
		if p.y > 760.0:
			_sorts_pos.remove_at(i)
			_sorts_vit.remove_at(i)
		elif _invincible <= 0.0 and p.distance_to(_joueur) < RAYON_JOUEUR + RAYON_SORT:
			_vies -= 1
			_invincible = 1.0
			_sorts_pos.remove_at(i)
			_sorts_vit.remove_at(i)

	_label_info.text = "Vies : %d     Temps : %d" % [_vies, maxi(0, ceili(DUREE - _temps))]
	queue_redraw()

	if _vies <= 0:
		_actif = false
		terminer(false, int(_temps))
	elif _temps >= DUREE:
		_actif = false
		terminer(true, _vies)


func _draw() -> void:
	# Le sorcier clignote pendant l'invincibilité
	if _invincible <= 0.0 or fmod(_invincible, 0.2) > 0.1:
		draw_circle(_joueur, RAYON_JOUEUR, Color("76B729"))
		draw_arc(_joueur, RAYON_JOUEUR, 0, TAU, 32, Color("F3EFE6"), 3.0)
	for p in _sorts_pos:
		draw_circle(p, RAYON_SORT, Color("9B59B6"))
		draw_circle(p, RAYON_SORT * 0.5, Color("F5B700"))
