shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 deep_color : source_color = vec3(0.04, 0.14, 0.21);
uniform vec3 shallow_color : source_color = vec3(0.11, 0.30, 0.38);
uniform vec3 foam_color : source_color = vec3(0.62, 0.80, 0.88);
uniform float flow_speed = 0.45;
uniform float rain_intensity = 1.0;

varying vec3 world_pos;
varying vec3 world_norm;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float rain_ripple(vec2 uv, float t) {
	vec2 gv = fract(uv) - 0.5;
	vec2 id = floor(uv);
	float h = hash21(id);
	float phase = fract(t * (0.7 + h * 0.6) + h * 6.2831);
	float dist = length(gv - (vec2(h, fract(h * 17.3)) - 0.5) * 0.45);
	return exp(-pow((dist - phase * 0.42) * 26.0, 2.0)) * (1.0 - phase);
}

void fragment() {
	float t = TIME;
	float is_cascade = 1.0 - smoothstep(0.55, 0.82, abs(world_norm.y));

	// Horizontal canal & basin flow + rain ripples
	vec2 canal_uv = world_pos.xz;
	float w1 = sin(canal_uv.x * 3.5 - t * flow_speed * 2.2 + canal_uv.y * 4.0);
	float w2 = cos(canal_uv.x * 6.2 - t * flow_speed * 3.4 - canal_uv.y * 5.5);
	float wave = (w1 + w2) * 0.5;

	float rip = 0.0;
	rip += rain_ripple(canal_uv * 2.4, t);
	rip += rain_ripple(canal_uv * 3.7 + vec2(4.1, 2.7), t * 1.15);
	rip *= rain_intensity * (1.0 - is_cascade);

	// Vertical waterfall streaks scrolling downward along world_pos.y
	float streak_a = sin(world_pos.x * 24.0 + sin(world_pos.y * 4.0 + t * 5.5) * 1.2);
	float streak_b = cos(world_pos.x * 41.0 + world_pos.y * 6.5 + t * 7.2);
	float foam = clamp(0.45 + 0.35 * streak_a + 0.30 * streak_b, 0.0, 1.0);

	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 canal_col = mix(deep_color, shallow_color, clamp(0.35 + wave * 0.18 + fresnel * 0.55 + rip * 0.28, 0.0, 1.0));
	vec3 fall_col = mix(shallow_color, foam_color, foam * 0.78);
	vec3 col = mix(canal_col, fall_col, is_cascade);

	vec3 nx = normalize(vec3(
		(cos(canal_uv.x * 3.5 - t * flow_speed * 2.2) * 0.14) + rip * 0.35,
		1.0,
		(sin(canal_uv.y * 5.5 - t * flow_speed * 3.4) * 0.12) + rip * 0.35
	));

	ALBEDO = col;
	EMISSION = foam_color * (is_cascade * foam * 0.18);
	NORMAL = normalize(mix(NORMAL, nx, 0.50 * (1.0 - is_cascade)));
	ROUGHNESS = mix(clamp(0.06 - rip * 0.02, 0.02, 0.20), 0.24, is_cascade);
	SPECULAR = 0.85;
	ALPHA = clamp(mix(0.84 + fresnel * 0.14, 0.88, is_cascade), 0.0, 0.98);
}
