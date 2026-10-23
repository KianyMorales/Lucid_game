extends StaticBody3D

# La silla del comedor con el abrigo y las bolsas (ver recuerdo.gd). La primera
# vez que se mira con E empieza el recuerdo; después solo se describe.

var recuerdo: Node

var texto_pista: String:
	get:
		return "" if recuerdo.activo else "[E] Mirar"


func interactuar() -> void:
	if recuerdo.ya_paso():
		var interfaz := get_tree().get_first_node_in_group("interfaz")
		if interfaz:
			interfaz.avisar("Un abrigo y unas bolsas de compras, vacías.")
		return
	recuerdo.empezar()
