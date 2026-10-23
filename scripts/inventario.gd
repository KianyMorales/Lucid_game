extends CanvasLayer

# Inventario (Tab): muestra lo que lleva el personaje. Con un clic se toma un
# objeto en la mano; otro clic (o "Guardar") lo vuelve a guardar. Los objetos
# no se pueden tirar: si alguien deja la copia de la llave en un lugar raro, el
# puzle podría quedar sin solución.
#
# Las puertas y los puzles solo reaccionan al objeto que está en la mano.
# Mientras el inventario está abierto, el personaje no se mueve.

var panel: Control
var grilla: GridContainer
var vacio: Label
var en_mano: Label
var boton_guardar: Button
var esta_abierto := false


func _ready() -> void:
	add_to_group("inventario")
	layer = 7
	_crear_panel()
	var estado := _estado()
	if estado:
		estado.objetos_cambio.connect(_actualizar)
		estado.en_mano_cambio.connect(func(_objeto): _actualizar())


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("inventario"):
		if esta_abierto:
			cerrar()
		else:
			abrir()
		get_viewport().set_input_as_handled()
	elif esta_abierto and event.is_action_pressed("quit"):
		cerrar()
		get_viewport().set_input_as_handled()


func abrir() -> void:
	var jugador := get_tree().get_first_node_in_group("jugador")
	# no se abre en la pausa ni mientras se usa otra cosa (el teclado de una puerta)
	if esta_abierto or get_tree().paused or (jugador and jugador.bloqueado):
		return
	esta_abierto = true
	_actualizar()
	panel.visible = true
	if jugador:
		jugador.bloqueado = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_registrar("inventario", {"abierto": true})


func cerrar() -> void:
	if not esta_abierto:
		return
	esta_abierto = false
	panel.visible = false
	var jugador := get_tree().get_first_node_in_group("jugador")
	if jugador:
		jugador.bloqueado = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_registrar("inventario", {"abierto": false})


# Toma ese objeto en la mano; si ya estaba en la mano, lo guarda.
func elegir(objeto: String) -> void:
	var estado := _estado()
	if estado.tiene_en_mano(objeto):
		estado.guardar_en_mano()
	else:
		estado.tomar_en_mano(objeto)
	_registrar("en_mano", {"objeto": estado.en_mano})


func guardar() -> void:
	_estado().guardar_en_mano()
	_registrar("en_mano", {"objeto": ""})


func _actualizar() -> void:
	var estado := _estado()
	for hijo in grilla.get_children():
		grilla.remove_child(hijo)   # se saca ya, para que la casilla nueva pueda usar el mismo nombre
		hijo.queue_free()
	var objetos: Array = estado.objetos if estado else []
	vacio.visible = objetos.is_empty()
	for objeto in objetos:
		grilla.add_child(_casilla(objeto, estado.tiene_en_mano(objeto)))
	var mano: String = estado.en_mano if estado else ""
	en_mano.text = "En la mano: " + (Objetos.nombre(mano) if mano != "" else "nada")
	boton_guardar.disabled = mano == ""


# ------------------------------------------------------------------
# el panel
# ------------------------------------------------------------------

func _crear_panel() -> void:
	panel = Control.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.visible = false
	add_child(panel)
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.55)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(fondo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(centro)
	var caja := PanelContainer.new()
	centro.add_child(caja)
	var margen := MarginContainer.new()
	for lado in ["left", "right", "top", "bottom"]:
		margen.add_theme_constant_override("margin_" + lado, 20)
	caja.add_child(margen)
	var columna := VBoxContainer.new()
	columna.custom_minimum_size = Vector2(560, 0)
	columna.add_theme_constant_override("separation", 14)
	margen.add_child(columna)

	var titulo := Label.new()
	titulo.text = "Inventario"
	titulo.add_theme_font_size_override("font_size", 26)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(titulo)
	vacio = Label.new()
	vacio.text = "No llevas nada."
	vacio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(vacio)
	grilla = GridContainer.new()
	grilla.columns = 4
	grilla.add_theme_constant_override("h_separation", 10)
	grilla.add_theme_constant_override("v_separation", 10)
	columna.add_child(grilla)
	en_mano = Label.new()
	en_mano.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	en_mano.add_theme_font_size_override("font_size", 18)
	columna.add_child(en_mano)
	var botones := HBoxContainer.new()
	botones.alignment = BoxContainer.ALIGNMENT_CENTER
	botones.add_theme_constant_override("separation", 12)
	columna.add_child(botones)
	boton_guardar = Button.new()
	boton_guardar.text = "Guardar lo que tengo en la mano"
	boton_guardar.pressed.connect(guardar)
	botones.add_child(boton_guardar)
	var boton_cerrar := Button.new()
	boton_cerrar.text = "Cerrar (Tab)"
	boton_cerrar.pressed.connect(cerrar)
	botones.add_child(boton_cerrar)
	var ayuda := Label.new()
	ayuda.text = "Haz clic en un objeto para tomarlo en la mano."
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ayuda.add_theme_font_size_override("font_size", 13)
	ayuda.modulate = Color(1, 1, 1, 0.7)
	columna.add_child(ayuda)


func _casilla(objeto: String, en_la_mano: bool) -> Button:
	var boton := Button.new()
	boton.name = objeto
	boton.custom_minimum_size = Vector2(128, 128)
	boton.toggle_mode = true
	boton.button_pressed = en_la_mano
	boton.pressed.connect(elegir.bind(objeto))
	var columna := VBoxContainer.new()
	columna.set_anchors_preset(Control.PRESET_FULL_RECT)
	columna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boton.add_child(columna)
	var icono := Icono.new()
	icono.objeto = objeto
	icono.custom_minimum_size = Vector2(0, 84)
	icono.size_flags_vertical = Control.SIZE_EXPAND_FILL
	icono.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columna.add_child(icono)
	var nombre := Label.new()
	nombre.text = Objetos.titulo(objeto)
	nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nombre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nombre.add_theme_font_size_override("font_size", 13)
	nombre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columna.add_child(nombre)
	return boton


func _estado() -> Node:
	return get_node_or_null("/root/GameState")


func _registrar(evento: String, datos := {}) -> void:
	var telemetria := get_node_or_null("/root/Telemetria")
	if telemetria:
		telemetria.registrar(evento, datos)


# Un dibujo simple de cada objeto para su casilla.
class Icono extends Control:
	var objeto := ""

	func _draw() -> void:
		var c := size / 2
		var tinta := Color(0.92, 0.9, 0.84)
		if objeto == "gancho":
			var arriba := c + Vector2(0, -24)
			draw_line(arriba + Vector2(0, -10), arriba, tinta, 3)
			draw_polyline(PackedVector2Array([arriba, c + Vector2(-34, 18), c + Vector2(34, 18), arriba]), tinta, 3)
		elif objeto == "recibo":
			var papel := Rect2(c + Vector2(-16, -30), Vector2(32, 60))
			draw_rect(papel, tinta)
			for i in 5:
				draw_line(papel.position + Vector2(5, 10 + i * 9), papel.position + Vector2(27 - (i % 2) * 8, 10 + i * 9), Color(0.4, 0.4, 0.42), 2)
		else:
			var dorado := Color(0.86, 0.72, 0.36) if objeto != "llave_sala" else Color(0.75, 0.75, 0.8)
			draw_arc(c + Vector2(-20, 0), 11, 0, TAU, 24, dorado, 4)
			draw_line(c + Vector2(-9, 0), c + Vector2(30, 0), dorado, 5)
			draw_line(c + Vector2(22, 0), c + Vector2(22, 10), dorado, 5)
			draw_line(c + Vector2(30, 0), c + Vector2(30, 8), dorado, 5)
