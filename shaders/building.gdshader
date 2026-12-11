shader_type spatial;

uniform vec3 wall_color : source_color = vec3(0.82, 0.75, 0.62);
uniform vec3 glass_color : source_color = vec3(0.09, 0.12, 0.15);
uniform float floor_height = 3.2;
uniform float bay_width = 3.1;
uniform float window_emission = 0.0;
uniform sampler2D wall_tex : source_color, repeat_enable;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = abs(world_normal);
	float u = (n.x > n.z) ? world_pos.z : world_pos.x;
	float v = world_pos.y;
	float fu = fract(u / bay_width);
	float fv = fract(v / floor_height);
	float win = step(0.22, fu) * step(fu, 0.78) * step(0.28, fv) * step(fv, 0.86);
	// ground floor is shopfront glass, wider openings
	float shop = step(v, 3.4) * step(0.9, v) * step(0.06, fu) * step(fu, 0.94);
	float glass = max(win, shop * 0.85);
	vec3 base = texture(wall_tex, vec2(u, v) * 0.09).rgb;
	vec3 col = mix(wall_color * mix(vec3(1.0), base, 0.45), glass_color, glass);
	// grime bands
	col *= 0.94 + 0.06 * sin(v * 1.7 + u * 0.4);
	ALBEDO = col;
	ROUGHNESS = mix(0.92, 0.22, glass);
	METALLIC = glass * 0.35;
	EMISSION = glass_color * glass * window_emission;
}
