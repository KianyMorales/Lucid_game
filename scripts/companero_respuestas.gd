extends Node

# Qué conversación del Compañero sale cada vez que se abre el chat (tareas 2.2
# a 2.4, sin modelo de lenguaje). Las conversaciones están en companero_dialogos.gd.
#
# El orden:
# 1. Un recuerdo: si se resolvió un puzle y el Compañero todavía no lo nombró
#    (las frases de companero_frases.gd).
# 2. Después del recuerdo del comedor, una vez.
# 3. Después de la niebla de las voces (una vez por cada niebla).
# 4. Lo primero que dice en el acto, una vez por acto.
# 5. Una vez por acto, "¿Necesitas algo?": ofrece la pista del puzle que falta.
# 6. Las conversaciones del acto, en orden, sin repetir.
# 7. Si ya no quedan, una despedida corta (con la pista, si falta algún puzle).

var _hechas := {}             # id de conversación -> true
var _recuerdos_dichos := {}   # puzle -> true
var _niebla_pendiente := false


func _ready() -> void:
	var estado := _estado()
	if estado:
		estado.niebla_cambio.connect(func(activa): if activa: _niebla_pendiente = true)


# El id de la próxima conversación. Para un recuerdo es "recuerdo_puzle:<puzle>".
func siguiente() -> String:
	var estado := _estado()
	var acto: int = estado.acto if estado else 1
	var puzle := _recuerdo_pendiente()
	if puzle != "":
		return "recuerdo_puzle:" + puzle
	if estado and estado.tiene("recuerdo_ultima_salida") and not _hechas.has("recuerdo"):
		return "recuerdo"
	if _niebla_pendiente:
		return "niebla"
	for momento in ["inicio_acto", "pista", "general"]:
		if momento == "pista":
			var falta := _puzle_sin_resolver()
			if falta != "" and not _hechas.has("pista_acto_%d" % acto):
				return "pista:" + falta
			continue
		for id: String in CompaneroDialogos.CONVERSACIONES:
			var datos: Dictionary = CompaneroDialogos.CONVERSACIONES[id]
			if datos.acto == acto and datos.momento == momento and not _hechas.has(id):
				return id
	return "despedida"


# La conversación con ese id (ver companero_dialogos.gd).
func conversacion(id: String) -> Dictionary:
	if id.begins_with("recuerdo_puzle:"):
		var puzle := id.trim_prefix("recuerdo_puzle:")
		return CompaneroDialogos.de_recuerdo(CompaneroFrases.recuerdo(puzle, _camino_de(puzle)))
	if id.begins_with("pista:"):
		return CompaneroDialogos.de_pista(CompaneroDialogos.PISTAS.get(id.trim_prefix("pista:"), ""))
	if id == "despedida":
		var falta := _puzle_sin_resolver()
		return CompaneroDialogos.despedida(CompaneroDialogos.PISTAS.get(falta, ""))
	return CompaneroDialogos.CONVERSACIONES.get(id, {})


# Se anota apenas empieza, para que no se repita aunque la persona cierre el chat.
func empezar(id: String) -> void:
	_hechas[id] = true
	if id.begins_with("recuerdo_puzle:"):
		_recuerdos_dichos[id.trim_prefix("recuerdo_puzle:")] = true
	elif id == "niebla":
		_niebla_pendiente = false
	elif id.begins_with("pista:"):
		_hechas["pista_acto_%d" % _estado().acto] = true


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


# El primer puzle del acto actual que todavía no se resolvió ("" si no hay).
func _puzle_sin_resolver() -> String:
	var estado := _estado()
	if estado == null:
		return ""
	for puzle: String in estado.PUZLES_POR_ACTO.get(estado.acto, []):
		if not estado.puzle_esta_resuelto(puzle):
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
