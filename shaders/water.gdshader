shader_type spatial;
// The sea (roadmap 53, the graphics pass). Reads the terrain heightmap to
// know how deep the water is: the shallows are clear turquoise over the
// sand, the deep slate blue. Swells roll with the wind, small ripples
// scroll over them (two layers of a tiling normal map), surf laps at the
// shore in moving bands of foam, and whitecaps break on the crests when the
// wind gets up. A cold snap freezes the shallows from the shore. Runs on
// both the Forward+ and Compatibility renderers.
render_mode blend_mix, cull_back, depth_draw_opaque, specular_schlick_ggx;

uniform vec4 shallow_color : source_color = vec4(0.16, 0.50, 0.50, 1.0);
uniform vec4 mid_color : source_color = vec4(0.07, 0.27, 0.34, 1.0);
uniform vec4 deep_color : source_color = vec4(0.04, 0.11, 0.19, 1.0);
uniform vec4 foam_color : source_color = vec4(0.93, 0.96, 0.95, 1.0);
uniform float wave_height = 0.22;
// How fast the swell travels (times each wave's own speed). Slow and heavy
// from the god's height: Magpie found the sea rushing at 0.7.
uniform float wave_speed = 0.3;
// How fast the ripples, the surf and the whitecaps' pattern move.
uniform float ripple_speed = 0.4;
// The wind (m/s, x and z): the swell runs with it and grows with it.
uniform vec2 wind = vec2(3.0, 1.0);
// Weather on the sea, 0 (calm) to 1 (a storm): rougher, darker, more foam.
uniform float rough_sea = 0.0;
uniform sampler2D terrain_heights : filter_linear, repeat_disable;
uniform vec2 terrain_origin = vec2(-256.0);
uniform float terrain_size = 512.0;
uniform float sea_floor = -18.0;
// Tiling detail: a normal map of small ripples and a greyscale foam
// pattern (WI-62, or the placeholders Water makes).
uniform sampler2D ripples : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D foam_pattern : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float ripple_tile = 11.0;
uniform float foam_tile = 7.0;
// A cold snap freezes the shallows, 0 (open water) to 1 (hard frost).
uniform float ice = 0.0;
uniform vec4 ice_color : source_color = vec4(0.79, 0.86, 0.90, 1.0);

varying vec3 world_pos;
varying float crest;

float ground_height(vec2 xz) {
	vec2 uv = (xz - terrain_origin) / terrain_size;
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
		return sea_floor;
	}
	return texture(terrain_heights, uv).r;
}

// One travelling wave along dir: its height, and its slope added to d.
float wave(vec2 p, vec2 dir, float length_m, float amp, float speed, float t, inout vec2 d) {
	float k = 6.2832 / length_m;
	float phase = dot(p, dir) * k - t * speed * k;
	d += dir * k * amp * cos(phase);
	return amp * sin(phase);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float strength = clamp(length(wind) / 9.0, 0.15, 1.6) + rough_sea * 0.6;
	vec2 dir = length(wind) > 0.01 ? normalize(wind) : vec2(1.0, 0.0);
	vec2 side = vec2(-dir.y, dir.x);
	// Swells die down in the shallows so the shoreline stays put.
	float depth = world_pos.y - ground_height(world_pos.xz);
	float damp = mix(0.25, 1.0, smoothstep(0.5, 6.0, depth));
	float amp = wave_height * strength * damp;
	float t = TIME * wave_speed;
	vec2 slope = vec2(0.0);
	float h = wave(world_pos.xz, dir, 38.0, amp, 4.5, t, slope);
	h += wave(world_pos.xz, normalize(dir + side * 0.6), 23.0, amp * 0.6, 3.6, t, slope);
	h += wave(world_pos.xz, normalize(dir - side * 0.8), 14.0, amp * 0.4, 2.9, t, slope);
	h += wave(world_pos.xz, side, 9.0, amp * 0.25, 2.2, t, slope);
	VERTEX.y += h;
	world_pos.y += h;
	crest = h / max(amp * 2.25, 0.001);
	NORMAL = normalize(vec3(-slope.x, 1.0, -slope.y));
}

void fragment() {
	float depth = world_pos.y - ground_height(world_pos.xz);
	vec2 dir = length(wind) > 0.01 ? normalize(wind) : vec2(1.0, 0.0);
	float breeze = clamp(length(wind) / 9.0, 0.1, 1.6);
	// Colour by depth: clear over the sand, then sea-green, then slate.
	vec3 col = mix(shallow_color.rgb, mid_color.rgb, smoothstep(0.5, 5.0, depth));
	col = mix(col, deep_color.rgb, smoothstep(4.0, 16.0, depth));
	col *= mix(1.0, 0.7, rough_sea);
	// Two layers of ripples scrolling across each other with the wind.
	vec2 p = world_pos.xz;
	vec2 drift = dir * TIME * (0.25 + breeze * 0.35) * ripple_speed;
	vec3 n1 = texture(ripples, p / ripple_tile + drift / ripple_tile).rgb;
	vec3 n2 = texture(ripples, mat2(vec2(0.8, -0.6), vec2(0.6, 0.8)) * p / (ripple_tile * 1.9) - drift * 0.6 / ripple_tile).rgb;
	// Foam: surf lapping at the shore in bands that run in and fade, and
	// whitecaps on the crests in a wind.
	float pattern = texture(foam_pattern, p / foam_tile + drift * 0.15 / foam_tile).r;
	float pattern2 = texture(foam_pattern, p / (foam_tile * 2.3) - drift * 0.1 / foam_tile).r;
	float breakup = pattern * 0.65 + pattern2 * 0.35;
	float edge = 1.0 - smoothstep(0.0, 0.55 + sin(TIME * 0.9 * ripple_speed + p.x * 0.05 + p.y * 0.04) * 0.25, depth);
	float lap = 0.0;
	for (int k = 0; k < 2; k++) {
		float band = fract(TIME * 0.11 * mix(1.0, ripple_speed, 0.5) + float(k) * 0.5 + breakup * 0.12);
		float at = (1.0 - band) * (1.8 + rough_sea * 2.0);
		lap = max(lap, (1.0 - smoothstep(0.0, 0.35, abs(depth - at))) * (1.0 - band) * band * 3.5);
	}
	float shore = clamp(max(edge, lap * smoothstep(0.35, 0.6, breakup)), 0.0, 1.0) * smoothstep(-0.2, 0.05, depth);
	float caps = smoothstep(0.55, 0.95, crest + breakup * 0.45) * smoothstep(0.7, 1.4, breeze + rough_sea * 0.8) * smoothstep(3.0, 8.0, depth);
	float foam = clamp(shore * 0.9 + caps * 0.75, 0.0, 1.0);
	col = mix(col, foam_color.rgb, foam);
	// Ice creeps out from the shore as the cold bites, ragged at its edge.
	float ice_edge = 0.6 + 2.4 * ice + (breakup - 0.5) * 0.6;
	float frozen = ice * (1.0 - smoothstep(ice_edge - 0.6, ice_edge, depth));
	col = mix(col, ice_color.rgb, frozen);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = col;
	NORMAL_MAP = mix(normalize(n1 * 2.0 - 1.0) + normalize(n2 * 2.0 - 1.0), vec3(0.0, 0.0, 2.0), max(foam, frozen) * 0.8) * 0.25 + 0.5;
	NORMAL_MAP_DEPTH = mix(0.5, 1.1, clamp(breeze * 0.6 + rough_sea * 0.4, 0.0, 1.0)) * (1.0 - frozen * 0.7);
	ROUGHNESS = clamp(mix(0.04 + rough_sea * 0.06, 0.65, max(foam, frozen * 0.6)), 0.0, 1.0);
	SPECULAR = 0.6;
	ALPHA = clamp(mix(0.42, 1.0, smoothstep(0.0, 6.0, depth)) + foam * 0.6 + fresnel * 0.3 + frozen, 0.0, 1.0);
}
