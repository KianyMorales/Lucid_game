// El servidor del Compañero de LUCID en Cloudflare Workers (16/11/2026).
//
// El juego NUNCA habla directo con Claude ni conoce la clave: le escribe a este
// Worker, y el Worker es el único que tiene la clave (el secreto
// ANTHROPIC_API_KEY, guardado en Cloudflare; nunca en el código ni en GitHub).
// Cómo se publica: ver ../LEEME.md.
//
// - GET  /salud   responde {"ok": true} (el juego lo usa para saber si hay servidor).
// - POST /hablar  recibe el mensaje, la conversación y el estado del juego, y
//                 responde en streaming: una línea de JSON por evento
//                 (companero.js dice cuáles).
//
// Límites (para cuidar el costo, porque está en internet): 300 letras por
// mensaje, 10 mensajes por minuto por conexión, 150 por partida y 2000 al día
// para todo el juego. Los lleva el Contador (un Durable Object de Cloudflare).
//
// Privacidad: no se guarda nada de lo que se escribe. La conversación la manda
// el juego en cada pedido y se olvida al terminar. El Contador solo guarda
// números: cuántos mensajes lleva cada partida (con un número al azar que no
// dice quién es la persona) y cuántos van en el día. La conexión se cuenta con
// un resumen (hash) que no se puede volver atrás y solo vive un minuto, en memoria.
// Los registros no tienen texto.

import Anthropic from "@anthropic-ai/sdk";
import { DurableObject } from "cloudflare:workers";
import textoInstrucciones from "../companero.md";
import { limpiarInstrucciones, responder } from "./companero.js";

const POR_MINUTO = 10;               // mensajes por minuto, por conexión
const TOPE_POR_PARTIDA = 150;
const TOPE_POR_DIA = 2000;           // para todo el juego
const LARGO_PEDIDO = 64000;          // bytes del pedido del juego

const INSTRUCCIONES = limpiarInstrucciones(textoInstrucciones);

export default {
  async fetch(request, env, ctx) {
    const { pathname } = new URL(request.url);
    if (request.method === "GET" && pathname === "/salud") {
      return Response.json({ ok: true });
    }
    if (request.method !== "POST" || pathname !== "/hablar") {
      return Response.json({ ok: false }, { status: 404 });
    }
    const cuerpo = await request.text();
    if (cuerpo.length === 0 || cuerpo.length > LARGO_PEDIDO) {
      return Response.json({ ok: false }, { status: 413 });
    }
    let datos;
    try {
      datos = JSON.parse(cuerpo);
    } catch {
      return Response.json({ ok: false }, { status: 400 });
    }

    const conexion = await resumen(request.headers.get("CF-Connecting-IP") ?? "");
    const contador = env.CONTADOR.get(env.CONTADOR.idFromName("lucid"));
    const pasar = (partida) => contador.pasar(conexion, partida);
    const cliente = new Anthropic({ apiKey: env.ANTHROPIC_API_KEY, maxRetries: 1, timeout: 20000 });

    const { readable, writable } = new TransformStream();
    const escritor = writable.getWriter();
    const codificador = new TextEncoder();
    const enviar = (evento) => escritor.write(codificador.encode(JSON.stringify(evento) + "\n"));
    const inicio = Date.now();
    ctx.waitUntil((async () => {
      try {
        await responder(cliente, INSTRUCCIONES, datos, pasar, enviar);
      } catch (error) {
        console.log(`[hablar] falló: ${error?.name ?? "error"}`);
        await enviar({ tipo: "error", motivo: "servidor" }).catch(() => {});
      } finally {
        await escritor.close().catch(() => {});
        console.log(`[hablar] ${((Date.now() - inicio) / 1000).toFixed(1)} s`);
      }
    })());
    return new Response(readable, {
      headers: { "Content-Type": "application/x-ndjson; charset=utf-8", "Cache-Control": "no-store" },
    });
  },
};

// Un resumen de la conexión que no se puede volver atrás (no se guarda la IP).
async function resumen(texto) {
  const bytes = await crypto.subtle.digest("SHA-256", new TextEncoder().encode("lucid:" + texto));
  return [...new Uint8Array(bytes)].slice(0, 12).map((b) => b.toString(16).padStart(2, "0")).join("");
}

// Los límites. Un solo Contador para todo el juego.
export class Contador extends DurableObject {
  constructor(ctx, env) {
    super(ctx, env);
    this.recientes = new Map();      // conexión -> [momentos del último minuto] (solo en memoria)
    this.ctx.storage.sql.exec(`CREATE TABLE IF NOT EXISTS partidas (partida TEXT PRIMARY KEY, total INTEGER, dia TEXT)`);
    this.ctx.storage.sql.exec(`CREATE TABLE IF NOT EXISTS dias (dia TEXT PRIMARY KEY, total INTEGER)`);
  }

  // "" si puede pasar; si no, el motivo ("por_minuto", "tope" o "tope_del_dia").
  async pasar(conexion, partida) {
    const ahora = Date.now();
    const dia = new Date(ahora).toISOString().slice(0, 10);
    const sql = this.ctx.storage.sql;

    for (const [clave, momentos] of this.recientes) {
      const vivos = momentos.filter((m) => ahora - m < 60000);
      if (vivos.length === 0) this.recientes.delete(clave);
      else this.recientes.set(clave, vivos);
    }
    const deLaConexion = this.recientes.get(conexion) ?? [];
    if (deLaConexion.length >= POR_MINUTO) return "por_minuto";

    const hoy = sql.exec(`SELECT total FROM dias WHERE dia = ?`, dia).toArray()[0]?.total ?? 0;
    if (hoy >= TOPE_POR_DIA) return "tope_del_dia";
    const deLaPartida = sql.exec(`SELECT total FROM partidas WHERE partida = ?`, partida).toArray()[0]?.total ?? 0;
    if (deLaPartida >= TOPE_POR_PARTIDA) return "tope";

    deLaConexion.push(ahora);
    this.recientes.set(conexion, deLaConexion);
    sql.exec(`INSERT INTO dias (dia, total) VALUES (?, 1) ON CONFLICT(dia) DO UPDATE SET total = total + 1`, dia);
    sql.exec(`INSERT INTO partidas (partida, total, dia) VALUES (?, 1, ?)
              ON CONFLICT(partida) DO UPDATE SET total = total + 1, dia = excluded.dia`, partida, dia);
    // lo de hace más de una semana se borra
    const viejo = new Date(ahora - 7 * 86400000).toISOString().slice(0, 10);
    sql.exec(`DELETE FROM partidas WHERE dia < ?`, viejo);
    sql.exec(`DELETE FROM dias WHERE dia < ?`, viejo);
    return "";
  }
}
