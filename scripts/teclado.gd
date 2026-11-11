extends StaticBody3D

# Teclado de una puerta con código (puzle 1) o candado de números (puzles 3 y 6). Al
# usarlo con E se abre un panel para escribir los números (con el mouse o con el
# teclado). Cada vez que se completan "largo" números avisa con la señal
# "codigo_probado"; el puzle decide si abre. Esc o el botón "Cerrar" cierran el panel.
# El puzle puede cambiar "largo", "cartel_texto", "texto_pista" y "letras" antes de
# agregarlo a la escena. Con letras = true se escriben letras en vez de números
# (la contraseña del celular, puzle 6). Si "bloqueado_con" no está vacío, al usarlo
# solo muestra ese aviso y no se abre (el puzle 6, mientras los pensamientos no dejan pensar).
# Con con_chat = true el panel tiene «Ver el chat» (la contraseña del celular): abre
# el chat solo para leer (chat.gd) y al volver sigue lo que ya se había escrito.

signal abierto
signal codigo_probado(codigo: String)

var largo := 4
var cartel_texto := "CÓDIGO"
var texto_pista := "[E] Usar el teclado"
var letras := false
var bloqueado_con := ""
var con_chat := false
var leyendo_el_chat := false
var boton_chat: Button
var panel: CanvasLayer
var pantalla: Label
var mensaje: Label
var codigo := ""
var esta_abierto := false


func _ready() -> void:
	add_to_group("teclados")
	_crear_cuerpo()
	_crear_panel()


# La cajita en la pared: mira hacia +Z.
func _crear_cuerpo() -> void:
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	forma.shape.size = Vector3(0.2, 0.26, 0.06)
	add_child(forma)
	if Modelos.poner(self, "teclado"):   # en 3D (objetos.glb); si no está, con cajas
		_poner_cartel()
		return
	var malla := MeshInstance3D.new()
	malla.mesh = BoxMesh.new()
	malla.mesh.size = Vector3(0.14, 0.2, 0.03)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.25, 0.27, 0.3)
	malla.mesh.material = material
	add_child(malla)
	for i in 12:
		var tecla := MeshInstance3D.new()
		tecla.mesh = BoxMesh.new()
		tecla.mesh.size = Vector3(0.03, 0.025, 0.01)
		var claro := StandardMaterial3D.new()
		claro.albedo_color = Color(0.8, 0.8, 0.78)
		tecla.mesh.material = claro
		tecla.position = Vector3(-0.038 + 0.038 * (i % 3), 0.03 - 0.035 * floori(i / 3.0), 0.018)
		add_child(tecla)
	_poner_cartel()


func _poner_cartel() -> void:
	var cartel := Label3D.new()
	cartel.text = cartel_texto
	cartel.font_size = 24
	cartel.pixel_size = 0.0015
	cartel.position = Vector3(0, 0.075, 0.017)
	cartel.modulate = Color(0.85, 0.85, 0.85)
	add_child(cartel)


func interactuar() -> void:
	if bloqueado_con != "":
		var interfaz := get_tree().get_first_node_in_group("interfaz")
		if interfaz:
			interfaz.avisar(bloqueado_con)
		return
	abrir()


func abrir() -> void:
	if esta_abierto:
		return
	esta_abierto = true
	codigo = ""
	mensaje.text = ""
	_mostrar()
	panel.visible = true
	_jugador_bloqueado(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	abierto.emit()


func cerrar() -> void:
	if not esta_abierto:
		return
	esta_abierto = false
	panel.visible = false
	_jugador_bloqueado(false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# Abre el chat para volver a leerlo, encima del panel. Al cerrarlo, el panel vuelve
# tal como estaba.
func ver_chat() -> void:
	var chat := get_tree().get_first_node_in_group("chat")
	if not esta_abierto or leyendo_el_chat or chat == null or chat.esta_abierto:
		return
	leyendo_el_chat = true
	panel.visible = false
	chat.abrir_para_leer()
	await chat.cerrado
	_volver_del_chat.call_deferred()   # que el mismo Esc no cierre también el panel


func _volver_del_chat() -> void:
	leyendo_el_chat = false
	if esta_abierto:
		panel.visible = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func escribir(digito: String) -> void:
	if not esta_abierto or codigo.length() >= largo:
		return
	codigo += digito
	mensaje.text = ""
	_mostrar()
	if codigo.length() == largo:
		var probado := codigo
		codigo = ""
		codigo_probado.emit(probado)


func borrar() -> void:
	codigo = codigo.left(-1)
	_mostrar()


# El puzle llama a esto cuando el código no abre.
func rechazar(texto := "No abre.") -> void:
	mensaje.text = texto
	_mostrar()


func _input(event: InputEvent) -> void:
	if not esta_abierto or leyendo_el_chat:
		return
	if event.is_action_pressed("quit"):
		cerrar()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		if letras and event.keycode >= KEY_A and event.keycode <= KEY_Z:
			escribir(char(event.keycode))
		elif event.keycode >= KEY_0 and event.keycode <= KEY_9 and not letras:
			escribir(str(event.keycode - KEY_0))
		elif event.keycode >= KEY_KP_0 and event.keycode <= KEY_KP_9 and not letras:
			escribir(str(event.keycode - KEY_KP_0))
		elif event.keycode == KEY_BACKSPACE:
			borrar()
		else:
			return
		get_viewport().set_input_as_handled()


func _mostrar() -> void:
	var texto := ""
	for i in largo:
		texto += (codigo[i] if i < codigo.length() else "_") + " "
	pantalla.text = texto.strip_edges()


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
	fondo.color = Color(0, 0, 0, 0.45)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(fondo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(centro)
	var caja := PanelContainer.new()
	centro.add_child(caja)
	var columna := VBoxContainer.new()
	columna.custom_minimum_size = Vector2(260, 0)
	columna.add_theme_constant_override("separation", 10)
	caja.add_child(columna)
	if letras:   # la pantalla del celular dice qué pide
		var titulo := Label.new()
		titulo.text = cartel_texto
		titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		columna.add_child(titulo)
	pantalla = Label.new()
	pantalla.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pantalla.add_theme_font_size_override("font_size", 36)
	columna.add_child(pantalla)
	mensaje = Label.new()
	mensaje.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mensaje.add_theme_color_override("font_color", Color(0.95, 0.6, 0.55))
	columna.add_child(mensaje)
	var grilla := GridContainer.new()
	grilla.columns = 7 if letras else 3
	grilla.add_theme_constant_override("h_separation", 8)
	grilla.add_theme_constant_override("v_separation", 8)
	columna.add_child(grilla)
	var teclas := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "<", "0", ""]
	if letras:
		teclas = []
		for i in 26:
			teclas.append(char(KEY_A + i))
		teclas.append("<")
	for etiqueta in teclas:
		var boton := Button.new()
		boton.text = etiqueta
		boton.custom_minimum_size = Vector2(52, 46) if letras else Vector2(76, 52)
		boton.add_theme_font_size_override("font_size", 22)
		if etiqueta == "<":
			boton.pressed.connect(borrar)
		elif etiqueta == "":
			boton.disabled = true
			boton.flat = true
		else:
			boton.pressed.connect(escribir.bind(etiqueta))
		grilla.add_child(boton)
	if con_chat:
		boton_chat = Button.new()
		boton_chat.text = "Ver el chat"
		boton_chat.pressed.connect(ver_chat)
		columna.add_child(boton_chat)
	var salir := Button.new()
	salir.text = "Cerrar"
	salir.pressed.connect(cerrar)
	columna.add_child(salir)
	_mostrar()
