extends Node

# Escena de prueba del final (tarea 4.3).
# Se abre herramientas/escena_final.tscn en Godot y se presiona F6.
#
# - Empieza frente al celular, en el paso 3 del puzle 6 (los pensamientos al
#   máximo). Con E se abre la contraseña: CERCA.
# - Entra una llamada: "[E] Contestar". Después, la barra de silencio: mantener
#   presionada la barra espaciadora hasta llenarla y soltarla.
# - Al terminar se ve la pantalla de recursos de ayuda; "Cerrar el juego" cierra
#   la prueba.
# No guarda la partida ni anota nada.

const CENTRO := Vector2(7.0, 6.0)

var escena: Node


func _ready() -> void:
	var estado := get_node("/root/GameState")
	estado.reiniciar()
	estado.restaurar({"acto": 3, "lucidez": 90.0, "banderas": {"puzle_puerta_codigo": true, "puzle_habitacion_cerrada": true,
			"puzle_platos": true, "puzle_cuadro": true, "escucho_golpes": true, "toco_la_puerta": true, "puzle_dos_capas": true,
			"celular_rechazado": true, "sentido_mirar": true, "sentido_tocar": true, "sentido_escuchar": true,
			"cartas_ordenadas": true, "candado_del_celular_abierto": true}})
	escena = load("res://escenas/principal.tscn").instantiate()
	add_child(escena)
	await get_tree().process_frame
	await get_tree().process_frame
	var puzle: Node = escena.get_node("puzle_6")
	escena.get_node("puertas/dormitorio").poner_como_estaba(false, true)
	puzle.restaurar()
	var momentos: Node = escena.get_node("momentos")
	momentos.empezar()
	momentos._momento_3()
	var jugador: Node3D = escena.get_node("jugador")
	jugador.global_position = Vector3(10.0 - CENTRO.x, 0.05, CENTRO.y - 10.9)
	var celular: Vector3 = momentos.celular.global_position
	jugador.look_at(Vector3(celular.x, jugador.global_position.y, celular.z))
	puzle.final_del_juego.terminado.connect(func(): print("Terminó el final. Aquí seguirá el epílogo (tarea 4.4)."))
	print("Escena de prueba: el final. Mira el celular, presiona E y escribe CERCA.")
