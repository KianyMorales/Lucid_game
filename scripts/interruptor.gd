extends StaticBody3D

# Interruptor de pared: con E apaga o enciende los focos de su cuarto.
# Viene del interruptor.gd de campo-de-pruebas. Cambios para LUCID: controla
# varios focos (la sala-comedor y el ático tienen dos) y la escalera tiene un
# interruptor abajo y otro arriba que manejan el mismo foco, así que el estado
# se lee de los focos y no se guarda aquí.

# se emite cada vez que alguien usa el interruptor (lo podrá usar un puzle)
signal presionado

# los focos que maneja este interruptor (se eligen en el inspector)
@export var focos: Array[NodePath] = []

@onready var palanca: Node3D = $palanca

var _focos: Array[Node] = []

# el texto que ve el jugador al mirarlo (lo lee jugador.gd)
var texto_pista: String:
	get:
		return "[E] Apagar la luz" if esta_encendido() else "[E] Encender la luz"


func _ready() -> void:
	add_to_group("interruptores")
	# en 3D (objetos.glb): la placa y la tecla; si no están, quedan las cajas de la escena
	for parte in [["placa", "interruptor_placa"], ["palanca", "interruptor_palanca"]]:
		var modelo := Modelos.copia(parte[1])
		if modelo:
			(get_node(parte[0]) as MeshInstance3D).mesh = modelo.mesh
			modelo.free()
	for ruta in focos:
		var foco := get_node_or_null(ruta)
		if foco == null:
			push_error("%s: no encuentro el foco %s" % [name, ruta])
			continue
		_focos.append(foco)
		# si otro interruptor cambia el mismo foco, la palanca de este también se mueve
		foco.cambio.connect(func(_encendido): _actualizar_palanca())
	_actualizar_palanca()


func interactuar() -> void:
	var nuevo := not esta_encendido()
	for foco in _focos:
		foco.encendido = nuevo
	presionado.emit()
	var telemetria := get_node_or_null("/root/Telemetria")
	if telemetria:
		telemetria.registrar("luz", {"interruptor": String(name), "encendida": nuevo})


func esta_encendido() -> bool:
	return not _focos.is_empty() and _focos[0].encendido


func _actualizar_palanca() -> void:
	# la palanca apunta hacia arriba cuando la luz está encendida
	palanca.rotation.x = deg_to_rad(-20 if esta_encendido() else 20)
