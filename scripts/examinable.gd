extends StaticBody3D

# Algo que se puede mirar con E (una cama, un escritorio...). No es un puzle:
# muestra una línea corta que lo describe y, la primera vez, suena un pensamiento.
# Sirve para que el lugar cuente la historia mientras se recorre.

signal mirado

@export var descripcion := ""
# id de un pensamiento de pensamientos_frases.gd ("" = ninguno)
@export var pensamiento := ""

var texto_pista := "[E] Mirar"
var veces := 0


func interactuar() -> void:
	veces += 1
	var interfaz := get_tree().get_first_node_in_group("interfaz")
	if interfaz and descripcion != "":
		interfaz.avisar(descripcion)
	if veces == 1 and pensamiento != "":
		var pensamientos := get_tree().get_first_node_in_group("pensamientos")
		if pensamientos:
			pensamientos.decir(pensamiento)
	var telemetria := get_node_or_null("/root/Telemetria")
	if telemetria:
		telemetria.registrar("mirar", {"objeto": String(name)})
	mirado.emit()
