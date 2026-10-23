extends StaticBody3D

# La ranura de abajo de la puerta de la sala (puzle 2). Solo se puede usar si el
# personaje tiene el gancho en la mano y la puerta sigue cerrada con llave.

var puzle: Node

var texto_pista: String:
	get:
		var estado := get_node_or_null("/root/GameState")
		if puzle == null or estado == null or puzle.esta_resuelto() or not estado.tiene_en_mano(puzle.GANCHO):
			return ""
		return "[E] Meter el gancho por debajo de la puerta"


func interactuar() -> void:
	puzle.usar_gancho()
