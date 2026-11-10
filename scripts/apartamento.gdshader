shader_type spatial;

// Paredes, piso, techo y escalera del apartamento.
//
// El hospital blanco (tarea 2.6), que se ve siempre:
// - Paredes: pintura blanca, un zócalo gris claro abajo y una franja de protección
//   celeste grisácea a la altura de la cadera, como en los pasillos de hospital.
// - Piso: vinilo en baldosas grandes gris claro, con juntas finas y un moteado suave.
// - Techo: cielo raso de placas cuadradas blancas, con su marco y puntitos.
// - Escalera: gris claro, con una franja oscura en el borde de cada escalón.
//
// La "capa real" encima (tarea 1.9): el apartamento con semanas de abandono.
// Cuánto se ve lo decide la variable global "capa_real" (0 a 1, ver capa_real.gd).
// Con 0 se ve solo el hospital.
//
// - Paredes: manchas de humedad que suben desde el piso, y papel tapiz con
//   flores que se asoma donde la pintura blanca se descascara.
// - Piso y escalones: polvo.
// - Techo: manchas de humedad.
// El apartamento real completo (tarea 4.1): donde la capa real local pasa de la mitad,
// el hospital deja lugar al apartamento: las paredes son todo papel tapiz (sin
// zócalo ni franja), el piso son tablas de madera gastada y el techo, yeso liso
// amarillento. La humedad y el polvo van encima.
//
// La mezcla con ruido (tarea 4.1, Acto III): "capa_mezcla" (0 a 1) hace que la capa
// no sea pareja: en unas zonas se ve más el apartamento y en otras el hospital, y
// esas manchas se mueven despacio. En los actos I y II vale 0 (no cambia nada).
// Todo se dibuja con código (ruido) mientras no haya texturas de un artista.
//
// El relieve (mejora visual, parte 3, 04/11/2026): cada superficie tiene una
// "altura" de unos milímetros (las juntas hundidas, el poro de la pintura, las
// vetas y las rendijas de la madera, los agujeritos del cielo raso) y con ella se
// inclina la normal: la luz rasante de la madrugada marca el relieve. La aspereza
// también cambia un poco de un lugar a otro (el vinilo brilla menos donde más se
// pisa). El relieve fino se apaga de lejos, para que no titile.

global uniform float capa_real;
global uniform float capa_mezcla;

uniform int tipo = 0;   // 0 = pared, 1 = piso, 2 = techo, 3 = escalera
uniform float alto_piso = 3.0;   // metros entre un piso y el otro
uniform float alto_escalon = 0.1765;   // 3 m en 17 escalones
// el eje de la escalera de caracol (en Godot) y su columna: la franja va solo en los escalones
uniform vec2 centro_escalera = vec2(5.25, -0.5);
uniform float radio_columna = 0.3;

// el hospital
const vec3 BLANCO_PARED = vec3(0.93, 0.94, 0.95);
const vec3 ZOCALO = vec3(0.74, 0.76, 0.78);
const vec3 FRANJA = vec3(0.6, 0.71, 0.77);        // celeste grisáceo
const vec3 VINILO = vec3(0.8, 0.82, 0.83);
const vec3 PLACA_TECHO = vec3(0.95, 0.95, 0.94);
const vec3 MARCO_TECHO = vec3(0.8, 0.81, 0.82);
const vec3 ESCALON = vec3(0.8, 0.8, 0.82);
const vec3 ANTIDESLIZANTE = vec3(0.35, 0.37, 0.4);
const float BALDOSA = 0.6;   // metros, en el piso y en el techo

// la capa real

const vec3 COLOR_HUMEDAD = vec3(0.55, 0.47, 0.33);
const vec3 COLOR_POLVO = vec3(0.47, 0.44, 0.39);
const vec3 COLOR_PAPEL = vec3(0.63, 0.56, 0.42);
const vec3 COLOR_FLOR = vec3(0.56, 0.32, 0.3);

// el apartamento real
const vec3 MADERA = vec3(0.46, 0.34, 0.23);
const vec3 MADERA_OSCURA = vec3(0.3, 0.21, 0.14);
const vec3 YESO = vec3(0.84, 0.8, 0.7);
const float TABLA = 0.16;   // el ancho de las tablas del piso, en metros
const float VELOCIDAD_MEZCLA = 0.035;   // qué tan rápido se mueven las manchas de la mezcla

varying vec3 pos_mundo;
varying vec3 normal_mundo;

// sin "sin(...) * 43758": en algunas tarjetas (la Intel UHD 770) esa fórmula da
// números un poco distintos a cada lado del borde de una celda y las manchas salen
// cortadas en rectángulos. Esta (de Dave Hoskins) no amplifica esos errores.
float azar(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// ruido suave: valores al azar en una grilla, mezclados entre sí
float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), u.x),
			mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), u.x), u.y);
}

// varias capas de ruido, de manchas grandes a detalles chicos (0 a 1)
float manchas(vec2 p) {
	return ruido(p) * 0.55 + ruido(p * 2.1 + 7.3) * 0.3 + ruido(p * 4.3 + 1.7) * 0.15;
}

// 1 sobre las juntas de una grilla de ese tamaño, 0 en el resto (con borde suave)
float junta(vec2 p, float tamano, float ancho) {
	vec2 d = abs(fract(p / tamano + 0.5) - 0.5) * tamano;
	return 1.0 - smoothstep(ancho * 0.5, ancho, min(d.x, d.y));
}

// Inclina la normal según cómo cambia la altura (en metros) de un punto al de al
// lado en la pantalla: relieve sin texturas.
vec3 con_relieve(vec3 normal, vec3 vertice, float altura) {
	vec3 dpdx = dFdx(vertice);
	vec3 dpdy = dFdy(vertice);
	vec3 r1 = cross(dpdy, normal);
	vec3 r2 = cross(normal, dpdx);
	float det = dot(dpdx, r1);
	vec3 gradiente = sign(det) * (dFdx(altura) * r1 + dFdy(altura) * r2);
	return normalize(abs(det) * normal - gradiente);
}


vec3 hospital_pared(float altura) {
	vec3 color = BLANCO_PARED;
	// el zócalo, con una línea más oscura arriba
	color = mix(color, ZOCALO, 1.0 - step(0.12, altura));
	color *= 1.0 - 0.12 * (1.0 - smoothstep(0.0, 0.006, abs(altura - 0.12)));
	// la franja de protección, con sus bordes un poco más oscuros
	float franja = step(0.85, altura) * (1.0 - step(1.0, altura));
	color = mix(color, FRANJA, franja);
	color *= 1.0 - 0.15 * (1.0 - smoothstep(0.0, 0.008, min(abs(altura - 0.85), abs(altura - 1.0))));
	return color;
}


vec3 hospital_piso(vec2 p) {
	// cada baldosa con un tono apenas distinto, moteado fino y juntas
	vec3 color = VINILO * (0.97 + 0.04 * azar(floor(p / BALDOSA)));
	color *= 0.96 + 0.05 * azar(floor(p * 60.0));
	color *= 0.97 + 0.04 * ruido(p * 3.0);
	return mix(color, VINILO * 0.72, junta(p, BALDOSA, 0.008));
}


vec3 hospital_techo(vec2 p) {
	// placas con puntitos (los agujeros del cielo raso) y el marco de metal
	vec3 color = PLACA_TECHO * (1.0 - 0.07 * step(0.9, azar(floor(p * 70.0))));
	return mix(color, MARCO_TECHO, junta(p, BALDOSA, 0.02));
}


// ---- el apartamento real ----

// papel tapiz: rayas suaves y flores (también donde se descascara la pintura del hospital)
vec3 papel_tapiz(float u, float y) {
	vec3 papel = COLOR_PAPEL * (0.94 + 0.06 * step(0.5, fract(u * 6.0)));
	vec2 celda = fract(vec2(u * 5.0, y * 5.0) + vec2(0.0, 0.5 * step(0.5, fract(u * 2.5))));
	return mix(papel, COLOR_FLOR, step(length(celda - 0.5), 0.14));
}


// tablas de madera gastada: cada una con su tono, una veta suave y juntas oscuras
vec3 apartamento_piso(vec2 p) {
	float fila = floor(p.y / TABLA);
	float largo = p.x + azar(vec2(fila, 3.0)) * 2.0;   // las juntas de punta no coinciden
	float tabla = floor(largo / 1.2);
	vec3 color = MADERA * (0.85 + 0.25 * azar(vec2(fila, tabla)));
	color *= 0.9 + 0.12 * ruido(vec2(largo * 1.5, p.y * 40.0));   // la veta, a lo largo
	float borde = min(fract(p.y / TABLA), 1.0 - fract(p.y / TABLA)) * TABLA;
	float punta = min(fract(largo / 1.2), 1.0 - fract(largo / 1.2)) * 1.2;
	return mix(color, MADERA_OSCURA * 0.6, 1.0 - smoothstep(0.002, 0.006, min(borde, punta)));
}


// el relieve de las tablas (metros): rendijas hundidas entre tablas y la veta
float alto_madera(vec2 p, float cerca) {
	float fila = floor(p.y / TABLA);
	float largo = p.x + azar(vec2(fila, 3.0)) * 2.0;
	float borde = min(fract(p.y / TABLA), 1.0 - fract(p.y / TABLA)) * TABLA;
	float punta = min(fract(largo / 1.2), 1.0 - fract(largo / 1.2)) * 1.2;
	float rendija = 1.0 - smoothstep(0.002, 0.007, min(borde, punta));
	float veta = ruido(vec2(largo * 1.5, p.y * 40.0)) + ruido(vec2(largo * 4.0, p.y * 120.0)) * 0.5 * cerca;
	return -0.003 * rendija + 0.0006 * veta;
}


// yeso liso, un poco amarillento y desparejo
vec3 apartamento_techo(vec2 p) {
	return YESO * (0.94 + 0.07 * manchas(p * 0.8));
}


void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// cuánto se ve el apartamento en este punto: la capa real de todo el mundo, movida
	// por manchas de ruido que se desplazan despacio (solo si hay mezcla, en el Acto III)
	float capa = clamp(capa_real, 0.0, 1.0);
	float mezcla = clamp(capa_mezcla, 0.0, 1.0);
	if (mezcla > 0.0) {
		vec2 q = vec2(pos_mundo.x + pos_mundo.y * 0.6, pos_mundo.z - pos_mundo.y * 0.4) * 0.6 + vec2(TIME, TIME * 0.8) * VELOCIDAD_MEZCLA;
		capa = clamp(capa + (manchas(q) - 0.5) * 2.0 * mezcla, 0.0, 1.0);
	}
	// cuánto del hospital ya es el apartamento real (paredes, piso y techo de verdad)
	float real = smoothstep(0.5, 0.85, capa);
	bool arriba = normal_mundo.y > 0.5;
	bool abajo = normal_mundo.y < -0.5;
	// la losa entre los dos pisos usa el material del piso: por debajo es el techo del piso 1
	int cual = tipo;
	if (tipo == 1 && abajo) {
		cual = 2;
	}
	vec3 color;
	float rugosidad = 0.9;
	// el relieve (metros) y qué tan cerca se ve: el detalle fino se apaga de lejos
	float alto = 0.0;
	float paso = length(fwidth(pos_mundo));   // cuánto mide un pixel en el mundo
	float cerca = 1.0 - smoothstep(0.002, 0.006, paso);
	float medio = 1.0 - smoothstep(0.01, 0.03, paso);

	if (cual == 0) {
		// a lo largo de la pared (las paredes van de norte a sur o de este a oeste)
		float u = abs(normal_mundo.x) > 0.5 ? pos_mundo.z : pos_mundo.x;
		float altura = mod(pos_mundo.y + 0.001, alto_piso);
		color = hospital_pared(altura);
		rugosidad = altura < 0.12 ? 0.6 : 0.45;   // pintura satinada: brilla un poco
		// el apartamento real: todo papel tapiz, opaco
		color = mix(color, papel_tapiz(u, pos_mundo.y), real);
		rugosidad = mix(rugosidad, 0.85, real);

		// el papel tapiz: rayas suaves y flores, donde la pintura se descascara
		float pintura = manchas(vec2(u * 0.7 + 13.0, pos_mundo.y * 0.7));
		float descascarado = smoothstep(1.0 - capa * 0.65, 1.0 - capa * 0.65 + 0.04, pintura);
		color = mix(color, papel_tapiz(u, pos_mundo.y), descascarado);

		// el relieve: el poro de la pintura, el zócalo y la franja salen un poco de
		// la pared; el papel tapiz tiene las flores apenas en relieve y donde la
		// pintura se descascaró queda un escaloncito
		float poro = (ruido(vec2(u, pos_mundo.y) * 90.0) - 0.5) * 0.0008 * cerca;
		float sale = 0.004 * (1.0 - smoothstep(0.115, 0.125, altura))
				+ 0.002 * smoothstep(0.845, 0.855, altura) * (1.0 - smoothstep(0.995, 1.005, altura));
		vec2 celda = fract(vec2(u * 5.0, pos_mundo.y * 5.0) + vec2(0.0, 0.5 * step(0.5, fract(u * 2.5))));
		float flor = 0.0009 * (1.0 - smoothstep(0.12, 0.15, length(celda - 0.5)));
		alto = mix(poro + sale * medio, flor * medio + poro * 0.5, real);
		alto += 0.0015 * (1.0 - descascarado) * medio * step(0.01, capa);

		// la humedad sube desde el piso, con bordes irregulares y más oscuros
		float h = manchas(vec2(u * 1.2, pos_mundo.y * 0.8));
		float zona = smoothstep(1.6, 0.0, altura + (h - 0.5) * 1.2);
		float humedad = clamp(zona * (0.5 + h), 0.0, 1.0);
		float mancha = smoothstep(1.0 - capa * 1.2, 1.15 - capa * 1.2, humedad);
		float borde = mancha * (1.0 - mancha) * 4.0;
		color = mix(color, COLOR_HUMEDAD, mancha * 0.6);
		color *= 1.0 - borde * 0.12;

		// un poco de polvo y grisura en todo
		color = mix(color, color * 0.85 + 0.04, capa * 0.5 * manchas(pos_mundo.xy * 0.5 + pos_mundo.zy * 0.5));
	} else if (cual == 1 || (cual == 3 && arriba)) {
		float grano_fino = (ruido(pos_mundo.xz * 150.0) - 0.5) * 0.00015 * cerca;
		if (cual == 1) {
			color = hospital_piso(pos_mundo.xz);
			// el vinilo brilla, menos donde más se pisa
			rugosidad = 0.3 + 0.18 * manchas(pos_mundo.xz * 0.9 + 21.0);
			alto = -0.0025 * junta(pos_mundo.xz, BALDOSA, 0.008) * medio + grano_fino;
		} else {
			color = ESCALON;
			rugosidad = 0.6;
			alto = grano_fino * 3.0;
		}
		// el apartamento real: tablas de madera gastada (más ásperas en las rendijas)
		color = mix(color, apartamento_piso(pos_mundo.xz), real);
		float madera = alto_madera(pos_mundo.xz, cerca) * medio;
		rugosidad = mix(rugosidad, 0.72 + 0.12 * ruido(pos_mundo.xz * 3.0) - madera * 30.0, real);
		alto = mix(alto, madera, real);
		// el polvo del piso, más espeso en unos lugares que en otros
		float polvo = manchas(pos_mundo.xz * 1.5);
		// sobre las tablas del apartamento, un poco menos: si no, la madera no se ve
		color = mix(color, COLOR_POLVO, capa * (0.35 + 0.55 * polvo) * (1.0 - 0.45 * real));
	} else if (cual == 3) {
		// el frente y los costados de los escalones: la franja oscura arriba, en el borde
		color = ESCALON;
		bool escalon = length(pos_mundo.xz - centro_escalera) > radio_columna && pos_mundo.y < alto_piso - 0.05;
		if (!abajo && escalon) {
			float en_el_escalon = mod(pos_mundo.y + 0.001, alto_escalon);
			float franja = step(alto_escalon - 0.03, en_el_escalon);
			color = mix(color, ANTIDESLIZANTE, franja);
			// la franja antideslizante tiene canalitos
			alto = franja * 0.0004 * sin(en_el_escalon * 1200.0) * cerca;
		}
		color = mix(color, MADERA * 0.8, real);   // en el apartamento, la escalera es de madera
		rugosidad = 0.6;
	} else {
		color = mix(hospital_techo(pos_mundo.xz), apartamento_techo(pos_mundo.xz), real);
		// manchas de humedad en el techo
		float h = manchas(pos_mundo.xz * 0.6 + 4.0);
		float mancha = smoothstep(1.0 - capa * 0.8, 1.1 - capa * 0.8, h);
		color = mix(color, COLOR_HUMEDAD, mancha * 0.55);
		// el relieve: las placas un poco hundidas en su marco y los agujeritos; el
		// yeso del apartamento, apenas ondulado
		vec2 p = pos_mundo.xz;
		float placas = -0.004 * (1.0 - junta(p, BALDOSA, 0.02)) * medio;
		float agujeros = -0.0005 * step(0.9, azar(floor(p * 70.0))) * cerca;
		alto = mix(placas + agujeros, 0.0006 * manchas(p * 6.0) * medio, real);
	}

	NORMAL = con_relieve(NORMAL, VERTEX, alto);
	ALBEDO = color;
	// con la capa real, todo se ve más opaco
	ROUGHNESS = mix(rugosidad, 0.95, capa);
}
