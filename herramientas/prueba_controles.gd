extends SceneTree

# Prueba automática de la pantalla de los controles (controles.gd): se abre desde
# el menú de inicio y desde la pausa, las teclas salen de la configuración del
# juego y Esc la cierra.
#   godot --headless --path . --script res://herramientas/prueba_controles.gd

var fallas := 0
var total := 0


func _initialize() -> void:
	_probar.call_deferred()


func _probar() -> void:
	root.get_node("GameState").reiniciar()

	print("Las teclas, de la configuración del juego")
	comprobar(Controles.tecla_de(["interact"]) == "E" and Controles.tecla_de(["inventario"]) == "Tab", "E para usar y Tab para el inventario")
	comprobar(Controles.tecla_de(["forward", "left", "back", "right"]) == "W A S D", "W A S D para caminar")
	comprobar(Controles.tecla_de(["pulsera"]) == "Q (mantener)" and Controles.tecla_de(["quit"]) == "Esc", "Q (mantener) para la pulsera y Esc para la pausa")
	comprobar(Controles.tecla_de(["barra"]) == "Barra espaciadora (mantener)", "la barra espaciadora, mantenida")
	var filas := []
	for grupo in Controles.GRUPOS:
		filas.append_array(grupo[1])
	comprobar(filas.size() == 10 and not filas.any(func(f): return String(f[1]).contains("letras")), "10 controles en 3 grupos (sin «Números o letras»)")
	comprobar(filas.any(func(f): return f[2] == "Cuando el juego lo pida"), "la barra no adelanta el final: «Cuando el juego lo pida»")

	print("Desde el menú de inicio")
	var menu: Node = load("res://escenas/menu_inicio.tscn").instantiate()
	menu.al_entrar = func(): pass
	root.add_child(menu)
	await _cuadros(3)
	comprobar(menu.boton_controles.text == "Controles" and menu.boton_controles.get_index() < menu.boton_salir.get_index(),
			"hay un botón «Controles», antes de «Salir»")
	menu.boton_controles.pressed.emit()
	await _cuadros(2)
	var controles: Node = root.get_tree().get_first_node_in_group("controles")
	comprobar(controles != null and controles.esta_abierto and controles.panel.visible, "lo abre")
	var textos: Array = controles.panel.find_children("*", "Label", true, false).map(func(l): return l.text) if controles else []
	comprobar(["Moverse y mirar", "Usar las cosas", "En algunos momentos", "W A S D", "Caminar", "Q (mantener)"].all(func(t): return t in textos),
			"con sus tres grupos y las teclas")
	await _tecla("quit")
	comprobar(not is_instance_valid(controles) or not controles.esta_abierto, "Esc la cierra")
	await _cuadros(2)
	comprobar(menu.boton_controles.has_focus(), "y vuelve al botón «Controles»")
	menu.queue_free()
	await _cuadros(2)

	print("Desde la pausa")
	var escena: Node = load("res://escenas/principal.tscn").instantiate()
	root.add_child(escena)
	escena.get_node("pensamientos").ambiente_activo = false
	await _cuadros(3)
	var pausa: Node = escena.get_node("pausa")
	pausa.al_cerrar = func(): pass
	pausa.pausar()
	await _cuadros(2)
	comprobar(pausa.boton_controles.text == "Controles" and pausa.boton_controles.get_index() == pausa.boton_continuar.get_index() + 1,
			"en la pausa, «Controles» va debajo de «Continuar»")
	pausa.boton_controles.pressed.emit()
	await _cuadros(2)
	controles = root.get_tree().get_first_node_in_group("controles")
	comprobar(controles != null and controles.esta_abierto and controles.layer > pausa.layer, "lo abre encima de la pausa")
	comprobar(paused, "con el juego todavía en pausa")
	controles.boton_volver.pressed.emit()
	await _cuadros(2)
	comprobar(not is_instance_valid(controles) or not controles.esta_abierto, "«Volver» la cierra")
	comprobar(pausa.esta_en_pausa() and paused, "y la pausa sigue abierta")
	pausa.abrir_controles()
	await _cuadros(2)
	await _tecla("quit")
	comprobar(pausa.esta_en_pausa(), "Esc cierra solo los controles, no la pausa")
	pausa.continuar()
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
