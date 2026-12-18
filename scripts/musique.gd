extends Node
## Musique de fond (autoload « Musique »).

const PRINCIPALE := preload("res://sons/fondgeneral.mp3")

var _lecteur: AudioStreamPlayer


func _ready() -> void:
	_lecteur = AudioStreamPlayer.new()
	_lecteur.volume_db = -8.0
	add_child(_lecteur)
	_effets = AudioStreamPlayer.new()
	_effets.volume_db = -2.0
	add_child(_effets)
	jouer_principale()


## Remet le thème principal (sans le redémarrer s'il joue déjà).
func jouer_principale() -> void:
	jouer(PRINCIPALE)


## Lance une musique en boucle. Si c'est déjà celle-ci, elle continue sans redémarrer.
func jouer(flux: AudioStream) -> void:
	if flux == null:
		return
	if _lecteur.stream == flux and _lecteur.playing:
		return
	if "loop" in flux:
		flux.loop = true
	_lecteur.stream = flux
	_lecteur.play()

var _effets: AudioStreamPlayer


## Joue un bruitage court (victoire, défaite…) par-dessus la musique.
func jouer_effet(flux: AudioStream) -> void:
	if flux == null:
		return
	_effets.stream = flux
	_effets.play()



func arreter() -> void:
	_lecteur.stop()
