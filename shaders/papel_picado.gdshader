shader_type spatial;
// Hoja de papel picado: recorta flores y orilla, y se mece con el aire.
render_mode cull_disabled, specular_disabled, diffuse_lambert_wrap;

instance uniform vec3 color : source_color = vec3(0.9, 0.2, 0.4);

void vertex() {
	float suelto = 1.0 - UV.y;
	float fase = MODEL_MATRIX[3].x * 3.0 + MODEL_MATRIX[3].z;
	VERTEX.z += sin(TIME * 1.6 + fase + UV.y * 2.0) * 0.025 * UV.y;
	VERTEX.x += sin(TIME * 1.1 + fase) * 0.008 * UV.y * suelto;
}

void fragment() {
	vec2 p = UV - vec2(0.5, 0.48);
	p.x *= 1.25;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float petalos = step(abs(r - 0.18), 0.07) * step(0.25, cos(ang * 8.0));
	float centro = step(r, 0.055);
	vec2 q = fract(UV * vec2(7.0, 8.0)) - 0.5;
	float puntos = step(length(q), 0.2) * step(0.34, r);
	float picos = step(0.93 + 0.06 * abs(sin(UV.x * 22.0)), UV.y);
	if (petalos + centro + puntos * step(0.12, UV.y) * step(UV.y, 0.88) + picos > 0.5) {
		discard;
	}
	ALBEDO = color;
	BACKLIGHT = color * 0.5;
	ROUGHNESS = 1.0;
}
