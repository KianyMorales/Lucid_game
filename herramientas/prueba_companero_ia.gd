extends SceneTree

# Prueba automática del Compañero con IA (16/11/2026). Usa un servidor de
# mentira hecho aquí mismo (no llama a Claude ni gasta nada):
#   godot --headless --path . --script res://herramientas/prueba_companero_ia.gd

const CARPETA_TELEMETRIA := "user://prueba_companero_ia"
const PUERTO := 18787

var fallas := 0
var total := 0
var escena: Node
var estado: Node
var telemetria: Node
var chat: CanvasLayer

# el servidor de mentira
var tcp: TCPServer
var conexiones: Array = []        # [{"peer", "datos"}]
var pedidos: Array = []           # los JSON que llegaron a /hablar
var respuesta: Array = []         # lo que responde /hablar (líneas)
var modo := "normal"              # "normal" o "silencio" (nunca responde)
var sirviendo := false


func _initialize() -> void:
	escena = load("res://escenas/principal.tscn").instantiate()
	root.add_child(escena)
	_probar.call_deferred()


func _probar() -> void:
	estado = root.get_node("GameState")
	estado.reiniciar()
	telemetria = root.get_node("Telemetria")
	telemetria.activa = true
	telemetria.carpeta = CARPETA_TELEMETRIA
	telemetria.iniciar()
	escena.get_node("pensamientos").ambiente_activo = false
	chat = escena.get_node("chat")
	chat.velocidad = 0.05
	chat.ia.servidor = "http://127.0.0.1:%d" % PUERTO
	chat.ia.espera_maxima = 1.0
	await _cuadros(5)

	print("Sin servidor: los diálogos de siempre")
	comprobar(not chat.ia.disponible, "en las pruebas no se busca el servidor solo")
	await chat.ia.comprobar()
	comprobar(not chat.ia.disponible, "sin servidor, no está disponible")

	print("Con el servidor")
	_encender()
	await chat.ia.comprobar()
	comprobar(chat.ia.disponible, "con el servidor encendido, está disponible")
	chat.abrir()
	comprobar(chat.modo_ia and chat.caja_escribir.visible and not chat.caja_opciones.visible, "se escribe libre: hay cuadro de texto y no hay opciones")
	comprobar(chat.entrada.max_length == 300, "hasta 300 letras por mensaje")
	await _hasta(func(): return _hay("¿Puedes verme?"), 5.0)
	comprobar(_hay("¿Puedes verme?") and pedidos.is_empty(), "«¿Puedes verme?» va tal cual, sin pedirle nada al servidor")
	comprobar(chat.respuestas.primer_encuentro, "y queda esperando la primera respuesta")

	print("La persona escribe")
	respuesta = [{"tipo": "mensaje", "texto": "Bien. No te preocupes por dónde estás. Solo sigue caminando."},
			{"tipo": "marca", "marca": "dijo_miedo"}, {"tipo": "fin"}]
	await _escribir("Sí, te veo")
	comprobar(pedidos.size() == 1, "el mensaje llega al servidor")
	var pedido: Dictionary = pedidos[-1] if pedidos.size() > 0 else {}
	comprobar(pedido.get("mensaje") == "Sí, te veo", "con lo que escribió la persona")
	var hilo: Array = pedido.get("conversacion", [])
	comprobar(hilo.size() == 1 and hilo[0].texto == "¿Puedes verme?", "la conversación va aparte, sin repetir el mensaje nuevo")
	var datos: Dictionary = pedido.get("estado", {})
	var claves := ["acto", "cuarto", "lucidez", "puzle", "resueltos", "segundos_sin_avanzar", "niebla",
			"sucesos", "marcas", "mensajes_cortados", "primer_encuentro", "pistas", "pendientes"]
	comprobar(claves.all(func(clave): return datos.has(clave)), "el estado llega completo %s" % [datos.keys()])
	comprobar(datos.get("acto") == 1 and datos.get("puzle") == "puerta_codigo" and datos.get("primer_encuentro") == true,
			"acto 1, puzle de la puerta y primer encuentro")
	var pistas: Dictionary = datos.get("pistas", {})
	comprobar(pistas.get("lista", []).size() == 4 and pistas.lista[0].exacta and not pistas.lista[1].exacta,
			"con las cuatro pistas del puzle (la primera, de la historia)")
	comprobar(not str(datos).contains("Sí, te veo"), "lo que escribió la persona no está en el estado")
	comprobar(_hay("Bien. No te preocupes por dónde estás. Solo sigue caminando."), "la respuesta aparece en el chat")
	comprobar(chat.respuestas.marcas.has("dijo_miedo") and not chat.respuestas.primer_encuentro, "recuerda la marca y ya no es el primer encuentro")
	comprobar(chat.mensajes[-1].de == "companero" and not chat.esperando and not chat.aviso_escribiendo.visible,
			"el «escribiendo…» se va cuando termina")

	print("Las pistas")
	respuesta = [{"tipo": "pista", "nivel": 0}, {"tipo": "mensaje", "texto": "Mira lo que ya está frente a ti."}, {"tipo": "fin"}]
	await _escribir("No sé qué hacer")
	comprobar(chat.respuestas.nivel_de_ayuda.get("puerta_codigo") == 0 and chat.respuestas.pistas_vistas.has("puerta_codigo"),
			"anota la pista que dio")
	respuesta = [{"tipo": "fin"}]
	await _escribir("Sigo sin entender")
	comprobar(pedidos[-1].estado.pistas.ya_vista, "la próxima vez el servidor sabe que ya la vio")

	print("Si la persona real no está bien")
	respuesta = [{"tipo": "riesgo"}, {"tipo": "mensaje", "texto": "Gracias por decírmelo."}, {"tipo": "fin"}]
	await _escribir("La verdad es que yo no estoy bien")
	var tarjetas: Array = chat.mensajes.filter(func(m): return m.de == "ayuda")
	comprobar(tarjetas.size() == 1 and tarjetas[0].texto.contains("9-1-1") and tarjetas[0].texto.contains("800-2737869"),
			"aparece la tarjeta con el 9-1-1 y la Línea Aquí Estoy")
	respuesta = [{"tipo": "fin"}]
	await _escribir("ok")
	comprobar(not pedidos[-1].conversacion.any(func(m): return m.de == "ayuda" or m.texto.contains("9-1-1")),
			"la tarjeta no se le manda al servidor")

	print("Nada de lo escrito va a la telemetría")
	telemetria.guardar()
	var guardado := JSON.stringify(telemetria.contenido())
	comprobar(not guardado.contains("Sí, te veo") and not guardado.contains("no estoy bien"), "ni una palabra")
	comprobar(guardado.contains("mensaje_persona") and guardado.contains("\"letras\""), "solo cuántas letras")

	print("La fila: los mensajes que llegan solos esperan")
	chat.recibir("Estoy bien. Sigue.")
	chat.recibir_cortado("Ya _asi llego", 1)
	comprobar(chat.fila.size() == 2 and not _hay("Estoy bien. Sigue."), "con la conversación abierta, esperan en la fila")
	chat._reloj += 10.0
	await _cuadros(3)
	comprobar(chat.fila.size() == 2, "a los 10 segundos sin escribir, todavía no")
	chat._reloj += 11.0
	await _hasta(func(): return _hay("Estoy bien. Sigue."), 5.0)
	comprobar(_hay("Estoy bien. Sigue.") and chat.fila.size() == 1, "a los 20 segundos sin escribir llega el primero")
	await _cuadros(5)
	comprobar(chat.fila.size() == 1, "el segundo espera unos segundos")
	chat._reloj += 3.1
	await _hasta(func(): return chat.fila.is_empty() and not chat.escribiendo, 8.0)
	var en_orden: Array = chat.mensajes.filter(func(m): return m.texto in ["Estoy bien. Sigue.", "Ya _asi llego"]).map(func(m): return m.texto)
	comprobar(en_orden == ["Estoy bien. Sigue.", "Ya _asi llego"], "llegan en orden")
	chat.recibir("¿Me escuchaste? Estoy cerca. No te muevas mucho.")
	comprobar(chat.fila.size() == 1, "otro más espera")
	chat.cerrar()
	await _hasta(func(): return _hay("¿Me escuchaste? Estoy cerca. No te muevas mucho."), 8.0)
	comprobar(_hay("¿Me escuchaste? Estoy cerca. No te muevas mucho.") and chat.fila.is_empty(), "al cerrar el chat, llega")

	print("Si tarda demasiado")
	modo = "silencio"
	chat.abrir()
	await _hasta(func(): return not chat.escribiendo, 5.0)
	await _escribir("¿Sigues ahí?", 8.0)
	comprobar(_hay(chat.UN_MOMENTO), "dice «%s»" % chat.UN_MOMENTO)
	comprobar(pedidos.filter(func(p): return p.mensaje == "¿Sigues ahí?").size() == 2, "y lo intenta otra vez")
	comprobar(not chat.modo_ia and chat.caja_opciones.visible and not chat.caja_escribir.visible,
			"si vuelve a fallar, vuelven los diálogos con opciones")
	await _hasta(func(): return chat.caja_opciones.get_child_count() > 0, 5.0)
	comprobar(chat.caja_opciones.get_child_count() > 0, "y se puede seguir eligiendo")
	chat.cerrar()

	print("Si el servidor dice que no (el tope de la partida)")
	modo = "normal"
	await chat.ia.comprobar()
	chat.abrir()
	comprobar(chat.modo_ia, "al volver a abrir, prueba otra vez con la IA")
	respuesta = [{"tipo": "error", "motivo": "tope"}]
	await _escribir("hola")
	comprobar(not chat.modo_ia and chat.caja_opciones.visible, "vuelven los diálogos de siempre, sin mensajes de error")
	chat.cerrar()

	print("Si se apaga el servidor")
	_apagar()
	await chat.ia.comprobar()
	comprobar(not chat.ia.disponible, "ya no está disponible")
	chat.abrir()
	comprobar(not chat.modo_ia and chat.caja_opciones.visible, "el chat usa los diálogos escritos")
	chat.cerrar()

	print("La clave nunca está en el juego")
	var malos := _buscar_clave("res://")
	comprobar(malos.is_empty(), "ningún archivo del juego tiene una clave ni la dirección de Claude %s" % [malos])
	var exportar := FileAccess.get_file_as_string("res://export_presets.cfg")
	comprobar(exportar.contains("servidor/*"), "la carpeta del servidor no va dentro del .exe")
	var ignorados := FileAccess.get_file_as_string("res://.gitignore")
	comprobar(ignorados.contains(".dev.vars") and ignorados.contains(".env"), "los archivos de claves nunca se suben a GitHub")
	comprobar(not FileAccess.get_file_as_string("res://servidor/wrangler.jsonc").contains("ANTHROPIC_API_KEY\":"),
			"la configuración del Worker no trae la clave (es un secreto de Cloudflare)")

	print("La dirección del servidor")
	var ia: Node = chat.ia
	ia.servidor = "https://lucid-companero.ejemplo.workers.dev"
	comprobar(ia.partes() == {"host": "lucid-companero.ejemplo.workers.dev", "puerto": 443, "cifrado": true, "camino": ""},
			"una dirección de Cloudflare va cifrada (HTTPS), al puerto 443")
	ia.servidor = ""
	await ia.comprobar()
	comprobar(not ia.disponible and await ia.hablar({}) == "error", "sin dirección no hay servidor (y el Compañero usa los diálogos)")

	print("")
	print("%d de %d comprobaciones pasaron" % [total - fallas, total])
	quit(1 if fallas > 0 else 0)


# ------------------------------------------------------------------
# el servidor de mentira
# ------------------------------------------------------------------

func _encender() -> void:
	tcp = TCPServer.new()
	tcp.listen(PUERTO, "127.0.0.1")
	sirviendo = true
	_servir()


func _apagar() -> void:
	sirviendo = false
	for conexion in conexiones:
		conexion.peer.disconnect_from_host()
	conexiones.clear()
	tcp.stop()


func _servir() -> void:
	while sirviendo:
		while tcp.is_connection_available():
			conexiones.append({"peer": tcp.take_connection(), "datos": PackedByteArray(), "listo": false})
		for conexion in conexiones.duplicate():
			var peer: StreamPeerTCP = conexion.peer
			peer.poll()
			if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
				conexiones.erase(conexion)
				continue
			var hay := peer.get_available_bytes()
			if hay > 0:
				conexion.datos.append_array(peer.get_data(hay)[1])
			if not conexion.listo:
				_atender(conexion)
		await process_frame


func _atender(conexion: Dictionary) -> void:
	var texto: String = conexion.datos.get_string_from_utf8()
	var fin := texto.find("\r\n\r\n")
	if fin < 0:
		return
	var cabeza := texto.substr(0, fin)
	var largo := 0
	for linea in cabeza.split("\r\n"):
		if linea.to_lower().begins_with("content-length:"):
			largo = int(linea.split(":")[1].strip_edges())
	var cuerpo_bytes: PackedByteArray = conexion.datos.slice(texto.substr(0, fin + 4).to_utf8_buffer().size())
	if cuerpo_bytes.size() < largo:
		return
	conexion.listo = true
	var peer: StreamPeerTCP = conexion.peer
	if cabeza.begins_with("GET /salud"):
		_responder(peer, "{\"ok\": true}")
	elif cabeza.begins_with("POST /hablar"):
		pedidos.append(JSON.parse_string(cuerpo_bytes.get_string_from_utf8()))
		if modo == "silencio":
			return   # nunca responde
		var lineas := ""
		for evento in respuesta:
			lineas += JSON.stringify(evento) + "\n"
		_responder(peer, lineas)


func _responder(peer: StreamPeerTCP, cuerpo: String) -> void:
	var bytes := cuerpo.to_utf8_buffer()
	var cabeza := "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % bytes.size()
	peer.put_data(cabeza.to_utf8_buffer())
	peer.put_data(bytes)


# ------------------------------------------------------------------
# ayudas
# ------------------------------------------------------------------

func _escribir(texto: String, espera := 5.0) -> void:
	await _hasta(func(): return not chat.escribiendo and not chat.esperando, 5.0)
	chat.entrada.text = texto
	chat.enviar()
	await _cuadros(2)
	await _hasta(func(): return not chat.esperando and not chat.escribiendo, espera)


func _hay(texto: String) -> bool:
	return chat.mensajes.any(func(m): return m.texto == texto)


# Archivos del juego (no la carpeta .godot, ni las exportaciones, ni los
# archivos locales de claves del servidor: .dev.vars o .env, que nunca se suben).
func _buscar_clave(carpeta: String) -> Array:
	var malos: Array = []
	var clave := "sk-" + "ant-"
	var direccion := "api." + "anthropic.com"
	var dir := DirAccess.open(carpeta)
	if dir == null:
		return malos
	dir.include_hidden = true
	for nombre in dir.get_directories():
		if nombre in [".godot", "exportaciones", ".git", "node_modules", ".wrangler"]:
			continue
		malos.append_array(_buscar_clave(carpeta.path_join(nombre)))
	for nombre in dir.get_files():
		var ruta := carpeta.path_join(nombre)
		# solo los archivos de texto (los de imagen, sonido o modelos no pueden tener código)
		var de_texto: bool = nombre.get_extension() in ["gd", "tscn", "tres", "gdshader", "godot", "cfg", "md", "py",
				"txt", "html", "json", "jsonc", "js", "svg", "ejemplo", "gitignore", "gitattributes", "import"]
		if nombre in [".dev.vars", ".env"] or not de_texto:
			continue
		var contenido := FileAccess.get_file_as_string(ruta)
		if contenido.contains(clave) or (contenido.contains(direccion) and not ruta.begins_with("res://servidor/")):
			malos.append(ruta)
	return malos


func _hasta(condicion: Callable, segundos: float) -> void:
	var limite := Time.get_ticks_msec() + int(segundos * 1000)
	while not condicion.call() and Time.get_ticks_msec() < limite:
		await process_frame


func _cuadros(cuantos: int) -> void:
	for i in cuantos:
		await process_frame


func comprobar(condicion: bool, descripcion: String) -> void:
	total += 1
	if condicion:
		print("  ok   ", descripcion)
	else:
		fallas += 1
		print("  FALLA ", descripcion)
