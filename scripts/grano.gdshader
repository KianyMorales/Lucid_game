shader_type canvas_item;

// Un grano de película muy suave, encima del mundo (graficos.gd). Cambia 12 veces
// por segundo; con "Reducir parpadeos" queda quieto.

global uniform float reducir_parpadeos;
uniform float fuerza = 0.035;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float cuadro = floor(TIME * 12.0) * (1.0 - reducir_parpadeos);
	float n = azar(floor(FRAGCOORD.xy) + vec2(cuadro * 17.0, cuadro * 31.0));
	// gris alrededor del medio: aclara y oscurece un poco, sin cambiar el color
	COLOR = vec4(vec3(n), fuerza);
}
