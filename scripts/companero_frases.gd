class_name CompaneroFrases

# Lo que el Compañero recuerda de los puzles que la persona resolvió (tarea 1.6).
# Las usará el chat de la tarea 2.1: cuando la persona hable con el Compañero,
# él puede nombrar lo que vivieron juntos. Así la lucidez se siente en lo que dice.
#
# Aprobadas el 26/10/2026. Solo la primera viene de la historia.
# Reglas: sin género (ni "listo/lista" ni "solo/sola"), cortas, cálidas, sin dar órdenes.
#
# puzle -> camino -> frase. "companero" = siguió la pista del Compañero;
# "voces_ayudan" = lo resolvió siguiendo a las voces que ayudan.

const APROBADAS := {
	"puerta_codigo": {
		"companero": "Viste los números. Sabía que podías.",   # de la historia
		"voces_ayudan": "Abriste la puerta. No importa cómo: abriste.",
	},
	"habitacion_cerrada": {
		"companero": "Encontraste la otra llave. A veces hay más de una puerta.",
		"voces_ayudan": "Lograste entrar a la sala. Te vi intentarlo.",
	},
	"platos": {
		"companero": "Pusiste la mesa. Hacía mucho que nadie comía aquí.",
		"voces_ayudan": "Los platos ya están en su lugar. Eso cuenta.",
	},
	"cuadro": {
		"companero": "Todas las puertas parecían iguales, y aun así elegiste bien.",
		"voces_ayudan": "Pasaste el pasillo. Era largo.",
	},
	"dos_capas": {
		"companero": "Ahora ves las dos casas: la que fue y la que es.",
		"voces_ayudan": "Cruzaste la escalera. Sigo aquí.",
	},
	"celular": {
		"companero": "Contestaste. Eso era lo más difícil.",
		"voces_ayudan": "Contestaste. Eso era lo más difícil.",
	},
}


# La frase de un puzle resuelto por un camino ("" si no hay).
static func recuerdo(puzle: String, camino: String) -> String:
	return APROBADAS.get(puzle, {}).get(camino, "")
