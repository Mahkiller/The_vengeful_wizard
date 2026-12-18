extends Control
## Écran de fin de la démo : un texte défile sur un ciel étoilé.
##
## Touches : E / Espace / Entrée / Bas = accélérer, Échap = aller directement à la fin.
## Une fois le texte arrivé : Entrée ou Espace = rejouer, Échap = quitter.
##
## Pour changer le texte, modifie simplement la liste BLOCS ci-dessous :
## [texte, taille de police, couleur, nombre de lignes vides après le bloc].

const FOND := Color(0.035, 0.04, 0.10)
const CREME := "#F3E7C4"
const OR := "#E3B341"

const BLOCS := [
	["Varak est tombé.", 42, OR, 2],
	["Les trois artefacts brillent de nouveau entre les mains de Gary. La puissance d'autrefois coule à nouveau dans ses veines, et la Forêt des Ténèbres retient son souffle.", 28, CREME, 3],
	["Mais très loin, au-delà des montagnes d'Indeval, quelqu'un a senti la terre trembler.", 28, CREME, 1],
	["Dans son repaire, Voldax sourit. Son ancien frère d'armes approche enfin.", 28, CREME, 3],
	["Des portes oubliées vont s'ouvrir. Des secrets enfouis depuis des années vont remonter à la surface. Et Gary devra affronter une question qui le ronge : pourquoi celui qui l'a trahi n'a-t-il jamais pu se résoudre à l'abattre ?", 28, CREME, 3],
	["Car Voldax ne veut pas seulement le pouvoir. Il veut refaire le monde à son image, le rendre « parfait », quel qu'en soit le prix.", 28, CREME, 3],
	["Entre l'amitié d'hier et la guerre de demain, le destin d'Indeval se jouera lors d'un ultime affrontement.", 28, CREME, 5],
	["Mais ce que vous venez de vivre n'était qu'un avant-goût.", 32, OR, 2],
	["Cette aventure n'était qu'une démo.", 42, OR, 3],
	["Les terres d'Indeval cachent encore des lieux jamais explorés, des alliés inattendus et des ennemis plus redoutables encore.", 28, CREME, 3],
	["L'aventure ne fait que commencer.", 46, OR, 2],
	["La véritable histoire de Gary va bientôt commencer…", 34, CREME, 7],
	["THE VENGEFUL WIZARD", 66, OR, 1],
	["À suivre…", 36, CREME, 0],
]

## Vitesse de défilement (pixels par seconde).
@export var vitesse := 55.0
@export var musique: AudioStream = preload("res://sons/final_confrontation.mp3")

## Quand le bas du texte arrive à cette hauteur, le défilement s'arrête.
const HAUTEUR_ARRET := 430.0
const LARGEUR_TEXTE := 900.0

var _texte: RichTextLabel
var _invite_fin: Label
var _aide: Label
var _hauteur := 0.0
var _temps := 0.0
var _temps_fin := 0.0
var _fini := false
var _rejoue := false
var _etoiles: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Musique.jouer(musique)
	_creer_etoiles()
	_creer_texte()
	_creer_degrades()
	_creer_indications()
	# La hauteur réelle du texte n'est connue qu'après une image.
	await get_tree().process_frame
	await get_tree().process_frame
	_hauteur = maxf(_texte.get_content_height(), _texte.size.y)


func _creer_etoiles() -> void:
	var hasard := RandomNumberGenerator.new()
	hasard.seed = 1234
	for i in 90:
		_etoiles.append({
			"pos": Vector2(hasard.randf_range(0.0, 1280.0), hasard.randf_range(0.0, 720.0)),
			"rayon": hasard.randf_range(0.8, 2.0),
			"phase": hasard.randf_range(0.0, TAU),
			"vitesse": hasard.randf_range(0.6, 1.8),
		})


func _creer_texte() -> void:
	var police: Font = load("res://fonts/MedievalSharp/MedievalSharp-Regular.ttf")
	_texte = RichTextLabel.new()
	_texte.bbcode_enabled = true
	_texte.fit_content = true
	_texte.scroll_active = false
	_texte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if police != null:
		_texte.add_theme_font_override("normal_font", police)
	var bb := "[center]"
	for bloc in BLOCS:
		bb += "[font_size=%d][color=%s]%s[/color][/font_size]" % [bloc[1], bloc[2], bloc[0]]
		bb += "\n".repeat(bloc[3] + 1)
	bb += "[/center]"
	_texte.text = bb
	_texte.custom_minimum_size = Vector2(LARGEUR_TEXTE, 0.0)
	_texte.size = Vector2(LARGEUR_TEXTE, 10.0)
	_texte.position = Vector2((1280.0 - LARGEUR_TEXTE) / 2.0, 740.0)
	add_child(_texte)


## Fondus en haut et en bas de l'écran : le texte apparaît et disparaît en douceur.
func _creer_degrades() -> void:
	for haut in [true, false]:
		var degrade := Gradient.new()
		degrade.set_color(0, Color(FOND, 1.0))
		degrade.set_color(1, Color(FOND, 0.0))
		var texture := GradientTexture2D.new()
		texture.gradient = degrade
		texture.fill_from = Vector2(0.0, 0.0)
		texture.fill_to = Vector2(0.0, 1.0)
		texture.width = 8
		texture.height = 64
		var image := TextureRect.new()
		image.texture = texture
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_SCALE
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		image.size = Vector2(1280.0, 150.0)
		if haut:
			image.position = Vector2(0.0, 0.0)
		else:
			image.position = Vector2(0.0, 720.0 - 150.0)
			image.flip_v = true
		add_child(image)


func _creer_indications() -> void:
	var police: Font = load("res://fonts/MedievalSharp/MedievalSharp-Regular.ttf")
	_aide = Label.new()
	_aide.text = "Maintenez E ou Espace pour accélérer  -  Échap pour passer"
	_aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aide.add_theme_font_size_override("font_size", 16)
	_aide.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
	_aide.position = Vector2(0.0, 686.0)
	_aide.size = Vector2(1280.0, 24.0)
	add_child(_aide)

	_invite_fin = Label.new()
	_invite_fin.text = "Entrée : rejouer      Échap : quitter"
	_invite_fin.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if police != null:
		_invite_fin.add_theme_font_override("font", police)
	_invite_fin.add_theme_font_size_override("font_size", 24)
	_invite_fin.add_theme_color_override("font_color", Color(CREME))
	_invite_fin.position = Vector2(0.0, 600.0)
	_invite_fin.size = Vector2(1280.0, 36.0)
	_invite_fin.modulate.a = 0.0
	add_child(_invite_fin)


func _process(delta: float) -> void:
	_temps += delta
	queue_redraw()
	if _fini or _hauteur <= 0.0:
		return
	var acceleration := 1.0
	if Input.is_action_pressed("interagir") or Input.is_action_pressed("bas"):
		acceleration = 4.0
	_texte.position.y -= vitesse * acceleration * delta
	if _texte.position.y + _hauteur <= HAUTEUR_ARRET:
		_terminer_defilement()


func _terminer_defilement() -> void:
	if _fini:
		return
	_fini = true
	_temps_fin = _temps
	if _hauteur > 0.0:
		_texte.position.y = HAUTEUR_ARRET - _hauteur
	var apparition := create_tween()
	apparition.tween_property(_aide, "modulate:a", 0.0, 0.4)
	apparition.parallel().tween_property(_invite_fin, "modulate:a", 1.0, 1.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if not _fini:
			_terminer_defilement()
		else:
			get_tree().quit()
		return
	if _fini and not _rejoue and _temps - _temps_fin > 1.0 and event.is_action_pressed("interagir"):
		_rejoue = true
		GameState.reinitialiser()
		Transition.aller_vers("res://scenes/carte.tscn")


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), FOND)
	for etoile in _etoiles:
		var eclat := 0.35 + 0.65 * (0.5 + 0.5 * sin(_temps * etoile["vitesse"] + etoile["phase"]))
		draw_circle(etoile["pos"], etoile["rayon"], Color(1.0, 0.97, 0.85, eclat))
