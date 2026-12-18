extends CanvasLayer
## Boîte de dialogue globale (autoload « Dialogue »).
##
## Usage :
##   await Dialogue.jouer("id_du_dialogue")        # lit res://dialogues/dialogues.json
##   await Dialogue.dire("Nom", "Une réplique")    # réplique rapide, sans fichier
##
## Format JSON supporté — chaque entrée « lignes » peut contenir :
##   { "nom": "Gary", "texte": "Bonjour." }
##
## Portraits : une image dans res://images/images_perso/ est choisie selon le nom.

signal dialogue_fini

const FICHIER := "res://dialogues/dialogues.json"

## Associe chaque nom de personnage à son fichier sprite.
const PORTRAITS := {
	"Gary":      "res://images/images_perso/harry3.png",
	"Lumis":     "res://images/images_perso/elf.png",
	"Arturite":  "res://images/images_perso/chevalier.png",
	"Varak":     "res://images/images_perso/evil.png",
	"Narrateur": "",
}

## Vrai pendant qu'un dialogue est affiché.
var actif := false

var _donnees: Dictionary = {}
var _lignes: Array = []
var _index := 0
var _effets: Dictionary = {}

# Nœuds UI
var _panneau: PanelContainer
var _portrait: TextureRect
var _label_nom: Label
var _label_texte: Label
var _tween: Tween

# Cache des textures déjà chargées
var _cache_textures: Dictionary = {}


func _ready() -> void:
	layer = 50
	_charger()
	_construire()
	_panneau.visible = false


func jouer(id: String) -> void:
	if not _donnees.has(id):
		push_warning("Dialogue introuvable : " + id)
		return
	var d: Dictionary = _donnees[id]
	var lignes: Array = d.get("lignes", [])
	await _jouer_lignes(lignes, d)


func dire(nom: String, texte: String) -> void:
	var ligne := {"nom": nom, "texte": texte}
	await _jouer_lignes([ligne], {})


func _jouer_lignes(lignes: Array, effets: Dictionary) -> void:
	if actif or lignes.is_empty():
		return
	actif = true
	_lignes = lignes
	_effets = effets
	_index = 0
	_panneau.visible = true
	_afficher_ligne()
	await dialogue_fini


func _afficher_ligne() -> void:
	var entree = _lignes[_index]
	var nom := ""
	var texte := ""

	# Supporte { "nom": "...", "texte": "..." }
	if entree is Dictionary:
		nom = str(entree.get("nom", ""))
		texte = str(entree.get("texte", ""))
	else:
		texte = str(entree)

	# Nom et portrait
	_label_nom.text = nom
	_label_nom.visible = nom != "" and nom != "Narrateur"
	_mettre_a_jour_portrait(nom)

	# Texte avec effet machine à écrire
	_label_texte.text = texte
	_label_texte.visible_ratio = 0.0
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_label_texte, "visible_ratio", 1.0, maxf(0.3, texte.length() * 0.025))


func _mettre_a_jour_portrait(nom: String) -> void:
	if nom == "" or nom == "Narrateur" or not PORTRAITS.has(nom):
		_portrait.visible = false
		return

	var chemin: String = PORTRAITS[nom]
	if chemin == "":
		_portrait.visible = false
		return

	if not _cache_textures.has(chemin):
		_cache_textures[chemin] = load(chemin)

	_portrait.texture = _cache_textures[chemin]
	_portrait.visible = true


func _input(event: InputEvent) -> void:
	if not actif:
		return
	if event.is_action_pressed("interagir"):
		get_viewport().set_input_as_handled()
		if _label_texte.visible_ratio < 1.0:
			_tween.kill()
			_label_texte.visible_ratio = 1.0
		else:
			_index += 1
			if _index >= _lignes.size():
				_terminer()
			else:
				_afficher_ligne()


func _terminer() -> void:
	_panneau.visible = false
	actif = false
	if _effets.has("pose_drapeau"):
		GameState.poser_drapeau(str(_effets["pose_drapeau"]))
	if _effets.has("donne_objet"):
		GameState.ajouter_objet(str(_effets["donne_objet"]))
	dialogue_fini.emit()


func _charger() -> void:
	if not FileAccess.file_exists(FICHIER):
		push_warning("Fichier de dialogues introuvable : " + FICHIER)
		return
	var fichier := FileAccess.open(FICHIER, FileAccess.READ)
	var resultat = JSON.parse_string(fichier.get_as_text())
	if resultat is Dictionary:
		_donnees = resultat
	else:
		push_error("dialogues.json est invalide : vérifiez les virgules et les guillemets.")


func _construire() -> void:
	# --- Panneau principal ---
	_panneau = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("1a1f3a")
	style.set_corner_radius_all(14)
	style.set_content_margin_all(0)
	_panneau.add_theme_stylebox_override("panel", style)
	add_child(_panneau)
	_panneau.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_panneau.offset_left = 30
	_panneau.offset_right = -30
	_panneau.offset_top = -190
	_panneau.offset_bottom = -20
	_panneau.grow_vertical = Control.GROW_DIRECTION_BEGIN

	# --- Disposition horizontale : portrait | texte ---
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 0)
	_panneau.add_child(hbox)

	# Portrait à gauche
	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(140, 160)
	_portrait.expand_mode = TextureRect.EXPAND_FIT_HEIGHT_PROPORTIONAL
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.visible = false
	var style_portrait := StyleBoxFlat.new()
	style_portrait.bg_color = Color("111528")
	style_portrait.set_corner_radius_all(14)
	# pas de add_theme_stylebox ici, on enveloppe dans un MarginContainer
	var conteneur_portrait := MarginContainer.new()
	conteneur_portrait.add_theme_constant_override("margin_top", 10)
	conteneur_portrait.add_theme_constant_override("margin_bottom", 10)
	conteneur_portrait.add_theme_constant_override("margin_left", 12)
	conteneur_portrait.add_theme_constant_override("margin_right", 0)
	conteneur_portrait.custom_minimum_size = Vector2(140, 0)
	conteneur_portrait.add_child(_portrait)
	hbox.add_child(conteneur_portrait)

	# Zone texte à droite
	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 4)
	var marge_texte := MarginContainer.new()
	marge_texte.add_theme_constant_override("margin_top", 14)
	marge_texte.add_theme_constant_override("margin_bottom", 10)
	marge_texte.add_theme_constant_override("margin_left", 16)
	marge_texte.add_theme_constant_override("margin_right", 20)
	marge_texte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	marge_texte.add_child(vbox)
	hbox.add_child(marge_texte)

	# Nom du personnage
	_label_nom = Label.new()
	_label_nom.add_theme_font_size_override("font_size", 22)
	_label_nom.add_theme_color_override("font_color", Color("76B729"))
	_label_nom.add_theme_color_override("font_outline_color", Color("0a0d1a"))
	_label_nom.add_theme_constant_override("outline_size", 4)
	vbox.add_child(_label_nom)

	# Séparateur sous le nom
	var sep := HSeparator.new()
	sep.add_theme_color_override("color", Color("2a3060"))
	vbox.add_child(sep)

	# Texte de la réplique
	_label_texte = Label.new()
	_label_texte.add_theme_font_size_override("font_size", 24)
	_label_texte.add_theme_color_override("font_color", Color.WHITE)
	_label_texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label_texte.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_label_texte.custom_minimum_size = Vector2(0, 70)
	vbox.add_child(_label_texte)

	# Indication touche
	var aide := Label.new()
	aide.text = "[ E  /  Espace  /  Entrée ]"
	aide.add_theme_font_size_override("font_size", 14)
	aide.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
	aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vbox.add_child(aide)
