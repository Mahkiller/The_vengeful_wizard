extends Control
## Écran titre : Jouer, Paramètres (volume du son) et Quitter.
## Navigation : souris, ou flèches + Entrée. Échap ferme les paramètres.

const SCENE_JEU := "res://scenes/carte.tscn"
const FICHIER_REGLAGES := "user://reglages.cfg"
const IMAGE_TITRE := "res://images/ecran_titre.png"
const CREME := Color("F3E7C4")
const OR := Color("E3B341")
const VIOLET := Color("4A1D8C")
const NUIT := Color(0.07, 0.04, 0.16)

var _police: Font
var _menu: HBoxContainer
var _voile: ColorRect
var _centre: CenterContainer
var _curseur: HSlider
var _label_volume: Label
var _bouton_jouer: Button
var _bouton_parametres: Button
var _bouton_retour: Button
var _lance := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_police = load("res://fonts/MedievalSharp/MedievalSharp-Regular.ttf")
	_appliquer_volume(_charger_volume())
	Musique.jouer_principale()
	_creer_fond()
	_creer_menu()
	_creer_parametres()
	_bouton_jouer.grab_focus()


# --- Construction de l'interface -------------------------------------------

func _creer_fond() -> void:
	var image := TextureRect.new()
	image.texture = load(IMAGE_TITRE)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(image)
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Léger assombrissement en bas pour que les boutons restent lisibles.
	var degrade := Gradient.new()
	degrade.set_color(0, Color(NUIT, 0.0))
	degrade.set_color(1, Color(NUIT, 0.85))
	var texture := GradientTexture2D.new()
	texture.gradient = degrade
	texture.fill_from = Vector2(0.0, 0.0)
	texture.fill_to = Vector2(0.0, 1.0)
	texture.width = 8
	texture.height = 64
	var ombre := TextureRect.new()
	ombre.texture = texture
	ombre.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ombre.stretch_mode = TextureRect.STRETCH_SCALE
	ombre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ombre.position = Vector2(0.0, 520.0)
	ombre.size = Vector2(1280.0, 200.0)
	add_child(ombre)


func _creer_menu() -> void:
	_menu = HBoxContainer.new()
	_menu.alignment = BoxContainer.ALIGNMENT_CENTER
	_menu.add_theme_constant_override("separation", 32)
	_menu.position = Vector2(0.0, 628.0)
	_menu.size = Vector2(1280.0, 60.0)
	add_child(_menu)
	_bouton_jouer = _creer_bouton("Jouer", _on_jouer)
	_bouton_parametres = _creer_bouton("Paramètres", _ouvrir_parametres)
	_creer_bouton("Quitter", _on_quitter)


func _creer_bouton(texte: String, action: Callable) -> Button:
	var bouton := Button.new()
	bouton.text = texte
	bouton.custom_minimum_size = Vector2(230.0, 56.0)
	bouton.focus_mode = Control.FOCUS_ALL
	bouton.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_habiller_bouton(bouton, 28)
	bouton.pressed.connect(action)
	_menu.add_child(bouton)
	return bouton


func _habiller_bouton(bouton: Button, taille: int) -> void:
	if _police != null:
		bouton.add_theme_font_override("font", _police)
	bouton.add_theme_font_size_override("font_size", taille)
	bouton.add_theme_color_override("font_color", CREME)
	bouton.add_theme_color_override("font_hover_color", Color.WHITE)
	bouton.add_theme_color_override("font_focus_color", Color.WHITE)
	bouton.add_theme_color_override("font_pressed_color", OR)
	bouton.add_theme_color_override("font_disabled_color", Color(CREME, 0.4))
	bouton.add_theme_stylebox_override("normal", _style(Color(NUIT, 0.85), OR.darkened(0.25), 2))
	bouton.add_theme_stylebox_override("hover", _style(Color(VIOLET, 0.95), OR, 3))
	bouton.add_theme_stylebox_override("focus", _style(Color(VIOLET, 0.95), OR, 3))
	bouton.add_theme_stylebox_override("pressed", _style(Color(VIOLET.darkened(0.3), 1.0), OR, 3))
	bouton.add_theme_stylebox_override("disabled", _style(Color(NUIT, 0.5), Color(OR, 0.3), 2))


func _style(fond: Color, bordure: Color, epaisseur: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fond
	s.border_color = bordure
	s.set_border_width_all(epaisseur)
	s.set_corner_radius_all(8)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


func _creer_parametres() -> void:
	_voile = ColorRect.new()
	_voile.color = Color(0.0, 0.0, 0.0, 0.62)
	_voile.mouse_filter = Control.MOUSE_FILTER_STOP
	_voile.visible = false
	add_child(_voile)
	_voile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_centre = CenterContainer.new()
	_centre.visible = false
	add_child(_centre)
	_centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panneau := PanelContainer.new()
	var fond := _style(Color(NUIT, 0.97), OR, 3)
	fond.content_margin_left = 40
	fond.content_margin_right = 40
	fond.content_margin_top = 30
	fond.content_margin_bottom = 30
	fond.set_corner_radius_all(12)
	panneau.add_theme_stylebox_override("panel", fond)
	_centre.add_child(panneau)

	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 26)
	colonne.custom_minimum_size = Vector2(520.0, 0.0)
	panneau.add_child(colonne)

	var titre := Label.new()
	titre.text = "Paramètres"
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_habiller_label(titre, 38, OR)
	colonne.add_child(titre)

	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 18)
	colonne.add_child(ligne)

	var nom := Label.new()
	nom.text = "Volume"
	nom.custom_minimum_size = Vector2(110.0, 0.0)
	_habiller_label(nom, 26, CREME)
	ligne.add_child(nom)

	_curseur = HSlider.new()
	_curseur.min_value = 0.0
	_curseur.max_value = 100.0
	_curseur.step = 1.0
	_curseur.value = _charger_volume() * 100.0
	_curseur.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_curseur.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_curseur.custom_minimum_size = Vector2(250.0, 28.0)
	_curseur.value_changed.connect(_on_volume_change)
	ligne.add_child(_curseur)

	_label_volume = Label.new()
	_label_volume.custom_minimum_size = Vector2(70.0, 0.0)
	_label_volume.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label_volume.text = "%d %%" % int(_curseur.value)
	_habiller_label(_label_volume, 26, CREME)
	ligne.add_child(_label_volume)

	_bouton_retour = Button.new()
	_bouton_retour.text = "Retour"
	_bouton_retour.custom_minimum_size = Vector2(200.0, 52.0)
	_bouton_retour.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_bouton_retour.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_habiller_bouton(_bouton_retour, 26)
	_bouton_retour.pressed.connect(_fermer_parametres)
	colonne.add_child(_bouton_retour)


func _habiller_label(label: Label, taille: int, couleur: Color) -> void:
	if _police != null:
		label.add_theme_font_override("font", _police)
	label.add_theme_font_size_override("font_size", taille)
	label.add_theme_color_override("font_color", couleur)


# --- Actions ----------------------------------------------------------------

func _on_jouer() -> void:
	if _lance:
		return
	_lance = true
	GameState.reinitialiser()
	GameState.partie_demarree = true
	Transition.aller_vers(SCENE_JEU)


func _on_quitter() -> void:
	get_tree().quit()


func _ouvrir_parametres() -> void:
	_voile.visible = true
	_centre.visible = true
	for bouton in _menu.get_children():
		(bouton as Button).disabled = true
	_curseur.grab_focus()


func _fermer_parametres() -> void:
	_voile.visible = false
	_centre.visible = false
	for bouton in _menu.get_children():
		(bouton as Button).disabled = false
	_bouton_parametres.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if _centre != null and _centre.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_fermer_parametres()


# --- Volume (enregistré entre deux parties) ---------------------------------

func _on_volume_change(valeur: float) -> void:
	_label_volume.text = "%d %%" % int(valeur)
	_appliquer_volume(valeur / 100.0)
	_sauver_volume(valeur / 100.0)


func _appliquer_volume(lineaire: float) -> void:
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(lineaire, 0.0001)))
	AudioServer.set_bus_mute(bus, lineaire <= 0.001)


func _charger_volume() -> float:
	var config := ConfigFile.new()
	if config.load(FICHIER_REGLAGES) != OK:
		return 1.0
	return clampf(float(config.get_value("audio", "volume", 1.0)), 0.0, 1.0)


func _sauver_volume(lineaire: float) -> void:
	var config := ConfigFile.new()
	config.load(FICHIER_REGLAGES)
	config.set_value("audio", "volume", lineaire)
	config.save(FICHIER_REGLAGES)
