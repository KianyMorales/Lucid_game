class_name CompaneroDialogos

# Las conversaciones del chat con el Compañero (tareas 2.2 a 2.4, versión sin
# modelo de lenguaje). El Compañero escribe y la persona elige entre 2 o 3
# respuestas escritas por el equipo.
#
# Aprobadas el 26/10/2026 (DE_LA_HISTORIA vienen tal cual de la historia). Reglas:
# sin género (ni para el personaje ni para el Compañero), cortas, cálidas, sin
# dar órdenes y sin diagnosticar.
#
# Cada conversación tiene:
# - acto: 1, 2 o 3 (0 = cualquier acto)
# - momento: "inicio_acto" (lo primero que dice en el acto), "niebla" (después de
#   seguir a las voces), "recuerdo" (después del recuerdo del comedor) o
#   "general" (las de cada acto, en orden)
# - pasos: "inicio" y los demás. En cada paso el Compañero "dice" una o más
#   frases y después muestra las "opciones". Un paso sin opciones termina la conversación.
# Cada opción tiene el texto que elige la persona, a qué paso "va" y una
# "actitud" para el estudio: "acerca" (confía o se abre), "duda" o "aleja"
# (rechaza o se cierra).

const CONVERSACIONES := {
	# ---------------- Acto I: dice poco, mira con preocupación ----------------
	# el primer encuentro, como en la historia
	"a1_inicio": {"acto": 1, "momento": "inicio_acto", "pasos": {
		"inicio": {"dice": ["¿Puedes verme?"], "opciones": [
			{"texto": "Sí.", "actitud": "acerca", "va": "si"},
			{"texto": "¿Quién eres?", "actitud": "duda", "va": "quien"},
			{"texto": "Déjame en paz.", "actitud": "aleja", "va": "paz"},
		]},
		"si": {"dice": ["Bien. No te preocupes por dónde estás. Solo sigue caminando."]},   # de la historia
		"quien": {"dice": ["Alguien que se quedó cerca."], "opciones": [
			{"texto": "¿Cerca de qué?", "actitud": "acerca", "va": "cerca"},
			{"texto": "No te conozco.", "actitud": "aleja", "va": "no_conozco"},
		]},
		"cerca": {"dice": ["De ti. Siempre estuve."]},
		"no_conozco": {"dice": ["Está bien. No hace falta todavía."]},
		"paz": {"dice": ["Está bien. No me voy lejos."]},
	}},
	"a1_ventana": {"acto": 1, "momento": "general", "pasos": {
		"inicio": {"dice": ["¿Viste la luz de la ventana?", "No sé si amanece o anochece."], "opciones": [
			{"texto": "Yo tampoco.", "actitud": "acerca", "va": "tampoco"},
			{"texto": "No importa.", "actitud": "aleja", "va": "no_importa"},
		]},
		"tampoco": {"dice": ["Entonces la miramos un rato. Sin prisa."]},
		"no_importa": {"dice": ["A mí sí me importa."]},
	}},
	"a1_manana": {"acto": 1, "momento": "general", "pasos": {
		"inicio": {"dice": ["Los pensamientos dicen que mañana sales.", "¿Les crees?"], "opciones": [
			{"texto": "Sí.", "actitud": "aleja", "va": "si"},
			{"texto": "No sé.", "actitud": "duda", "va": "no_se"},
			{"texto": "No me hables de eso.", "actitud": "aleja", "va": "no_hables"},
		]},
		"si": {"dice": ["Ojalá. Llevan muchos días diciendo lo mismo."]},
		"no_se": {"dice": ["Dudar está bien. Es un comienzo."]},
		"no_hables": {"dice": ["Perdón. Aquí estoy igual."]},
	}},
	"a1_puerta": {"acto": 1, "momento": "general", "pasos": {
		"inicio": {"dice": ["¿Probaste las puertas?"], "opciones": [
			{"texto": "Están cerradas.", "actitud": "acerca", "va": "cerradas"},
			{"texto": "No quiero salir.", "actitud": "aleja", "va": "no_salir"},
		]},
		"cerradas": {"dice": ["A veces una llave tiene una copia."]},
		"no_salir": {"dice": ["No hace falta salir hoy. Basta con mirar."]},
	}},
	"a1_dias": {"acto": 1, "momento": "general", "pasos": {
		"inicio": {"dice": ["¿Sabes qué día es hoy?"], "opciones": [
			{"texto": "No.", "actitud": "duda", "va": "no"},
			{"texto": "¿Importa?", "actitud": "aleja", "va": "importa"},
		]},
		"no": {"dice": ["Yo tampoco lo sé. El calendario del estudio se detuvo."]},
		"importa": {"dice": ["Un poco. Aquí los días se parecen mucho."]},
	}},

	# ---------------- Acto II: insiste con calma ----------------
	"a2_inicio": {"acto": 2, "momento": "inicio_acto", "pasos": {
		"inicio": {"dice": ["Algo cambió.", "¿Lo notas?"], "opciones": [
			{"texto": "Las paredes.", "actitud": "acerca", "va": "paredes"},
			{"texto": "No noto nada.", "actitud": "aleja", "va": "nada"},
			{"texto": "Me da miedo.", "actitud": "acerca", "va": "miedo"},
		]},
		"paredes": {"dice": ["Siempre estuvieron así. Ahora las ves."]},
		"nada": {"dice": ["Está bien. Cuando quieras, puedes mirar con calma."]},
		"miedo": {"dice": ["Es normal. Aquí estoy."]},
	}},
	"a2_platos": {"acto": 2, "momento": "general", "pasos": {
		"inicio": {"dice": ["Hay platos en la mesa.", "¿Cuándo comiste por última vez?"], "opciones": [
			{"texto": "No me acuerdo.", "actitud": "acerca", "va": "no_acuerdo"},
			{"texto": "Hace poco.", "actitud": "duda", "va": "poco"},
			{"texto": "No es asunto tuyo.", "actitud": "aleja", "va": "asunto"},
		]},
		"no_acuerdo": {"dice": ["Gracias por decírmelo. Algo caliente ayuda."]},
		"poco": {"dice": ["Me alegra."]},
		"asunto": {"dice": ["Tienes razón. Igual me importa."]},
	}},
	"a2_cartas": {"acto": 2, "momento": "general", "pasos": {
		"inicio": {"dice": ["Llegan cartas a la puerta.", "Nadie las abre."], "opciones": [
			{"texto": "¿De quién son?", "actitud": "acerca", "va": "quien"},
			{"texto": "No quiero leerlas.", "actitud": "aleja", "va": "no_leer"},
		]},
		"quien": {"dice": ["De gente que no se olvidó."]},
		"no_leer": {"dice": ["Pueden esperar. No se van a ir."]},
	}},
	"a2_aqui": {"acto": 2, "momento": "general", "pasos": {
		"inicio": {"dice": ["Los pensamientos dicen que aquí estás bien.", "¿Y tú qué sientes?"], "opciones": [
			{"texto": "Que estoy bien.", "actitud": "aleja", "va": "bien"},
			{"texto": "No sé.", "actitud": "duda", "va": "no_se"},
			{"texto": "Que me cuesta respirar aquí.", "actitud": "acerca", "va": "cuesta"},
		]},
		"bien": {"dice": ["Entonces sigo aquí, por si cambia."]},
		"no_se": {"dice": ["No saber también es una respuesta."]},
		"cuesta": {"dice": ["Gracias por decírmelo. Vamos despacio."]},
	}},

	# ---------------- Acto III: más directo ----------------
	"a3_inicio": {"acto": 3, "momento": "inicio_acto", "pasos": {
		"inicio": {"dice": ["Ya casi.", "Las dos casas se están juntando."], "opciones": [
			{"texto": "¿Cuál es la de verdad?", "actitud": "acerca", "va": "verdad"},
			{"texto": "Tengo miedo.", "actitud": "acerca", "va": "miedo"},
			{"texto": "Quiero que pare.", "actitud": "aleja", "va": "pare"},
		]},
		"verdad": {"dice": ["Las dos son tuyas. Una es la de hoy."]},
		"miedo": {"dice": ["Yo también. Pero no me voy."]},
		"pare": {"dice": ["Va a parar. Falta poco."]},
	}},
	"a3_escucha": {"acto": 3, "momento": "general", "pasos": {
		"inicio": {"dice": ["¿Oyes algo?"], "opciones": [
			{"texto": "Las voces.", "actitud": "duda", "va": "voces"},
			{"texto": "Nada.", "actitud": "aleja", "va": "nada"},
		]},
		"voces": {"dice": ["Debajo de las voces hay otra cosa."]},
		"nada": {"dice": ["Si escuchas despacio, algo vibra."]},
	}},

	# ---------------- momentos de cualquier acto ----------------
	"niebla": {"acto": 0, "momento": "niebla", "pasos": {
		"inicio": {"dice": ["Te perdí un momento.", "La niebla tapa todo."], "opciones": [
			{"texto": "Las voces me ayudaron.", "actitud": "aleja", "va": "ayudaron"},
			{"texto": "Ya pasó.", "actitud": "acerca", "va": "paso"},
		]},
		"ayudaron": {"dice": ["Lo sé. Me alegra que sigas aquí."]},
		"paso": {"dice": ["Sí. Aquí sigo."]},
	}},
	"recuerdo": {"acto": 0, "momento": "recuerdo", "pasos": {
		"inicio": {"dice": ["Lo viste, ¿verdad?", "La tarde. La puerta abierta."], "opciones": [
			{"texto": "¿Qué fue eso?", "actitud": "acerca", "va": "que"},
			{"texto": "No quiero hablar de eso.", "actitud": "aleja", "va": "no"},
		]},
		"que": {"dice": ["Un día que pasó de verdad."]},
		"no": {"dice": ["Está bien. Cuando quieras."]},
	}},
}

# Después de un recuerdo de un puzle (companero_frases.gd), las mismas dos opciones.
const OPCIONES_RECUERDO := [
	{"texto": "Gracias.", "actitud": "acerca", "dice": "Para eso estoy."},
	{"texto": "Fue suerte.", "actitud": "duda", "dice": "Para mí no fue suerte."},
]

# Las pistas cuando la persona pregunta "¿Me ayudas?", por puzle sin resolver del acto.
const PISTAS := {
	"puerta_codigo": "Mira lo que ya está frente a ti.",          # de la historia
	"habitacion_cerrada": "Alguien dejó algo por si acaso.",
	"platos": "Cuéntalos conmigo.",                                # de la historia
	"cuadro": "Mira lo que hay debajo.",                           # de la historia
	"dos_capas": "El cable del cargador sabe el camino.",
	"celular": "Lee lo que no llegó.",                             # de la historia
}

# Las frases que vienen tal cual de la historia (no son borrador).
const DE_LA_HISTORIA := [
	"Bien. No te preocupes por dónde estás. Solo sigue caminando.",
	"Mira lo que ya está frente a ti.",
	"Cuéntalos conmigo.",
	"Mira lo que hay debajo.",
	"Lee lo que no llegó.",
]


# Cuando ya no quedan conversaciones nuevas. Con un puzle sin resolver en el
# acto, se puede pedir ayuda (la pista); si no, solo despedirse.
static func despedida(pista: String) -> Dictionary:
	var opciones: Array = []
	var pasos := {"inicio": {"dice": ["Aquí estoy."], "opciones": opciones},
		"verte": {"dice": ["Me alegra que vengas."]},
		"nada": {"dice": ["Está bien. Sigo aquí."]}}
	if pista != "":
		opciones.append({"texto": "¿Me ayudas?", "actitud": "acerca", "va": "ayuda"})
		pasos["ayuda"] = {"dice": [pista]}
	opciones.append({"texto": "Quería verte, nada más.", "actitud": "acerca", "va": "verte"})
	opciones.append({"texto": "Nada.", "actitud": "aleja", "va": "nada"})
	return {"acto": 0, "momento": "despedida", "pasos": pasos}


# La segunda conversación de cada acto: ofrece la pista del puzle que falta.
static func de_pista(pista: String) -> Dictionary:
	return {"acto": 0, "momento": "pista", "pasos": {
		"inicio": {"dice": ["¿Necesitas algo?"], "opciones": [
			{"texto": "¿Me ayudas?", "actitud": "acerca", "va": "ayuda"},
			{"texto": "Nada.", "actitud": "aleja", "va": "nada"},
		]},
		"ayuda": {"dice": [pista]},
		"nada": {"dice": ["Aquí estoy."]},
	}}


# Una conversación de recuerdo para un puzle resuelto: la frase y las dos opciones.
static func de_recuerdo(frase: String) -> Dictionary:
	var pasos := {"inicio": {"dice": [frase], "opciones": []}}
	for i in OPCIONES_RECUERDO.size():
		var opcion: Dictionary = OPCIONES_RECUERDO[i]
		var paso := "respuesta_%d" % i
		pasos.inicio.opciones.append({"texto": opcion.texto, "actitud": opcion.actitud, "va": paso})
		pasos[paso] = {"dice": [opcion.dice]}
	return {"acto": 0, "momento": "recuerdo_puzle", "pasos": pasos}
