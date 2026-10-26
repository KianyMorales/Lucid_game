extends StaticBody3D

# Una nota escrita a mano que se lee con E: se abre una hoja en pantalla con la
# letra Caveat (ui/fuentes/caveat.ttf). Mientras se lee, el personaje no se mueve.
# E, Esc o un clic la cierran. No es un pensamiento: es algo escrito en el mundo.

signal leida

const FUENTE := "res://ui/fuentes/caveat.ttf"
const COLOR_PAPEL := Color(0.97, 0.94, 0.82)
const COLOR_TINTA := Color(0.13, 0.16, 0.32)

@export_multiline var texto := ""

var texto_pista := "[E] Leer la nota"
var panel: CanvasLayer
var hoja: Label
var esta_abierta := false
var veces := 0


func _ready() -> void:
	_crear_panel()


func interactuar() -> void:
	abrir()


func abrir() -> void:
	if esta_abierta:
		return
	esta_abierta = true
	veces += 1
	panel.visible = true
	_jugador_bloqueado(true)
	var telemetria := get_node_or_null("/root/Telemetria")
	if telemetria:
		telemetria.registrar("nota_leida", {"nota": String(name), "vez": veces})
	leida.emit()


func cerrar() -> void:
	if not esta_abierta:
		return
	esta_abierta = false
	panel.visible = false
	_jugador_bloqueado(false)


func _input(event: InputEvent) -> void:
	if not esta_abierta:
		return
	var cierra: bool = event.is_action_pressed("interact") or event.is_action_pressed("quit") \
			or (event is InputEventMouseButton and event.pressed)
	if cierra:
		cerrar()
		get_viewport().set_input_as_handled()


func _jugador_bloqueado(si: bool) -> void:
	var jugador := get_tree().get_first_node_in_group("jugador")
	if jugador:
		jugador.bloqueado = si


func _crear_panel() -> void:
	panel = CanvasLayer.new()
	panel.layer = 8
	panel.visible = false
	add_child(panel)
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.5)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(fondo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(centro)
	# la hoja, un poco torcida, como si la hubieran dejado sobre la mesa
	var papel := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = COLOR_PAPEL
	estilo.set_content_margin_all(44)
	estilo.shadow_color = Color(0, 0, 0, 0.35)
	estilo.shadow_size = 10
	papel.add_theme_stylebox_override("panel", estilo)
	papel.custom_minimum_size = Vector2(560, 0)
	papel.rotation_degrees = -1.5
	centro.add_child(papel)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 18)
	papel.add_child(columna)
	hoja = Label.new()
	hoja.text = texto
	hoja.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hoja.custom_minimum_size = Vector2(472, 0)
	hoja.add_theme_font_override("font", load(FUENTE))
	hoja.add_theme_font_size_override("font_size", 34)
	hoja.add_theme_color_override("font_color", COLOR_TINTA)
	hoja.add_theme_constant_override("line_spacing", 4)
	columna.add_child(hoja)
	var ayuda := Label.new()
	ayuda.text = "E o Esc: dejar la nota"
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ayuda.add_theme_font_size_override("font_size", 13)
	ayuda.add_theme_color_override("font_color", Color(0.35, 0.35, 0.4))
	columna.add_child(ayuda)
