extends Node

# Gestor de estado de LUCID (autoload "GameState").
# Recuerda todo lo que pasa en la partida: el acto, los puzles resueltos,
# la lucidez y la confianza. La persona jugadora nunca ve ninguno de estos valores.
#
# - LUCIDEZ: de 0 a 100 y solo sube. La usa el mundo para verse y sonar distinto.
# - CONFIANZA: a quién le hizo caso la persona en cada puzle. Es solo para el
#   estudio: no cambia la lucidez, la historia ni el final.
#
# Las reglas vienen de la Historia (párrafo "La lucidez") y del Plan (tareas 0.8 y 1.6).

signal lucidez_cambio(valor: float)
signal acto_cambio(numero: int)
signal niebla_cambio(activa: bool)
signal puzle_resuelto(puzle: String, camino: String)
# cada vez que la persona termina un puzle por un camino, lo resuelva o no (lo escucha la telemetría)
signal camino_elegido(puzle: String, camino: String, resuelto: bool)
signal final_alcanzado
signal objetos_cambio
# cada vez que se anota algo nuevo (el guardado lo escucha: guarda cada avance)
signal bandera_marcada(bandera: String)
signal en_mano_cambio(objeto: String)

# los tres caminos de cada puzle
const COMPANERO := "companero"
const VOCES_AYUDAN := "voces_ayudan"
const VOCES_CONFUNDEN := "voces_confunden"
const CAMINOS := [COMPANERO, VOCES_AYUDAN, VOCES_CONFUNDEN]

# cuánta lucidez suma resolver un puzle por cada camino
const LUCIDEZ_POR_CAMINO := {COMPANERO: 10.0, VOCES_AYUDAN: 5.0, VOCES_CONFUNDEN: 0.0}
# lucidez mínima al empezar cada acto
const PISO_POR_ACTO := {1: 0.0, 2: 30.0, 3: 60.0}
const LUCIDEZ_MAXIMA := 100.0

# los dos puzles de cada acto, en orden
const PUZLES_POR_ACTO := {
	1: ["puerta_codigo", "habitacion_cerrada"],
	2: ["platos", "cuadro"],
	3: ["dos_capas", "celular"],
}
# el mega puzle del final: al resolverlo la lucidez llega a 100
const PUZLE_FINAL := "celular"
# la confianza solo se mide en los puzles de estos actos
const ACTOS_CON_CONFIANZA := [1, 2]

# niebla: cuánto dura, y cuánto baja la lucidez que se ve mientras dura
const DURACION_NIEBLA := 20.0
const FUERZA_NIEBLA := 0.5
# los últimos segundos la niebla se va despejando poco a poco
const DESVANECER_NIEBLA := 3.0

var acto := 1
var lucidez := 0.0
var banderas := {}
# lo que lleva el personaje (ids como "copia_llave" o "gancho")
var objetos: Array[String] = []
# el objeto que tiene en la mano ("" = manos vacías)
var en_mano := ""
var conteo_confianza := {COMPANERO: 0, VOCES_AYUDAN: 0, VOCES_CONFUNDEN: 0}
# cada decisión, en orden, para la telemetría
var historial: Array[Dictionary] = []

var _niebla_restante := 0.0


func _process(delta: float) -> void:
	if _niebla_restante <= 0.0:
		return
	_niebla_restante = maxf(_niebla_restante - delta, 0.0)
	if _niebla_restante == 0.0:
		niebla_cambio.emit(false)


# Deja todo como al empezar una partida nueva.
func reiniciar() -> void:
	acto = 1
	lucidez = 0.0
	banderas.clear()
	objetos.clear()
	en_mano = ""
	historial.clear()
	for camino in conteo_confianza:
		conteo_confianza[camino] = 0
	_niebla_restante = 0.0


# ------------------------------------------------------------------
# puzles
# ------------------------------------------------------------------

# Se llama cuando la persona termina un puzle por un camino.
# - Compañero o voces que ayudan: el puzle queda resuelto y la lucidez sube.
# - Voces que confunden: el puzle NO se resuelve (vuelve al inicio) y la lucidez no cambia.
# Seguir a cualquiera de las voces nubla el mundo un rato.
# Devuelve true si el puzle quedó resuelto.
func resolver_puzle(puzle: String, camino: String) -> bool:
	if not camino in CAMINOS:
		push_error("Camino desconocido: %s" % camino)
		return false
	var acto_del_puzle := _acto_de(puzle)
	if acto_del_puzle == 0:
		push_error("Puzle desconocido: %s" % puzle)
		return false
	if puzle_esta_resuelto(puzle):
		return true

	if acto_del_puzle in ACTOS_CON_CONFIANZA:
		conteo_confianza[camino] += 1
		historial.append({"puzle": puzle, "camino": camino, "acto": acto_del_puzle,
				"tiempo_ms": Time.get_ticks_msec()})

	if camino != COMPANERO:
		_empezar_niebla()

	# en el Acto III solo el Compañero lleva adelante
	var resuelve := camino != VOCES_CONFUNDEN and (acto_del_puzle != 3 or camino == COMPANERO)
	camino_elegido.emit(puzle, camino, resuelve)
	if not resuelve:
		return false

	marcar("puzle_" + puzle)
	if puzle == PUZLE_FINAL:
		_subir_lucidez(LUCIDEZ_MAXIMA)
	else:
		_subir_lucidez(lucidez + LUCIDEZ_POR_CAMINO[camino])
	puzle_resuelto.emit(puzle, camino)

	if _acto_completo(acto_del_puzle) and acto_del_puzle == acto:
		if acto < 3:
			empezar_acto(acto + 1)
		else:
			marcar("final")
			final_alcanzado.emit()
	return true


func puzle_esta_resuelto(puzle: String) -> bool:
	return tiene("puzle_" + puzle)


# ------------------------------------------------------------------
# actos
# ------------------------------------------------------------------

# Pasa al acto indicado y sube la lucidez al piso de ese acto si estaba más abajo.
# No se puede volver a un acto anterior.
func empezar_acto(numero: int) -> void:
	if not PISO_POR_ACTO.has(numero) or numero < acto:
		push_error("No se puede empezar el acto %d (acto actual: %d)" % [numero, acto])
		return
	acto = numero
	_subir_lucidez(PISO_POR_ACTO[numero])
	acto_cambio.emit(acto)


# ------------------------------------------------------------------
# lucidez y niebla
# ------------------------------------------------------------------

# true mientras dura la niebla de haber seguido a las voces.
func niebla_activa() -> bool:
	return _niebla_restante > 0.0


# Qué tan fuerte es la niebla ahora: 1 = recién empezó, 0 = no hay niebla.
func intensidad_niebla() -> float:
	return clampf(_niebla_restante / DESVANECER_NIEBLA, 0.0, 1.0)


# La lucidez que el mundo debe mostrar ahora (más baja mientras hay niebla).
# La lucidez guardada no cambia: cuando la niebla pasa, todo vuelve a verse como antes.
func lucidez_visible() -> float:
	return lucidez * (1.0 - FUERZA_NIEBLA * intensidad_niebla())


func _empezar_niebla() -> void:
	var ya_estaba := niebla_activa()
	_niebla_restante = DURACION_NIEBLA
	if not ya_estaba:
		niebla_cambio.emit(true)


# La única forma de cambiar la lucidez: nunca la deja bajar ni pasar de 100.
func _subir_lucidez(nuevo_valor: float) -> void:
	var valor := clampf(maxf(lucidez, nuevo_valor), 0.0, LUCIDEZ_MAXIMA)
	if valor == lucidez:
		return
	lucidez = valor
	lucidez_cambio.emit(lucidez)


# ------------------------------------------------------------------
# banderas y confianza
# ------------------------------------------------------------------

# Banderas de progreso: cosas que ya pasaron ("vio_espejo", "escucho_golpes"...).
func marcar(bandera: String) -> void:
	if banderas.get(bandera, false):
		return
	banderas[bandera] = true
	bandera_marcada.emit(bandera)


func tiene(bandera: String) -> bool:
	return banderas.get(bandera, false)


# ------------------------------------------------------------------
# lo que lleva el personaje (la copia de la llave, el gancho...)
# ------------------------------------------------------------------

func dar_objeto(id: String) -> void:
	if not id in objetos:
		objetos.append(id)
		objetos_cambio.emit()


func tiene_objeto(id: String) -> bool:
	return id in objetos


func quitar_objeto(id: String) -> void:
	if id in objetos:
		objetos.erase(id)
		if en_mano == id:
			guardar_en_mano()
		objetos_cambio.emit()


# Toma en la mano un objeto que lleva (lo elige en el inventario).
# Las puertas y los puzles solo reaccionan al objeto que está en la mano.
func tomar_en_mano(id: String) -> void:
	if not id in objetos or en_mano == id:
		return
	en_mano = id
	en_mano_cambio.emit(en_mano)


# Guarda lo que tiene en la mano: queda con las manos vacías.
func guardar_en_mano() -> void:
	if en_mano == "":
		return
	en_mano = ""
	en_mano_cambio.emit(en_mano)


func tiene_en_mano(id: String) -> bool:
	return en_mano == id


# +1 por cada vez que siguió al Compañero, -1 por cada vez que siguió a las voces.
func indice_confianza() -> int:
	return conteo_confianza[COMPANERO] - conteo_confianza[VOCES_AYUDAN] - conteo_confianza[VOCES_CONFUNDEN]


# Todo lo de la confianza junto, listo para guardarlo en la telemetría (tarea 1.1).
func datos_estudio() -> Dictionary:
	return {
		"conteo_confianza": conteo_confianza.duplicate(),
		"indice_confianza": indice_confianza(),
		"historial": historial.duplicate(true),
	}


# ------------------------------------------------------------------
# guardar y continuar la partida (guardado.gd)
# ------------------------------------------------------------------

# Lo que se guarda de la partida. La niebla no: dura poco.
func datos_guardado() -> Dictionary:
	return {
		"acto": acto,
		"lucidez": lucidez,
		"banderas": banderas.duplicate(),
		"objetos": objetos.duplicate(),
		"en_mano": en_mano,
		"conteo_confianza": conteo_confianza.duplicate(),
		"historial": historial.duplicate(true),
	}


# Deja la partida como estaba al guardarla. Revisa cada dato (el archivo puede
# venir tocado a mano) y la lucidez nunca queda más baja que ahora ni que el piso del acto.
func restaurar(datos: Dictionary) -> void:
	acto = clampi(int(datos.get("acto", 1)), 1, 3)
	banderas.clear()
	var guardadas = datos.get("banderas", {})
	if guardadas is Dictionary:
		for bandera in guardadas:
			if guardadas[bandera] == true:
				banderas[str(bandera)] = true
	objetos.clear()
	var lleva = datos.get("objetos", [])
	if lleva is Array:
		for objeto in lleva:
			if objeto is String and not objeto in objetos:
				objetos.append(objeto)
	en_mano = datos.get("en_mano", "") if datos.get("en_mano", "") in objetos else ""
	var conteo = datos.get("conteo_confianza", {})
	for camino in CAMINOS:
		conteo_confianza[camino] = maxi(int(conteo.get(camino, 0)), 0) if conteo is Dictionary else 0
	historial.clear()
	var pasos = datos.get("historial", [])
	if pasos is Array:
		for paso in pasos:
			if paso is Dictionary and paso.has("puzle") and paso.has("camino"):
				historial.append(paso)
	_niebla_restante = 0.0
	var guardada = datos.get("lucidez", 0.0)
	_subir_lucidez(maxf(float(guardada) if guardada is float or guardada is int else 0.0, PISO_POR_ACTO[acto]))
	objetos_cambio.emit()
	en_mano_cambio.emit(en_mano)


func _acto_de(puzle: String) -> int:
	for numero in PUZLES_POR_ACTO:
		if puzle in PUZLES_POR_ACTO[numero]:
			return numero
	return 0


func _acto_completo(numero: int) -> bool:
	return PUZLES_POR_ACTO[numero].all(puzle_esta_resuelto)
