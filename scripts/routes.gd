extends Node2D
## Réseau de routes de la carte : le joueur reste collé à ces tracés.
## Chaque enfant Line2D est une route (modifiable dans l'éditeur : déplace ou
## ajoute des points pour coller à la carte).
##
## afficher_routes : vrai pour voir les tracés en jeu (utile pour les régler).

@export var afficher_routes := false


func _ready() -> void:
	add_to_group("routes")
	for enfant in get_children():
		if enfant is Line2D:
			enfant.visible = afficher_routes


## Point de route le plus proche de la position globale donnée.
func projeter(position_globale: Vector2) -> Vector2:
	var meilleur := position_globale
	var distance_min := INF
	for enfant in get_children():
		if not (enfant is Line2D):
			continue
		var ligne := enfant as Line2D
		var points := ligne.points
		for i in range(points.size() - 1):
			var a := ligne.to_global(points[i])
			var b := ligne.to_global(points[i + 1])
			var q := Geometry2D.get_closest_point_to_segment(position_globale, a, b)
			var d := position_globale.distance_squared_to(q)
			if d < distance_min:
				distance_min = d
				meilleur = q
	return meilleur
