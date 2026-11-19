extends SceneTree

# Prueba automática del inventario (Tab) y del objeto en la mano:
#   godot --headless --path . --script res://herramientas/prueba_inventario.gd

const CARPETA_TELEMETRIA := "user://prueba_inventario"

var fallas := 0
var total := 0
var escena: Node
var jugador: CharacterBody3D
var inventario: CanvasLayer
var estado: Node
var telemetria: Node


func _initialize() -> void:
	escena = load("res://escenas/principal.tscn").instantiate()
	root.add_child(escena)
	jugador = escena.get_node("jugador")
	inventario = escena.get_node("inventario")
	_probar.call_deferred()


func _probar() -> void:
	estado = root.get_node("GameState")
	estado.reiniciar()
	telemetria = root.get_node("Telemetria")
	telemetria.activa = true
	telemetria.carpeta = CARPETA_TELEMETRIA
	telemetria.iniciar()
	escena.get_node("pensamientos").ambiente_activo = false
	await _cuadros(10)

	print("Abrir y cerrar con Tab")
	await _tecla("inventario")
	comprobar(inventario.esta_abierto and inventario.panel.visible, "Tab abre el inventario")
	comprobar(jugador.bloqueado and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "el personaje se queda quieto y aparece el mouse")
	comprobar(inventario.vacio.visible and inventario.grilla.get_child_count() == 0, "sin objetos dice \"No llevas nada.\"")
	await _tecla("inventario")
	comprobar(not inventario.esta_abierto and not jugador.bloqueado, "Tab otra vez lo cierra")

	print("Elegir el objeto en la mano")
	estado.dar_objeto("copia_llave")
	estado.dar_objeto("gancho")
	await _tecla("inventario")
	var casillas: Array = inventario.grilla.get_children()
	comprobar(casillas.size() == 2, "hay una casilla por objeto (%d)" % casillas.size())
	inventario.grilla.get_node("gancho").pressed.emit()
	await _cuadros(2)
	comprobar(estado.en_mano == "gancho" and inventario.grilla.get_node("gancho").button_pressed,
			"con un clic se toma el gancho en la mano")
	comprobar(jugador.mano.visible and jugador.objeto_en_mano != null, "el gancho se ve en la mano")
	comprobar(inventario.en_mano.text == "En la mano: el gancho de ropa", "el panel dice \"%s\"" % inventario.en_mano.text)
	inventario.grilla.get_node("copia_llave").pressed.emit()
	await _cuadros(2)
	comprobar(estado.en_mano == "copia_llave", "un clic en otro objeto lo cambia")
	inventario.grilla.get_node("copia_llave").pressed.emit()
	await _cuadros(2)
	comprobar(estado.en_mano == "" and not jugador.mano.visible, "otro clic en el mismo lo guarda: manos vacías")
	inventario.grilla.get_node("gancho").pressed.emit()
	await _cuadros(2)
	inventario.boton_guardar.pressed.emit()
	await _cuadros(2)
	comprobar(estado.en_mano == "" and estado.tiene_objeto("gancho"), "\"Guardar\" lo vuelve al inventario sin perderlo")

	print("No se puede tirar nada")
	var botones: Array = inventario.panel.find_children("*", "Button", true, false)
	var tirar: Array = botones.filter(func(b): return b.text.to_lower().contains("tirar") or b.text.to_lower().contains("soltar"))
	comprobar(tirar.is_empty(), "no hay botón para tirar objetos")

	print("Lo elegido se ve abajo, y con el teclado")
	var foco := root.gui_get_focus_owner()
	comprobar(foco != null and foco.get_parent() == inventario.grilla, "al abrirlo, una casilla ya está elegida (para las flechas)")
	inventario.grilla.get_node("copia_llave").grab_focus()
	await _cuadros(1)
	comprobar(inventario.detalle_nombre.text == "Copia de la llave" and inventario.detalle_texto.text == "Una copia de la llave. No sabes de qué puerta es.",
			"abajo, el nombre y su frase: \"%s\"" % inventario.detalle_texto.text)
	comprobar(inventario.boton_usar.text == "Tomar en la mano", "y el botón \"%s\"" % inventario.boton_usar.text)
	await _tecla("ui_accept")
	comprobar(estado.en_mano == "copia_llave", "Enter usa la casilla elegida: la copia queda en la mano")
	comprobar(inventario.grilla.get_node("copia_llave").has_node("en_la_mano") and inventario.boton_usar.text == "Guardar en el inventario",
			"la casilla dice \"En la mano\" y el botón \"%s\"" % inventario.boton_usar.text)
	inventario.guardar()
	await _cuadros(2)

	print("Los que van juntos: una sola casilla con contador")
	estado.dar_objeto("pedazo_plano_3")
	estado.dar_objeto("pedazo_plano_1")
	await _cuadros(2)
	comprobar(inventario.grilla.get_child_count() == 3 and inventario.grilla.has_node("pedazo_plano"), "dos pedazos del plano: una casilla más, no dos")
	comprobar(inventario.grilla.get_node("pedazo_plano/contador").text == "2/4", "con el contador 2/4")
	estado.dar_objeto("pedazo_plano_2")
	await _cuadros(2)
	comprobar(inventario.grilla.get_node("pedazo_plano/contador").text == "3/4", "toma otro y el contador cambia: 3/4")
	comprobar(not Objetos.se_toma_en_la_mano("pedazo_plano") and Objetos.se_toma_en_la_mano("gancho"), "los pedazos no se toman en la mano; el gancho sí")
	for numero in [1, 2, 3]:
		estado.quitar_objeto("pedazo_plano_%d" % numero)
	await _cuadros(2)
	comprobar(not inventario.grilla.has_node("pedazo_plano"), "sin pedazos, la casilla desaparece")

	print("Esc y la pausa")
	await _tecla("quit")
	comprobar(not inventario.esta_abierto and not paused, "con el inventario abierto, Esc lo cierra (y no abre la pausa)")
	escena.get_node("pausa").pausar()
	await _tecla("inventario")
	comprobar(not inventario.esta_abierto, "en la pausa, Tab no abre el inventario")
	escena.get_node("pausa").continuar()

	print("El mensaje de la mano en pantalla")
	estado.tomar_en_mano("copia_llave")
	await _cuadros(3)
	var etiqueta: Label = escena.get_node("interfaz").en_mano
	var pantalla := root.get_visible_rect()
	var cabe := etiqueta.size.x >= etiqueta.get_minimum_size().x and etiqueta.get_global_rect().end.x <= pantalla.end.x
	comprobar(etiqueta.text == "En la mano: la copia de la llave", "abajo dice \"%s\"" % etiqueta.text)
	comprobar(cabe and etiqueta.size.x > 300, "el texto cabe completo, sin cortarse (ancho %d)" % etiqueta.size.x)
	comprobar(etiqueta.get_global_rect().position.y > pantalla.size.y * 0.8, "está abajo, a la izquierda")
	estado.quitar_objeto("copia_llave")
	await _cuadros(2)
	comprobar(estado.en_mano == "" and etiqueta.text == "" and not jugador.mano.visible,
			"si el objeto se gasta, la mano queda vacía")

	print("Los objetos solo sirven en la mano: el aviso lo dice")
	var interfaz: CanvasLayer = escena.get_node("interfaz")
	var recogible := StaticBody3D.new()
	recogible.set_script(load("res://scripts/objeto_recogible.gd"))
	recogible.objeto = "gancho"
	recogible.nombre = "el gancho de ropa"
	escena.add_child(recogible)
	recogible.interactuar()
	await _cuadros(3)
	comprobar(interfaz.aviso.text == "Tomaste el gancho de ropa. " + Objetos.AVISO_TOMAR_EN_LA_MANO,
			"al tomar el gancho dice cómo usarlo: \"%s\"" % interfaz.aviso.text)
	comprobar(interfaz.aviso.get_global_rect().end.x <= pantalla.end.x and interfaz.aviso.get_line_count() <= 2,
			"el aviso cabe en la pantalla (%d líneas)" % interfaz.aviso.get_line_count())
	comprobar(Objetos.como_usar("pedazo_plano_2") == "Abre el inventario (Tab) y elige «Armar el plano».",
			"con un pedazo del plano dice cómo armarlo")
	var cocina: Node = escena.get_node("puertas/cocina")
	comprobar(cocina.aviso_sobre_la_mano(), "en una puerta con llave, con la mano vacía y algo que llevar: dice cómo tomarlo")
	cocina._avisar_cerrada()
	await _cuadros(2)
	comprobar(interfaz.aviso.text == cocina.aviso_cerrada + " " + Objetos.AVISO_TOMAR_EN_LA_MANO,
			"la puerta dice \"%s\"" % interfaz.aviso.text)
	comprobar(not escena.get_node("puertas/puzle_1").aviso_sobre_la_mano() and not escena.get_node("puertas/escalera").aviso_sobre_la_mano(),
			"en la del teclado y la del candado no lo dice")
	estado.tomar_en_mano("gancho")
	comprobar(not cocina.aviso_sobre_la_mano(), "con algo en la mano no lo dice")
	estado.quitar_objeto("gancho")
	comprobar(not cocina.aviso_sobre_la_mano(), "sin nada que llevar no lo dice")

	print("Telemetría")
	var eventos: Array = JSON.parse_string(FileAccess.get_file_as_string(telemetria.ruta)).eventos
	var nombres := eventos.map(func(e): return e.evento)
	comprobar(nombres.count("inventario") >= 4 and nombres.count("en_mano") >= 4, "anota cuándo se abre el inventario y qué se toma en la mano")

	_terminar()


func _tecla(accion: String) -> void:
	var tecla := InputEventAction.new()
	tecla.action = accion
	tecla.pressed = true
	Input.parse_input_event(tecla)
	await _cuadros(2)
	var soltar := InputEventAction.new()
	soltar.action = accion
	Input.parse_input_event(soltar)
	await _cuadros(2)


func _cuadros(n: int) -> void:
	for i in n:
		await process_frame


func _terminar() -> void:
	telemetria.activa = false
	telemetria.id = ""
	for archivo in DirAccess.get_files_at(CARPETA_TELEMETRIA):
		DirAccess.remove_absolute(CARPETA_TELEMETRIA.path_join(archivo))
	DirAccess.remove_absolute(CARPETA_TELEMETRIA)
	print("")
	print("%d de %d comprobaciones pasaron" % [total - fallas, total])
	quit(1 if fallas > 0 else 0)


func comprobar(condicion: bool, descripcion: String) -> void:
	total += 1
	if condicion:
		print("  ok    ", descripcion)
	else:
		fallas += 1
		print("  FALLA ", descripcion)
