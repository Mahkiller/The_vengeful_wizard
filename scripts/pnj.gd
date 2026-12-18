class_name Pnj
extends Interactif
## Personnage non joueur. Une pression sur E lance son dialogue.
##
## dialogue_id    : dialogue joué par défaut (identifiant dans dialogues.json)
## dialogue_apres : dialogue joué quand le drapeau « drapeau_apres » est posé
##                  (par exemple après la réussite d'un minijeu)

@export var nom_affiche := "PNJ"
@export var dialogue_id := ""
@export var dialogue_apres := ""
@export var drapeau_apres := ""
@export var couleur := Color("E4572E")
## Scène lancée juste après le dialogue « dialogue_apres » (vide = aucune).
## Sert à enchaîner sur l'écran de fin.
@export_file("*.tscn") var scene_fin := ""


func interagir() -> void:
	var id := dialogue_id
	var apres := false
	if dialogue_apres != "" and GameState.a_drapeau(drapeau_apres):
		id = dialogue_apres
		apres = true
	if id != "":
		await Dialogue.jouer(id)
		if apres and scene_fin != "":
			Transition.aller_vers(scene_fin)


func _ready() -> void:
	# Ajoute un corps statique pour bloquer le joueur (le Area2D seul ne bloque pas)
	var corps := StaticBody2D.new()
	var forme := CollisionShape2D.new()
	var cercle := CircleShape2D.new()
	cercle.radius = 32.0
	forme.shape = cercle
	corps.add_child(forme)
	add_child(corps)


func _draw() -> void:
	_dessiner_invite()
