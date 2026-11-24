extends SceneTree

# Graba tomas del juego para el video de presentación (docs/video/), con la
# cámara moviéndose sola y despacio por un camino. Usa los puntos del modo
# grabación (scripts/modo_grabacion.gd) y esconde la interfaz.
# Una toma por vez, con el grabador de video de Godot (necesita pantalla). El
# video sale del tamaño de display/window/size/viewport_*: para 1920×1080, un
# override.cfg con esos dos valores (no se sube al repositorio).
#   godot --path . --fixed-fps 30 --write-movie toma.avi \
#         --script res://herramientas/grabar_tomas.gd -- <nombre de la toma>
# Imprime "INICIO_TOMA <segundos>": desde ahí empieza la toma (lo de antes es la carga).

const CENTRO := Vector2(7.0, 6.0)
const FPS := 30.0

# Cada toma: el punto del modo grabación, cuánto dura y el camino de la cámara.
# Cada paso del camino: [segundo, x, y (metros sobre el plano), hacia dónde mira
# (grados: 0 norte, 90 oeste, 180 sur, 270 este), mirada arriba/abajo (grados)].
# Sin camino, la cámara queda como la deja el juego (la introducción).
const TOMAS := {
	"despertar": {"punto": KEY_F1, "dura": 16.0, "camino": []},
	"pasillo": {"punto": KEY_F2, "dura": 9.0, "camino": [
		[0.0, 6.75, 10.4, 180.0, -2.0], [9.0, 6.75, 7.4, 180.0, -2.0]]},
	"puerta_codigo": {"punto": KEY_F2, "dura": 7.0, "camino": [
		[0.0, 6.75, 7.4, 180.0, -2.0], [4.5, 6.75, 6.6, 172.0, -4.0], [7.0, 6.75, 6.5, 160.0, -6.0]]},
	"companero_vidrio": {"punto": KEY_F3, "dura": 8.0, "camino": [
		[0.0, 7.45, 3.0, 95.0, 0.0], [8.0, 7.05, 3.45, 75.0, 0.0]]},
	"platos": {"punto": KEY_F4, "dura": 8.0, "camino": [
		[0.0, 9.2, 2.6, 270.0, -14.0], [8.0, 10.1, 2.35, 262.0, -26.0]]},
	"humedad_sala": {"punto": KEY_F4, "dura": 8.0, "camino": [
		[0.0, 6.0, 3.0, 60.0, -4.0], [8.0, 5.4, 3.0, 125.0, -4.0]]},
	"voces_pasillo_alto": {"punto": KEY_F5, "dura": 10.0, "piso": 2, "camino": [
		[0.0, 6.75, 4.2, 0.0, -2.0], [10.0, 6.75, 6.4, 0.0, -2.0]]},
	"dos_capas": {"punto": KEY_F6, "dura": 12.0, "piso": 2, "camino": [
		[0.0, 4.5, 10.5, 270.0, -2.0], [5.0, 6.2, 10.5, 270.0, -2.0], [12.0, 6.75, 9.0, 0.0, -2.0]]},
	"apartamento_real": {"punto": KEY_F7, "dura": 10.0, "camino": [
		[0.0, 13.3, 9.4, 80.0, -6.0], [10.0, 12.2, 9.8, 110.0, -8.0]]},
	"celular": {"punto": KEY_F7, "dura": 9.0, "camino": [
		[0.0, 6.5, 9.0, 270.0, -3.0], [9.0, 8.4, 9.5, 280.0, -8.0]]},
}


func _initialize() -> void:
	_grabar.call_deferred()


func _grabar() -> void:
	var nombre: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else ""
	if not TOMAS.has(nombre):
		print("Tomas: ", ", ".join(TOMAS.keys()))
		quit(1)
		return
	var toma: Dictionary = TOMAS[nombre]
	var modo := root.get_node("ModoGrabacion")
	await modo.ir_a(toma.punto)
	var mundo := current_scene
	_esconder_interfaz(mundo)
	var jugador: Node3D = mundo.get_node("jugador")
	var camino: Array = toma.camino
	var alto := 0.05 + (3.0 if toma.get("piso", 1) == 2 else 0.0)
	if not camino.is_empty():
		_poner(jugador, camino[0], alto)
	# un momento para que todo se acomode (luces, la capa real, el Compañero)
	for i in 45:
		if not camino.is_empty():
			_poner(jugador, camino[0], alto)
		await process_frame
	print("INICIO_TOMA %.3f" % (Engine.get_process_frames() / FPS))
	var t := 0.0
	while t <= toma.dura:
		if not camino.is_empty():
			_poner(jugador, _paso(camino, t), alto)
		_esconder_interfaz(mundo)
		await process_frame
		t += 1.0 / FPS
	quit()


# Dónde está la cámara en el segundo t: entre dos pasos, con un arranque y una llegada suaves.
func _paso(camino: Array, t: float) -> Array:
	if t <= camino[0][0]:
		return camino[0]
	for i in range(camino.size() - 1):
		var a: Array = camino[i]
		var b: Array = camino[i + 1]
		if t <= b[0]:
			var k := smoothstep(0.0, 1.0, (t - a[0]) / (b[0] - a[0]))
			return [t, lerpf(a[1], b[1], k), lerpf(a[2], b[2], k), lerpf(a[3], b[3], k), lerpf(a[4], b[4], k)]
	return camino[-1]


func _poner(jugador: Node3D, p: Array, alto: float) -> void:
	jugador.global_position = Vector3(p[1] - CENTRO.x, alto, CENTRO.y - p[2])
	jugador.velocity = Vector3.ZERO
	jugador.rotation.y = deg_to_rad(p[3])
	jugador.get_node("camara_pivot").rotation.x = deg_to_rad(p[4])


# La mira, «[E] …» y los avisos. Los pensamientos escritos y el chat se dejan.
func _esconder_interfaz(mundo: Node) -> void:
	root.get_node("ModoGrabacion").poner_interfaz_oculta(true)
	for hijo in root.get_node("ModoGrabacion").get_children():
		if hijo is CanvasLayer:
			hijo.visible = false   # el cartel del modo grabación
	var pausa := mundo.get_node_or_null("pausa")
	if pausa and pausa.get("aviso"):
		pausa.aviso.visible = false   # «Esc: pausa», al empezar
