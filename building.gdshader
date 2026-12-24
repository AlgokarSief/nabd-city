shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Procedural facade: windows are drawn in world space so one shader fits any box size.
uniform vec3 wall_color : source_color = vec3(0.62, 0.58, 0.52);
uniform vec3 glass_color : source_color = vec3(0.09, 0.13, 0.17);
uniform float floor_height = 3.2;
uniform float bay_width = 2.6;
uniform float window_w = 0.62;
uniform float window_h = 0.5;
uniform float ground_floor = 4.2;
uniform float lit_ratio = 0.0;
uniform float base_offset = 0.0;
uniform float grime = 0.18;

varying vec3 wpos;
varying vec3 wnorm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec3 n = abs(wnorm);
	vec2 fp = vec2(wpos.x, wpos.y);
	if (n.z > 0.5) {
		fp = vec2(wpos.x, wpos.y);
	} else if (n.x > 0.5) {
		fp = vec2(wpos.z, wpos.y);
	} else {
		fp = wpos.xz;
	}

	vec2 cell = vec2(fp.x / bay_width + base_offset, fp.y / floor_height);
	vec2 g = fract(cell);
	vec2 id = floor(cell);

	float win = step(0.5 - window_w * 0.5, g.x) * step(g.x, 0.5 + window_w * 0.5);
	win *= step(0.5 - window_h * 0.5, g.y) * step(g.y, 0.5 + window_h * 0.5);
	win *= step(n.y, 0.5);
	win *= step(ground_floor, wpos.y);
	// mullion: a thin cross through each window
	float mull = step(0.47, g.x) * step(g.x, 0.53);
	win *= 1.0 - mull * 0.65;

	float lit = step(1.0 - lit_ratio, hash21(id + base_offset * 7.0));
	vec3 glass = glass_color * (0.85 + 0.3 * hash21(id * 1.7 + 3.1));

	ALBEDO = mix(wall_color, glass, win);
	ALBEDO *= mix(1.0 - grime, 1.0, clamp(wpos.y / 45.0, 0.0, 1.0));
	ROUGHNESS = mix(0.88, 0.09, win);
	METALLIC = mix(0.0, 0.55, win);
	SPECULAR = 0.45;
	EMISSION = glass * win * lit * 2.2;
}
