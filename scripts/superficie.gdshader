shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

// Superficie donde aparece el Compañero (espejo, ventana o pantalla).
// Viene del superficie.gdshader de campo-de-pruebas, sin lo del charco.
// Sin el Compañero se ve como vidrio oscuro. Con el Compañero muestra la imagen
// de su mundo (un SubViewport) con un leve brillo. Esa imagen tiene el fondo
// transparente: solo se dibuja la figura, así en las ventanas se sigue viendo lo
// que hay detrás (por ejemplo, la llave del puzle 2).
//
// Las fallas (glitch, tarea 1.7): a ratos unas franjas de la figura se corren
// hacia los lados, los colores se separan (rojo y azul) y la figura tiembla.
// Cuánto falla lo decide companero.gd con la variable global "falla" (0 a 1):
// más con poca lucidez, con la niebla y cuando suena un pensamiento.
// Cuidado con los parpadeos: las fallas solo mueven la figura, nunca prenden ni
// apagan la pantalla. Con "Reducir parpadeos" (variable global
// "reducir_parpadeos") cambian más lento y la aparición es un fundido suave.

uniform sampler2D imagen_companero : source_color, filter_linear;
uniform float presencia : hint_range(0.0, 1.0) = 0.0;   // 0 = no está, 1 = se ve
uniform vec4 color_vidrio : source_color = vec4(0.05, 0.07, 0.1, 1.0);
uniform float opacidad_vidrio : hint_range(0.0, 1.0) = 1.0;  // ventanas: algo transparentes
global uniform float falla;
global uniform float reducir_parpadeos;

float ruido(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;

	// las fallas cambian a saltos: unas 8 veces por segundo (3 con "Reducir parpadeos").
	// En cada salto, la probabilidad de que haya falla es "falla".
	float salto = floor(TIME * mix(8.0, 3.0, reducir_parpadeos));
	float hay_falla = step(1.0 - falla, ruido(vec2(salto, 3.1)));
	// franjas que se corren a los lados
	float franja = floor(uv.y * 14.0);
	float corre = step(0.6, ruido(vec2(franja * 1.7, salto)));
	uv.x += (ruido(vec2(franja, salto)) - 0.5) * 0.14 * falla * hay_falla * corre;
	// un temblor pequeño de toda la figura
	uv.x += (ruido(vec2(salto, 9.0)) - 0.5) * 0.012 * falla;
	// los colores se separan
	float separa = 0.012 * falla * hay_falla;
	vec4 centro = texture(imagen_companero, uv);
	vec4 rojo = texture(imagen_companero, uv + vec2(separa, 0.0));
	vec4 azul = texture(imagen_companero, uv - vec2(separa, 0.0));
	vec4 companero = vec4(rojo.r, centro.g, azul.b, max(centro.a, max(rojo.a, azul.a)));

	// al aparecer y desaparecer la imagen "parpadea" con líneas, como una señal que falla;
	// con "Reducir parpadeos" es un fundido suave
	float lineas = step(0.5, ruido(vec2(floor(uv.y * 60.0), floor(TIME * 24.0))));
	float p = presencia;
	if (p > 0.01 && p < 0.99) {
		p *= mix(mix(0.2, 1.4, lineas), 1.0, reducir_parpadeos);
	}
	p = clamp(p, 0.0, 1.0);
	// dónde está la figura: fuera de ella queda el vidrio de siempre
	float figura = p * companero.a;

	// la figura es pura emisión: así no la cambian las luces del apartamento
	// y se ve con sus colores reales
	ALBEDO = mix(color_vidrio.rgb, vec3(0.0), figura);
	EMISSION = companero.rgb * figura;
	METALLIC = mix(0.85, 0.0, figura);
	ROUGHNESS = mix(0.06, 1.0, figura);
	SPECULAR = mix(0.8, 0.0, figura);
	ALPHA = mix(opacidad_vidrio, 1.0, figura);
}
