extends SceneTree

# Prueba automática del final (tarea 4.3): la llamada, el silencio, la barra de
# silencio, «...ayuda.», el corte a negro y la pantalla de recursos.
#   godot --headless --path . --script res://herramientas/prueba_final.gd

const VELOCIDAD := 8.0          # el final corre más rápido para no esperar

var fallas := 0
var total := 0
var escena: Node
var estado: Node
var puzle: Node3D
var final: Node
var momentos: Node3D
var jugador: CharacterBody3D
var pausa: CanvasLayer
var pensamientos: Node
var terminados := [0]


func _initialize() -> void:
	_probar.call_deferred()


func _probar() -> void:
	estado = root.get_node("GameState")
	estado.reiniciar()
	estado.restaurar({"acto": 3, "lucidez": 75.0, "banderas": {"puzle_puerta_codigo": true, "puzle_habitacion_cerrada": true,
			"puzle_platos": true, "puzle_cuadro": true, "puzle_dos_capas": true, "celular_rechazado": true, "sentido_mirar": true,
			"sentido_tocar": true, "sentido_escuchar": true, "cartas_ordenadas": true, "candado_del_celular_abierto": true}})
	escena = load("res://escenas/principal.tscn").instantiate()
	root.add_child(escena)
	puzle = escena.get_node("puzle_6")
	final = puzle.final_del_juego
	momentos = escena.get_node("momentos")
	jugador = escena.get_node("jugador")
	pausa = escena.get_node("pausa")
	pausa.al_cerrar = func(): pass
	pensamientos = escena.get_node("pensamientos")
	await _cuadros(5)
	puzle.restaurar()
	final.velocidad = VELOCIDAD
	final.terminado.connect(func(): terminados[0] += 1)

	print("Antes")
	comprobar(final.etapa == "" and not final._capa.visible, "antes de la contraseña no pasa nada")
	comprobar(InputMap.has_action("barra") and InputMap.action_get_events("barra").any(func(e): return e is InputEventKey and e.physical_keycode == KEY_SPACE),
			"la barra espaciadora es la acción \"barra\"")
	momentos.empezar()
	momentos._momento_3()
	await _fisica(2)
	puzle.tomar.interactuar()
	for letra in "CERCA":
		puzle.contrasena.escribir(letra)
	await _fisica(2)

	print("La llamada")
	comprobar(final.etapa == "llamada", "con CERCA empieza el final: entra una llamada")
	comprobar(final.pantalla.get_parent() == momentos.celular, "la pantalla está sobre el celular")
	comprobar(puzle.tomar.texto_pista == "" and not final.se_puede_contestar(), "mientras titila, todavía no se puede contestar")
	final.velocidad = 1.0   # el titileo, a velocidad normal
	var encendida := {}
	while final._t < final.SEGUNDOS_TITILA:
		encendida[final.pantalla.visible] = true
		await process_frame
	comprobar(encendida.has(true) and encendida.has(false), "la pantalla titila")
	final.velocidad = VELOCIDAD
	await _fisica(2)
	comprobar(final.timbre.playing and final.timbre.get_parent() == momentos.celular, "suena el timbre, en el celular")
	comprobar(final.pantalla.visible and puzle.tomar.texto_pista == "[E] Contestar", "después: \"[E] Contestar\"")
	pensamientos.decir("a3_no_es_para_ti")
	comprobar(pensamientos.sonando() > 0, "(un pensamiento suena antes de contestar)")

	print("Silencio")
	puzle.tomar.interactuar()
	await _fisica(2)
	comprobar(final.etapa == "silencio" and not final.timbre.playing, "al contestar, el timbre se calla")
	comprobar(pensamientos.sonando() == 0 and not pensamientos.ambiente_activo, "los pensamientos callan (y no vuelven)")
	comprobar(jugador.bloqueado, "la persona ya no se mueve")
	comprobar(final.linea.playing, "se oye la línea de la llamada")
	comprobar(puzle.tomar.texto_pista == "", "ya no hay nada que tomar ni contestar")
	await _hasta(func(): return final.etapa == "barra")
	comprobar(final._texto_voz.text == "¿Estás ahí? ¿Puedes escucharme?" and final._texto_voz.modulate.a > 0.9, "aparece «¿Estás ahí? ¿Puedes escucharme?»")
	await _cuadros(30)
	comprobar(final._aviso.text == "Mantén presionada la barra espaciadora" and final._aviso.modulate.a > 0.9, "aparece \"Mantén presionada la barra espaciadora\"")
	comprobar(final.lleno == 0.0, "la barra empieza vacía")

	print("La barra de silencio")
	Input.action_press("barra")
	await _hasta(func(): return final.lleno >= 0.4)
	comprobar(final.lleno < 1.0 and final._barra.size.x > 0.0, "mientras se mantiene presionada, se llena despacio")
	Input.action_release("barra")
	await _cuadros(2)
	comprobar(final.etapa == "barra" and final.veces_soltada_antes == 1, "si se suelta antes, no pasa nada")
	var antes: float = final.lleno
	await _cuadros(10)
	comprobar(final.lleno < antes and final.lleno > 0.0, "y se vacía despacio")
	Input.action_press("barra")
	await _hasta(func(): return final.lleno >= 1.0)
	await _cuadros(10)
	comprobar(final.etapa == "barra", "llena, mientras no se suelta, sigue esperando")
	Input.action_release("barra")
	await _cuadros(2)
	comprobar(final.etapa == "ayuda", "al soltarla llena...")
	await _cuadros(30)
	comprobar(final._texto_ayuda.text == "...ayuda." and final._texto_ayuda.modulate.a > 0.9, "...el personaje dice «...ayuda.»")
	comprobar(final._aviso.modulate.a == 0.0 and final._barra_fondo.modulate.a == 0.0, "la barra se va")

	print("Corte a negro")
	await _hasta(func(): return final.etapa == "negro")
	comprobar(final._negro.modulate.a == 1.0 and final._texto_ayuda.modulate.a == 0.0, "corte a negro")
	comprobar(not final.linea.playing, "la llamada se corta")
	comprobar(estado.tiene("final"), "queda la bandera final")
	# (un diccionario: la función de adentro no puede cambiar variables de afuera)
	var visto := {}
	var mientras_negro := func() -> bool:
		if final.sonidos_en_negro.playing:
			visto[final.sonidos_en_negro.stream.get_length()] = true
		if final._luz.modulate.a > 0.5 and final._texto_luz.modulate.a > 0.9 and final._texto_manos.modulate.a == 0.0:
			visto["luz"] = true
		if final._texto_manos.modulate.a > 0.9 and final._texto_luz.modulate.a == 0.0:
			visto["manos"] = true
		return final.etapa == "terminado"
	await _hasta(mientras_negro, 60.0)
	comprobar(visto.size() >= 5, "en negro suenan tres sonidos distintos (%d)" % (visto.size() - 2))
	comprobar(final._sono.keys() == ["pasos", "llave", "puerta"], "pasos, una llave y una puerta que se abre, en ese orden")
	var pasos: AudioStream = final.sonido_de_pasos()
	comprobar(pasos.resource_path == "res://sonidos/final/pasos.wav" and absf(pasos.get_length() - 4.4) < 0.05, "los pasos son la grabación, recortada (%.2f s)" % pasos.get_length())
	comprobar(final.PASOS_EN + pasos.get_length() < final.LLAVE_EN, "los pasos terminan antes de la llave")
	var puerta: AudioStream = final.sonido_de_puerta()
	comprobar(puerta.resource_path == "res://sonidos/final/puerta.wav" and absf(puerta.get_length() - 2.0) < 0.05, "la puerta es la grabación, recortada (%.2f s)" % puerta.get_length())
	comprobar(final.PUERTA_EN + puerta.get_length() <= final.LUZ_DESDE + 0.5, "la puerta termina cuando entra la luz")
	comprobar(visto.has("luz") and final._texto_luz.text == "Luz que entra.", "una luz entra: «Luz que entra.»")
	comprobar(visto.has("manos") and final._texto_manos.text == "Manos que sostienen.", "después, solo: «Manos que sostienen.»")

	print("Al terminar")
	comprobar(terminados[0] == 1, "avisa que terminó")
	comprobar(pausa.recursos.visible, "se ve la pantalla de recursos de ayuda")
	comprobar(pausa.recursos.texto_completo().contains("Antes de irte"), "con sus recursos")
	_terminar()


# espera (con un límite) hasta que la condición se cumpla
func _hasta(condicion: Callable, segundos := 20.0) -> void:
	var fin := Time.get_ticks_msec() + int(segundos * 1000)
	while not condicion.call() and Time.get_ticks_msec() < fin:
		await process_frame


func _fisica(n: int) -> void:
	for i in n:
		await physics_frame


func _cuadros(n: int) -> void:
	for i in n:
		await process_frame


func _terminar() -> void:
	paused = false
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
