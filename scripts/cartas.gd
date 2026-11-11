extends CanvasLayer

# Las cartas sin abrir de la entrada (puzle 6, paso 2; puzle_6.gd lo abre).
#
# Son ocho, todas firmadas "A.". Cada una tiene la fecha del sello y una frase con
# una palabra subrayada. Tres sellos están tapados por el polvo: con "Limpiar el
# polvo" se ve la fecha. La persona las elige una por una, de la más vieja a la
# más nueva; si el orden queda bien, las palabras subrayadas dicen "La clave es el
# día que nos conocimos." (la fecha está detrás de la foto de la sala: 1203). Si
# queda mal, "Así no se lee nada." y se puede volver a empezar.
# Esc o "Cerrar" lo cierran. Mientras está abierto, la persona no se mueve.
#
# Textos aprobados el 30/10/2026 (la frase final es de la historia, tal cual).

signal abierto
signal polvo_limpiado(carta: int)
signal ordenadas(bien: bool)

# de la más vieja a la más nueva: fecha del sello, tapada por el polvo, la frase
# (antes, la palabra subrayada, después)
const CARTAS := [
	["14 de agosto", false, "Pasé por tu casa. ", "La", " ventana estaba cerrada."],
	["21 de agosto", true, "Encontré la ", "clave", " de aquella canción que tocábamos."],
	["30 de agosto", false, "Sé que ", "es", " difícil. No tienes que contestar rápido."],
	["9 de septiembre", false, "Hoy pasé por ", "el", " parque donde nos sentábamos."],
	["17 de septiembre", true, "Me acordé del ", "día", " de la lluvia, cuando nadie trajo sombrilla."],
	["26 de septiembre", false, "Ojalá sepas ", "que", " aquí sigo."],
	["4 de octubre", true, "Cuando quieras, ", "nos", " vemos. Sin prisa."],
	["12 de octubre", false, "Todavía me río de cómo nos ", "conocimos", "."],
]
# cómo están en la pila (no en orden)
const EN_LA_PILA := [5, 2, 7, 0, 3, 6, 1, 4]
const FIRMA := "A."
const TITULO := "Ocho cartas sin abrir."
const INSTRUCCION := "De la más vieja a la más nueva: elige una por una."
const MAL := "Así no se lee nada."
const FRASE := "La clave es el día que nos conocimos."   # de la historia, tal cual
const TAPADO := "▒▒ ▒▒ ▒▒▒▒▒▒"
const SUBRAYADO := Color(0.04, 0.04, 0.05)   # la raya: negra, más oscura que la frase
const GROSOR_RAYA := 2.5                      # píxeles (el subrayado de Godot tiene ~1)

var esta_abierto := false
var elegidas: Array[int] = []
var limpias := {}            # carta -> true (las del polvo ya limpiadas)
var bien_ordenadas := false

var _sellos := {}            # carta -> Label
var _limpiar := {}           # carta -> Button
var _elegir := {}            # carta -> Button
var _orden: Label
var _mensaje: Label


func _ready() -> void:
	layer = 8
	visible = false
	_crear()


func abrir() -> void:
	if esta_abierto:
		return
	esta_abierto = true
	visible = true
	_jugador_bloqueado(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_mostrar()
	abierto.emit()


func cerrar() -> void:
	if not esta_abierto:
		return
	esta_abierto = false
	visible = false
	_jugador_bloqueado(false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func limpiar(carta: int) -> void:
	if limpias.has(carta) or not CARTAS[carta][1]:
		return
	limpias[carta] = true
	_mostrar()
	polvo_limpiado.emit(carta)


func elegir(carta: int) -> void:
	if bien_ordenadas or carta in elegidas:
		return
	elegidas.append(carta)
	_mostrar()
	if elegidas.size() < CARTAS.size():
		return
	var bien := true
	for i in elegidas.size():
		bien = bien and elegidas[i] == i
	bien_ordenadas = bien
	_mostrar()
	ordenadas.emit(bien)


func volver_a_empezar() -> void:
	if bien_ordenadas:
		return
	elegidas.clear()
	_mostrar()


# Al continuar o en una escena de prueba: ya estaban ordenadas.
func poner_ordenadas() -> void:
	bien_ordenadas = true
	elegidas.clear()
	for i in CARTAS.size():
		elegidas.append(i)
		if CARTAS[i][1]:
			limpias[i] = true
	_mostrar()


func fecha_visible(carta: int) -> bool:
	return not CARTAS[carta][1] or limpias.has(carta)


func _mostrar() -> void:
	for carta in CARTAS.size():
		_sellos[carta].text = CARTAS[carta][0] if fecha_visible(carta) else TAPADO
		_limpiar[carta].visible = not fecha_visible(carta)
		_elegir[carta].disabled = bien_ordenadas or carta in elegidas
		_elegir[carta].text = str(elegidas.find(carta) + 1) if carta in elegidas else "Elegir"
	var palabras := []
	for carta in elegidas:
		palabras.append(CARTAS[carta][3])
	_orden.text = " ".join(palabras)
	if bien_ordenadas:
		_mensaje.text = FRASE
		_mensaje.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
	elif elegidas.size() == CARTAS.size():
		_mensaje.text = MAL
		_mensaje.add_theme_color_override("font_color", Color(0.95, 0.6, 0.55))
	else:
		_mensaje.text = ""


func _input(event: InputEvent) -> void:
	if esta_abierto and event.is_action_pressed("quit"):
		cerrar()
		get_viewport().set_input_as_handled()


func _jugador_bloqueado(si: bool) -> void:
	var jugador := get_tree().get_first_node_in_group("jugador")
	if jugador:
		jugador.bloqueado = si


func _crear() -> void:
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.55)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var caja := PanelContainer.new()
	centro.add_child(caja)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 10)
	caja.add_child(columna)
	var titulo := Label.new()
	titulo.text = TITULO
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 24)
	columna.add_child(titulo)
	var instruccion := Label.new()
	instruccion.text = INSTRUCCION
	instruccion.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(instruccion)
	var grilla := GridContainer.new()
	grilla.columns = 4
	grilla.add_theme_constant_override("h_separation", 10)
	grilla.add_theme_constant_override("v_separation", 10)
	columna.add_child(grilla)
	for carta: int in EN_LA_PILA:
		grilla.add_child(_crear_carta(carta))
	_orden = Label.new()
	_orden.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_orden.add_theme_font_size_override("font_size", 20)
	columna.add_child(_orden)
	_mensaje = Label.new()
	_mensaje.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mensaje.add_theme_font_size_override("font_size", 20)
	columna.add_child(_mensaje)
	var botones := HBoxContainer.new()
	botones.alignment = BoxContainer.ALIGNMENT_CENTER
	botones.add_theme_constant_override("separation", 16)
	columna.add_child(botones)
	var de_nuevo := Button.new()
	de_nuevo.text = "Volver a empezar"
	de_nuevo.pressed.connect(volver_a_empezar)
	botones.add_child(de_nuevo)
	var salir := Button.new()
	salir.text = "Cerrar"
	salir.pressed.connect(cerrar)
	botones.add_child(salir)
	_mostrar()


# La raya debajo de la palabra subrayada de una frase: busca en qué renglón
# quedó la palabra y dónde empieza, y dibuja ahí una raya gruesa.
func _subrayar(frase: RichTextLabel) -> void:
	var rect := raya_de(frase)
	if rect.size.x > 0.0:
		frase.draw_rect(rect, SUBRAYADO)


func raya_de(frase: RichTextLabel) -> Rect2:
	var palabra: Vector2i = frase.get_meta("subrayada", Vector2i.ZERO)
	if palabra.y == 0 or frase.get_line_count() == 0:
		return Rect2()
	var texto := frase.get_parsed_text()
	var renglon := frase.get_character_line(palabra.x)
	if renglon < 0:
		return Rect2()
	var desde: int = frase.get_line_range(renglon).x
	var letra := frase.get_theme_font("normal_font")
	var tamano := frase.get_theme_font_size("normal_font_size")
	var x := letra.get_string_size(texto.substr(desde, palabra.x - desde), HORIZONTAL_ALIGNMENT_LEFT, -1, tamano).x
	var ancho := letra.get_string_size(texto.substr(palabra.x, palabra.y), HORIZONTAL_ALIGNMENT_LEFT, -1, tamano).x
	var y := frase.get_line_offset(renglon) + letra.get_ascent(tamano) + 2.0
	return Rect2(x, y, ancho, GROSOR_RAYA)


# Un sobre: el sello con la fecha, la frase con la palabra subrayada y la inicial.
func _crear_carta(carta: int) -> Control:
	var sobre := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.9, 0.87, 0.78)
	estilo.set_corner_radius_all(3)
	estilo.set_content_margin_all(10)
	sobre.add_theme_stylebox_override("panel", estilo)
	var columna := VBoxContainer.new()
	columna.custom_minimum_size = Vector2(210, 0)
	columna.add_theme_constant_override("separation", 6)
	sobre.add_child(columna)
	var tinta := Color(0.2, 0.2, 0.28)
	var sello := Label.new()
	sello.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sello.add_theme_color_override("font_color", Color(0.45, 0.25, 0.25))
	columna.add_child(sello)
	_sellos[carta] = sello
	var limpiar_boton := Button.new()
	limpiar_boton.text = "Limpiar el polvo"
	limpiar_boton.pressed.connect(limpiar.bind(carta))
	columna.add_child(limpiar_boton)
	_limpiar[carta] = limpiar_boton
	var frase := RichTextLabel.new()
	frase.bbcode_enabled = true
	frase.fit_content = true
	frase.scroll_active = false
	frase.add_theme_color_override("default_color", tinta)
	# la palabra subrayada se tiene que notar (11/11/2026): la palabra queda como el
	# resto y la raya va gruesa y negra. Godot no deja engrosar su subrayado sin
	# poner la palabra en negrita, así que la raya se dibuja aparte (_subrayar).
	frase.text = CARTAS[carta][2] + CARTAS[carta][3] + CARTAS[carta][4]
	frase.set_meta("subrayada", Vector2i(CARTAS[carta][2].length(), CARTAS[carta][3].length()))
	frase.draw.connect(_subrayar.bind(frase))
	columna.add_child(frase)
	var firma := Label.new()
	firma.text = FIRMA
	firma.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	firma.add_theme_color_override("font_color", tinta)
	columna.add_child(firma)
	var elegir_boton := Button.new()
	elegir_boton.pressed.connect(elegir.bind(carta))
	columna.add_child(elegir_boton)
	_elegir[carta] = elegir_boton
	return sobre
