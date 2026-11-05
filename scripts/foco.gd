extends Node3D

# Un foco del techo: la luz y el bombillo que se ve, colgando de un cable.
# Lo enciende y lo apaga un interruptor (interruptor.gd). Empiezan encendidos:
# es el hospital blanco. La luz es cálida pero suave (04/11/2026).

signal cambio(encendido: bool)

@export var encendido := true:
	set(valor):
		encendido = valor
		_actualizar()
		cambio.emit(encendido)
# hasta dónde llega la luz, en metros
@export var alcance := 5.0

@onready var luz: OmniLight3D = $luz
@onready var bombillo: MeshInstance3D = $bombillo

# cada foco tiene su propio material, para que al apagar uno no se apaguen todos los bombillos
var _material: StandardMaterial3D


func _ready() -> void:
	add_to_group("focos")
	luz.omni_range = alcance
	_material = bombillo.get_active_material(0).duplicate()
	bombillo.material_override = _material
	_actualizar()


# Sombras suaves (graficos.gd las apaga en calidad baja).
func poner_sombras(si: bool) -> void:
	luz.shadow_enabled = si
	luz.light_size = 0.12          # una fuente grande: bordes de sombra suaves
	luz.shadow_blur = 1.5
	luz.shadow_normal_bias = 1.5


func alternar() -> void:
	encendido = not encendido


func _actualizar() -> void:
	if not is_node_ready():
		return
	luz.visible = encendido
	_material.emission_enabled = encendido
	_material.albedo_color = Color(1, 0.97, 0.9) if encendido else Color(0.45, 0.45, 0.43)
