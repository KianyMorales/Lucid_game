extends Node

# Escena de prueba de la tarea 4.2: el Compañero en tamaño real y los tres momentos
# hacia el celular, para jugarlos antes de que existan los puzles 5 y 6.
# Se abre herramientas/escena_momentos.tscn en Godot y se presiona F6.
#
# - Empieza en el Acto III, en el pasillo, mirando al norte: aparece el Compañero
#   en tamaño real, llorando, y señala hacia el dormitorio (el celular vibra).
# - La puerta del dormitorio está abierta (todavía no hay candado: es el puzle 6).
#   Al entrar empiezan los tres momentos.
# - Al llegar frente al celular, después de unos segundos se suelta el carril
#   (el paso 3 del puzle 6, la contraseña, todavía no existe).
# No guarda la partida ni anota nada.

const CENTRO := Vector2(7.0, 6.0)
const DORMITORIO := Rect2(7.6, 8.0, 6.4, 4.0)
const SEGUNDOS_FRENTE_AL_CELULAR := 6.0

var escena: Node
var momentos: Node3D
var jugador: CharacterBody3D


func _ready() -> void:
	var estado := get_node("/root/GameState")
	estado.reiniciar()
	estado.restaurar({"acto": 3, "lucidez": 70.0, "banderas": {"puzle_puerta_codigo": true, "puzle_habitacion_cerrada": true,
			"puzle_platos": true, "puzle_cuadro": true, "escucho_golpes": true, "toco_la_puerta": true, "puzle_dos_capas": true}})
	escena = load("res://escenas/principal.tscn").instantiate()
	add_child(escena)
	momentos = escena.get_node("momentos")
	jugador = escena.get_node("jugador")
	momentos.frente_al_celular.connect(_al_llegar_frente_al_celular)
	await get_tree().process_frame
	await get_tree().process_frame
	escena.get_node("puertas/dormitorio").poner_como_estaba(false, true)
	jugador.global_position = Vector3(6.75 - CENTRO.x, 0.05, CENTRO.y - 7.0)
	jugador.rotation.y = 0.0   # mira al norte, hacia el fondo del pasillo
	await get_tree().create_timer(1.0).timeout
	momentos.aparecer_en_tamano_real()
	print("Escena de prueba: el Compañero en tamaño real. Entra al dormitorio para los tres momentos.")


func _physics_process(_delta: float) -> void:
	if momentos == null or momentos.momento != 0:
		return
	var aqui := Vector2(jugador.global_position.x + CENTRO.x, CENTRO.y - jugador.global_position.z)
	if DORMITORIO.has_point(aqui):
		momentos.empezar()


func _al_llegar_frente_al_celular() -> void:
	print("Frente al celular: aquí irá la contraseña (puzle 6).")
	await get_tree().create_timer(SEGUNDOS_FRENTE_AL_CELULAR).timeout
	momentos.terminar()
	print("Tiempos de los momentos: ", momentos.tiempos)
