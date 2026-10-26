extends Node

# De dónde salen las respuestas del Compañero en el chat.
#
# PROVISIONAL (tarea 2.1): por ahora contesta con frases fijas. La tarea 2.2
# cambiará responder() para preguntarle al modelo de lenguaje, y la 2.4 dejará
# frases de respaldo por acto y momento para cuando no haya internet.
#
# - Si la persona resolvió un puzle y el Compañero todavía no lo nombró, dice
#   la frase de recuerdo de ese puzle (companero_frases.gd).
# - Si no, una frase corta y cálida, sin repetir la anterior.
#
# responder() se usa con await: así la 2.2 puede esperar la respuesta de internet
# sin cambiar el chat.

# Aprobadas el 26/10/2026; provisionales hasta la 2.2 y la 2.4. Sin género, sin órdenes.
const FRASES_CALIDAS := [
	"Aquí estoy.",
	"Te leo.",
	"No hay prisa. Sigo aquí.",
	"Me alegra que me escribas.",
]

var _recuerdos_dichos := {}
var _ultima := -1


# texto: lo que escribió la persona; historial: los mensajes anteriores del hilo.
# Devuelve el texto de la respuesta y de dónde salió ("recuerdo" o "fija").
func responder(_texto: String, _historial: Array) -> Dictionary:
	var recuerdo := _recuerdo_pendiente()
	if recuerdo != "":
		return {"texto": recuerdo, "fuente": "recuerdo"}
	var i := randi() % FRASES_CALIDAS.size()
	if i == _ultima:
		i = (i + 1) % FRASES_CALIDAS.size()
	_ultima = i
	return {"texto": FRASES_CALIDAS[i], "fuente": "fija"}


# La frase del primer puzle resuelto (en el orden en que se resolvieron) que
# todavía no se dijo.
func _recuerdo_pendiente() -> String:
	var estado := get_node_or_null("/root/GameState")
	if estado == null:
		return ""
	for paso: Dictionary in estado.historial:
		var clave: String = paso.puzle
		if _recuerdos_dichos.has(clave) or not estado.puzle_esta_resuelto(clave):
			continue
		var frase := CompaneroFrases.recuerdo(clave, paso.camino)
		if frase != "":
			_recuerdos_dichos[clave] = true
			return frase
	return ""
