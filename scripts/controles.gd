class_name Controles
extends CanvasLayer

# La pantalla de los controles: qué tecla hace qué, en tres grupos. Se abre desde
# el menú de inicio (menu_inicio.gd) y desde la pausa (pausa.gd), con «Controles»;
# se cierra con «Volver» o con Esc.
#
# Las teclas de las acciones (caminar, usar, la pulsera...) salen de la
# configuración del juego (project.godot): si cambian, esta pantalla cambia sola.
# Las que no son una acción (el mouse, el chat, el plano) van escritas.
# La barra espaciadora dice solo «Cuando el juego lo pida»: no adelanta el final.

signal cerrado

# cada fila: [acciones (o "" si la tecla va escrita), la tecla escrita, qué hace]
const GRUPOS := [
	["Moverse y mirar", [
		[[], "Mouse", "Mirar alrededor"],
		[["forward", "left", "back", "right"], "", "Caminar"],
		[["quit"], "", "Pausa"],
	]],
	["Usar las cosas", [
		[["interact"], "", "Usar o mirar lo que tienes enfrente"],
		[["pulsera"], "", "Mirar la pulsera"],
		[["inventario"], "", "Abrir el inventario"],
		[[], "1, 2, 3", "Elegir una respuesta en el chat"],
	]],
	["En algunos momentos", [
		[[], "Mouse (arrastrar)", "Mover un pedazo del plano"],
		[[], "Flechas y R", "Elegir un pedazo y girarlo"],
		[["barra"], "", "Cuando el juego lo pida"],
	]],
]
# las que se mantienen apretadas
const MANTENER := ["pulsera", "barra"]
# cómo se llaman en pantalla algunas teclas
const NOMBRES := {"Escape": "Esc", "Space": "Barra espaciadora"}

const FONDO := Color(0.09, 0.1, 0.11, 1.0)
const BORDE := Color(1, 1, 1, 0.12)
const TECLA := Color(1, 1, 1, 0.1)
const DORADO := Color(0.9, 0.78, 0.48)

var panel: Control
var boton_volver: Button
var esta_abierto := false


# Abre la pantalla encima de todo (también con el juego en pausa).
static func abrir_en(padre: Node) -> Controles:
	var controles := Controles.new()
	padre.add_child(controles)
	controles.abrir()
	return controles


func _ready() -> void:
	add_to_group("controles")
	process_mode = Node.PROCESS_MODE_ALWAYS   # se abre también desde la pausa
	layer = 11                                # encima de la pausa (10)
	_crear()


func abrir() -> void:
	esta_abierto = true
	panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	boton_volver.grab_focus()


func cerrar() -> void:
	if not esta_abierto:
		return
	esta_abierto = false
	cerrado.emit()
	queue_free()


func _input(event: InputEvent) -> void:
	if esta_abierto and event.is_action_pressed("quit"):
		cerrar()
		get_viewport().set_input_as_handled()   # Esc no cierra también la pausa


# El nombre de la tecla de esas acciones, como en la configuración del juego:
# «E», «Tab», «W A S D», «Q (mantener)».
static func tecla_de(acciones: Array) -> String:
	var nombres: Array[String] = []
	for accion: String in acciones:
		for evento in InputMap.action_get_events(accion):
			if evento is InputEventKey:
				var codigo: Key = evento.physical_keycode if evento.physical_keycode != KEY_NONE else evento.keycode
				var nombre := OS.get_keycode_string(codigo)
				nombres.append(NOMBRES.get(nombre, nombre))
				break
	var texto := " ".join(nombres)
	if acciones.size() == 1 and acciones[0] in MANTENER:
		texto += " (mantener)"
	return texto


# ------------------------------------------------------------------
# lo que se ve
# ------------------------------------------------------------------

func _crear() -> void:
	panel = Control.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.visible = false
	add_child(panel)
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.6)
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
		margen.add_theme_constant_override("margin_" + lado, 32)
	for lado in ["top", "bottom"]:
		margen.add_theme_constant_override("margin_" + lado, 16)
	caja.add_child(margen)
	var columna := VBoxContainer.new()
	columna.custom_minimum_size.x = 560
	columna.add_theme_constant_override("separation", 6)
	margen.add_child(columna)

	var titulo := Label.new()
	titulo.text = "Controles"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 24)
	columna.add_child(titulo)
	for grupo in GRUPOS:
		var nombre := Label.new()
		nombre.text = grupo[0]
		nombre.add_theme_font_size_override("font_size", 17)
		nombre.add_theme_color_override("font_color", DORADO)
		columna.add_child(_linea())
		columna.add_child(nombre)
		var grilla := GridContainer.new()
		grilla.columns = 2
		grilla.add_theme_constant_override("h_separation", 18)
		grilla.add_theme_constant_override("v_separation", 5)
		columna.add_child(grilla)
		for fila in grupo[1]:
			var tecla: String = tecla_de(fila[0]) if not fila[0].is_empty() else fila[1]
			grilla.add_child(_tecla(tecla))
			var que := Label.new()
			que.text = fila[2]
			que.add_theme_font_size_override("font_size", 15)
			que.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
			que.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grilla.add_child(que)
	columna.add_child(_linea())
	boton_volver = Button.new()
	boton_volver.text = "Volver"
	boton_volver.custom_minimum_size = Vector2(200, 36)
	boton_volver.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	boton_volver.add_theme_stylebox_override("normal", _estilo(Color(1, 1, 1, 0.06), BORDE, 8, 1))
	boton_volver.add_theme_stylebox_override("hover", _estilo(Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.3), 8, 1))
	boton_volver.add_theme_stylebox_override("pressed", _estilo(Color(1, 1, 1, 0.18), Color(1, 1, 1, 0.4), 8, 1))
	boton_volver.add_theme_stylebox_override("focus", _estilo(Color(0, 0, 0, 0), Color(1, 1, 1, 0.6), 8, 1))
	boton_volver.pressed.connect(cerrar)
	columna.add_child(boton_volver)


# Una tecla en su recuadro claro.
func _tecla(texto: String) -> Control:
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.custom_minimum_size.x = 260   # todas iguales: las columnas quedan alineadas
	etiqueta.add_theme_font_size_override("font_size", 15)
	etiqueta.add_theme_stylebox_override("normal", _estilo(TECLA, Color(1, 1, 1, 0.25), 6, 1, Vector2(10, 1)))
	return etiqueta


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
