extends CanvasLayer

# Inventario (Tab): muestra lo que lleva el personaje. Con un clic (o Enter) se usa
# un objeto: las llaves y el gancho se toman en la mano (otro clic, o "Guardar",
# los vuelve a guardar); los pedazos del plano abren el plano para armarlo.
# Los objetos que van juntos (objetos.gd: GRUPOS) se ven en una sola casilla con
# un contador: 2/4. Abajo, el nombre y una frase del objeto elegido.
# Con las flechas se elige una casilla; Tab o Esc cierran.
#
# Los objetos no se pueden tirar: si alguien deja la copia de la llave en un lugar
# raro, el puzle podría quedar sin solución.
# Las puertas y los puzles solo reaccionan al objeto que está en la mano.
# Mientras el inventario está abierto, el personaje no se mueve.

const ANCHO := 600
const CASILLA := Vector2(132, 140)
const FONDO := Color(0.09, 0.1, 0.11, 0.96)
const BORDE := Color(1, 1, 1, 0.12)
const CASILLA_FONDO := Color(1, 1, 1, 0.05)
const CASILLA_ENCIMA := Color(1, 1, 1, 0.1)
const CASILLA_MANO := Color(0.86, 0.72, 0.36, 0.18)
const DORADO := Color(0.9, 0.78, 0.48)
const TEXTO_SUAVE := Color(1, 1, 1, 0.7)

var panel: Control
var grilla: GridContainer
var vacio: Label
var en_mano: Label
var boton_guardar: Button
var boton_usar: Button
var detalle_nombre: Label
var detalle_texto: Label
var esta_abierto := false
var elegido := ""   # la casilla que se ve abajo (la del mouse o la de las flechas)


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
	elegido = ""
	_actualizar()
	panel.visible = true
	if jugador:
		jugador.bloqueado = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_enfocar_primera()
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


# Usa la casilla (clic o Enter): la toma en la mano o abre lo que abre.
func usar(id: String) -> void:
	if Objetos.se_toma_en_la_mano(id):
		elegir(id)
	else:
		abrir_con(id)


# Toma ese objeto en la mano; si ya estaba en la mano, lo guarda.
func elegir(objeto: String) -> void:
	var estado := _estado()
	if estado.tiene_en_mano(objeto):
		estado.guardar_en_mano()
	else:
		estado.tomar_en_mano(objeto)
	_registrar("en_mano", {"objeto": estado.en_mano})


# Los que no se toman en la mano (objetos.gd: ABREN): cierra el inventario y abre
# lo suyo (los pedazos del plano: el plano para armar).
func abrir_con(id: String) -> void:
	var abre: Dictionary = Objetos.ABREN.get(Objetos.grupo(id), {})
	var nodo := get_tree().get_first_node_in_group(abre.get("grupo", ""))
	if nodo == null or not nodo.has_method(abre.get("funcion", "")):
		return
	cerrar()
	nodo.call(abre.funcion)
	_registrar("inventario_abre", {"objeto": id})


func guardar() -> void:
	_estado().guardar_en_mano()
	_registrar("en_mano", {"objeto": ""})


# Las casillas que se ven: una por objeto, y una sola por grupo (objetos.gd).
func casillas() -> Array[Dictionary]:
	var estado := _estado()
	return Objetos.casillas(estado.objetos if estado else [])


func _actualizar() -> void:
	var estado := _estado()
	for hijo in grilla.get_children():
		grilla.remove_child(hijo)   # se saca ya, para que la casilla nueva pueda usar el mismo nombre
		hijo.queue_free()
	var lista := casillas()
	vacio.visible = lista.is_empty()
	for datos in lista:
		grilla.add_child(_casilla(datos, estado.tiene_en_mano(datos.id)))
	var mano: String = estado.en_mano if estado else ""
	en_mano.text = "En la mano: " + (Objetos.nombre(mano) if mano != "" else "nada")
	boton_guardar.disabled = mano == ""
	if not lista.any(func(d): return d.id == elegido):
		elegido = mano if mano != "" else (lista[0].id if not lista.is_empty() else "")
	_mostrar_detalle(elegido)
	if esta_abierto and get_viewport() and get_viewport().gui_get_focus_owner() == null:
		_enfocar_primera()


# Abajo: el nombre y la frase del objeto, y el botón para usarlo.
func _mostrar_detalle(id: String) -> void:
	elegido = id
	var datos: Dictionary = {}
	for d in casillas():
		if d.id == id:
			datos = d
	if datos.is_empty():
		detalle_nombre.text = ""
		detalle_texto.text = ""
		boton_usar.visible = false
		return
	detalle_nombre.text = Objetos.titulo(id) + ("   %d/%d" % [datos.cuantos, datos.total] if datos.total > 0 else "")
	detalle_texto.text = Objetos.descripcion(id)
	boton_usar.visible = true
	if not Objetos.se_toma_en_la_mano(id):
		boton_usar.text = Objetos.ABREN[id].texto
	elif _estado().tiene_en_mano(id):
		boton_usar.text = "Guardar en el inventario"
	else:
		boton_usar.text = "Tomar en la mano"


func _al_usar_elegido() -> void:
	if elegido != "":
		usar(elegido)


func _enfocar_primera() -> void:
	if grilla.get_child_count() == 0:
		return
	var casilla: Control = grilla.get_node_or_null(NodePath(elegido)) if elegido != "" else null
	if casilla == null:
		casilla = grilla.get_child(0)
	casilla.grab_focus()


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
	caja.add_theme_stylebox_override("panel", _estilo(FONDO, BORDE, 14, 1))
	centro.add_child(caja)
	var margen := MarginContainer.new()
	for lado in ["left", "right"]:
		margen.add_theme_constant_override("margin_" + lado, 28)
	for lado in ["top", "bottom"]:
		margen.add_theme_constant_override("margin_" + lado, 22)
	caja.add_child(margen)
	var columna := VBoxContainer.new()
	columna.custom_minimum_size = Vector2(ANCHO, 0)
	columna.add_theme_constant_override("separation", 14)
	margen.add_child(columna)

	var titulo := Label.new()
	titulo.text = "Inventario"
	titulo.add_theme_font_size_override("font_size", 26)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(titulo)
	columna.add_child(_linea())
	vacio = Label.new()
	vacio.text = "No llevas nada."
	vacio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vacio.add_theme_color_override("font_color", TEXTO_SUAVE)
	columna.add_child(vacio)
	grilla = GridContainer.new()
	grilla.columns = 4
	grilla.add_theme_constant_override("h_separation", 12)
	grilla.add_theme_constant_override("v_separation", 12)
	grilla.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	columna.add_child(grilla)
	columna.add_child(_linea())

	# lo elegido: nombre, frase y el botón para usarlo
	detalle_nombre = Label.new()
	detalle_nombre.add_theme_font_size_override("font_size", 19)
	detalle_nombre.add_theme_color_override("font_color", DORADO)
	columna.add_child(detalle_nombre)
	detalle_texto = Label.new()
	detalle_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detalle_texto.add_theme_font_size_override("font_size", 15)
	detalle_texto.add_theme_color_override("font_color", TEXTO_SUAVE)
	detalle_texto.custom_minimum_size.y = 22
	columna.add_child(detalle_texto)
	en_mano = Label.new()
	en_mano.add_theme_font_size_override("font_size", 15)
	columna.add_child(en_mano)
	var botones := HBoxContainer.new()
	botones.alignment = BoxContainer.ALIGNMENT_CENTER
	botones.add_theme_constant_override("separation", 12)
	columna.add_child(botones)
	boton_usar = _boton("Tomar en la mano", _al_usar_elegido)
	botones.add_child(boton_usar)
	boton_guardar = _boton("Guardar lo que tengo en la mano", guardar)
	botones.add_child(boton_guardar)
	botones.add_child(_boton("Cerrar (Tab)", cerrar))
	var ayuda := Label.new()
	ayuda.text = "Clic o Enter: usar · Flechas: elegir · Tab: cerrar"
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ayuda.add_theme_font_size_override("font_size", 13)
	ayuda.modulate = Color(1, 1, 1, 0.6)
	columna.add_child(ayuda)


func _casilla(datos: Dictionary, en_la_mano: bool) -> Button:
	var id: String = datos.id
	var boton := Button.new()
	boton.name = id
	boton.custom_minimum_size = CASILLA
	boton.toggle_mode = true
	boton.button_pressed = en_la_mano
	boton.focus_mode = Control.FOCUS_ALL
	boton.add_theme_stylebox_override("normal", _estilo(CASILLA_FONDO, BORDE, 10, 1))
	boton.add_theme_stylebox_override("hover", _estilo(CASILLA_ENCIMA, Color(1, 1, 1, 0.3), 10, 1))
	boton.add_theme_stylebox_override("pressed", _estilo(CASILLA_MANO, DORADO, 10, 2))
	boton.add_theme_stylebox_override("hover_pressed", _estilo(CASILLA_MANO, DORADO, 10, 2))
	boton.add_theme_stylebox_override("focus", _estilo(Color(0, 0, 0, 0), Color(1, 1, 1, 0.75), 10, 2))
	boton.pressed.connect(usar.bind(id))
	boton.mouse_entered.connect(_mostrar_detalle.bind(id))
	boton.focus_entered.connect(_mostrar_detalle.bind(id))
	var columna := VBoxContainer.new()
	columna.set_anchors_preset(Control.PRESET_FULL_RECT)
	columna.offset_left = 8
	columna.offset_right = -8
	columna.offset_top = 18   # deja lugar arriba para "En la mano" y el contador
	columna.offset_bottom = -6
	columna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columna.add_theme_constant_override("separation", 2)
	boton.add_child(columna)
	columna.add_child(_icono(datos))
	var nombre := Label.new()
	nombre.text = Objetos.titulo(id)
	nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nombre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nombre.add_theme_font_size_override("font_size", 13)
	nombre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columna.add_child(nombre)
	# el contador de los que van juntos: cuántos tiene de cuántos (2/4)
	if datos.total > 0:
		var contador := Label.new()
		contador.name = "contador"
		contador.text = "%d/%d" % [datos.cuantos, datos.total]
		contador.add_theme_font_size_override("font_size", 14)
		contador.add_theme_color_override("font_color", Color(0.1, 0.1, 0.1))
		contador.add_theme_stylebox_override("normal", _estilo(DORADO, Color(0, 0, 0, 0), 8, 0, Vector2(7, 1)))
		contador.mouse_filter = Control.MOUSE_FILTER_IGNORE
		contador.position = Vector2(CASILLA.x - 50, 6)   # arriba a la derecha
		boton.add_child(contador)
	if en_la_mano:
		var marca := Label.new()
		marca.name = "en_la_mano"
		marca.text = "En la mano"
		marca.add_theme_font_size_override("font_size", 11)
		marca.add_theme_color_override("font_color", DORADO)
		marca.position = Vector2(8, 5)
		marca.mouse_filter = Control.MOUSE_FILTER_IGNORE
		boton.add_child(marca)
	return boton


# El dibujo de la casilla: los pedazos del plano muestran un pedazo de verdad;
# los demás, un dibujo simple.
func _icono(datos: Dictionary) -> Control:
	var puzle := get_tree().get_first_node_in_group("puzle_4") if is_inside_tree() else null
	if datos.id == "pedazo_plano" and puzle and puzle.has_method("imagen_del_pedazo"):
		var numero := int(String(datos.partes[0]).get_slice("_", 2)) - 1
		var imagen := TextureRect.new()
		imagen.texture = ImageTexture.create_from_image(puzle.imagen_del_pedazo(numero))
		imagen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		imagen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		imagen.custom_minimum_size = Vector2(0, 76)
		imagen.size_flags_vertical = Control.SIZE_EXPAND_FILL
		imagen.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return imagen
	var icono := Icono.new()
	icono.objeto = datos.id
	icono.custom_minimum_size = Vector2(0, 76)
	icono.size_flags_vertical = Control.SIZE_EXPAND_FILL
	icono.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icono


func _boton(texto: String, accion: Callable) -> Button:
	var boton := Button.new()
	boton.text = texto
	boton.custom_minimum_size.y = 36
	boton.add_theme_stylebox_override("normal", _estilo(Color(1, 1, 1, 0.06), BORDE, 8, 1, Vector2(14, 6)))
	boton.add_theme_stylebox_override("hover", _estilo(Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.3), 8, 1, Vector2(14, 6)))
	boton.add_theme_stylebox_override("pressed", _estilo(Color(1, 1, 1, 0.18), Color(1, 1, 1, 0.4), 8, 1, Vector2(14, 6)))
	boton.add_theme_stylebox_override("disabled", _estilo(Color(1, 1, 1, 0.02), Color(1, 1, 1, 0.05), 8, 1, Vector2(14, 6)))
	boton.add_theme_stylebox_override("focus", _estilo(Color(0, 0, 0, 0), Color(1, 1, 1, 0.6), 8, 1, Vector2(14, 6)))
	boton.pressed.connect(accion)
	return boton


func _linea() -> HSeparator:
	var linea := HSeparator.new()
	var estilo := StyleBoxLine.new()
	estilo.color = BORDE
	linea.add_theme_stylebox_override("separator", estilo)
	return linea


static func _estilo(relleno: Color, borde: Color, radio: int, grosor: int, adentro := Vector2.ZERO) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = relleno
	estilo.border_color = borde
	estilo.set_border_width_all(grosor)
	estilo.set_corner_radius_all(radio)
	estilo.content_margin_left = adentro.x
	estilo.content_margin_right = adentro.x
	estilo.content_margin_top = adentro.y
	estilo.content_margin_bottom = adentro.y
	estilo.anti_aliasing = true
	return estilo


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
		elif objeto == "pedazo_plano":
			# un papel con líneas de plano (si no hay imagen del pedazo)
			draw_rect(Rect2(c - Vector2(26, 26), Vector2(52, 52)), Color(0.86, 0.8, 0.66))
			draw_rect(Rect2(c - Vector2(18, 18), Vector2(36, 24)), Color(0.3, 0.22, 0.16), false, 2)
		else:
			var dorado := Color(0.86, 0.72, 0.36) if objeto != "llave_sala" else Color(0.75, 0.75, 0.8)
			if objeto == "llave_tv":
				dorado = Color(0.7, 0.54, 0.4)   # de bronce, más oscura
			draw_arc(c + Vector2(-20, 0), 11, 0, TAU, 24, dorado, 4)
			draw_line(c + Vector2(-9, 0), c + Vector2(30, 0), dorado, 5)
			draw_line(c + Vector2(22, 0), c + Vector2(22, 10), dorado, 5)
			draw_line(c + Vector2(30, 0), c + Vector2(30, 8), dorado, 5)
