extends Node

# Habla con el servidor del Compañero (servidor/, en Cloudflare Workers; 16/11/2026).
#
# El juego NUNCA habla directo con Claude ni conoce la clave: solo le escribe a
# nuestro servidor, por HTTPS. Si no hay servidor (sin internet, o todavía sin
# publicar: SERVIDOR vacío), el chat usa los diálogos escritos de siempre (chat.gd).
#
# - comprobar(): pregunta si el servidor está (GET /salud). Lo hace al empezar
#   y cada vez que se abre el chat.
# - hablar(datos): manda el mensaje y el estado (POST /hablar) y va avisando lo
#   que llega, línea por línea, apenas llega (streaming):
#     {"tipo": "mensaje", "texto"}   un mensaje del Compañero
#     {"tipo": "riesgo"}             la persona real podría estar mal
#     {"tipo": "pista", "nivel"}     dio la pista de ese nivel
#     {"tipo": "marca", "marca"}     algo que recordar (pidio_paz, dijo_miedo)
#     {"tipo": "error", "motivo"}    no se pudo (límite, Claude falló...)
#     {"tipo": "fin"}
#   Devuelve "ok", "tarde" (nada en espera_maxima segundos) o "error".

signal evento(datos: Dictionary)

# La dirección del Worker publicado en Cloudflare (ver servidor/LEEME.md). Vacía:
# no hay servidor y el Compañero usa los diálogos escritos.
const SERVIDOR := "https://lucid-game.kianymorales13.workers.dev"
const ESPERA_MAXIMA := 10.0      # segundos sin que llegue nada
const ESPERA_SALUD := 4.0

var servidor := SERVIDOR         # las pruebas lo cambian (http://127.0.0.1:...)
var espera_maxima := ESPERA_MAXIMA
var disponible := false
var comprobando := false


func _ready() -> void:
	# en las pruebas automáticas (herramientas/prueba_*.gd) no se busca el
	# servidor solo ni se usa el de verdad: así no cambian ni gastan; la prueba
	# de la IA pone el suyo (uno falso, en esta misma compu)
	if get_tree().get_script() != null:
		servidor = ""
		return
	comprobar()


func comprobar() -> void:
	if comprobando:
		return
	if servidor == "":
		disponible = false
		return
	comprobando = true
	var http := HTTPClient.new()
	var ok := await _conectar(http, ESPERA_SALUD)
	if ok and http.request(HTTPClient.METHOD_GET, _ruta("/salud"), _cabeceras()) == OK:
		var cuerpo = JSON.parse_string(await _leer_todo(http, ESPERA_SALUD))
		disponible = http.get_response_code() == 200 and cuerpo is Dictionary and cuerpo.get("ok") == true
	else:
		disponible = false
	http.close()
	comprobando = false


func hablar(datos: Dictionary) -> String:
	if servidor == "":
		return "error"
	var http := HTTPClient.new()
	var limite := _ahora() + espera_maxima
	if not await _conectar(http, espera_maxima):
		http.close()
		return "error"
	var cuerpo := JSON.stringify(datos)
	var cabeceras := _cabeceras()
	cabeceras.append("Content-Type: application/json")
	if http.request(HTTPClient.METHOD_POST, _ruta("/hablar"), cabeceras, cuerpo) != OK:
		http.close()
		return "error"
	var resultado := "error"
	var resto := PackedByteArray()
	var llego_algo := false
	while true:
		http.poll()
		var estado := http.get_status()
		if estado == HTTPClient.STATUS_BODY:
			var trozo := http.read_response_body_chunk()
			if trozo.size() > 0:
				resto.append_array(trozo)
				var fin := resto.find(10)   # "\n"
				while fin >= 0:
					var linea := resto.slice(0, fin).get_string_from_utf8()
					resto = resto.slice(fin + 1)
					var dato = JSON.parse_string(linea)
					if dato is Dictionary and dato.has("tipo"):
						llego_algo = true
						if dato.tipo == "fin":
							resultado = "ok"
						elif dato.tipo == "error":
							resultado = "error"
						else:
							evento.emit(dato)
					fin = resto.find(10)
		elif estado not in [HTTPClient.STATUS_REQUESTING, HTTPClient.STATUS_CONNECTED]:
			break   # terminó o se cortó
		elif estado == HTTPClient.STATUS_CONNECTED and http.get_response_code() > 0:
			break
		if resultado == "ok":
			break
		if not llego_algo and _ahora() > limite:
			http.close()
			return "tarde"
		await get_tree().process_frame
	http.close()
	if resultado != "ok" and not llego_algo:
		disponible = false
	return resultado


# "https://nombre.workers.dev" -> host, puerto y si va cifrado.
func partes() -> Dictionary:
	var cifrado := servidor.begins_with("https://")
	var resto := servidor.trim_prefix("https://").trim_prefix("http://")
	var base := resto.split("/")[0]
	var camino := resto.substr(base.length()).trim_suffix("/")
	var puerto := 443 if cifrado else 80
	var host := base
	if base.contains(":"):
		host = base.split(":")[0]
		puerto = int(base.split(":")[1])
	return {"host": host, "puerto": puerto, "cifrado": cifrado, "camino": camino}


func _ruta(fin: String) -> String:
	return partes().camino + fin


func _cabeceras() -> PackedStringArray:
	return PackedStringArray(["User-Agent: LUCID", "Accept: application/x-ndjson, application/json"])


func _conectar(http: HTTPClient, espera: float) -> bool:
	var datos := partes()
	var tls: TLSOptions = TLSOptions.client() if datos.cifrado else null
	if http.connect_to_host(datos.host, datos.puerto, tls) != OK:
		return false
	var limite := _ahora() + espera
	while http.get_status() in [HTTPClient.STATUS_CONNECTING, HTTPClient.STATUS_RESOLVING]:
		http.poll()
		if _ahora() > limite:
			return false
		await get_tree().process_frame
	return http.get_status() == HTTPClient.STATUS_CONNECTED


func _leer_todo(http: HTTPClient, espera: float) -> String:
	var limite := _ahora() + espera
	var cuerpo := PackedByteArray()
	while _ahora() < limite:
		http.poll()
		var estado := http.get_status()
		if estado == HTTPClient.STATUS_BODY:
			cuerpo.append_array(http.read_response_body_chunk())
		elif estado != HTTPClient.STATUS_REQUESTING:
			break
		await get_tree().process_frame
	return cuerpo.get_string_from_utf8()


func _ahora() -> float:
	return Time.get_ticks_msec() / 1000.0
