extends Node

# Escena de prueba de la tarea 4.5: el puzle 5, las dos capas, para jugarlo sin
# pasar por los actos anteriores.
# Se abre herramientas/escena_puzle_5.tscn en Godot y se presiona F6.
#
# - Empieza en el Acto III, dentro del cuarto de TV y libros (después del primer
#   destello). Al salir al pasillo alto empieza el puzle.
# - Las puertas del camino están abiertas, como quedan después de los puzles 1 a 4.
# - Al llegar a las cartas de la entrada aparece el Compañero en tamaño real.
#   El puzle 6 todavía no existe: ahí termina la prueba.
# No guarda la partida ni anota nada.

const CENTRO := Vector2(7.0, 6.0)

var escena: Node


func _ready() -> void:
	var estado := get_node("/root/GameState")
	estado.reiniciar()
	estado.restaurar({"acto": 3, "lucidez": 70.0, "banderas": {"puzle_puerta_codigo": true, "puzle_habitacion_cerrada": true,
			"puzle_platos": true, "puzle_cuadro": true, "escucho_golpes": true, "toco_la_puerta": true, "celular_aparecio": true}})
	escena = load("res://escenas/principal.tscn").instantiate()
	add_child(escena)
	await get_tree().process_frame
	await get_tree().process_frame
	escena.get_node("cuarto_tv").restaurar()   # el Compañero, solo en ventanas grandes
	for puerta in ["tv_libros", "escalera", "cocina", "puzle_1"]:
		escena.get_node("puertas/" + puerta).poner_como_estaba(false, true)
	var jugador: Node3D = escena.get_node("jugador")
	jugador.global_position = Vector3(4.5 - CENTRO.x, 3.05, CENTRO.y - 10.5)
	jugador.rotation.y = -PI / 2.0   # mira al este, hacia la puerta
	get_node("/root/GameState").puzle_resuelto.connect(_al_resolver)
	print("Escena de prueba: el puzle 5. Sal del cuarto de TV al pasillo para empezar.")


func _al_resolver(puzle: String, _camino: String) -> void:
	if puzle == "dos_capas":
		print("Puzle 5 resuelto (choques: %d, veces que se alejó: %d). Aquí seguirá el puzle 6." % [escena.get_node("puzle_5").choques, escena.get_node("puzle_5").perdidas])
