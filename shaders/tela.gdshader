shader_type spatial;
// Paliacate rojo con puntos y flores sencillas.
render_mode diffuse_lambert_wrap, specular_disabled;

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec2 uv = vec2(atan(local.x, local.z + 0.02) * 0.30, local.y - 0.93) * 11.0;
	uv.x += 0.5 * mod(floor(uv.y), 2.0);
	vec2 c = fract(uv) - 0.5;
	float petalos = 0.17 + 0.07 * cos(atan(c.y, c.x) * 5.0);
	float flor = smoothstep(petalos + 0.03, petalos - 0.03, length(c)) * smoothstep(0.05, 0.09, length(c));
	vec3 rojo = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = mix(rojo, vec3(0.95, 0.88, 0.78), flor);
	ROUGHNESS = 1.0;
}
