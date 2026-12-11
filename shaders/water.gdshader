shader_type spatial;
render_mode cull_disabled;

uniform vec3 water_color : source_color = vec3(0.10, 0.26, 0.30);
uniform vec3 water_deep : source_color = vec3(0.02, 0.07, 0.12);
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
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float ripple = 0.5 + 0.5 * sin(TIME * 2.0 + UV.x * 40.0);
	ALBEDO = mix(water_deep, water_color, 0.35 + 0.45 * fres + 0.05 * ripple);
	ROUGHNESS = mix(0.06, 0.3, fres);
	METALLIC = 0.2;
	SPECULAR = 0.75;
}
