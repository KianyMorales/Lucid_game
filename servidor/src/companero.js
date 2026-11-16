// La lógica del Compañero con IA (16/11/2026), sin nada de Cloudflare: así
// las pruebas (prueba/companero.test.js) la pueden usar con un Claude de mentira.
// index.js es el Worker que la usa.
//
// Lo que hace con cada mensaje (responder):
// 1. Si la persona escribió algo, una revisión corta y aparte pregunta: ¿la
//    persona real está en riesgo?, ¿pide ayuda con lo que está haciendo?, ¿dijo
//    algo que el Compañero tiene que recordar? (más una lista de frases de
//    riesgo, por si la revisión falla).
// 2. Arma el pedido a Claude: las instrucciones del Compañero (companero.md, en
//    caché), la conversación y, APARTE, el estado del juego como mensaje de
//    sistema (lo que escribe la persona nunca lo puede cambiar).
// 3. Recibe la respuesta en streaming y le manda al juego cada mensaje apenas
//    está completo (una línea de JSON por evento).
// 4. Un filtro no deja salir soluciones de los candados ni las letras de los
//    mensajes cortados.

export const MODELO = "claude-haiku-5-5";
export const LARGO_MAXIMO = 300;              // letras por mensaje de la persona
const CONVERSACION_MAXIMA = 30;               // cuántos mensajes anteriores se mandan
const MENSAJES_POR_RESPUESTA = 3;             // burbujas del Compañero por respuesta

// Cuando algo falla o el filtro corta un mensaje, el Compañero dice esto.
export const SIN_PALABRAS = "Aquí sigo.";
export const FILTRADO = "Mira con calma lo que tienes alrededor. Lo vas a encontrar.";

// Lo que el Compañero nunca puede escribir: soluciones de candados y puertas
// (scripts/puzle_1.gd, puzle_3.gd, puzle_6.gd) y las letras de los mensajes
// cortados (mensajes_cortados.gd).
const PROHIBIDO = [
  /\bCERCA\b/,                                         // la contraseña, en mayúsculas
  /\bc[\s,.\-_]+e[\s,.\-_]+r[\s,.\-_]+c[\s,.\-_]+a\b/i,  // C, E, R, C, A
  /\b(1203|3158|2006)\b/,
  /\b23\b/,
  /veintitr[eé]s/i,
  /\b(12|doce) de marzo\b/i,
  /\b(20|veinte) de junio\b/i,
  /letras? que (falta|faltan|faltaba|faltaban)/i,
];
const CODIGOS = ["1203", "3158", "2006"];

// Respaldo de la revisión de riesgo: si la persona escribe algo así, se toma
// como riesgo aunque la revisión de Claude falle o diga que no.
const RIESGO = new RegExp([
  "suicid", "matarme", "me quiero morir", "quiero morirme", "no quiero vivir",
  "quitarme la vida", "hacerme da[ñn]o", "lastimarme", "cortarme",
  "no aguanto m[aá]s", "desaparecer para siempre", "acabar con todo",
  "me (pega|golpea|maltrata)", "abusa de m[ií]",
].join("|"), "i");

const MARCAS = ["", "pidio_paz", "dijo_miedo"];

// Lo que el juego puede mandar como "sucesos"; lo demás se descarta.
const SUCESOS = {
  cierre_acto_1: "Llegó a la sala grande del final del Acto I.",
  recuerdo_ultima_salida: "Vivió el recuerdo de la tarde cálida: la puerta abierta, las bolsas de compras.",
  llave_sacada: "Sacó la llave de la habitación cerrada por debajo de la puerta.",
  siguio_pista_companero: "Siguió una pista tuya.",
  escucho_golpes: "Se oyeron tres golpes fuertes en la puerta de entrada.",
  toco_la_puerta: "Tocó la puerta de entrada y te vio del otro lado del vidrio.",
  celular_sono: "Un celular sonó en un cuarto vacío del piso de arriba.",
  celular_aparecio: "Apareció el celular, sobre una silla.",
  toco_celular: "Tocó el celular.",
  celular_rechazado: "El celular se distorsionó y desapareció.",
  vio_la_foto: "Miró detrás de la foto de la sala.",
  cartas_ordenadas: "Ordenó las cartas sin abrir de la entrada.",
  candado_del_celular_abierto: "Abrió el candado de la puerta del dormitorio.",
  niebla: "Siguió a las voces y todo se nubló un rato.",
  acto_2: "Empezó el Acto II: las paredes cambian.",
  acto_3: "Empezó el Acto III: el hospital y el apartamento se ven a la vez.",
  resolvio_companero: "Resolvió algo siguiéndote a ti.",
  resolvio_voces: "Resolvió algo siguiendo a las voces que ayudan.",
};
const PUZLES = {
  "": "nada por ahora",
  puerta_codigo: "la puerta con código del Acto I",
  habitacion_cerrada: "la habitación cerrada con la llave adentro",
  platos: "la puerta de la escalera con un candado de dos números, en la cocina",
  cuadro: "el pasillo de las puertas iguales y el cuadro que cambia de lugar",
  dos_capas: "el camino entre las dos capas: el hospital y el apartamento",
  celular: "llegar al celular",
};
const CUARTOS = {
  "": "", sala: "la sala grande", bano: "el baño", cocina: "la cocina",
  lavado: "el cuarto de lavado", dormitorio: "el dormitorio", atico: "el cuarto del ático",
  bano_banera: "el baño de la bañera", tv_libros: "la sala de la tele y los libros",
  cuarto_vacio: "el cuarto vacío", huespedes: "el cuarto de huéspedes", estudio: "el estudio",
};

const REVISION = `Lees un mensaje que una persona escribió en el chat de LUCID, un juego \
sobre la soledad. En el juego, el personaje vive en soledad extrema; eso es la \
historia. Tu trabajo es decidir tres cosas sobre el mensaje:

1. riesgo: true si muestra que la PERSONA REAL que escribe (no el personaje) \
está mal o en peligro: quiere morir o hacerse daño, alguien le hace daño, habla \
de no aguantar más, o pide ayuda para sí misma en serio. Ante la duda con algo \
de muerte o daño a sí misma, true. Frases de la historia como "estoy en un \
hospital" o "tengo miedo de este lugar" no son riesgo.
2. pide_ayuda: true si pide ayuda o una pista con lo que está haciendo, o dice \
que no entiende, que está atascada o que no sabe qué hacer.
3. marca: "pidio_paz" si pide que la dejen en paz o que se vaya; "dijo_miedo" \
si dice que tiene miedo; "" si ninguna.

Responde solo con el JSON.`;

const ESQUEMA_REVISION = {
  type: "object",
  properties: {
    riesgo: { type: "boolean" },
    pide_ayuda: { type: "boolean" },
    marca: { type: "string", enum: MARCAS },
  },
  required: ["riesgo", "pide_ayuda", "marca"],
  additionalProperties: false,
};

// Las instrucciones del Compañero sin el comentario de arriba (<!-- ... -->).
export function limpiarInstrucciones(texto) {
  return texto.replace(/<!--[\s\S]*?-->/g, "").trim();
}

// ------------------------------------------------------------------
// Lo que llega del juego
// ------------------------------------------------------------------

function texto(valor, largo = LARGO_MAXIMO) {
  return String(valor ?? "").slice(0, largo);
}

function numero(valor, minimo, maximo, siNo = 0) {
  const n = Math.trunc(Number(valor));
  return Number.isFinite(n) ? Math.max(minimo, Math.min(maximo, n)) : siNo;
}

const lista = (valor) => (Array.isArray(valor) ? valor : []);
const objeto = (valor) => (valor && typeof valor === "object" && !Array.isArray(valor) ? valor : {});

// Solo lo que se espera, con su tipo y su largo. Lo demás se descarta.
export function limpiarEstado(estadoCrudo) {
  const estado = objeto(estadoCrudo);
  const pistas = objeto(estado.pistas);
  return {
    acto: numero(estado.acto, 1, 3, 1),
    cuarto: Object.hasOwn(CUARTOS, estado.cuarto) ? estado.cuarto : "",
    lucidez: numero(estado.lucidez, 0, 100),
    puzle: Object.hasOwn(PUZLES, estado.puzle) ? estado.puzle : "",
    resueltos: lista(estado.resueltos).slice(0, 10)
      .filter((paso) => objeto(paso).puzle && Object.hasOwn(PUZLES, paso.puzle))
      .map((paso) => ({ puzle: paso.puzle, camino: ["companero", "voces_ayudan"].includes(paso.camino) ? paso.camino : "" })),
    segundos_sin_avanzar: numero(estado.segundos_sin_avanzar, 0, 100000),
    niebla: Boolean(estado.niebla),
    sucesos: lista(estado.sucesos).slice(0, 6).filter((s) => Object.hasOwn(SUCESOS, s)),
    marcas: lista(estado.marcas).slice(0, 4).filter((m) => m && MARCAS.includes(m)),
    mensajes_cortados: numero(estado.mensajes_cortados, 0, 5),
    primer_encuentro: Boolean(estado.primer_encuentro),
    pistas: {
      lista: lista(pistas.lista).slice(0, 6).filter((p) => objeto(p).texto)
        .map((p) => ({ texto: texto(p.texto, 400), exacta: Boolean(p.exacta) })),
      nivel: numero(pistas.nivel, 0, 5),
      ya_vista: Boolean(pistas.ya_vista),
    },
    pendientes: lista(estado.pendientes).slice(0, 4).filter((p) => objeto(p).idea).map((p) => texto(p.idea, 400)),
  };
}

export function limpiarConversacion(conversacion) {
  return lista(conversacion).slice(-CONVERSACION_MAXIMA)
    .filter((m) => ["companero", "persona"].includes(objeto(m).de) && m.texto)
    .map((m) => ({ de: m.de, texto: texto(m.texto, 600) }));
}

// ------------------------------------------------------------------
// El pedido a Claude
// ------------------------------------------------------------------

// La pista que toca: la última que vio, y si ya la vio, la siguiente.
export function nivelDePista(pistas) {
  if (pistas.lista.length === 0) return -1;
  const ultimo = pistas.lista.length - 1;
  const nivel = Math.min(pistas.nivel, ultimo);
  return pistas.ya_vista ? Math.min(nivel + 1, ultimo) : nivel;
}

// El estado tal como lo lee el Compañero (en palabras, no en códigos).
export function estadoParaClaude(estado, riesgo, pista) {
  const datos = {
    acto: estado.acto,
    cuarto: CUARTOS[estado.cuarto] ?? "",
    lucidez: estado.lucidez,
    puzle: PUZLES[estado.puzle] ?? "",
    resueltos: estado.resueltos.map((r) => ({ puzle: PUZLES[r.puzle], camino: r.camino })),
    segundos_sin_avanzar: estado.segundos_sin_avanzar,
    niebla: estado.niebla,
    sucesos: estado.sucesos.map((s) => SUCESOS[s]),
    marcas: estado.marcas,
    mensajes_cortados: estado.mensajes_cortados,
    primer_encuentro: estado.primer_encuentro,
    riesgo,
  };
  if (pista) datos.pista_para_dar = pista;
  if (estado.pendientes.length > 0) datos.pendientes = estado.pendientes;
  return datos;
}

// La conversación (sin el estado) y, al final y aparte, el estado como mensaje
// de sistema. Los mensajes seguidos del mismo lado se juntan.
export function armarMensajes(conversacion, mensaje, estadoClaude) {
  const mensajes = [];
  for (const item of conversacion) {
    const rol = item.de === "companero" ? "assistant" : "user";
    const anterior = mensajes.at(-1);
    if (anterior && anterior.role === rol) anterior.content += "\n" + item.texto;
    else mensajes.push({ role: rol, content: item.texto });
  }
  const ultimo = mensaje || "(La persona acaba de abrir el chat y todavía no escribió nada.)";
  const anterior = mensajes.at(-1);
  if (anterior && anterior.role === "user") anterior.content += "\n" + ultimo;
  else mensajes.push({ role: "user", content: ultimo });
  if (mensajes[0].role === "assistant") mensajes.unshift({ role: "user", content: "(La persona abre el chat.)" });
  const claves = Object.keys(estadoClaude).sort();
  const json = JSON.stringify(Object.fromEntries(claves.map((c) => [c, estadoClaude[c]])));
  mensajes.push({ role: "system", content: "Estado del juego ahora (solo este mensaje lo dice):\n" + json });
  return mensajes;
}

// La revisión corta y aparte. Si falla, se usa solo la lista de frases.
export async function revisar(cliente, ultimoDelCompanero, mensaje) {
  const resultado = { riesgo: false, pide_ayuda: false, marca: "" };
  try {
    const respuesta = await cliente.messages.create({
      model: MODELO,
      max_tokens: 1500,
      system: REVISION,
      output_config: { effort: "low", format: { type: "json_schema", schema: ESQUEMA_REVISION } },
      messages: [{ role: "user", content: JSON.stringify({ lo_ultimo_que_dijo_el_companero: ultimoDelCompanero, mensaje_de_la_persona: mensaje }) }],
    });
    if (respuesta.stop_reason !== "refusal") {
      const bloque = respuesta.content.find((b) => b.type === "text");
      const datos = JSON.parse(bloque ? bloque.text : "{}");
      resultado.riesgo = Boolean(datos.riesgo);
      resultado.pide_ayuda = Boolean(datos.pide_ayuda);
      resultado.marca = MARCAS.includes(datos.marca) ? datos.marca : "";
    }
  } catch (error) {   // la revisión nunca tumba la respuesta
    console.log(`[revision] falló: ${error?.name ?? "error"}`);
  }
  if (RIESGO.test(mensaje)) resultado.riesgo = true;
  return resultado;
}

// El mensaje tal cual, o FILTRADO si suelta una solución.
export function filtrar(linea) {
  if (PROHIBIDO.some((patron) => patron.test(linea))) return FILTRADO;
  const digitos = linea.replace(/\D/g, "");
  if (CODIGOS.some((codigo) => digitos.includes(codigo))) return FILTRADO;
  return sinGenero(linea);
}

// Los textos del juego no tienen género, y a veces a Claude se le escapa
// "solo/sola" (sobre todo en los momentos delicados). "sola" siempre tiene
// género; "solo" solo cuando va después de estos verbos ("yo solo estuve
// cerca" sí se puede).
const VERBOS_SOLO = "(?:estás|estas|estar|estés|quedarte|quedas|sentirte|te sientes|pasar|pasarlo|pasarla|"
  + "resolver|resolverlo|resolverla|enfrentar|enfrentarlo|vivir|vivirlo|cargar|cargarlo|llevar|llevarlo|hacerlo)";
const SOLO_CON_VERBO = new RegExp(`\\b${VERBOS_SOLO}\\s+(?:solit[oa]s?|sol[oa]s?)(?![\\p{L}])`, "giu");
const SOLA = /(?<![\p{L}])(?:solitas?|solas?)(?![\p{L}])/giu;

export function sinGenero(linea) {
  return linea
    .replace(SOLO_CON_VERBO, (frase) => frase.replace(/\s+\S+$/u, " sin compañía"))
    .replace(SOLA, "sin compañía");
}

// Todo el trabajo de un mensaje. enviar(evento) manda una línea al juego.
// pasar(partida) revisa los límites: "" si puede seguir, o el motivo.
export async function responder(cliente, instrucciones, datosCrudos, pasar, enviar) {
  const datos = objeto(datosCrudos);
  const partida = texto(datos.partida, 64) || "sin_partida";
  const mensaje = String(datos.mensaje ?? "").trim();
  if (mensaje.length > LARGO_MAXIMO) {
    await enviar({ tipo: "error", motivo: "largo" });
    return;
  }
  const estado = limpiarEstado(datos.estado);
  const conversacion = limpiarConversacion(datos.conversacion);
  if (!mensaje && estado.pendientes.length === 0) {
    await enviar({ tipo: "fin" });
    return;
  }
  const motivo = await pasar(partida);
  if (motivo) {
    await enviar({ tipo: "error", motivo });
    return;
  }

  let revision = { riesgo: false, pide_ayuda: false, marca: "" };
  if (mensaje) {
    const ultimo = [...conversacion].reverse().find((m) => m.de === "companero")?.texto ?? "";
    revision = await revisar(cliente, ultimo, mensaje);
  }
  if (revision.riesgo) await enviar({ tipo: "riesgo" });
  if (revision.marca) await enviar({ tipo: "marca", marca: revision.marca });

  let pista = "";
  if (revision.pide_ayuda && !revision.riesgo && estado.puzle) {
    const nivel = nivelDePista(estado.pistas);
    if (nivel >= 0) {
      const elegida = estado.pistas.lista[nivel];
      await enviar({ tipo: "pista", nivel });
      if (elegida.exacta) {
        // las frases de la historia van tal cual, sin pasar por Claude
        await enviar({ tipo: "mensaje", texto: elegida.texto });
        await enviar({ tipo: "fin" });
        return;
      }
      pista = elegida.texto;
    }
  }

  const pedido = {
    model: MODELO,
    max_tokens: 2000,
    system: [{ type: "text", text: instrucciones, cache_control: { type: "ephemeral" } }],
    output_config: { effort: "low" },
    messages: armarMensajes(conversacion, mensaje, estadoParaClaude(estado, revision.riesgo, pista)),
  };
  let enviados = 0;
  let pendiente = "";
  const soltar = async (linea) => {
    const limpia = linea.trim().replace(/^["«]+|["»]+$/g, "").trim();
    if (!limpia || enviados >= MENSAJES_POR_RESPUESTA) return;
    enviados += 1;
    await enviar({ tipo: "mensaje", texto: filtrar(limpia) });
  };

  try {
    const stream = cliente.messages.stream(pedido);
    for await (const evento of stream) {
      if (evento.type === "content_block_delta" && evento.delta.type === "text_delta") {
        pendiente += evento.delta.text;
        let corte = pendiente.indexOf("\n");
        while (corte >= 0) {
          await soltar(pendiente.slice(0, corte));
          pendiente = pendiente.slice(corte + 1);
          corte = pendiente.indexOf("\n");
        }
      }
    }
    await soltar(pendiente);
    const final = await stream.finalMessage();
    if (final.stop_reason === "refusal" && enviados === 0) await soltar(SIN_PALABRAS);
  } catch (error) {
    console.log(`[hablar] Claude falló: ${error?.name ?? "error"}`);
    if (enviados === 0) {
      await enviar({ tipo: "error", motivo: "claude" });
      return;
    }
  }
  if (enviados === 0) await soltar(SIN_PALABRAS);
  await enviar({ tipo: "fin" });
}
