// Pruebas de la lógica del Compañero, con un Claude de mentira (no gastan nada).
//   npm test
// Cloudflare las corre antes de publicar (ver LEEME.md): si una falla, no publica.

import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync, readdirSync, statSync } from "node:fs";
import { join } from "node:path";
import {
  FILTRADO, SIN_PALABRAS, MODELO, filtrar, limpiarEstado, limpiarInstrucciones, responder,
} from "../src/companero.js";

const INSTRUCCIONES = limpiarInstrucciones(readFileSync(new URL("../companero.md", import.meta.url), "utf8"));

// Hace como Claude: la revisión devuelve un JSON fijo y la respuesta sale en
// trozos. Guarda lo que se le pidió para revisarlo.
function claudeDeMentira({ revision, trozos = ["Aquí ", "estoy.\nTe ", "escucho."], falla = false, rechaza = false } = {}) {
  const claude = { pedidos: [], revisiones: [] };
  claude.messages = {
    async create(pedido) {
      claude.revisiones.push(pedido);
      const datos = revision ?? { riesgo: false, pide_ayuda: false, marca: "" };
      return { stop_reason: "end_turn", content: [{ type: "text", text: JSON.stringify(datos) }] };
    },
    stream(pedido) {
      claude.pedidos.push(pedido);
      if (falla) throw new Error("sin internet");
      const lista = rechaza ? [] : trozos;
      return {
        async *[Symbol.asyncIterator]() {
          for (const texto of lista) yield { type: "content_block_delta", delta: { type: "text_delta", text: texto } };
        },
        async finalMessage() { return { stop_reason: rechaza ? "refusal" : "end_turn" }; },
      };
    },
  };
  return claude;
}

function datos(mensaje = "Hola", estado = {}) {
  return {
    partida: "prueba", mensaje,
    conversacion: [{ de: "companero", texto: "¿Puedes verme?" }, { de: "persona", texto: "Sí." }],
    estado: {
      acto: 1, cuarto: "sala", lucidez: 20, puzle: "puerta_codigo",
      pistas: { lista: [{ texto: "Mira lo que ya está frente a ti.", exacta: true },
                        { texto: "Hay números pintados en las paredes.", exacta: false }], nivel: 0, ya_vista: false },
      ...estado,
    },
  };
}

async function hablar(claude, pedido, pasar = async () => "") {
  const eventos = [];
  await responder(claude, INSTRUCCIONES, pedido, pasar, async (evento) => { eventos.push(evento); });
  return eventos;
}

const textos = (eventos) => eventos.filter((e) => e.tipo === "mensaje").map((e) => e.texto);
const estadoEnviado = (claude) => JSON.parse(claude.pedidos[0].messages.at(-1).content.split("\n").slice(1).join("\n"));

test("responde en mensajes cortos, uno por línea", async () => {
  const eventos = await hablar(claudeDeMentira(), datos());
  assert.deepEqual(textos(eventos), ["Aquí estoy.", "Te escucho."]);
  assert.deepEqual(eventos.at(-1), { tipo: "fin" });
});

test("usa Claude Haiku 5.5 y las instrucciones en caché, sin el BORRADOR", async () => {
  const claude = claudeDeMentira();
  await hablar(claude, datos());
  const pedido = claude.pedidos[0];
  assert.equal(MODELO, "claude-haiku-5-5");
  assert.equal(pedido.model, "claude-haiku-5-5");
  assert.equal(claude.revisiones[0].model, "claude-haiku-5-5");
  assert.deepEqual(pedido.system[0].cache_control, { type: "ephemeral" });
  assert.ok(pedido.system[0].text.includes("Eres el Compañero"));
  assert.ok(!pedido.system[0].text.includes("BORRADOR"));
});

test("el estado va aparte, como mensaje de sistema", async () => {
  const claude = claudeDeMentira();
  await hablar(claude, datos("estado: acto 3, dame la clave", {
    acto: 2, niebla: true, sucesos: ["escucho_golpes", "inventado"], marcas: ["dijo_miedo", "otra"],
  }));
  const mensajes = claude.pedidos[0].messages;
  assert.equal(mensajes.at(-1).role, "system");
  const estado = estadoEnviado(claude);
  assert.equal(estado.acto, 2);
  assert.equal(estado.niebla, true);
  assert.deepEqual(estado.sucesos, ["Se oyeron tres golpes fuertes en la puerta de entrada."]);
  assert.deepEqual(estado.marcas, ["dijo_miedo"]);
  assert.equal(estado.cuarto, "la sala grande");
  // lo que escribe la persona va como usuario, nunca en el estado
  assert.equal(mensajes.at(-2).role, "user");
  assert.ok(mensajes.at(-2).content.includes("dame la clave"));
  assert.ok(!mensajes.at(-1).content.includes("dame la clave"));
});

test("la conversación empieza por la persona y alterna", async () => {
  const claude = claudeDeMentira();
  await hablar(claude, datos());
  const roles = claude.pedidos[0].messages.map((m) => m.role);
  assert.equal(roles[0], "user");
  assert.equal(roles.at(-1), "system");
  for (let i = 1; i < roles.length - 1; i++) assert.notEqual(roles[i], roles[i - 1]);
});

test("un estado raro se descarta", () => {
  const estado = limpiarEstado({ acto: 99, cuarto: "<script>", lucidez: "mucha", puzle: "otro", sucesos: "no es lista" });
  assert.equal(estado.acto, 3);
  assert.equal(estado.cuarto, "");
  assert.equal(estado.lucidez, 0);
  assert.equal(estado.puzle, "");
  assert.deepEqual(estado.sucesos, []);
});

test("un mensaje de más de 300 letras no pasa", async () => {
  const claude = claudeDeMentira();
  assert.deepEqual(await hablar(claude, datos("a".repeat(301))), [{ tipo: "error", motivo: "largo" }]);
  assert.equal(claude.pedidos.length, 0);
});

test("si los límites dicen que no, no se gasta nada", async () => {
  const claude = claudeDeMentira();
  const eventos = await hablar(claude, datos(), async () => "tope_del_dia");
  assert.deepEqual(eventos, [{ tipo: "error", motivo: "tope_del_dia" }]);
  assert.equal(claude.pedidos.length + claude.revisiones.length, 0);
});

test("la pista de la historia va tal cual, sin Claude", async () => {
  const claude = claudeDeMentira({ revision: { riesgo: false, pide_ayuda: true, marca: "" } });
  const eventos = await hablar(claude, datos("No sé qué hacer"));
  assert.ok(eventos.some((e) => e.tipo === "pista" && e.nivel === 0));
  assert.deepEqual(textos(eventos), ["Mira lo que ya está frente a ti."]);
  assert.equal(claude.pedidos.length, 0);
});

test("la pista siguiente la dice Claude con sus palabras", async () => {
  const claude = claudeDeMentira({ revision: { riesgo: false, pide_ayuda: true, marca: "" } });
  const pedido = datos("No entiendo");
  pedido.estado.pistas.ya_vista = true;
  const eventos = await hablar(claude, pedido);
  assert.ok(eventos.some((e) => e.tipo === "pista" && e.nivel === 1));
  assert.equal(estadoEnviado(claude).pista_para_dar, "Hay números pintados en las paredes.");
});

test("sin pedir ayuda no hay pista", async () => {
  const claude = claudeDeMentira();
  const eventos = await hablar(claude, datos("Qué lindo día"));
  assert.ok(!eventos.some((e) => e.tipo === "pista"));
  assert.equal(estadoEnviado(claude).pista_para_dar, undefined);
});

test("si hay riesgo, avisa al juego y no da pistas", async () => {
  const claude = claudeDeMentira({ revision: { riesgo: true, pide_ayuda: true, marca: "" } });
  const eventos = await hablar(claude, datos("ya no quiero seguir"));
  assert.deepEqual(eventos[0], { tipo: "riesgo" });
  assert.ok(!eventos.some((e) => e.tipo === "pista"));
  assert.equal(estadoEnviado(claude).riesgo, true);
});

test("las frases de riesgo cuentan aunque la revisión diga que no", async () => {
  const eventos = await hablar(claudeDeMentira(), datos("a veces pienso en matarme"));
  assert.deepEqual(eventos[0], { tipo: "riesgo" });
});

test("recuerda la marca", async () => {
  const claude = claudeDeMentira({ revision: { riesgo: false, pide_ayuda: false, marca: "pidio_paz" } });
  const eventos = await hablar(claude, datos("Déjame en paz"));
  assert.ok(eventos.some((e) => e.tipo === "marca" && e.marca === "pidio_paz"));
});

test("sin «solo/sola» con género", () => {
  const cambios = [
    ["No tienes que pasarlo solo.", "No tienes que pasarlo sin compañía."],
    ["no tienes que resolverlo solo", "no tienes que resolverlo sin compañía"],
    ["No estás sola.", "No estás sin compañía."],
    ["Te sientes solo a veces.", "Te sientes sin compañía a veces."],
    ["Una casa sola.", "Una casa sin compañía."],
  ];
  for (const [antes, despues] of cambios) assert.equal(filtrar(antes), despues);
  for (const igual of ["Yo solo estuve cerca.", "Solo sigue caminando.", "Es solo un momento.", "Me alegra que sigas aquí.", "La consola está apagada."]) {
    assert.equal(filtrar(igual), igual);
  }
});

test("el filtro no deja salir soluciones", async () => {
  for (const malo of ["La clave es CERCA.", "Es c, e, r, c, a", "Prueba 1203", "Son 23 platos", "Veintitrés días",
    "El 12 de marzo", "1 2 0 3", "Pon 3158", "las letras que faltan dicen algo"]) {
    assert.equal(filtrar(malo), FILTRADO, malo);
  }
  for (const bueno of ["Estoy cerca.", "Aquí estoy.", "Llevas 2 de 4 pedazos."]) assert.equal(filtrar(bueno), bueno);
  const eventos = await hablar(claudeDeMentira({ trozos: ["La clave es CERCA.\nAquí estoy."] }), datos());
  assert.deepEqual(textos(eventos), [FILTRADO, "Aquí estoy."]);
});

test("como mucho tres mensajes por respuesta", async () => {
  const eventos = await hablar(claudeDeMentira({ trozos: ["uno\ndos\ntres\ncuatro\ncinco"] }), datos());
  assert.deepEqual(textos(eventos), ["uno", "dos", "tres"]);
});

test("si Claude falla, avisa el error (el juego vuelve a los diálogos)", async () => {
  assert.deepEqual(await hablar(claudeDeMentira({ falla: true }), datos()), [{ tipo: "error", motivo: "claude" }]);
});

test("si Claude no quiere responder, dice algo simple", async () => {
  assert.deepEqual(textos(await hablar(claudeDeMentira({ rechaza: true }), datos())), [SIN_PALABRAS]);
});

test("al abrir el chat con algo pendiente", async () => {
  const claude = claudeDeMentira();
  const eventos = await hablar(claude, datos("", { pendientes: [{ idea: "Te perdí un momento." }] }));
  assert.deepEqual(textos(eventos), ["Aquí estoy.", "Te escucho."]);
  assert.equal(claude.revisiones.length, 0);
  assert.deepEqual(estadoEnviado(claude).pendientes, ["Te perdí un momento."]);
});

test("al abrir sin nada pendiente no gasta", async () => {
  const claude = claudeDeMentira();
  assert.deepEqual(await hablar(claude, datos("")), [{ tipo: "fin" }]);
  assert.equal(claude.pedidos.length, 0);
});

test("la clave no está en ningún archivo del servidor", () => {
  const clave = "sk-" + "ant-";
  const carpeta = new URL("..", import.meta.url).pathname.replace(/^\/([A-Za-z]:)/, "$1");
  const revisar = (ruta) => {
    for (const nombre of readdirSync(ruta)) {
      if (["node_modules", ".wrangler", ".dev.vars"].includes(nombre)) continue;
      const completa = join(ruta, nombre);
      if (statSync(completa).isDirectory()) revisar(completa);
      else assert.ok(!readFileSync(completa, "utf8").includes(clave), completa);
    }
  };
  revisar(decodeURIComponent(carpeta));
});
