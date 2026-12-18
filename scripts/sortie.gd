class_name Sortie
extends Area2D
## Passage vers une autre scène. Se déclenche quand le joueur entre dans la zone.
##
## destination      : scène à rejoindre (fichier .tscn)
## point_arrivee    : nom du Marker2D où apparaît le joueur dans cette scène
## drapeau_requis   : drapeau à posséder pour passer (vide = toujours ouvert)
## message_bloque   : réplique affichée quand le passage est fermé

@export_file("*.tscn") var destination := ""
@export var point_arrivee := "Depart"
@export var libelle := "Sortie"
@export var drapeau_requis := ""
@export var message_bloque := "Ce passage est fermé pour le moment."
@export var taille := Vector2(160, 160)
## Faux = la zone reste active (collision) mais aucun carré n'est dessiné.
@export var zone_visible := true
## Marge (en pixels) autour de la zone : le passage s'active dès que le joueur
## s'approche à cette distance du bord.
@export var marge_approche := 0.0
## Affiche le nom du lieu (étiquette) quand le carré est invisible.
@export var afficher_etiquette := true
## Position de l'étiquette par rapport au centre de la zone.
@export var decalage_etiquette := Vector2(0, -80)
@export var taille_etiquette := 22
@export var couleur_fond_bloc := Color("F7EBCBD9")
@export var couleur_cadre := Color("D9A21B")
@export var couleur_texte := Color("1B1B3A")
@export var epaisseur_cadre := 4
@export var taille_texte := 24


var _joueur_dedans := false
var _initialise := false
var _verrouille := false
var _police: Font = load("res://fonts/MedievalSharp/MedievalSharp-Regular.ttf")


func _ready() -> void:
	var forme: CollisionShape2D = $Forme
	var rectangle := RectangleShape2D.new()
	rectangle.size = taille + Vector2.ONE * marge_approche * 2.0
	forme.shape = rectangle
	z_index = 10   # l'étiquette reste au-dessus du joueur
	_verrouille = _est_verrouille()
	queue_redraw()


func _est_verrouille() -> bool:
	return drapeau_requis != "" and not GameState.a_drapeau(drapeau_requis)


## Détection par la position du joueur : fonctionne même si les carrés sont
## invisibles et sans dépendre des couches de collision.
func _physics_process(_delta: float) -> void:
	var verrou := _est_verrouille()
	if verrou != _verrouille:
		_verrouille = verrou
		queue_redraw()
	var joueur := get_tree().get_first_node_in_group("joueur") as Node2D
	if joueur == null:
		return
	var local := to_local(joueur.global_position)
	var zone := Rect2(-taille / 2.0, taille).grow(marge_approche)
	var dedans := zone.has_point(local)
	# Première image : on mémorise l'état sans rien déclencher (le joueur peut
	# réapparaître juste à côté en revenant d'un lieu).
	if not _initialise:
		_initialise = true
		_joueur_dedans = dedans
		return
	if Dialogue.actif or Transition.occupe:
		return
	if dedans and not _joueur_dedans:
		_declencher()
	_joueur_dedans = dedans


func _declencher() -> void:
	if drapeau_requis != "" and not GameState.a_drapeau(drapeau_requis):
		Dialogue.dire("", message_bloque)
		return
	if destination == "":
		Dialogue.dire("", "Ce lieu reste à construire.")
		return
	GameState.point_arrivee = point_arrivee
	Transition.aller_vers(destination)


func _draw() -> void:
	if not zone_visible:
		if afficher_etiquette:
			_dessiner_etiquette()
		return
	var rect := Rect2(-taille / 2.0, taille)
	draw_rect(rect, couleur_fond_bloc)
	draw_rect(rect, couleur_cadre, false, epaisseur_cadre)
	draw_string(ThemeDB.fallback_font, Vector2(-taille.x / 2.0, 8), libelle,
			HORIZONTAL_ALIGNMENT_CENTER, taille.x, taille_texte, couleur_texte)


## Petite pancarte avec le nom du lieu ; elle est estompée tant que le lieu
## est verrouillé.
func _dessiner_etiquette() -> void:
	var police: Font = _police if _police != null else ThemeDB.fallback_font
	var dim := police.get_string_size(libelle, HORIZONTAL_ALIGNMENT_LEFT, -1, taille_etiquette)
	var marge := Vector2(14.0, 7.0)
	var boite := Rect2(decalage_etiquette - (dim + marge * 2.0) / 2.0, dim + marge * 2.0)
	var alpha := 0.6 if _verrouille else 1.0
	var cadre := Color(couleur_cadre, alpha)
	draw_rect(boite, Color(0.09, 0.09, 0.2, 0.85 * alpha))
	draw_rect(boite, cadre, false, 2.0)
	var bas := Vector2(decalage_etiquette.x, boite.end.y)
	draw_colored_polygon(PackedVector2Array([
			bas + Vector2(-7.0, 0.0), bas + Vector2(7.0, 0.0), bas + Vector2(0.0, 10.0)]), cadre)
	draw_string(police, boite.position + Vector2(marge.x, marge.y + police.get_ascent(taille_etiquette)),
			libelle, HORIZONTAL_ALIGNMENT_LEFT, -1, taille_etiquette, Color(0.97, 0.93, 0.8, alpha))
