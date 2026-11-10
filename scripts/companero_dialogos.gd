class_name CompaneroDialogos

# Las conversaciones del chat con el Compañero (sin modelo de lenguaje). El
# Compañero escribe y la persona elige entre 2 o 3 respuestas escritas por el equipo.
#
# Aprobadas el 27/10/2026: conversaciones más largas, el menú que siempre está y la
# ayuda por niveles. También el 27/10: la ayuda del puzle 4 nuevo (los cuartos, el
# plano y la llave en la planta). Las frases de DE_LA_HISTORIA vienen tal cual de la historia.
# Reglas: sin género (ni para el personaje ni para el Compañero), cálidas, sin dar
# órdenes (las pistas van como sugerencias) y sin diagnosticar.
#
# Cada conversación tiene:
# - acto: 1, 2 o 3 (0 = cualquier acto)
# - momento: "inicio_acto" (lo primero que dice en el acto), "niebla" (después de
#   seguir a las voces), "recuerdo" (después del recuerdo del comedor) o
#   "general" (las que salen con "¿Podemos hablar?", en orden)
# - requiere (opcional): una marca que tiene que existir para que salga; así el
#   Compañero retoma lo que la persona respondió antes
# - pasos: "inicio" y los demás. En cada paso el Compañero "dice" una o más
#   frases y después muestra las "opciones". Un paso sin opciones termina la
#   conversación y vuelve el menú ("¿Algo más?").
# Cada opción tiene el texto que elige la persona, a qué paso "va" (o qué
# conversación "empieza"), una "actitud" para el estudio ("acerca", "duda" o
# "aleja") y, a veces, una "marca" que se recuerda.

const CONVERSACIONES := {
	# ---------------- Acto I: en el hospital, con calma ----------------
	# el primer encuentro, como en la historia
	"a1_inicio": {"acto": 1, "momento": "inicio_acto", "pasos": {
		"inicio": {"dice": ["¿Puedes verme?"], "opciones": [
			{"texto": "Sí.", "actitud": "acerca", "va": "si"},
			{"texto": "¿Quién eres?", "actitud": "duda", "va": "quien"},
			{"texto": "Déjame en paz.", "actitud": "aleja", "va": "paz", "marca": "pidio_paz"},
		]},
		"si": {"dice": ["Bien. No te preocupes por dónde estás. Solo sigue caminando."], "opciones": [   # de la historia
			{"texto": "¿Caminar a dónde?", "actitud": "duda", "va": "donde"},
			{"texto": "Está bien.", "actitud": "acerca", "va": "bien"},
		]},
		"donde": {"dice": ["Adonde puedas. Hay puertas cerradas, pero no todas van a estar cerradas siempre.", "Si te pierdes, escríbeme. Puedo ayudarte."]},
		"bien": {"dice": ["Si necesitas algo, aquí voy a estar. Puedes pedirme ayuda cuando quieras."]},
		"quien": {"dice": ["Alguien que se quedó cerca."], "opciones": [
			{"texto": "¿Cerca de qué?", "actitud": "acerca", "va": "cerca"},
			{"texto": "No te conozco.", "actitud": "aleja", "va": "no_conozco"},
		]},
		"cerca": {"dice": ["De ti. Siempre estuve, aunque no me vieras.", "Ahora puedes escribirme. Y pedirme ayuda cuando quieras."]},
		"no_conozco": {"dice": ["Está bien. No hace falta todavía.", "Igual voy a estar aquí, por si me necesitas."]},
		"paz": {"dice": ["Está bien. No me voy lejos."]},
	}},
	"a1_ventana": {"acto": 1, "momento": "general", "pasos": {
		"inicio": {"dice": ["¿Viste la luz de la ventana?", "No sé si amanece o anochece."], "opciones": [
			{"texto": "Yo tampoco.", "actitud": "acerca", "va": "tampoco"},
			{"texto": "No importa.", "actitud": "aleja", "va": "no_importa"},
		]},
		"tampoco": {"dice": ["Entonces la miramos un rato. Sin prisa.", "¿Hace cuánto que no ves el sol de verdad?"], "opciones": [
			{"texto": "No me acuerdo.", "actitud": "acerca", "va": "no_acuerdo"},
			{"texto": "Prefiero no pensarlo.", "actitud": "aleja", "va": "no_pensar"},
		]},
		"no_acuerdo": {"dice": ["Yo me acuerdo de un día con sol. Estabas afuera y te reías.", "Algún día te lo cuento entero."]},
		"no_pensar": {"dice": ["Está bien. No hace falta pensarlo hoy."]},
		"no_importa": {"dice": ["A mí sí me importa.", "No la luz. Tú."]},
	}},
	"a1_manana": {"acto": 1, "momento": "general", "pasos": {
		"inicio": {"dice": ["Los pensamientos dicen que mañana sales.", "¿Les crees?"], "opciones": [
			{"texto": "Sí.", "actitud": "aleja", "va": "si"},
			{"texto": "No sé.", "actitud": "duda", "va": "no_se"},
			{"texto": "No me hables de eso.", "actitud": "aleja", "va": "no_hables"},
		]},
		"si": {"dice": ["Ojalá. Llevan muchos días diciendo lo mismo.", "¿Te acuerdas de ayer? Ayer también era mañana."], "opciones": [
			{"texto": "Eso no es cierto.", "actitud": "aleja", "va": "no_cierto"},
			{"texto": "Puede ser.", "actitud": "acerca", "va": "puede"},
		]},
		"no_cierto": {"dice": ["Puede que me equivoque. No quiero discutir contigo.", "Nada más quiero que lo pienses un poco."]},
		"puede": {"dice": ["Gracias por pensarlo. No es poco."]},
		"no_se": {"dice": ["Dudar está bien. Es un comienzo.", "Los pensamientos hablan con mucha certeza. Yo prefiero que dudes."]},
		"no_hables": {"dice": ["Perdón. Aquí estoy igual.", "Si en algún momento quieres hablarlo, me escribes."]},
	}},
	"a1_puerta": {"acto": 1, "momento": "general", "pasos": {
		"inicio": {"dice": ["¿Probaste las puertas?"], "opciones": [
			{"texto": "Están cerradas.", "actitud": "acerca", "va": "cerradas"},
			{"texto": "No quiero salir.", "actitud": "aleja", "va": "no_salir"},
			{"texto": "¿Para qué?", "actitud": "duda", "va": "para_que"},
		]},
		"cerradas": {"dice": ["Algunas. Pero las cerraste por dentro, ¿te acuerdas?", "A veces una llave tiene una copia, por si acaso."]},
		"no_salir": {"dice": ["No hace falta salir hoy. Basta con mirar.", "Abrir una puerta no es lo mismo que irse."]},
		"para_que": {"dice": ["Para ver qué hay del otro lado. Nada más eso."]},
	}},
	"a1_dias": {"acto": 1, "momento": "general", "pasos": {
		"inicio": {"dice": ["¿Sabes qué día es hoy?"], "opciones": [
			{"texto": "No.", "actitud": "duda", "va": "no"},
			{"texto": "¿Importa?", "actitud": "aleja", "va": "importa"},
		]},
		"no": {"dice": ["Yo tampoco lo sé. El calendario del estudio se detuvo.", "Tiene unos días marcados con dibujos. ¿Los viste?"], "opciones": [
			{"texto": "Sí.", "actitud": "acerca", "va": "si_vi"},
			{"texto": "Todavía no.", "actitud": "duda", "va": "no_vi"},
		]},
		"si_vi": {"dice": ["Esos dibujos también están en otras partes. En las paredes."]},
		"no_vi": {"dice": ["Está en el estudio, colgado en la pared. Vale la pena mirarlo."]},
		"importa": {"dice": ["Un poco. Aquí los días se parecen mucho.", "Cuando todos los días son iguales, cuesta saber cuántos pasaron."]},
	}},
	"a1_volver": {"acto": 1, "momento": "general", "requiere": "pidio_paz", "pasos": {
		"inicio": {"dice": ["La otra vez me pediste que te dejara en paz.", "¿Sigue siendo así?"], "opciones": [
			{"texto": "Sí.", "actitud": "aleja", "va": "si"},
			{"texto": "No tanto.", "actitud": "acerca", "va": "no_tanto"},
		]},
		"si": {"dice": ["Está bien. No voy a insistir. Igual sigo aquí."]},
		"no_tanto": {"dice": ["Me alegra. Puedes escribirme cuando quieras."]},
	}},

	# ---------------- Acto II: insiste con calma ----------------
	"a2_inicio": {"acto": 2, "momento": "inicio_acto", "pasos": {
		"inicio": {"dice": ["Algo cambió.", "¿Lo notas?"], "opciones": [
			{"texto": "Las paredes.", "actitud": "acerca", "va": "paredes"},
			{"texto": "No noto nada.", "actitud": "aleja", "va": "nada"},
			{"texto": "Me da miedo.", "actitud": "acerca", "va": "miedo", "marca": "dijo_miedo"},
		]},
		"paredes": {"dice": ["Siempre estuvieron así. Ahora las ves.", "No es un hospital. Nunca lo fue."], "opciones": [
			{"texto": "¿Entonces qué es?", "actitud": "acerca", "va": "que_es"},
			{"texto": "No te creo.", "actitud": "aleja", "va": "no_creo"},
		]},
		"que_es": {"dice": ["Es tu casa. Con semanas encima.", "No tienes que entenderlo todo hoy."]},
		"no_creo": {"dice": ["Está bien. No hace falta que me creas. Puedes mirar con calma, nada más."]},
		"nada": {"dice": ["Está bien. Cuando quieras, puedes mirar con calma."]},
		"miedo": {"dice": ["Es normal. Aquí estoy.", "Lo que ves no te puede hacer daño. Es polvo, humedad, platos. Cosas de una casa."]},
	}},
	"a2_platos": {"acto": 2, "momento": "general", "pasos": {
		"inicio": {"dice": ["Hay platos en la mesa.", "¿Cuándo comiste por última vez?"], "opciones": [
			{"texto": "No me acuerdo.", "actitud": "acerca", "va": "no_acuerdo"},
			{"texto": "Hace poco.", "actitud": "duda", "va": "poco"},
			{"texto": "No es asunto tuyo.", "actitud": "aleja", "va": "asunto"},
		]},
		"no_acuerdo": {"dice": ["Gracias por decírmelo. Algo caliente ayuda.", "Los platos cuentan algo, ¿sabes? Cada uno es un día."], "opciones": [
			{"texto": "¿Cuántos días?", "actitud": "acerca", "va": "cuantos"},
			{"texto": "No quiero contarlos.", "actitud": "aleja", "va": "no_contar"},
		]},
		"cuantos": {"dice": ["Si quieres, los contamos de a uno. Del más viejo al más nuevo."]},
		"no_contar": {"dice": ["Está bien. Van a seguir ahí cuando quieras."]},
		"poco": {"dice": ["Me alegra.", "Igual me gustaría que hoy comieras algo."]},
		"asunto": {"dice": ["Tienes razón. Igual me importa."]},
	}},
	"a2_mensajes": {"acto": 2, "momento": "general", "requiere": "llegaron_cortados", "pasos": {
		"inicio": {"dice": ["¿Te llegaron mis mensajes?", "Se me cortan. No sé por qué."], "opciones": [
			{"texto": "Les faltaban letras.", "actitud": "acerca", "va": "letras"},
			{"texto": "No los leí.", "actitud": "aleja", "va": "no_lei"},
		]},
		"letras": {"dice": ["Sí... Lo que no llega también dice algo.", "Puedes guardarlos. Puede que después sirvan."]},
		"no_lei": {"dice": ["Están aquí, en el chat, por si quieres mirarlos después."]},
	}},
	"a2_cartas": {"acto": 2, "momento": "general", "pasos": {
		"inicio": {"dice": ["Llegan cartas a la puerta.", "Nadie las abre."], "opciones": [
			{"texto": "¿De quién son?", "actitud": "acerca", "va": "quien"},
			{"texto": "No quiero leerlas.", "actitud": "aleja", "va": "no_leer"},
		]},
		"quien": {"dice": ["De gente que no se olvidó.", "Vienen firmadas con una inicial, nada más."], "opciones": [
			{"texto": "¿Las escribiste tú?", "actitud": "acerca", "va": "tu"},
			{"texto": "Da igual.", "actitud": "aleja", "va": "igual"},
		]},
		"tu": {"dice": ["Algunas. No todas.", "Pueden esperar. Pero no se van a ir."]},
		"igual": {"dice": ["No da igual. Pero pueden esperar."]},
		"no_leer": {"dice": ["Pueden esperar. No se van a ir."]},
	}},
	"a2_aqui": {"acto": 2, "momento": "general", "pasos": {
		"inicio": {"dice": ["Los pensamientos dicen que aquí estás bien.", "¿Y tú qué sientes?"], "opciones": [
			{"texto": "Que estoy bien.", "actitud": "aleja", "va": "bien"},
			{"texto": "No sé.", "actitud": "duda", "va": "no_se"},
			{"texto": "Que me cuesta respirar aquí.", "actitud": "acerca", "va": "cuesta"},
		]},
		"bien": {"dice": ["Entonces sigo aquí, por si cambia."]},
		"no_se": {"dice": ["No saber también es una respuesta.", "Los pensamientos siempre tienen una respuesta rápida. Tú puedes tomarte tu tiempo."]},
		"cuesta": {"dice": ["Gracias por decírmelo. Vamos despacio.", "Si en algún momento es demasiado, está bien parar un rato."]},
	}},
	"a2_miedo": {"acto": 2, "momento": "general", "requiere": "dijo_miedo", "pasos": {
		"inicio": {"dice": ["Antes me dijiste que te daba miedo.", "¿Sigue así?"], "opciones": [
			{"texto": "Sí.", "actitud": "acerca", "va": "si"},
			{"texto": "Un poco menos.", "actitud": "acerca", "va": "menos"},
			{"texto": "No quiero hablar de eso.", "actitud": "aleja", "va": "no"},
		]},
		"si": {"dice": ["Gracias por contármelo. No tienes que pasar por esto sin compañía."]},
		"menos": {"dice": ["Eso es mucho. De verdad."]},
		"no": {"dice": ["Está bien. Cuando quieras."]},
	}},
	"a2_volver": {"acto": 2, "momento": "general", "requiere": "pidio_paz", "pasos": {
		"inicio": {"dice": ["Al principio me pediste que te dejara en paz.", "Sigo escribiendo igual. ¿Te molesta?"], "opciones": [
			{"texto": "Un poco.", "actitud": "aleja", "va": "molesta"},
			{"texto": "Ya no.", "actitud": "acerca", "va": "ya_no"},
		]},
		"molesta": {"dice": ["Lo siento. Voy a escribir menos. Pero no me voy a ir."]},
		"ya_no": {"dice": ["Gracias. Me importa saberlo."]},
	}},

	# ---------------- Acto III: más directo ----------------
	"a3_inicio": {"acto": 3, "momento": "inicio_acto", "pasos": {
		"inicio": {"dice": ["Ya casi.", "Las dos casas se están juntando."], "opciones": [
			{"texto": "¿Cuál es la de verdad?", "actitud": "acerca", "va": "verdad"},
			{"texto": "Tengo miedo.", "actitud": "acerca", "va": "miedo"},
			{"texto": "Quiero que pare.", "actitud": "aleja", "va": "pare"},
		]},
		"verdad": {"dice": ["Las dos son tuyas. Una es la de hoy.", "La otra es la que te ayudó a no mirar."]},
		"miedo": {"dice": ["Yo también. Pero no me voy."]},
		"pare": {"dice": ["Va a parar. Falta poco.", "Antes hay algo que quiero que escuches."]},
	}},
	"a3_escucha": {"acto": 3, "momento": "general", "pasos": {
		"inicio": {"dice": ["¿Oyes algo?"], "opciones": [
			{"texto": "Las voces.", "actitud": "duda", "va": "voces"},
			{"texto": "Nada.", "actitud": "aleja", "va": "nada"},
		]},
		"voces": {"dice": ["Debajo de las voces hay otra cosa.", "Algo que vibra. Cerca."]},
		"nada": {"dice": ["Si escuchas despacio, algo vibra."]},
	}},
	"a3_llamada": {"acto": 3, "momento": "general", "pasos": {
		"inicio": {"dice": ["Hay alguien que quiere hablar contigo.", "Lleva días intentándolo."], "opciones": [
			{"texto": "¿Quién?", "actitud": "acerca", "va": "quien"},
			{"texto": "No quiero hablar con nadie.", "actitud": "aleja", "va": "nadie"},
		]},
		"quien": {"dice": ["Alguien que no se cansó.", "Cuando llame, podrías contestar. Aunque no sepas qué decir."]},
		"nadie": {"dice": ["Lo entiendo. A veces una palabra alcanza."]},
	}},

	"a3_casa": {"acto": 3, "momento": "general", "pasos": {
		"inicio": {"dice": ["¿Te acuerdas de cómo era antes la casa?"], "opciones": [
			{"texto": "Un poco.", "actitud": "acerca", "va": "poco"},
			{"texto": "No.", "actitud": "aleja", "va": "no"},
		]},
		"poco": {"dice": ["Había música los domingos. Y la ventana abierta."], "opciones": [
			{"texto": "¿Y por qué dejó de haberla?", "actitud": "acerca", "va": "por_que"},
			{"texto": "No quiero acordarme.", "actitud": "aleja", "va": "no_quiero"},
		]},
		"por_que": {"dice": ["No fue de un día para otro. Fue de a poco, como el polvo.", "Por eso también se puede volver de a poco."]},
		"no_quiero": {"dice": ["Está bien. Ya habrá tiempo."]},
		"no": {"dice": ["Está bien. Yo me acuerdo por ti y por mí."]},
	}},

	# ---------------- momentos de cualquier acto ----------------
	"niebla": {"acto": 0, "momento": "niebla", "pasos": {
		"inicio": {"dice": ["Te perdí un momento.", "La niebla tapa todo."], "opciones": [
			{"texto": "Las voces me ayudaron.", "actitud": "aleja", "va": "ayudaron"},
			{"texto": "Ya pasó.", "actitud": "acerca", "va": "paso"},
		]},
		"ayudaron": {"dice": ["Lo sé. Te sacan del apuro, pero después todo se ve más lejos.", "Me alegra que sigas aquí."]},
		"paso": {"dice": ["Sí. Aquí sigo."]},
	}},
	"recuerdo": {"acto": 0, "momento": "recuerdo", "pasos": {
		"inicio": {"dice": ["Lo viste, ¿verdad?", "La tarde. La puerta abierta."], "opciones": [
			{"texto": "¿Qué fue eso?", "actitud": "acerca", "va": "que"},
			{"texto": "No quiero hablar de eso.", "actitud": "aleja", "va": "no"},
		]},
		"que": {"dice": ["Un día que pasó de verdad.", "La última vez que saliste. Volviste con bolsas, con cansancio y con ganas de no ver a nadie."], "opciones": [
			{"texto": "¿Y después?", "actitud": "acerca", "va": "despues"},
			{"texto": "Basta.", "actitud": "aleja", "va": "basta"},
		]},
		"despues": {"dice": ["Después cerraste la puerta. Y los días empezaron a parecerse."]},
		"basta": {"dice": ["Está bien. Paramos aquí."]},
		"no": {"dice": ["Está bien. Cuando quieras."]},
	}},
}

# Después de un recuerdo de un puzle (companero_frases.gd), las mismas dos opciones.
const OPCIONES_RECUERDO := [
	{"texto": "Gracias.", "actitud": "acerca", "dice": "Para eso estoy."},
	{"texto": "Fue suerte.", "actitud": "duda", "dice": "Para mí no fue suerte."},
]

# El menú: cómo saluda, según cómo le viene respondiendo la persona.
const SALUDOS := {
	"cerca": ["Me alegra verte de nuevo.", "Aquí estoy. ¿Cómo vas?"],
	"neutral": ["Aquí estoy.", "Te escucho."],
	"lejos": ["No voy a insistir. Igual sigo aquí.", "Sigo por aquí, por si acaso."],
}
const OTRA_COSA := "¿Algo más?"   # después de cada conversación
const OPCION_AYUDA := "¿Me ayudas?"
const OPCION_HABLAR := "¿Podemos hablar?"
const OPCION_NADA := "Nada, gracias."
const DESPEDIDA := "Está bien. Aquí sigo."
# cuando ya no quedan conversaciones nuevas en el acto
const SIN_CHARLA := ["Por ahora no tengo mucho más que contarte.", "Pero me gusta que me escribas."]

# La ayuda: cuatro niveles por puzle, de la pista más suave a casi la respuesta.
# Con "No entiendo." pasa al siguiente. La ayuda del puzle 2 y la del puzle 4
# cambian según lo que la persona ya hizo (ver ayuda()).
const AYUDA := {
	"puerta_codigo": [
		"Mira lo que ya está frente a ti.",   # de la historia
		"Hay números pintados en las paredes de cuatro cuartos: el dormitorio, el baño, el estudio y el pasillo. Cada uno tiene un dibujo al lado.",
		"El calendario del estudio tiene esos mismos dibujos en cuatro días. La nota del escritorio también los nombra, en orden.",
		"Sol, hoja, gota, luna. Si pones el número de cada dibujo en ese orden, la puerta abre.",
	],
	"habitacion_cerrada": [
		"Alguien dejó algo por si acaso.",
		"Debajo del mueble del recibidor hay una copia de una llave. No es de la sala: abre la cocina.",
		"La llave de la sala quedó del otro lado de la puerta, en el suelo. Algo largo y delgado podría alcanzarla por debajo. En el armario hay ropa colgada.",
		"Con el gancho de ropa en la mano (lo eliges con Tab), podrías mirar la puerta de la sala y usarlo.",
	],
	"platos": [
		"En la cocina, la puerta de la escalera tiene un candado de dos números.",
		"Cuéntalos conmigo.",   # de la historia
		"Los platos de la mesa de la cocina. Cada plato es un día desde la última vez que saliste.",
		"Si los cuentas todos, ese número abre el candado.",
	],
	"cuadro": [
		"Mira lo que hay debajo.",   # de la historia
		"Cuando encuentras el cuadro y sales del cuarto, se va. Donde estuvo, la pintura se cae y queda un pedazo de dibujo.",
		"El cuadro se esconde en los cuartos de este piso. Podrías buscarlo detrás de cada puerta; algunos cuartos están a oscuras.",
		"Con cuatro pedazos se arma un plano. Si lo armas bien, aparece una marca: ahí hay algo escondido.",
	],
	"dos_capas": [
		"El cable del cargador sabe el camino.",
		"Cuando se ve el apartamento, el cable del cargador está en el suelo. Podrías recordar por dónde va.",
	],
	"celular": [
		"Lee lo que no llegó.",   # de la historia: aquí el Compañero no dice más
	],
}
# el puzle 4 cambia la ayuda cuando ya hay pedazos o cuando se sigue la línea azul
const AYUDA_CUADRO_CON_PEDAZOS := [
	"Llevas %d de 4 pedazos. El cuadro ya está en otro cuarto.",
	"Podrías buscarlo en los cuartos que todavía no revisaste. Si un cuarto está oscuro, el interruptor está junto a la puerta.",
	"Los pedazos que tomas quedan en el inventario (Tab). Desde ahí puedes ir armando el plano.",
]
const AYUDA_CUADRO_COMPLETO := [   # con los cuatro pedazos, falta armarlos
	"Ya tienes los cuatro pedazos. Falta armarlos.",
	"En el inventario (Tab), elige los pedazos del plano y arrastra cada uno con el mouse hasta el hueco donde va. Algunos están girados: con las flechas eliges uno y con R lo giras.",
	"Las paredes del dibujo tienen que seguirse de un pedazo a otro. Cuando todo encaja, aparece la marca.",
]
const AYUDA_CUADRO_ARMADO := [   # el plano armado: falta la llave de la planta
	"La cruz del plano no está en este piso. Podrías bajar a mirar.",
	"La cruz está en la planta marchita de la sala. Podrías buscar en la tierra.",
	"En la tierra hay una llave pequeña. Con la llave en la mano (Tab), podrías probar la tercera puerta a la izquierda.",
]
# el puzle 6 cambia la ayuda según el paso (puzle_6.gd); en el paso 3, la de la historia
const AYUDA_CELULAR_PASO_1 := [   # volver al presente: los cuatro sentidos (la taza, desde el 02/11/2026)
	"Hay cosas en la sala que traen de vuelta: algo para mirar, algo para tocar, algo para escuchar y algo para oler.",
	"La ventana, la tierra de la planta, la lluvia contra el vidrio y el café de la taza vieja.",
]   # aprobado el 06/11/2026
const AYUDA_CELULAR_PASO_2 := [   # las cartas y la foto: el candado
	"Las cartas de la entrada tienen fechas.",
	"Si las ordenas de la más vieja a la más nueva, las palabras subrayadas dicen algo.",
	"Detrás de la foto de la sala hay una fecha.",
]
const AYUDA_CUADRO_LINEA_AZUL := ["Estás siguiendo la línea azul. Te lleva a la puerta, por el camino largo."]
const AYUDA_CON_GANCHO := "Ya tienes el gancho. Con el gancho en la mano (Tab), podrías mirar la puerta de la sala y usarlo."
const AYUDA_SIN_PUZLE := "Por ahora no hay nada que resolver. Puedes seguir adelante; yo te sigo."
const NO_ENTIENDO := "No entiendo."
const GRACIAS := "Gracias."

# Las frases que vienen tal cual de la historia (no son borrador).
const DE_LA_HISTORIA := [
	"Bien. No te preocupes por dónde estás. Solo sigue caminando.",
	"Mira lo que ya está frente a ti.",
	"Cuéntalos conmigo.",
	"Mira lo que hay debajo.",
	"Lee lo que no llegó.",
]


# Una conversación de recuerdo para un puzle resuelto: la frase y las dos opciones.
static func de_recuerdo(frase: String) -> Dictionary:
	var pasos := {"inicio": {"dice": [frase], "opciones": []}}
	for i in OPCIONES_RECUERDO.size():
		var opcion: Dictionary = OPCIONES_RECUERDO[i]
		var paso := "respuesta_%d" % i
		pasos.inicio.opciones.append({"texto": opcion.texto, "actitud": opcion.actitud, "va": paso})
		pasos[paso] = {"dice": [opcion.dice]}
	return {"acto": 0, "momento": "recuerdo_puzle", "pasos": pasos}


# El menú: lo que siempre se puede hacer. "frase" es el saludo o "¿Algo más?".
static func menu(frase: String) -> Dictionary:
	return {"acto": 0, "momento": "menu", "pasos": {
		"inicio": {"dice": [frase], "opciones": [
			{"texto": OPCION_AYUDA, "actitud": "acerca", "empieza": "ayuda"},
			{"texto": OPCION_HABLAR, "actitud": "acerca", "empieza": "charla"},
			{"texto": OPCION_NADA, "actitud": "duda", "va": "nada"},
		]},
		"nada": {"dice": [DESPEDIDA], "fin": true},
	}}


# Un nivel de ayuda: la pista, y "No entiendo." si hay otra más clara.
static func de_ayuda(pista: String, hay_mas: bool) -> Dictionary:
	var opciones: Array = []
	if hay_mas:
		opciones.append({"texto": NO_ENTIENDO, "actitud": "duda", "empieza": "ayuda_mas"})
	opciones.append({"texto": GRACIAS, "actitud": "acerca", "empieza": "menu_mas"})
	return {"acto": 0, "momento": "ayuda", "pasos": {"inicio": {"dice": [pista], "opciones": opciones}}}


# Las pistas del puzle según lo que ya pasó. pedazos: los del plano (puzle 4);
# linea_azul: si se está siguiendo la línea azul; con_gancho: si lo tiene;
# paso_celular: en qué paso del puzle 6 está (0 = antes del empujón).
static func pistas(puzle: String, pedazos := 0, linea_azul := false, con_gancho := false, armado := false, paso_celular := 0) -> Array:
	if puzle == "celular" and paso_celular == 1:
		return AYUDA_CELULAR_PASO_1
	if puzle == "celular" and paso_celular == 2:
		return AYUDA_CELULAR_PASO_2
	if puzle == "cuadro":
		if linea_azul:
			return AYUDA_CUADRO_LINEA_AZUL
		if armado:
			return AYUDA_CUADRO_ARMADO
		if pedazos >= 4:
			return AYUDA_CUADRO_COMPLETO
		if pedazos > 0:
			return [AYUDA_CUADRO_CON_PEDAZOS[0] % pedazos] + AYUDA_CUADRO_CON_PEDAZOS.slice(1)
	if puzle == "habitacion_cerrada" and con_gancho:
		return [AYUDA_CON_GANCHO]
	return AYUDA.get(puzle, [AYUDA_SIN_PUZLE])
