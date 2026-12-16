class_name Portail
extends Area2D

signal active


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(corps: Node2D) -> void:
	print("Portail : ", corps.name, " est entré")
	if Transition.occupe:
		print("Portail : transition occupée, on ignore")
		return
	if corps.is_in_group("joueur"):
		active.emit.call_deferred()  
