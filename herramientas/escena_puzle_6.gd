extends Node

# Escena de prueba del puzle 6 (tarea 4.6): el celular, de punta a punta.
# Se abre herramientas/escena_puzle_6.tscn en Godot y se presiona F6.
#
# - Empieza en el Acto III, con el puzle 5 recién resuelto: en el pasillo, cerca
#   de la puerta del dormitorio (abierta). El celular vibra sobre la mesita.
# - Al intentar tomarlo (E), la empujan hasta el pasillo y aparece el candado.
# - Paso 1: en la sala (piso 1, al sur), mirar por la ventana grande, tocar la
#   tierra de la planta y escuchar la lluvia en la ventana oeste.
# - Paso 2: las cartas de la entrada (de la más vieja a la más nueva) y la foto de
#   la sala. El candado abre con 1203 y empiezan los tres momentos.
# - Paso 3: frente al celular, la contraseña CERCA. Ahí empezará el final (tarea
#   4.3): por ahora la prueba termina.
# - Con "-- --paso2" o "-- --paso3" empieza en ese paso (sin hacer los anteriores).
# No guarda la partida ni anota nada.

const CENTRO := Vector2(7.0, 6.0)

var escena: Node


func _ready() -> void:
	var argumentos := OS.get_cmdline_user_args()
	var banderas := {"puzle_puerta_codigo": true, "puzle_habitacion_cerrada": true, "puzle_platos": true, "puzle_cuadro": true,
			"escucho_golpes": true, "toco_la_puerta": true, "puzle_dos_capas": true}
	if "--paso2" in argumentos or "--paso3" in argumentos:
		for bandera in ["celular_rechazado", "sentido_mirar", "sentido_tocar", "sentido_escuchar"]:
			banderas[bandera] = true
	if "--paso3" in argumentos:
		banderas["cartas_ordenadas"] = true
		banderas["candado_del_celular_abierto"] = true
	var estado := get_node("/root/GameState")
	estado.reiniciar()
	estado.restaurar({"acto": 3, "lucidez": 75.0, "banderas": banderas})
	escena = load("res://escenas/principal.tscn").instantiate()
	add_child(escena)
	await get_tree().process_frame
	await get_tree().process_frame
	var puzle: Node = escena.get_node("puzle_6")
	escena.get_node("puertas/dormitorio").poner_como_estaba(false, true)
	puzle.restaurar()
	var jugador: Node3D = escena.get_node("jugador")
	jugador.global_position = Vector3(6.5 - CENTRO.x, 0.05, CENTRO.y - 9.0)
	jugador.rotation.y = -PI / 2.0   # mira al este, hacia la puerta del dormitorio
	escena.get_node("momentos").vibracion.play()
	escena.get_node("momentos").frente_al_celular.connect(func(): print("Frente al celular: la contraseña es CERCA."))
	puzle.desbloqueado.connect(func(): print("Celular desbloqueado. Aquí seguirá el final (tarea 4.3)."))
	if "--paso3" in argumentos:
		escena.get_node("momentos").empezar()
	print("Escena de prueba: el puzle 6. Entra al dormitorio e intenta tomar el celular.")
