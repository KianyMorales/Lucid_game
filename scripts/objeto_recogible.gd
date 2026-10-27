extends StaticBody3D

# Un objeto que el personaje puede tomar con E (la copia de la llave, el gancho...).
# Al tomarlo pasa a "lo que lleva" el personaje (GameState) y desaparece de la escena.
# Queda anotado ("tomado_<objeto>"): al continuar una partida guardada no vuelve a aparecer.

signal tomado

# el id que se guarda en GameState ("copia_llave", "gancho"...)
@export var objeto := ""
# cómo se muestra al mirarlo ("[E] Tomar <nombre>")
@export var nombre := ""
# algo más que se dice al tomarlo
@export var detalle := ""

var texto_pista: String:
	get:
		return "[E] Tomar " + nombre


func _ready() -> void:
	add_to_group("restaurable")


# Al continuar una partida guardada (guardado.gd): si ya se había tomado, no está.
func restaurar() -> void:
	var estado := get_node_or_null("/root/GameState")
	if estado and estado.tiene("tomado_" + objeto):
		queue_free()


func interactuar() -> void:
	var estado := get_node_or_null("/root/GameState")
	if estado:
		estado.dar_objeto(objeto)
		estado.marcar("tomado_" + objeto)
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
