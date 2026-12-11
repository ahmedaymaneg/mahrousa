shader_type spatial;
render_mode cull_disabled;

uniform vec3 water_color : source_color = vec3(0.09, 0.27, 0.35);
uniform vec3 water_deep : source_color = vec3(0.03, 0.10, 0.15);
uniform float speed = 1.0;

void vertex() {
	float t = TIME * speed;
	float h = sin(VERTEX.x * 0.22 + t * 1.1) * 0.12 + cos(VERTEX.z * 0.31 + t * 0.8) * 0.09;
	VERTEX.y += h;
	float dhx = cos(VERTEX.x * 0.22 + t * 1.1) * 0.22 * 0.12;
	float dhz = -sin(VERTEX.z * 0.31 + t * 0.8) * 0.31 * 0.09;
	NORMAL = normalize(vec3(-dhx, 1.0, -dhz));
}

void fragment() {
	// two crossing ripple trains so the surface never reads as a flat band
	float t = TIME * 0.6;
	vec3 n = normalize(vec3(
		sin(UV.x * 120.0 + t * 2.1) * 0.06 + sin(UV.x * 31.0 - t * 1.3) * 0.04,
		1.0,
		cos(UV.y * 95.0 + t * 1.7) * 0.06 + cos(UV.y * 27.0 + t * 0.9) * 0.04));
	NORMAL = n;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(water_deep, water_color, 0.55 + 0.30 * fres);
	ROUGHNESS = mix(0.20, 0.06, fres);
	METALLIC = 0.0;
	SPECULAR = 0.65;
}
