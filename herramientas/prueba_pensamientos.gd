extends SceneTree

# Prueba automática de los pensamientos (tarea 1.3):
#   godot --headless --path . --script res://herramientas/prueba_pensamientos.gd

const CARPETA_TELEMETRIA := "user://prueba_pensamientos"
# palabras con género que no deben aparecer en los pensamientos
const CON_GENERO := ["sola", "cansado", "cansada", "quieto", "quieta", "tranquilo", "tranquila",
		"encerrado", "encerrada", "listo", "lista", "loco", "loca", "él", "ella"]

var fallas := 0
var total := 0
var escena: Node
var pensamientos: Node
var estado: Node
var telemetria: Node


func _initialize() -> void:
	escena = load("res://escenas/principal.tscn").instantiate()
	root.add_child(escena)
	pensamientos = escena.get_node("pensamientos")
	_probar.call_deferred()


func _probar() -> void:
	estado = root.get_node("GameState")
	estado.reiniciar()
	telemetria = root.get_node("Telemetria")
	telemetria.activa = true
	telemetria.carpeta = CARPETA_TELEMETRIA
	telemetria.iniciar()
	pensamientos.ambiente_activo = false

	print("Las frases")
	var frases: Dictionary = PensamientosFrases.FRASES
	var borrador: Dictionary = PensamientosFrases.BORRADOR
	comprobar(frases.size() == 44, "hay 44 frases: 28 de la historia (4 del puzle 4, en BORRADOR) y 16 nuevas aprobadas (%d)" % frases.size())
	comprobar(frases.keys().all(func(id): return not borrador.has(id)), "los borradores tienen sus propios nombres")
	var con_genero := []
	for id in frases.keys() + borrador.keys():
		var texto: String = (frases[id] if frases.has(id) else borrador[id]).texto.to_lower()
		for palabra in texto.split(" ", false):
			if palabra.strip_edges().trim_suffix(".").trim_suffix(",").trim_suffix("?") in CON_GENERO:
				con_genero.append(id)
	comprobar(con_genero.is_empty(), "ninguna frase tiene género %s" % [con_genero])
	comprobar(["b1_manana_si", "b2_explicar", "b3_tarde"].all(func(id): return id in PensamientosFrases.de(frases[id].acto, "ambiente")),
			"las frases nuevas suenan de ambiente en su acto")
	comprobar(borrador.keys().all(func(id): return not id in PensamientosFrases.de(borrador[id].acto, "ambiente")),
			"el juego no usa lo que quede en el borrador")

	print("Al empezar")
	await _segundos(3.3)
	var primera := _voces_sonando()
	comprobar(primera.size() == 1 and primera[0].get_meta("frase") == "a1_no_es_momento",
			"a los 3 s se oye \"Todavía no es momento de salir.\"")
	comprobar(primera.size() == 1 and primera[0].volume_db < pensamientos.VOLUMEN_POR_ACTO[1],
			"en voz muy baja (%.0f dB)" % (primera[0].volume_db if primera.size() else 0.0))
	pensamientos.callar()

	print("Cómo suenan")
	var voz: AudioStreamPlayer3D = pensamientos.decir("a1_cumpleanos")
	comprobar(voz.playing and voz.bus == &"Pensamientos", "suena por el canal de los pensamientos")
	comprobar(voz.stream is AudioStreamWAV and voz.stream.get_length() > 1.0, "con un susurro de %.1f s" % voz.stream.get_length())
	comprobar(pensamientos._fuentes_de_susurros().size() == 2, "las dos grabaciones de susurros están (sin comprimir, para cortarlas)")
	var texto: String = PensamientosFrases.FRASES["a1_cumpleanos"].texto
	comprobar(voz.stream.data == pensamientos.pedazo_de_susurros(texto).data and voz.stream.data != pensamientos._susurro(texto).data,
			"es un pedazo de las grabaciones, no el susurro hecho con código")
	var pedazos := {}
	var callados := []
	for id in PensamientosFrases.FRASES:
		var pedazo: AudioStreamWAV = pensamientos.pedazo_de_susurros(PensamientosFrases.FRASES[id].texto)
		pedazos[pedazo.data] = true
		if pensamientos._fuerza(pedazo.data, 0, pedazo.data.size() / 2) < pensamientos.FUERZA_MINIMA * 0.9:
			callados.append(id)
	comprobar(callados.is_empty(), "ningún pedazo es un silencio %s" % [callados])
	comprobar(pedazos.size() == PensamientosFrases.FRASES.size(), "cada frase tiene su propio pedazo (%d)" % pedazos.size())
	var primer: PackedByteArray = pensamientos.pedazo_de_susurros(texto).data
	comprobar(absi(primer.decode_s16(0)) < 200 and absi(primer.decode_s16(primer.size() - 2)) < 200, "y empieza y termina suave")
	var otra: AudioStreamPlayer3D = pensamientos.decir("a1_cumpleanos")
	comprobar(otra.stream == voz.stream, "la misma frase siempre suena igual (no se genera dos veces)")
	pensamientos.callar()
	var izquierda: AudioStreamPlayer3D = pensamientos.decir("a1_hazlo_tu", {"paneo": -1.0})
	var derecha: AudioStreamPlayer3D = pensamientos.decir("a1_no_es_para_ti", {"paneo": 1.0})
	await _segundos(0.05)
	var camara: Camera3D = escena.get_node("jugador/camara_pivot/camara")
	var lado_izq: float = (camara.global_transform.affine_inverse() * izquierda.global_position).x
	var lado_der: float = (camara.global_transform.affine_inverse() * derecha.global_position).x
	comprobar(lado_izq < -0.5 and lado_der > 0.5, "uno suena a la izquierda y otro a la derecha de la cabeza")
	comprobar(pensamientos.sonando() == 2, "suenan dos a la vez")

	print("El coro del Acto III")
	pensamientos.callar()
	pensamientos.coro(["a3_abre_la_puerta", "a3_no_te_muevas", "a3_llama", "a3_nadie_contesta"])
	var lados := _voces_sonando().map(func(v): return v.get_meta("paneo"))
	lados.sort()
	comprobar(pensamientos.sonando() == 4, "suenan cuatro a la vez")
	comprobar(lados[0] < -0.5 and lados[-1] > 0.5, "repartidas de izquierda a derecha %s" % [lados])
	pensamientos.callar()

	print("Ambiente según el acto")
	for acto in [1, 2, 3]:
		if estado.acto < acto:
			estado.empezar_acto(acto)
		var dichas := {}
		for i in 12:
			pensamientos.callar()
			pensamientos.decir_ambiente()
			dichas[_voces_sonando()[0].get_meta("frase")] = true
		var permitidas: Array = PensamientosFrases.de(acto, "ambiente") + (PensamientosFrases.de(3, "coro") if acto == 3 else [])
		comprobar(dichas.keys().all(func(id): return id in permitidas), "Acto %d: solo frases de su acto %s" % [acto, dichas.keys()])
	comprobar(pensamientos.VOLUMEN_POR_ACTO[1] < pensamientos.VOLUMEN_POR_ACTO[2] and pensamientos.VOLUMEN_POR_ACTO[2] < pensamientos.VOLUMEN_POR_ACTO[3],
			"suenan más fuerte en cada acto")
	comprobar(pensamientos.ESPERA_POR_ACTO[3].y < pensamientos.ESPERA_POR_ACTO[1].x, "en el Acto III hablan mucho más seguido")
	pensamientos.callar()

	print("Pausa y volumen")
	pensamientos.decir("a2_ni_eso")
	escena.get_node("pausa").pausar()
	comprobar(not _voces_sonando()[0].can_process(), "en la pausa los pensamientos se detienen")
	escena.get_node("pausa").continuar()
	comprobar(_voces_sonando()[0].can_process(), "y siguen al continuar")
	# las barras de desplazamiento (del chat, por ejemplo) no son controles de volumen
	var controles := escena.find_children("*", "Range", true, false).filter(func(c): return not c is ScrollBar)
	comprobar(controles.size() == 1, "sigue habiendo un solo control de volumen (el general)")

	print("También se leen")
	pensamientos.callar()
	await _segundos(1.0)
	comprobar(pensamientos.textos.is_empty(), "callados, no hay texto en pantalla")
	var ancho: float = root.get_visible_rect().size.x
	pensamientos.decir("a2_ni_eso", {"paneo": -0.9})
	pensamientos.decir("a2_se_esta_cansando", {"paneo": 0.9})
	comprobar(pensamientos.textos_en_pantalla() == ["Ni eso te sale.", "¿Ves? Se está cansando. Todo el mundo se cansa."],
			"cada frase que suena aparece escrita, con sus palabras %s" % [pensamientos.textos_en_pantalla()])
	await _segundos(0.5)
	var texto_izq: Label = pensamientos.textos[0].rotulo
	var texto_der: Label = pensamientos.textos[1].rotulo
	comprobar(texto_izq.get_global_rect().get_center().x < ancho * 0.45 and texto_der.get_global_rect().get_center().x > ancho * 0.55,
			"cada una del lado por donde suena")
	comprobar(texto_izq.modulate.a > 0.3, "y se ve (alfa %.2f)" % texto_izq.modulate.a)
	var canal := AudioServer.get_bus_index("Pensamientos")
	var antes := AudioServer.get_bus_volume_db(canal)
	AudioServer.set_bus_volume_db(canal, pensamientos.CANAL_BAJO_DB)
	var con_lucidez: float = pensamientos._alfa_por_lucidez()
	AudioServer.set_bus_volume_db(canal, pensamientos.CANAL_ALTO_DB)
	var sin_lucidez: float = pensamientos._alfa_por_lucidez()
	AudioServer.set_bus_volume_db(canal, antes)
	comprobar(con_lucidez < sin_lucidez, "con más lucidez (más bajo) se ve más transparente (%.2f < %.2f)" % [con_lucidez, sin_lucidez])
	var lugar := Vector3(0, 1.5, -40)
	pensamientos.decir("a2_por_aqui", {"en": lugar, "guia": true})
	comprobar(pensamientos.voces.any(func(v): return v.playing and v.has_meta("en") and v.global_position.distance_to(lugar) < 0.01),
			"una voz que guía suena desde un lugar del mundo, no pegada a la cabeza")
	pensamientos.callar()
	comprobar(pensamientos.textos_en_pantalla().is_empty(), "al callar, el texto deja de estar")
	await _segundos(pensamientos.SEGUNDOS_DESVANECER + 0.3)
	comprobar(pensamientos.textos.is_empty(), "y se desvanece del todo")
	pensamientos.coro(["a3_abre_la_puerta", "a3_no_te_muevas", "a3_llama", "a3_nadie_contesta"])
	comprobar(pensamientos.textos_en_pantalla().size() == 4, "en el coro del Acto III se ven las cuatro, encimadas")
	pensamientos.callar()

	print("Telemetría")
	var eventos: Array = JSON.parse_string(FileAccess.get_file_as_string(telemetria.ruta)).eventos
	var dichos := eventos.filter(func(e): return e.evento == "pensamiento")
	comprobar(dichos.size() >= 10 and dichos[0].datos.frase == "a1_no_es_momento", "anota cada pensamiento (%d)" % dichos.size())

	_terminar()


func _voces_sonando() -> Array:
	return pensamientos.voces.filter(func(v): return v.playing)


func _terminar() -> void:
	telemetria.activa = false
	telemetria.id = ""
	for archivo in DirAccess.get_files_at(CARPETA_TELEMETRIA):
		DirAccess.remove_absolute(CARPETA_TELEMETRIA.path_join(archivo))
	DirAccess.remove_absolute(CARPETA_TELEMETRIA)
	print("")
	print("%d de %d comprobaciones pasaron" % [total - fallas, total])
	quit(1 if fallas > 0 else 0)


func _segundos(segundos: float) -> void:
	for i in int(segundos * Engine.physics_ticks_per_second):
		await physics_frame


func comprobar(condicion: bool, descripcion: String) -> void:
	total += 1
	if condicion:
		print("  ok    ", descripcion)
	else:
		fallas += 1
		print("  FALLA ", descripcion)
