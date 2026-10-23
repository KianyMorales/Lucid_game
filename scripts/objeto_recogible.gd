extends StaticBody3D

# Un objeto que el personaje puede tomar con E (la copia de la llave, el gancho...).
# Al tomarlo pasa a "lo que lleva" el personaje (GameState) y desaparece de la escena.

signal tomado

# el id que se guarda en GameState ("copia_llave", "gancho"...)
@export var objeto := ""
# cómo se muestra al mirarlo ("[E] Tomar <nombre>")
@export var nombre := ""
# algo más que se dice al tomarlo (por ejemplo, la fecha del recibo)
@export var detalle := ""

var texto_pista: String:
	get:
		return "[E] Tomar " + nombre


func interactuar() -> void:
	var estado := get_node_or_null("/root/GameState")
	if estado:
		estado.dar_objeto(objeto)
	var interfaz := get_tree().get_first_node_in_group("interfaz")
	if interfaz:
		var texto := "Tomaste " + nombre + "."
		if detalle != "":
			texto += " " + detalle
		# la primera vez, cómo se abre el inventario
		if estado and not estado.tiene("aviso_inventario"):
			estado.marcar("aviso_inventario")
			texto += "  Tab: inventario"
		interfaz.avisar(texto)
	var telemetria := get_node_or_null("/root/Telemetria")
	if telemetria:
		telemetria.registrar("objeto_tomado", {"objeto": objeto})
	tomado.emit()
	queue_free()
