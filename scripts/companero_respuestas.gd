extends Node

# Qué conversación del Compañero sale en el chat (sin modelo de lenguaje). Las
# conversaciones están en companero_dialogos.gd.
#
# Al abrir el chat, primero lo que tiene que decir sí o sí, una vez cada cosa:
# 1. Un recuerdo: si se resolvió un puzle y todavía no lo nombró
#    (las frases de companero_frases.gd).
# 2. Después del recuerdo del comedor.
# 3. Después de la niebla de las voces (una vez por cada niebla).
# 4. Lo primero que dice en el acto.
# Si no hay nada de eso, el menú: "¿Me ayudas?", "¿Podemos hablar?" o "Nada,
# gracias.". Después de cada conversación vuelve el menú ("¿Algo más?").
#
# - Lo que se dice tiene su momento: el recuerdo de un puzle (solo el último y de
#   hace poco), la charla de la niebla y el saludo del acto vencen (VENCE_*).
# - Si la persona lleva rato sin avanzar, un aviso dice que el Compañero quiere
#   ayudar (solo cuando está libre; no abre el chat).
# - "¿Me ayudas?": la ayuda del puzle en el que está la persona, por niveles. Con
#   "No entiendo." pasa al siguiente; la próxima vez empieza en el último que vio.
# - "¿Podemos hablar?": la próxima conversación del acto que todavía no salió.
#   Algunas solo salen si antes pasó algo (una "marca"): así retoma lo que la
#   persona respondió.
# - El saludo del menú cambia según cómo le viene respondiendo: si se acerca, si
#   se aleja o ni una cosa ni la otra.

#
# Con la IA (16/11/2026; servidor/ en Cloudflare y companero_ia.gd):
# - estado_para_ia(): lo que pasa ahora (acto, cuarto, lucidez, puzle, lo
#   resuelto, cuánto lleva sin avanzar, la niebla, lo último que pasó, las
#   pistas y lo que recuerda). Va aparte de lo que escribe la persona.
# - pendientes_para_ia(): lo que tiene que decir "sí o sí". Las frases de la
#   historia y los recuerdos de los puzles van tal cual ("exacta"); el resto
#   ("idea") lo dice la IA con sus palabras.
# - pista_dada(): la IA dio la pista de ese nivel (la próxima vez, la siguiente).

var marcas := {}                    # lo que el Compañero recuerda (pidio_paz, dijo_miedo...)
var actitudes := {"acerca": 0, "duda": 0, "aleja": 0}
var nivel_de_ayuda := {}            # puzle -> el último nivel que vio
var pistas_vistas := {}             # puzle -> true (ya vio la del nivel guardado; con la IA)
var sucesos: Array[Dictionary] = []  # lo último que pasó: {"id", "en"} (en segundos de reloj)
var primer_encuentro := false       # dijo "¿Puedes verme?" y la persona todavía no respondió

const SUCESOS_MAXIMOS := 6
const SUCESOS_VENCEN := 300.0       # lo que pasó hace más de 5 minutos ya no se cuenta
const MARCAS_DE_LA_IA := ["pidio_paz", "dijo_miedo"]

var _hechas := {}                   # id de conversación -> true
var _recuerdos_dichos := {}         # puzle -> true
var _niebla_pendiente := false
var _saludo := 0

# Lo que se dice tiene su momento: pasado ese tiempo ya no se dice (segundos de
# juego, sin contar la pausa).
const VENCE_RECUERDO := 180.0       # el recuerdo de un puzle («Viste los números...»)
const VENCE_NIEBLA := 120.0         # la charla de después de la niebla de las voces
const VENCE_INICIO_ACTO := 300.0    # el saludo con el que empieza cada acto
# La ayuda cuando la persona lleva rato sin avanzar: un aviso (no abre el chat).
const SEGUNDOS_TRABADA := 240.0
const AVISO_AYUDA := "El Compañero quiere ayudarte. [E] Hablar"

var reloj := 0.0                    # segundos de juego desde que empezó (o se continuó)
var sin_avanzar := 0.0              # segundos desde lo último que hizo avanzar a la persona
var _resuelto_en := {}              # puzle -> cuándo se resolvió (en reloj)
var _niebla_en := -INF
var _acto_desde := 0.0


func _ready() -> void:
	var estado := _estado()
	if estado:
		estado.niebla_cambio.connect(func(activa): if activa: _al_empezar_la_niebla())
		estado.puzle_resuelto.connect(_al_resolver)
		estado.acto_cambio.connect(func(numero): _acto_desde = reloj; avanzo(); _suceso("acto_%d" % numero))
		estado.objetos_cambio.connect(avanzo)
		estado.bandera_marcada.connect(func(bandera): avanzo(); _suceso(bandera))


func _process(delta: float) -> void:
	reloj += delta
	sin_avanzar += delta
	if sin_avanzar >= SEGUNDOS_TRABADA and puzle_actual() != "":
		_ofrecer_ayuda()


# Algo hizo avanzar a la persona (un puzle, un objeto, algo que descubrió): la
# cuenta de "trabada" vuelve a empezar.
func avanzo() -> void:
	sin_avanzar = 0.0


# Lleva rato sin avanzar: el aviso de que el Compañero quiere ayudar, solo si la
# persona está libre (si no, espera). Después, otro rato sin avanzar para repetirlo.
func _ofrecer_ayuda() -> void:
	var chat := get_parent()
	if chat and chat.has_method("persona_libre") and not chat.persona_libre():
		return
	sin_avanzar = 0.0
	var interfaz := get_tree().get_first_node_in_group("interfaz")
	if interfaz:
		interfaz.avisar(AVISO_AYUDA)
	_registrar("ayuda_ofrecida", {"puzle": puzle_actual()})


func _al_resolver(puzle: String, camino := "") -> void:
	_resuelto_en[puzle] = reloj
	avanzo()
	if camino == "companero":
		_suceso("resolvio_companero")
	elif camino == "voces_ayudan":
		_suceso("resolvio_voces")


func _al_empezar_la_niebla() -> void:
	_niebla_pendiente = true
	_niebla_en = reloj
	_suceso("niebla")


func _suceso(id: String) -> void:
	sucesos.append({"id": id, "en": reloj})
	if sucesos.size() > SUCESOS_MAXIMOS:
		sucesos.pop_front()


# ------------------------------------------------------------------
# con la IA
# ------------------------------------------------------------------

# Lo que tiene que decir al abrir el chat, en orden. Cada uno: {"id", "exacta"}
# (el juego lo escribe tal cual) o {"id", "idea"} (lo dice la IA con sus palabras).
# Quedan dichos con marcar_dicho(id).
func pendientes_para_ia() -> Array[Dictionary]:
	_olvidar_lo_vencido()
	var lista: Array[Dictionary] = []
	var estado := _estado()
	var puzle := _recuerdo_pendiente()
	if puzle != "":
		lista.append({"id": "recuerdo_puzle:" + puzle, "exacta": CompaneroFrases.recuerdo(puzle, _camino_de(puzle))})
	if estado and estado.tiene("recuerdo_ultima_salida") and not _hechas.has("recuerdo"):
		lista.append({"id": "recuerdo", "idea": "La persona acaba de vivir el recuerdo de la tarde cálida. " + _idea_de("recuerdo")
				+ " Si pregunta qué fue: un día que pasó de verdad, la última vez que salió. No expliques más."})
	if _niebla_pendiente:
		lista.append({"id": "niebla", "idea": "La persona siguió a las voces y la niebla tapó todo un rato. " + _idea_de("niebla")
				+ " Sin juzgar."})
	var acto: int = estado.acto if estado else 1
	for id: String in CompaneroDialogos.CONVERSACIONES:
		var datos: Dictionary = CompaneroDialogos.CONVERSACIONES[id]
		if datos.acto == acto and datos.momento == "inicio_acto" and not _hechas.has(id):
			if id == "a1_inicio":
				lista.append({"id": id, "exacta": datos.pasos.inicio.dice[0]})   # «¿Puedes verme?», de la historia
			else:
				lista.append({"id": id, "idea": "Lo primero que dices en el Acto %d. %s" % [acto, _idea_de(id)]})
	return lista


func marcar_dicho(id: String) -> void:
	empezar(id)
	if id == "a1_inicio":
		primer_encuentro = true


# La persona escribió algo (con la IA).
func persona_escribio() -> void:
	primer_encuentro = false


# La IA dio la pista de ese nivel del puzle de ahora.
func pista_dada(nivel: int) -> void:
	var puzle := puzle_actual()
	nivel_de_ayuda[puzle] = maxi(nivel, 0)
	pistas_vistas[puzle] = true
	_registrar_ayuda(puzle)


func recordar(marca: String) -> void:
	if marca in MARCAS_DE_LA_IA:
		marcas[marca] = true


# Lo que pasa ahora, para el servidor. Va aparte de lo que escribe la persona.
func estado_para_ia() -> Dictionary:
	var estado := _estado()
	var puzle := puzle_actual()
	var resueltos: Array = []
	var golpes := get_tree().get_first_node_in_group("golpes")
	var cortados := get_tree().get_first_node_in_group("mensajes_cortados")
	if estado:
		for paso: Dictionary in estado.historial:
			if estado.puzle_esta_resuelto(paso.puzle) and not resueltos.any(func(r): return r.puzle == paso.puzle):
				resueltos.append({"puzle": paso.puzle, "camino": _camino_de(paso.puzle)})
	var recientes: Array = []
	for suceso: Dictionary in sucesos:
		if reloj - suceso.en <= SUCESOS_VENCEN:
			recientes.append(suceso.id)
	var lista: Array = []
	for pista: String in (_pistas(puzle) if puzle != "" else []):
		lista.append({"texto": pista, "exacta": pista in CompaneroDialogos.DE_LA_HISTORIA})
	return {
		"acto": estado.acto if estado else 1,
		"cuarto": golpes.cuarto_de_la_persona() if golpes else "",
		"lucidez": int(estado.lucidez) if estado else 0,
		"puzle": puzle,
		"resueltos": resueltos,
		"segundos_sin_avanzar": int(sin_avanzar),
		"niebla": estado.niebla_activa() if estado else false,
		"sucesos": recientes,
		"marcas": marcas.keys(),
		"mensajes_cortados": cortados.llegados if cortados else 0,
		"primer_encuentro": primer_encuentro,
		"pistas": {"lista": lista, "nivel": nivel_de_ayuda.get(puzle, 0), "ya_vista": pistas_vistas.has(puzle)},
	}


# Lo que dice la conversación escrita de ese momento, como idea para la IA.
func _idea_de(id: String) -> String:
	var dice: Array = CompaneroDialogos.CONVERSACIONES[id].pasos.inicio.dice
	return "Dilo con tus palabras; la idea: «%s»" % " ".join(dice)


# La conversación con la que empieza el chat al abrirlo.
func siguiente() -> String:
	_olvidar_lo_vencido()
	var estado := _estado()
	var acto: int = estado.acto if estado else 1
	var puzle := _recuerdo_pendiente()
	if puzle != "":
		return "recuerdo_puzle:" + puzle
	if estado and estado.tiene("recuerdo_ultima_salida") and not _hechas.has("recuerdo"):
		return "recuerdo"
	if _niebla_pendiente:
		return "niebla"
	for id: String in CompaneroDialogos.CONVERSACIONES:
		var datos: Dictionary = CompaneroDialogos.CONVERSACIONES[id]
		if datos.acto == acto and datos.momento == "inicio_acto" and not _hechas.has(id):
			return id
	return "menu"


# Lo que ya pasó de moda no se dice: los recuerdos de puzles resueltos hace rato
# (o de uno anterior al último), la niebla de hace rato y el saludo del acto
# cuando el acto ya va avanzado. Quedan como dichos.
func _olvidar_lo_vencido() -> void:
	var estado := _estado()
	if estado == null:
		return
	var ultimo := ""
	for puzle: String in _resuelto_en:
		if ultimo == "" or _resuelto_en[puzle] > _resuelto_en[ultimo]:
			ultimo = puzle
	for paso: Dictionary in estado.historial:
		var puzle: String = paso.puzle
		if _recuerdos_dichos.has(puzle) or not estado.puzle_esta_resuelto(puzle):
			continue
		if puzle != ultimo or reloj - _resuelto_en.get(puzle, -INF) > VENCE_RECUERDO:
			_recuerdos_dichos[puzle] = true
	if _niebla_pendiente and reloj - _niebla_en > VENCE_NIEBLA:
		_niebla_pendiente = false
	if reloj - _acto_desde > VENCE_INICIO_ACTO:
		for id: String in CompaneroDialogos.CONVERSACIONES:
			var datos: Dictionary = CompaneroDialogos.CONVERSACIONES[id]
			if datos.acto == estado.acto and datos.momento == "inicio_acto":
				_hechas[id] = true


# La próxima conversación del acto para "¿Podemos hablar?" ("" si no quedan).
func siguiente_charla() -> String:
	var acto: int = _estado().acto if _estado() else 1
	for id: String in CompaneroDialogos.CONVERSACIONES:
		var datos: Dictionary = CompaneroDialogos.CONVERSACIONES[id]
		if datos.acto == acto and datos.momento == "general" and not _hechas.has(id) \
				and (not datos.has("requiere") or tiene_marca(datos.requiere)):
			return id
	return ""


func tiene_marca(marca: String) -> bool:
	if marca == "llegaron_cortados":
		var cortados := get_tree().get_first_node_in_group("mensajes_cortados")
		return cortados != null and cortados.llegados > 0
	return marcas.has(marca)


# Se llama apenas empieza una conversación (antes de armarla): la anota para que
# no se repita y, en la ayuda, decide el nivel.
func empezar(id: String) -> void:
	if id == "ayuda_mas":
		var puzle := puzle_actual()
		nivel_de_ayuda[puzle] = mini(nivel_de_ayuda.get(puzle, 0) + 1, _pistas(puzle).size() - 1)
		_registrar_ayuda(puzle)
		return
	if id == "ayuda":
		_registrar_ayuda(puzle_actual())
		return
	_hechas[id] = true
	if id.begins_with("recuerdo_puzle:"):
		_recuerdos_dichos[id.trim_prefix("recuerdo_puzle:")] = true
	elif id == "niebla":
		_niebla_pendiente = false


# La conversación con ese id, armada para este momento.
func conversacion(id: String) -> Dictionary:
	match id:
		"menu":
			return _con_nombre(CompaneroDialogos.menu(_saludo_del_menu()), "menu")
		"menu_mas":
			return _con_nombre(CompaneroDialogos.menu(CompaneroDialogos.OTRA_COSA), "menu")
		"ayuda", "ayuda_mas":
			var puzle := puzle_actual()
			var pistas := _pistas(puzle)
			var nivel: int = mini(nivel_de_ayuda.get(puzle, 0), pistas.size() - 1)
			return _con_nombre(CompaneroDialogos.de_ayuda(pistas[nivel], nivel < pistas.size() - 1),
					"ayuda:%s:%d" % [puzle if puzle != "" else "ninguno", nivel + 1])
		"charla":
			var charla := siguiente_charla()
			if charla != "":
				_hechas[charla] = true
				return _con_nombre(CompaneroDialogos.CONVERSACIONES[charla], charla)
			return _con_nombre({"acto": 0, "momento": "general", "pasos": {"inicio": {"dice": CompaneroDialogos.SIN_CHARLA}}}, "sin_charla")
	if id.begins_with("recuerdo_puzle:"):
		var puzle := id.trim_prefix("recuerdo_puzle:")
		return _con_nombre(CompaneroDialogos.de_recuerdo(CompaneroFrases.recuerdo(puzle, _camino_de(puzle))), id)
	return _con_nombre(CompaneroDialogos.CONVERSACIONES.get(id, {}), id)


# Lo que eligió la persona: se suma a cómo le viene respondiendo y se recuerda la marca.
func anotar(opcion: Dictionary) -> void:
	actitudes[opcion.actitud] = actitudes.get(opcion.actitud, 0) + 1
	if opcion.has("marca"):
		marcas[opcion.marca] = true


# "cerca", "lejos" o "neutral", según cómo le viene respondiendo.
func tono() -> String:
	if actitudes.acerca >= actitudes.aleja + 2:
		return "cerca"
	if actitudes.aleja >= actitudes.acerca + 2:
		return "lejos"
	return "neutral"


# El primer puzle del acto actual que todavía no se resolvió ("" si no hay).
func puzle_actual() -> String:
	var estado := _estado()
	if estado == null:
		return ""
	for puzle: String in estado.PUZLES_POR_ACTO.get(estado.acto, []):
		if not estado.puzle_esta_resuelto(puzle):
			return puzle
	return ""


# Lo que el Compañero recuerda, para guardarlo con la partida (guardado.gd):
# qué conversaciones ya salieron, qué respondió la persona y qué ayuda ya vio.
func datos_guardado() -> Dictionary:
	return {"marcas": marcas.duplicate(), "actitudes": actitudes.duplicate(),
			"nivel_de_ayuda": nivel_de_ayuda.duplicate(), "hechas": _hechas.keys(),
			"recuerdos_dichos": _recuerdos_dichos.keys(), "pistas_vistas": pistas_vistas.keys()}


func restaurar(datos: Dictionary) -> void:
	marcas.clear()
	if datos.get("marcas") is Dictionary:
		for marca in datos.marcas:
			marcas[str(marca)] = true
	if datos.get("actitudes") is Dictionary:
		for actitud in actitudes:
			actitudes[actitud] = maxi(int(datos.actitudes.get(actitud, 0)), 0)
	nivel_de_ayuda.clear()
	if datos.get("nivel_de_ayuda") is Dictionary:
		for puzle in datos.nivel_de_ayuda:
			nivel_de_ayuda[str(puzle)] = maxi(int(datos.nivel_de_ayuda[puzle]), 0)
	_hechas.clear()
	for id in datos.get("hechas", []):
		_hechas[str(id)] = true
	_recuerdos_dichos.clear()
	for puzle in datos.get("recuerdos_dichos", []):
		_recuerdos_dichos[str(puzle)] = true
	pistas_vistas.clear()
	if datos.get("pistas_vistas") is Array:
		for puzle in datos.pistas_vistas:
			pistas_vistas[str(puzle)] = true


func _saludo_del_menu() -> String:
	var opciones: Array = CompaneroDialogos.SALUDOS[tono()]
	_saludo += 1
	return opciones[_saludo % opciones.size()]


func _pistas(puzle: String) -> Array:
	var cuadro := get_tree().get_first_node_in_group("puzle_4")
	var pedazos: int = cuadro.tomados() if cuadro else 0   # los que ya tomó (el contador del inventario)
	var linea_azul: bool = cuadro.pared_blanca if cuadro else false
	var con_gancho: bool = _estado() != null and _estado().tiene_objeto("gancho")
	var armado: bool = cuadro.llave_escondida if cuadro else false
	var celular := get_tree().get_first_node_in_group("puzle_6")
	var paso: int = celular.paso() if celular else 0
	return CompaneroDialogos.pistas(puzle, pedazos, linea_azul, con_gancho, armado, paso)


func _con_nombre(datos: Dictionary, nombre: String) -> Dictionary:
	var copia := datos.duplicate()
	copia["nombre"] = nombre
	return copia


func _registrar_ayuda(puzle: String) -> void:
	avanzo()   # acaba de ver una pista: no hace falta ofrecerle ayuda enseguida
	_registrar("ayuda_pedida", {"puzle": puzle, "nivel": nivel_de_ayuda.get(puzle, 0) + 1})


func _registrar(evento: String, datos := {}) -> void:
	var telemetria := get_node_or_null("/root/Telemetria")
	if telemetria:
		telemetria.registrar(evento, datos)


# El primer puzle resuelto (en el orden en que se resolvieron) que todavía no se nombró.
func _recuerdo_pendiente() -> String:
	var estado := _estado()
	if estado == null:
		return ""
	for paso: Dictionary in estado.historial:
		var puzle: String = paso.puzle
		if not _recuerdos_dichos.has(puzle) and estado.puzle_esta_resuelto(puzle) \
				and CompaneroFrases.recuerdo(puzle, _camino_de(puzle)) != "":
			return puzle
	return ""


# El camino con el que se resolvió el puzle (el último intento que lo resolvió).
func _camino_de(puzle: String) -> String:
	var estado := _estado()
	var camino := ""
	for paso: Dictionary in estado.historial:
		if paso.puzle == puzle and paso.camino != estado.VOCES_CONFUNDEN:
			camino = paso.camino
	return camino


func _estado() -> Node:
	return get_node_or_null("/root/GameState")
