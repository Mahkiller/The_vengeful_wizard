extends Minijeu
## Minijeu : l'énigme du château.
## 1. Le joueur marche jusqu'au chevalier et lui parle (E).
## 2. À la fin de son dialogue, les énigmes s'affichent :
##    haut / bas pour choisir, E pour valider. Il faut SEUIL bonnes réponses.

enum Phase { ATTENTE, QUIZZ, FIN }

const SEUIL := 3
const NB_QUESTIONS := 4

# Toutes les questions disponibles, organisées par catégorie
const QUESTIONS_FANTASY := [
	{"question": "Quelle créature légendaire renaît de ses propres cendres ?", "reponses": ["Griffon", "Phénix", "Dragon", "Chimère"], "bonne": 1},
	{"question": "Comment appelle-t-on généralement le royaume des morts dans les mythologies fantastiques ?", "reponses": ["Olympe", "Eldorado", "Enfers", "Atlantide"], "bonne": 2},
	{"question": "Quelle créature est traditionnellement connue pour garder les trésors et les montagnes ?", "reponses": ["Dragon", "Centaure", "Sirène", "Gobelin"], "bonne": 0},
	{"question": "Dans les légendes, quelle arme est souvent associée au roi Arthur ?", "reponses": ["Gungnir", "Excalibur", "Mjölnir", "Durandal"], "bonne": 1},
	{"question": "Quelle race fantastique est généralement associée aux forêts, à la longévité et au tir à l'arc ?", "reponses": ["Nains", "Orcs", "Elfes", "Trolls"], "bonne": 2},
]

const QUESTIONS_MAGIE := [
	{"question": "Quel élément est généralement associé aux sorts de pyromancie ?", "reponses": ["Eau", "Feu", "Terre", "Vent"], "bonne": 1},
	{"question": "Comment appelle-t-on un objet magique renfermant une partie de l'âme d'un sorcier ?", "reponses": ["Grimoire", "Talisman", "Horcruxe", "Sceptre"], "bonne": 2},
	{"question": "Quel objet utilise traditionnellement un magicien pour canaliser sa magie ?", "reponses": ["Baguette", "Bouclier", "Boussole", "Lanterne"], "bonne": 0},
	{"question": "Quel terme désigne l'art de transformer une matière en une autre dans les traditions magiques ?", "reponses": ["Divination", "Nécromancie", "Télékinésie", "Alchimie"], "bonne": 3},
	{"question": "Quel est le nom de la magie permettant de prédire l'avenir ?", "reponses": ["Illusion", "Divination", "Invocation", "Transmutation"], "bonne": 1},
]

const QUESTIONS_JEUX := [
	{"question": "Dans The Legend of Zelda, quel est le nom du héros principal ?", "reponses": ["Zelda", "Ganondorf", "Link", "Epona"], "bonne": 2},
	{"question": "Dans Dark Souls, quelle caractéristique permet principalement d'augmenter les points de vie ?", "reponses": ["Vigueur", "Force", "Foi", "Chance"], "bonne": 0},
	{"question": "Quel studio est à l'origine de la série The Witcher ?", "reponses": ["Ubisoft", "CD Projekt Red", "FromSoftware", "Rockstar Games"], "bonne": 1},
	{"question": "Dans Minecraft, quel matériau est nécessaire pour fabriquer une table d'enchantement ?", "reponses": ["Fer", "Or", "Diamant", "Cuivre"], "bonne": 2},
	{"question": "Dans God of War, quel est le nom du fils de Kratos dans les jeux nordiques ?", "reponses": ["Baldur", "Mimir", "Thor", "Atreus"], "bonne": 3},
]

const QUESTIONS_CODE := [
	{"question": "Quel langage est principalement utilisé pour développer des applications Android natives ?", "reponses": ["Kotlin", "HTML", "SQL", "CSS"], "bonne": 0},
	{"question": "En Java, quel mot-clé permet de créer une nouvelle instance d'une classe ?", "reponses": ["class", "new", "static", "return"], "bonne": 1},
	{"question": "Que signifie HTML ?", "reponses": ["High Text Machine Language", "Hyper Tool Markup Language", "HyperText Markup Language", "Home Text Modern Language"], "bonne": 2},
	{"question": "Quel symbole est utilisé pour commencer un commentaire sur une seule ligne en Java ?", "reponses": ["##", "<!--", "**", "//"], "bonne": 3},
	{"question": "Quel est le résultat de cette expression en Java : 5 + 3 * 2 ?", "reponses": ["16", "11", "13", "10"], "bonne": 1},
]
const MUSIQUE := preload("res://sons/donjon.mp3")

var _enigmes_selectionnees: Array = []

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
	Musique.jouer(MUSIQUE)
	RenderingServer.set_default_clear_color(Color("1B1B3A"))
	process_physics_priority = 1   # s'exécute après le joueur

	# Sélectionner 4 questions aléatoires (1-2 de chaque catégorie)
	_selectionner_questions()

	# Arturite parle ; quand son dialogue se termine, le quizz commence.
	_pnj.nom_affiche = "Arturite"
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


func _selectionner_questions() -> void:
	# Sélectionner 1 question de chaque catégorie
	var categories := [QUESTIONS_FANTASY, QUESTIONS_MAGIE, QUESTIONS_JEUX, QUESTIONS_CODE]
	_enigmes_selectionnees.clear()
	
	for categorie in categories:
		var copie: Array = (categorie as Array).duplicate()
		copie.shuffle()
		_enigmes_selectionnees.append(copie[0])
	
	# Mélanger l'ordre des questions
	_enigmes_selectionnees.shuffle()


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
		_choix = (_choix + 3) % 4  # 4 choix maintenant
		_ui.queue_redraw()
	elif event.is_action_pressed("bas"):
		_choix = (_choix + 1) % 4  # 4 choix maintenant
		_ui.queue_redraw()
	elif event.is_action_pressed("interagir"):
		_valider()


func _valider() -> void:
	var enigme: Dictionary = _enigmes_selectionnees[_numero]
	if _choix == enigme["bonne"]:
		_score += 1
		_message = "Bonne réponse !"
	else:
		_message = "Mauvaise réponse…"
	_numero += 1
	_choix = 0
	if _numero >= _enigmes_selectionnees.size():
		_phase = Phase.FIN
		terminer(_score >= SEUIL, _score)
	_ui.queue_redraw()


func _dessiner_quizz() -> void:
	var police := ThemeDB.fallback_font

	# Panneau sombre sous Arturite, pour que le texte soit lisible
	_ui.draw_rect(Rect2(60, 290, 1160, 420), Color(0.07, 0.07, 0.2, 0.88))

	var numero_affiche := mini(_numero + 1, _enigmes_selectionnees.size())
	_ui.draw_string(police, Vector2(0, 322),
			"Question %d / %d     Bonnes réponses : %d" % [numero_affiche, _enigmes_selectionnees.size(), _score],
			HORIZONTAL_ALIGNMENT_CENTER, 1280, 22, Color("F5B700"))

	if _numero < _enigmes_selectionnees.size():
		var enigme: Dictionary = _enigmes_selectionnees[_numero]
		_ui.draw_multiline_string(police, Vector2(100, 360), str(enigme["question"]),
				HORIZONTAL_ALIGNMENT_CENTER, 1080, 28, -1, Color.WHITE)
		var reponses: Array = enigme["reponses"]
		for i in reponses.size():
			var rect := Rect2(240, 416 + i * 54, 800, 46)
			var fond := Color("76B729") if i == _choix else Color("3D3D6B")
			_ui.draw_rect(rect, fond)
			_ui.draw_string(police, Vector2(rect.position.x, rect.position.y + 32),
					str(reponses[i]), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 24, Color.WHITE)

	_ui.draw_string(police, Vector2(0, 660), _message,
			HORIZONTAL_ALIGNMENT_CENTER, 1280, 26, Color("F5B700"))
	_ui.draw_string(police, Vector2(0, 695), "Haut / bas pour choisir, E pour valider",
			HORIZONTAL_ALIGNMENT_CENTER, 1280, 20, Color(1, 1, 1, 0.7))
