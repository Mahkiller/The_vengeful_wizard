extends Minijeu
## Minijeu : l'énigme du château.
## 1. Le joueur marche jusqu'au chevalier et lui parle (E).
## 2. À la fin de son dialogue, les énigmes s'affichent :
##    haut / bas pour choisir, E pour valider. Il faut SEUIL bonnes réponses.

enum Phase { ATTENTE, QUIZZ, FIN }

const SEUIL := 2

const ENIGMES := [
	{
		"question": "Plus on m'enlève de terre, plus je deviens grand. Que suis-je ?",
		"reponses": ["Une montagne", "Une ombre", "Un trou"],
		"bonne": 2,
	},
	{
		"question": "J'ai des villes sans maisons, des forêts sans arbres et de l'eau sans poissons. Que suis-je ?",
		"reponses": ["Un rêve", "Une carte", "Un livre de contes"],
		"bonne": 1,
	},
	{
		"question": "Je parle sans bouche et j'entends sans oreilles. Que suis-je ?",
		"reponses": ["Un écho", "Un perroquet", "Un miroir"],
		"bonne": 0,
	},
]

@onready var _joueur: Joueur = $Joueur
@onready var _pnj: Pnj = $Pnj

var _phase := Phase.ATTENTE
var _numero := 0
var _choix := 0
var _score := 0
var _message := ""
var _ui: Node2D       # dessine le quizz AU-DESSUS du décor
var _aide: Label


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("1B1B3A"))
	process_physics_priority = 1   # s'exécute après le joueur

	# Le chevalier parle ; quand son dialogue se termine, le quizz commence.
	_pnj.nom_affiche = "Le chevalier"
	_pnj.dialogue_id = "quizz_chevalier"
	Dialogue.dialogue_fini.connect(_demarrer_quizz, CONNECT_ONE_SHOT)

	# Calque d'interface : sans lui, le fond du château recouvre le dessin.
	var couche := CanvasLayer.new()
	couche.layer = 5
	add_child(couche)

	_ui = Node2D.new()
	_ui.visible = false
	_ui.draw.connect(_dessiner_quizz)
	couche.add_child(_ui)

	_aide = Label.new()
	_aide.text = "Va parler au chevalier (E) pour commencer l'épreuve"
	_aide.position = Vector2(0, 30)
	_aide.size = Vector2(1280, 40)
	_aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aide.add_theme_font_size_override("font_size", 26)
	_aide.add_theme_color_override("font_color", Color.WHITE)
	_aide.add_theme_color_override("font_outline_color", Color("222E76"))
	_aide.add_theme_constant_override("outline_size", 8)
	couche.add_child(_aide)


func _physics_process(_delta: float) -> void:
	# Pas de murs dans cette scène : on garde le joueur à l'écran.
	if _phase == Phase.ATTENTE:
		_joueur.position = _joueur.position.clamp(Vector2(30, 30), Vector2(1250, 690))


func _demarrer_quizz() -> void:
	_phase = Phase.QUIZZ
	_aide.visible = false
	# Le joueur disparaît et ne réagit plus aux touches pendant les énigmes.
	_pnj.set_proche(false)
	_joueur.velocity = Vector2.ZERO
	_joueur.set_physics_process(false)
	_joueur.set_process_unhandled_input(false)
	_joueur.visible = false
	_ui.visible = true
	_ui.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _phase != Phase.QUIZZ:
		return
	if event.is_action_pressed("haut"):
		_choix = (_choix + 2) % 3
		_ui.queue_redraw()
	elif event.is_action_pressed("bas"):
		_choix = (_choix + 1) % 3
		_ui.queue_redraw()
	elif event.is_action_pressed("interagir"):
		_valider()


func _valider() -> void:
	var enigme: Dictionary = ENIGMES[_numero]
	if _choix == enigme["bonne"]:
		_score += 1
		_message = "Bonne réponse !"
	else:
		_message = "Mauvaise réponse…"
	_numero += 1
	_choix = 0
	if _numero >= ENIGMES.size():
		_phase = Phase.FIN
		terminer(_score >= SEUIL, _score)
	_ui.queue_redraw()


func _dessiner_quizz() -> void:
	var police := ThemeDB.fallback_font

	# Panneau sombre sous le chevalier, pour que le texte soit lisible
	_ui.draw_rect(Rect2(60, 290, 1160, 420), Color(0.07, 0.07, 0.2, 0.88))

	var numero_affiche := mini(_numero + 1, ENIGMES.size())
	_ui.draw_string(police, Vector2(0, 328),
			"Énigme %d / %d     Bonnes réponses : %d" % [numero_affiche, ENIGMES.size(), _score],
			HORIZONTAL_ALIGNMENT_CENTER, 1280, 22, Color("F5B700"))

	if _numero < ENIGMES.size():
		var enigme: Dictionary = ENIGMES[_numero]
		_ui.draw_multiline_string(police, Vector2(100, 375), str(enigme["question"]),
				HORIZONTAL_ALIGNMENT_CENTER, 1080, 28, -1, Color.WHITE)
		var reponses: Array = enigme["reponses"]
		for i in reponses.size():
			var rect := Rect2(290, 440 + i * 62, 700, 52)
			var fond := Color("76B729") if i == _choix else Color("3D3D6B")
			_ui.draw_rect(rect, fond)
			_ui.draw_string(police, Vector2(rect.position.x, rect.position.y + 36),
					str(reponses[i]), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 26, Color.WHITE)
	
		

	_ui.draw_string(police, Vector2(0, 660), _message,
			HORIZONTAL_ALIGNMENT_CENTER, 1280, 26, Color("F5B700"))
	_ui.draw_string(police, Vector2(0, 695), "Haut / bas pour choisir, E pour valider",
			HORIZONTAL_ALIGNMENT_CENTER, 1280, 20, Color(1, 1, 1, 0.7))
