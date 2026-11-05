extends Node

# Ajustes de la persona jugadora que se guardan entre partidas (autoload "Ajustes").
#
# - El volumen general, que baja todo junto (música, sonidos y voces).
#   El volumen de los pensamientos NO es un ajuste: es parte de la experiencia y
#   solo lo mueve el juego (canal de sonido "Pensamientos", tarea 1.6).
# - "Reducir parpadeos" (tarea 1.7): para personas sensibles a las luces que
#   parpadean. El holograma del Compañero casi no falla y aparece con un fundido suave.
# - La calidad gráfica (baja, media o alta): cuánto pesa la luz (graficos.gd).

var ruta := "user://ajustes.cfg"
var volumen_general := 1.0
var reducir_parpadeos := false
# la calidad gráfica (graficos.gd): "baja", "media" o "alta"
var calidad := "media"


func _ready() -> void:
	cargar()


func cargar() -> void:
	var archivo := ConfigFile.new()
	if archivo.load(ruta) == OK:
		volumen_general = clampf(archivo.get_value("sonido", "volumen_general", 1.0), 0.0, 1.0)
		reducir_parpadeos = archivo.get_value("pantalla", "reducir_parpadeos", false)
		calidad = str(archivo.get_value("pantalla", "calidad", "media"))
	_aplicar()


# valor: de 0 (sin sonido) a 1 (volumen completo)
func cambiar_volumen_general(valor: float) -> void:
	volumen_general = clampf(valor, 0.0, 1.0)
	_aplicar()
	guardar()


func cambiar_reducir_parpadeos(si: bool) -> void:
	reducir_parpadeos = si
	_aplicar()
	guardar()


func cambiar_calidad(valor: String) -> void:
	calidad = valor
	var graficos := get_node_or_null("/root/Graficos")
	if graficos:
		graficos.aplicar()
	guardar()


func guardar() -> void:
	var archivo := ConfigFile.new()
	archivo.set_value("sonido", "volumen_general", volumen_general)
	archivo.set_value("pantalla", "reducir_parpadeos", reducir_parpadeos)
	archivo.set_value("pantalla", "calidad", calidad)
	archivo.save(ruta)


func _aplicar() -> void:
	var canal := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_mute(canal, volumen_general <= 0.001)
	AudioServer.set_bus_volume_db(canal, linear_to_db(maxf(volumen_general, 0.001)))
	RenderingServer.global_shader_parameter_set("reducir_parpadeos", 1.0 if reducir_parpadeos else 0.0)
