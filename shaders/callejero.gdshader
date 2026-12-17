shader_type spatial;
// Michi de una sola malla para MultiMesh. INSTANCE_CUSTOM = (desfase, raza, 0, 0).
// UV.x dice qué parte es: 0 cuerpo, 1 cabeza, 2 y 3 brazos, 4 masa (en octavos).
render_mode diffuse_lambert_wrap, specular_disabled;

const int RAZAS = 5;
uniform vec3 color_base[RAZAS] : source_color;
uniform vec3 color_rayas[RAZAS] : source_color;
uniform vec3 color_claro[RAZAS] : source_color;
uniform vec3 color_ojo[RAZAS] : source_color;
uniform bool dormido = false;
uniform vec3 cuello = vec3(0.0, 1.22, 0.14);
uniform float ladeo = 0.0;
uniform float rapidez = 6.0;
uniform vec3 tinte = vec3(1.0);

varying vec3 pos;
varying vec3 cara;
varying flat int raza;
varying flat int parte;
varying flat float parpadeo;

void vertex() {
	pos = VERTEX;
	parte = int(round(UV.x * 8.0));
	raza = int(round(INSTANCE_CUSTOM.y));
	float desfase = INSTANCE_CUSTOM.x;
	// Posición sobre la cara sin la inclinación con la que duerme.
	cara = VERTEX - cuello;
	float c = cos(ladeo);
	float s = sin(ladeo);
	cara.xy = vec2(c * cara.x + s * cara.y, -s * cara.x + c * cara.y);
	parpadeo = step(0.965, fract(TIME * 0.27 + desfase * 7.0));
	if (dormido) {
		float aire = sin(TIME * 1.7 + desfase * TAU);
		VERTEX.y *= 1.0 + (parte == 1 ? 0.018 : 0.045) * aire;
		VERTEX.x *= 1.0 + 0.012 * aire;
	} else {
		float golpe = sin(TIME * rapidez + desfase * TAU);
		float mano = parte == 2 ? golpe : -golpe;
		if (parte == 2 || parte == 3) {
			VERTEX.y += mano * 0.13 * smoothstep(0.2, 0.7, VERTEX.z);
		} else if (parte == 4) {
			float lado = smoothstep(0.0, 0.35, abs(VERTEX.x)) * sign(VERTEX.x);
			VERTEX.y *= 1.0 + 0.22 * golpe * -lado;
			VERTEX.xz = vec2(VERTEX.x, VERTEX.z - 0.80) * (1.0 + 0.04 * abs(golpe)) + vec2(0.0, 0.80);
		} else {
			float alto = smoothstep(0.2, 1.3, VERTEX.y);
			VERTEX.x += golpe * 0.05 * alto;
			VERTEX.y -= abs(golpe) * 0.05 * alto;
		}
	}
}

float disco(vec2 q, vec2 radio) {
	return smoothstep(1.08, 0.95, length(q / radio));
}

void fragment() {
	vec3 m = clamp(COLOR.rgb, 0.0, 1.0);
	vec3 base = color_base[raza] * max(1.0 - m.r - m.g - m.b, 0.0) + color_rayas[raza] * m.r + color_claro[raza] * m.g + vec3(0.91, 0.34, 0.32) * m.b;
	// Mechones finos para que no parezca plástico.
	float pelo = sin(pos.x * 70.0 + sin(pos.y * 55.0)) * sin(pos.y * 62.0 + sin(pos.z * 50.0)) * sin(pos.z * 66.0);
	base *= 1.0 + 0.10 * pelo;
	float orilla = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	if (parte == 4) {
		base = vec3(0.90, 0.78, 0.50) * mix(vec3(1.0), tinte, 0.6);
	} else if (parte == 0 && !dormido && abs(pos.y - 0.93 - pos.z * 0.12) < 0.06) {
		base = vec3(0.60, 0.015, 0.02); // Paliacate
	} else if (parte == 1 && cara.z > 0.05) {
		vec2 q = vec2(abs(cara.x) - 0.205, cara.y - 0.01);
		vec3 linea = vec3(0.03, 0.01, 0.008);
		if (dormido || parpadeo > 0.5) {
			float arco = abs(q.y + 0.02 - q.x * q.x * 6.0);
			base = mix(base, linea, smoothstep(0.022, 0.012, arco) * step(abs(q.x), 0.095));
		} else {
			base = mix(base, linea, disco(q, vec2(0.125, 0.135)));
			base = mix(base, color_ojo[raza], disco(q, vec2(0.105, 0.115)));
			base = mix(base, vec3(0.004), disco(q, vec2(0.062, 0.078)));
			vec2 b = vec2(cara.x - sign(cara.x) * 0.205 + 0.035, cara.y - 0.055);
			base = mix(base, vec3(1.0), disco(b, vec2(0.028)));
		}
		base = mix(base, vec3(0.80, 0.16, 0.17), disco(vec2(cara.x, cara.y + 0.066), vec2(0.040, 0.026)));
		float boca = abs(cara.y + 0.138 + 0.026 * cos((abs(cara.x) - 0.036) * 60.0));
		base = mix(base, linea, smoothstep(0.011, 0.005, boca) * step(abs(cara.x), 0.075));
	}
	ALBEDO = base;
	ROUGHNESS = 1.0;
	EMISSION = base * orilla * 0.3;
}
