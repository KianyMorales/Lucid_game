extends Node

# Escena de prueba del comienzo del puzle 6 (tarea 4.6): el celular rechaza a la
# persona y la puerta del dormitorio se cierra con candado.
# Se abre herramientas/escena_puzle_6.tscn en Godot y se presiona F6.
#
# - Empieza en el Acto III, con el puzle 5 recién resuelto: en el pasillo, cerca
#   de la puerta del dormitorio (abierta). El celular vibra sobre la mesita.
# - Al intentar tomarlo (E), la empujan hasta el pasillo y aparece el candado.
# - El candado abre con 1203 y empiezan los tres momentos. Las cartas, la foto y
#   la contraseña del celular todavía no existen: ahí termina la prueba.
# No guarda la partida ni anota nada.

const CENTRO := Vector2(7.0, 6.0)

var escena: Node


func _ready() -> void:
	var estado := get_node("/root/GameState")
	estado.reiniciar()
	estado.restaurar({"acto": 3, "lucidez": 75.0, "banderas": {"puzle_puerta_codigo": true, "puzle_habitacion_cerrada": true,
			"puzle_platos": true, "puzle_cuadro": true, "escucho_golpes": true, "toco_la_puerta": true, "puzle_dos_capas": true}})
	escena = load("res://escenas/principal.tscn").instantiate()
	add_child(escena)
	await get_tree().process_frame
	await get_tree().process_frame
	escena.get_node("puertas/dormitorio").poner_como_estaba(false, true)
	var jugador: Node3D = escena.get_node("jugador")
	jugador.global_position = Vector3(6.5 - CENTRO.x, 0.05, CENTRO.y - 9.0)
	jugador.rotation.y = -PI / 2.0   # mira al este, hacia la puerta del dormitorio
	escena.get_node("momentos").vibracion.play()
	escena.get_node("momentos").frente_al_celular.connect(func(): print("Frente al celular. Aquí seguirá el paso 3 (la contraseña CERCA)."))
	print("Escena de prueba: el puzle 6. Entra al dormitorio e intenta tomar el celular. El candado abre con 1203.")
