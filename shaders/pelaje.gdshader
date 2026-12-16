shader_type spatial;
// Pelo corto por capas: cada instancia del MultiMesh es una capa más afuera.
// La malla base usa INSTANCE_ID 0, así que es la piel.
render_mode diffuse_lambert_wrap, specular_disabled;

uniform vec3 color_base : source_color = vec3(0.95, 0.56, 0.22);
uniform vec3 color_rayas : source_color = vec3(0.76, 0.34, 0.10);
uniform vec3 color_claro : source_color = vec3(1.0, 0.93, 0.82);
uniform vec3 color_rosa : source_color = vec3(0.96, 0.62, 0.60);
uniform int capas = 14;
uniform float largo_pelo = 0.055;
uniform float densidad = 44.0;
uniform vec3 caida = vec3(0.0, -0.5, 0.0);
// Solo para la cola: dobla la malla a lo largo de Y.
uniform float largo_curva = 0.0;
uniform vec2 curva = vec2(0.0);
uniform float curva_base = 0.0;

varying vec3 pos_piel;
varying float capa;
varying float pelo;

void vertex() {
	capa = float(INSTANCE_ID) / float(capas);
	pos_piel = VERTEX;
	pelo = UV.x;
	float afuera = capa * largo_pelo * pelo;
	VERTEX += normalize(NORMAL + caida * capa * capa) * afuera;

	if (largo_curva > 0.0) {
		float t = clamp(VERTEX.y / largo_curva, 0.0, 1.0);
		vec2 centro = vec2(0.0);
		float alto = min(VERTEX.y, 0.0);
		float paso = t * largo_curva / 10.0;
		vec2 ang = vec2(0.0);
		for (int i = 0; i < 10; i++) {
			float s = t * (float(i) + 0.5) / 10.0;
			ang = vec2(curva_base * sin(s * 4.2) + curva.x * s * s, curva.y * s * s);
			centro += sin(ang) * paso;
			alto += cos(ang.x) * cos(ang.y) * paso;
		}
		alto += max(VERTEX.y - largo_curva, 0.0);
		vec3 arriba = normalize(vec3(sin(ang.x), cos(ang.x) * cos(ang.y), sin(ang.y)));
		vec3 lado = normalize(cross(arriba, vec3(0.0, 0.0, 1.0)));
		vec3 frente = cross(lado, arriba);
		VERTEX = vec3(centro.x, alto, centro.y) + lado * VERTEX.x + frente * VERTEX.z;
		NORMAL = normalize(lado * NORMAL.x + arriba * NORMAL.y + frente * NORMAL.z);
	}
}

vec3 azar(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

void fragment() {
	// Cada mechón es la celda más cercana a este punto de la piel.
	vec3 q = pos_piel * densidad;
	vec3 celda = floor(q);
	float cerca = 9.0;
	float alto = 0.0;
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) {
		vec3 c = celda + vec3(float(x), float(y), float(z));
		vec3 r = azar(c);
		float d = distance(q, c + r);
		if (d < cerca) { cerca = d; alto = r.x; }
	}
	alto = mix(0.45, 1.0, alto);
	if (capa > 0.0 && (pelo < 0.05 || capa > alto || cerca > 0.95 * (1.0 - capa / alto) + 0.12)) {
		discard;
	}
	vec3 m = clamp(COLOR.rgb, 0.0, 1.0);
	vec3 base = color_base * max(1.0 - m.r - m.g - m.b, 0.0) + color_rayas * m.r + color_claro * m.g + color_rosa * m.b;
	// En triángulos casi de canto la normal interpolada puede quedar en cero.
	if (!(dot(NORMAL, NORMAL) > 0.01)) {
		NORMAL = VIEW;
	}
	float sombra = mix(0.62, 1.1, capa) * mix(0.93, 1.07, alto);
	ALBEDO = base * mix(1.0, sombra, step(0.05, pelo));
	ROUGHNESS = 1.0;
	float orilla = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = base * orilla * 0.28;
}
