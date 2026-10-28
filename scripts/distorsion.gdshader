shader_type canvas_item;

// La pantalla se distorsiona (el celular del Acto II, celular.gd): la imagen se
// ondula y se separa un poco en colores. "fuerza" va de 0 (nada) a 1.
// Con "Reducir parpadeos" (suave = 1) solo ondula despacio, sin saltos.

uniform sampler2D pantalla : hint_screen_texture, filter_linear_mipmap;
uniform float fuerza = 0.0;
uniform float suave = 0.0;

void fragment() {
	float t = TIME;
	float onda = sin(SCREEN_UV.y * 38.0 + t * 9.0) * 0.012 + sin(SCREEN_UV.y * 7.0 - t * 3.0) * 0.008;
	// sin "Reducir parpadeos": a ratos una franja salta de lado
	float salto = step(0.93, fract(sin(floor(SCREEN_UV.y * 24.0) * 12.9898 + floor(t * 12.0)) * 43758.5453)) * 0.03;
	float desplazo = (onda + salto * (1.0 - suave)) * fuerza * mix(1.0, 0.4, suave);
	vec2 uv = SCREEN_UV + vec2(desplazo, 0.0);
	float separacion = 0.006 * fuerza * (1.0 - 0.7 * suave);
	vec3 color;
	color.r = texture(pantalla, uv + vec2(separacion, 0.0)).r;
	color.g = texture(pantalla, uv).g;
	color.b = texture(pantalla, uv - vec2(separacion, 0.0)).b;
	COLOR = vec4(color, 1.0);
}
