shader_type spatial;
// Bola de masa blanda: las huellas la hunden y el volumen sale por los lados.
render_mode diffuse_lambert_wrap;

const int MAX_HUELLAS = 10;
uniform vec4 huellas[MAX_HUELLAS]; // x, z, profundidad, radio
uniform vec3 medidas = vec3(0.60, 0.40, 0.50);
uniform vec2 ladeo = vec2(0.0);
uniform float aplaste = 0.0;
uniform vec3 color : source_color = vec3(0.97, 0.87, 0.62);

varying vec3 local;

vec3 deforma(vec3 dir) {
	vec3 e = sign(dir) * pow(abs(dir), vec3(0.92));
	vec3 p = vec3(e.x * medidas.x, 0.0, e.z * medidas.z);
	float h = max(e.y * 0.92 + 0.08, 0.0) * medidas.y;
	float arriba = smoothstep(-0.1, 0.5, dir.y);
	float hundido = 0.0;
	vec2 empuje = vec2(0.0);
	float borde = 0.0;
	for (int i = 0; i < MAX_HUELLAS; i++) {
		vec2 d = p.xz - huellas[i].xy;
		float r = length(d) / huellas[i].w;
		float prof = huellas[i].z;
		hundido = max(hundido, prof * exp(-r * r * r));
		borde += prof * exp(-(r - 1.55) * (r - 1.55) * 5.0);
		empuje += d / max(length(d), 0.02) * prof * smoothstep(0.2, 1.4, r) * exp(-r * 0.55);
	}
	h -= (hundido - borde * 0.22) * arriba;
	h *= 1.0 - aplaste;
	p.xz *= 1.0 + aplaste * 0.45;
	p.xz += empuje * 0.45;
	p.xz += ladeo * h / medidas.y;
	p.y = max(h, 0.0);
	return p;
}

void vertex() {
	vec3 dir = normalize(VERTEX);
	vec3 t = normalize(abs(dir.y) > 0.98 ? vec3(1.0, 0.0, 0.0) : cross(vec3(0.0, 1.0, 0.0), dir));
	vec3 b = cross(dir, t);
	VERTEX = deforma(dir);
	vec3 n = cross(deforma(normalize(dir + t * 0.03)) - deforma(normalize(dir - t * 0.03)),
			deforma(normalize(dir + b * 0.03)) - deforma(normalize(dir - b * 0.03)));
	NORMAL = length(n) > 1e-7 ? normalize(n) : dir;
	local = VERTEX;
}

float azar(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void fragment() {
	float pecas = azar(floor(local * 75.0));
	ALBEDO = color * mix(0.97, 1.03, azar(floor(local * 38.0)));
	ALBEDO = mix(ALBEDO, vec3(0.80, 0.60, 0.30), step(0.975, pecas) * 0.35);
	ROUGHNESS = 0.62;
	SPECULAR = 0.35;
	float orilla = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	EMISSION = color * orilla * 0.14;
}
