extends Minijeu
## Minijeu 3 : le duel de sorciers.
## L'adversaire (nœud Pnj) te lance des sorts : esquive-les (flèches / ZQSD)
## et contre-attaque avec E. Vide sa barre de vie avant de perdre tes vies.

const DUREE := 60.0
const VIES := 3
const VIE_ADVERSAIRE := 5
const RAYON_JOUEUR := 20.0
const RAYON_SORT := 14.0
const VITESSE_SORT_JOUEUR := 650.0
const DELAI_CONTRE := 0.45          # secondes entre deux contre-attaques
const ZONE_X := Vector2(30.0, 1250.0)
const ZONE_Y := Vector2(90.0, 690.0)
const MUSIQUE := preload("res://sons/esquive.mp3")

@onready var _joueur: Joueur = $Joueur
@onready var _adversaire: Pnj = $Pnj

var _sorts_ennemis: Array[Dictionary] = []   # { "pos": Vector2, "vit": Vector2 }
var _sorts_joueur: Array[Vector2] = []
var _temps := 0.0
var _vies := VIES
var _vie_adversaire := VIE_ADVERSAIRE
var _invincible := 0.0
var _delai_lancer := 1.0
var _delai_contre := 0.0
var _actif := true
var _label_info: Label
var _couche: Node2D


func _ready() -> void:
	Musique.jouer(MUSIQUE)
	RenderingServer.set_default_clear_color(Color("1B1B3A"))

	# L'adversaire n'est pas un personnage à qui parler : pas de nom, pas de bulle E
	_adversaire.nom_affiche = ""
	_adversaire.monitoring = false
	_adversaire.monitorable = false

	# Calque où l'on dessine les sorts et la barre de vie (au-dessus des personnages)
	_couche = Node2D.new()
	_couche.draw.connect(_dessiner_couche)
	add_child(_couche)

	_label_info = Label.new()
	_label_info.position = Vector2(24, 16)
	_label_info.add_theme_font_size_override("font_size", 26)
	_label_info.add_theme_color_override("font_color", Color.WHITE)
	add_child(_label_info)

	var aide := Label.new()
	aide.position = Vector2(24, 684)
	aide.text = "Flèches / ZQSD : esquiver     E : lancer un sort"
	aide.add_theme_font_size_override("font_size", 22)
	aide.add_theme_color_override("font_color", Color(1, 1, 1, 0.75))
	add_child(aide)


func _process(delta: float) -> void:
	if not _actif:
		return
	_temps += delta
	_invincible = maxf(_invincible - delta, 0.0)
	_delai_contre -= delta

	# Le joueur reste dans l'écran
	var pos := _joueur.position
	pos.x = clampf(pos.x, ZONE_X.x, ZONE_X.y)
	pos.y = clampf(pos.y, ZONE_Y.x, ZONE_Y.y)
	_joueur.position = pos

	# L'adversaire monte et descend sur la droite
	_adversaire.position.y = 390.0 + sin(_temps * 1.3) * 220.0

	# L'adversaire lance un sort : de plus en plus souvent
	_delai_lancer -= delta
	if _delai_lancer <= 0.0:
		_delai_lancer = maxf(0.55, 1.2 - _temps * 0.012)
		_lancer_sort()

	_deplacer_sorts_joueur(delta)
	_deplacer_sorts_ennemis(delta)

	# Le joueur clignote quand il est invincible
	if _invincible > 0.0 and fmod(_invincible, 0.2) > 0.1:
		_joueur.modulate.a = 0.35
	else:
		_joueur.modulate.a = 1.0

	_label_info.text = "Vies : %d     Sorcier : %d     Temps : %d" % [
			_vies, _vie_adversaire, maxi(0, ceili(DUREE - _temps))]
	_couche.queue_redraw()

	if _vie_adversaire <= 0:
		_finir(true, _vies * 10 + maxi(0, ceili(DUREE - _temps)))
	elif _vies <= 0 or _temps >= DUREE:
		_finir(false, (VIE_ADVERSAIRE - _vie_adversaire) * 10)


func _unhandled_input(event: InputEvent) -> void:
	if _actif and _delai_contre <= 0.0 and event.is_action_pressed("interagir"):
		_delai_contre = DELAI_CONTRE
		_sorts_joueur.append(_joueur.position + Vector2(30, 0))


func _lancer_sort() -> void:
	var origine := _adversaire.position + Vector2(-50, 0)
	var direction := (_joueur.position - origine).normalized()
	var vitesse := 280.0 + _temps * 3.0
	# Après 20 s, il lance trois sorts en éventail
	var angles: Array[float] = [0.0]
	if _temps > 20.0:
		angles = [-0.25, 0.0, 0.25]
	for angle in angles:
		_sorts_ennemis.append({
			"pos": origine,
			"vit": direction.rotated(angle) * vitesse,
		})


func _deplacer_sorts_joueur(delta: float) -> void:
	for i in range(_sorts_joueur.size() - 1, -1, -1):
		var p := _sorts_joueur[i]
		p.x += VITESSE_SORT_JOUEUR * delta
		_sorts_joueur[i] = p
		var touche := absf(p.y - _adversaire.position.y) < 70.0 \
				and p.x > _adversaire.position.x - 40.0
		if touche:
			_vie_adversaire -= 1
			_sorts_joueur.remove_at(i)
		elif p.x > 1320.0:
			_sorts_joueur.remove_at(i)


func _deplacer_sorts_ennemis(delta: float) -> void:
	for i in range(_sorts_ennemis.size() - 1, -1, -1):
		var sort := _sorts_ennemis[i]
		var p: Vector2 = sort["pos"]
		var v: Vector2 = sort["vit"]
		p += v * delta
		sort["pos"] = p

		var supprimer := false
		if p.x < -40.0 or p.x > 1320.0 or p.y < -40.0 or p.y > 760.0:
			supprimer = true
		elif _invincible <= 0.0 and p.distance_to(_joueur.position) < RAYON_JOUEUR + RAYON_SORT:
			_vies -= 1
			_invincible = 1.2
			supprimer = true
		else:
			# Un sort du joueur détruit un sort de l'adversaire
			for j in range(_sorts_joueur.size() - 1, -1, -1):
				if p.distance_to(_sorts_joueur[j]) < RAYON_SORT * 2.0:
					_sorts_joueur.remove_at(j)
					supprimer = true
					break
		if supprimer:
			_sorts_ennemis.remove_at(i)


func _finir(reussi: bool, score: int) -> void:
	_actif = false
	_joueur.velocity = Vector2.ZERO
	_joueur.set_physics_process(false)
	_joueur.modulate.a = 1.0
	terminer(reussi, score)


func _dessiner_couche() -> void:
	for sort in _sorts_ennemis:
		var p: Vector2 = sort["pos"]
		_couche.draw_circle(p, RAYON_SORT, Color("9B59B6"))
		_couche.draw_circle(p, RAYON_SORT * 0.5, Color("F5B700"))
	for p in _sorts_joueur:
		_couche.draw_circle(p, RAYON_SORT, Color("2E86DE"))
		_couche.draw_circle(p, RAYON_SORT * 0.5, Color.WHITE)

	# Barre de vie de l'adversaire
	var base := _adversaire.position + Vector2(-50, -110)
	_couche.draw_rect(Rect2(base, Vector2(100, 12)), Color(0, 0, 0, 0.6))
	var part := clampf(float(_vie_adversaire) / float(VIE_ADVERSAIRE), 0.0, 1.0)
	_couche.draw_rect(Rect2(base, Vector2(100.0 * part, 12)), Color("E4572E"))
