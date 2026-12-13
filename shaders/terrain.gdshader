shader_type spatial;
// The island's ground: six tiling texture sets (WI-04) blended by height,
// slope, a large-scale variation pattern and worn earth around buildings.
// Layers, in the arrays: 0 sea bed, 1 sand, 2 soil, 3 grass, 4 lush grass,
// 5 rock, and 6 dry grass when it exists. Vertex colour alpha carries the
// wear. Mapping is planar (x, z).
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2DArray albedo_layers : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray normal_layers : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray roughness_layers : filter_linear_mipmap_anisotropic, repeat_enable;
// Optional ambient-occlusion sets (`<layer>_ao.png`), used only when every layer has one.
uniform sampler2DArray ao_layers : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool has_ao = false;
// The dry grass set (WI-74) as a seventh layer in the arrays: the dry
// seasons blend it over the grass instead of only tinting it.
uniform bool has_dry = false;
uniform sampler2D variation : filter_linear, repeat_enable;
// Metres one texture tile covers, and the scale of the variation pattern.
uniform float tile_size = 7.0;
uniform float variation_scale = 0.008;
uniform float normal_depth = 0.7;
// A storm-lit grade over the textures, as in the style frames.
uniform vec3 grade = vec3(0.86, 0.84, 0.80);
// Cloud shadows, soft and graded as in the style frames: one disc per cloud
// (x, z, radius, darkness), cast from cloud_altitude along the sun.
// sun_slope is the sun direction's (x, z) divided by its height.
const int MAX_CLOUD_SHADOWS = 16;
uniform vec4 cloud_shadows[MAX_CLOUD_SHADOWS];
uniform int cloud_count = 0;
uniform float cloud_altitude = 38.0;
uniform vec2 sun_slope = vec2(0.0);
// A cold snap's frost on open, level ground, 0 (none) to 1 (hard frost).
uniform float frost = 0.0;
// The season's tint over the grass (roadmap 64): rgb, and how much.
uniform vec4 season = vec4(1.0, 1.0, 1.0, 0.0);
uniform vec3 frost_color = vec3(0.86, 0.89, 0.92);
// Corruption (UV.x per vertex): mauve ash at its edge, purple-black scorch where it is thick.
uniform vec3 corrupt_ash = vec3(0.55, 0.44, 0.53);
uniform vec3 corrupt_scorch = vec3(0.16, 0.10, 0.18);
// Cooled lava (UV.y per vertex): black basalt, ropy and a little glassy.
uniform vec3 basalt_color = vec3(0.11, 0.10, 0.11);
// The mood of each village, as (x, z, radius, mood) round its store: hope
// (mood above 0) warms the land towards the good god's gold, despair (below
// 0) drains its colour to grey.
const int MAX_MOODS = 8;
uniform vec4 moods[MAX_MOODS];
uniform int mood_count = 0;
uniform vec3 hope_warm = vec3(1.22, 1.06, 0.72);
uniform vec3 despair_grey = vec3(0.88, 0.88, 0.93);
// Each village's fear, matching moods: the land round a frightened village
// darkens and loses its colour, as if a shadow stood over it.
uniform float mood_fear[MAX_MOODS];
uniform vec3 fear_shadow = vec3(0.58, 0.52, 0.66);
// The sea's edge: sand darkened and glossy where the surf reaches, and the
// sun's light rippling over the sea bed in the shallows (caustics).
uniform float wet_reach = 0.7;
uniform float caustic_strength = 0.5;

varying vec3 world_pos;
varying vec3 world_normal;
varying float wear;
varying float corrupt;
varying float basalt;
varying float trod;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	wear = COLOR.a;
	corrupt = UV.x;
	basalt = UV.y;
	trod = UV2.x;
	TANGENT = normalize(vec3(1.0, 0.0, 0.0) - NORMAL * NORMAL.x);
	BINORMAL = normalize(cross(TANGENT, NORMAL));
}

// Moves the weights a share t of the way towards layer k.
void towards(inout float w[6], int k, float t) {
	for (int i = 0; i < 6; i++) {
		w[i] *= 1.0 - t;
	}
	w[k] += t;
}

void fragment() {
	float y = world_pos.y;
	float up = world_normal.y;
	float v = texture(variation, world_pos.xz * variation_scale).r;
	float w[6] = float[6](1.0, 0.0, 0.0, 0.0, 0.0, 0.0);
	towards(w, 1, smoothstep(-6.0, -0.5, y));
	float green = smoothstep(1.2, 2.8, y);
	towards(w, 3, green);
	towards(w, 4, green * smoothstep(0.58, 0.78, v) * (1.0 - smoothstep(16.0, 36.0, y)));
	towards(w, 2, green * smoothstep(0.74, 0.9, 1.0 - v) * 0.45);
	towards(w, 2, green * smoothstep(0.05, 0.6, wear));
	towards(w, 5, max(1.0 - smoothstep(0.66, 0.8, up), smoothstep(48.0, 62.0, y)));

	vec2 uv = world_pos.xz / tile_size;
	// A second, larger and turned sample breaks up the tiling.
	vec2 uv_far = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * uv * 0.27;
	vec3 albedo = vec3(0.0);
	vec3 normal_map = vec3(0.0);
	float rough = 0.0;
	float occlusion = 0.0;
	for (int k = 0; k < 6; k++) {
		if (w[k] < 0.004) {
			continue;
		}
		float layer = float(k);
		vec3 near = texture(albedo_layers, vec3(uv, layer)).rgb;
		vec3 far = texture(albedo_layers, vec3(uv_far, layer)).rgb;
		albedo += mix(near, far, 0.4) * w[k];
		normal_map += texture(normal_layers, vec3(uv, layer)).rgb * w[k];
		rough += texture(roughness_layers, vec3(uv, layer)).r * w[k];
		occlusion += (has_ao ? texture(ao_layers, vec3(uv, layer)).r : 1.0) * w[k];
	}
	float lit = 1.0;
	for (int k = 0; k < cloud_count; k++) {
		vec4 c = cloud_shadows[k];
		vec2 centre = c.xy - sun_slope * (cloud_altitude - y);
		// The variation pattern ragged the edge so it isn't a perfect disc.
		float d = length(world_pos.xz - centre) + (v - 0.5) * c.z * 0.5;
		lit *= 1.0 - c.w * smoothstep(c.z * 1.1, c.z * 0.2, d);
	}
	// Overlapping clouds deepen the shade only so far: the shadow takes the
	// sun, not the sky's light, so it never goes to a black pit.
	lit = max(lit, 0.6);
	// The season browns or golds the grass layers (the soil and rock keep
	// their colour), patchy with the variation so it never turns at once.
	float patchy = (w[3] + w[4]) * smoothstep(0.1, 0.6, v + 0.25);
	if (has_dry) {
		// The dry grass itself takes over, then the tint finishes the season.
		float dry = patchy * clamp(season.a * 1.6, 0.0, 1.0);
		if (dry > 0.004) {
			vec3 dry_albedo = mix(texture(albedo_layers, vec3(uv, 6.0)).rgb, texture(albedo_layers, vec3(uv_far, 6.0)).rgb, 0.4);
			albedo = mix(albedo, dry_albedo, dry);
			normal_map = mix(normal_map, texture(normal_layers, vec3(uv, 6.0)).rgb, dry);
			rough = mix(rough, texture(roughness_layers, vec3(uv, 6.0)).r, dry);
			occlusion = mix(occlusion, has_ao ? texture(ao_layers, vec3(uv, 6.0)).r : 1.0, dry);
		}
	}
	float grassy = patchy * season.a * (has_dry ? 0.45 : 1.0);
	float lum = dot(albedo, vec3(0.3, 0.55, 0.15));
	albedo = mix(albedo, lum * season.rgb * 1.15, grassy);
	// Paths: packed, dusty earth, paler and smoother than the yard round
	// them, so a route reads across it from the god's height. Ragged at
	// the edges with the variation.
	float path_edge = texture(variation, world_pos.xz * 0.37).r;
	float on_path = smoothstep(0.35, 0.7, trod + (path_edge - 0.5) * 0.3);
	albedo = mix(albedo, albedo * vec3(1.42, 1.3, 1.12) + vec3(0.035, 0.028, 0.015), on_path * 0.8);
	rough = mix(rough, 0.95, on_path * 0.5);
	// Frost settles on the flat and the open first, patchy with the variation.
	// Fine grain from the near texture keeps it rime, not a blanket of snow.
	float grain = texture(variation, world_pos.xz * 0.11).r;
	float rime = frost * smoothstep(0.6, 0.85, up) * smoothstep(0.3, 1.2, y)
		* smoothstep(0.3, 0.7, v * 0.6 + grain * 0.6 + frost * 0.15) * (1.0 - w[2] * 0.6);
	albedo = mix(albedo, frost_color, rime * 0.7);
	// A village's mood, ragged at the edge like the cloud shadows.
	float mood = 0.0;
	float dread = 0.0;
	for (int k = 0; k < mood_count; k++) {
		vec4 m = moods[k];
		float d = length(world_pos.xz - m.xy) + (v - 0.5) * m.z * 0.3;
		float inside = smoothstep(m.z, m.z * 0.45, d);
		mood += m.w * inside;
		dread += mood_fear[k] * inside;
	}
	mood = clamp(mood, -1.0, 1.0);
	dread = clamp(dread, 0.0, 1.0);
	float grey = dot(albedo, vec3(0.3, 0.59, 0.11));
	albedo = mix(albedo, vec3(grey) * despair_grey, max(-mood, 0.0) * 0.75);
	albedo = mix(albedo, albedo * hope_warm, max(mood, 0.0) * 0.5);
	// Fear: the colour drains out and a cold shade settles, patchy, worst
	// where the variation is low (the hollows).
	float fear_shade = dread * smoothstep(0.0, 0.7, 1.15 - v * 0.6 - grain * 0.3);
	float drained = dot(albedo, vec3(0.3, 0.59, 0.11));
	albedo = mix(albedo, vec3(drained) * fear_shadow, fear_shade * 0.8);
	// Corruption: the grass greys to ash, then chars to purple-black, ragged at the edge.
	// The ground's own light and shade show through, so it stays ground.
	float rot = corrupt + (v - 0.5) * 0.3 + (grain - 0.5) * 0.2;
	float ash = smoothstep(0.08, 0.35, rot);
	float scorch = smoothstep(0.5, 0.85, rot);
	float shade = dot(albedo, vec3(0.3, 0.59, 0.11));
	albedo = mix(albedo, corrupt_ash * (0.45 + 1.6 * shade) * (0.85 + 0.3 * grain), ash * 0.8);
	albedo = mix(albedo, corrupt_scorch * (0.7 + 0.6 * grain), scorch * 0.9);
	// Basalt: cooled lava, ragged at its edge, ropy wrinkles in the grain.
	float rock = smoothstep(0.15, 0.55, basalt + (grain - 0.5) * 0.35 + (v - 0.5) * 0.2);
	float ropes = 0.75 + 0.5 * texture(variation, world_pos.xz * 0.35).r;
	albedo = mix(albedo, basalt_color * ropes, rock * 0.95);
	rough = mix(rough, 0.55, rock);
	// Wet sand where the surf runs up, the line rising and falling with it.
	float swash = sin(TIME * 0.9 + world_pos.x * 0.05 + world_pos.z * 0.04) * 0.25;
	float wet = (1.0 - smoothstep(0.0, wet_reach, y - swash * 0.6 - 0.1)) * (1.0 - rock);
	albedo *= mix(1.0, 0.6, wet);
	rough = mix(rough, 0.22, wet * smoothstep(-0.3, 0.2, y));
	// Caustics: two drifting patterns cross, bright where they meet, fading
	// with depth (and lit by the sun, so gone at night).
	float under = smoothstep(0.1, -0.4, y) * (1.0 - smoothstep(2.0, 9.0, -y));
	if (under > 0.001) {
		vec2 cp = world_pos.xz * 0.42;
		float c1 = texture(variation, cp * 0.21 + vec2(TIME * 0.013, TIME * 0.009)).r;
		float c2 = texture(variation, cp * 0.17 - vec2(TIME * 0.011, -TIME * 0.014) + 0.37).r;
		float web = pow(1.0 - clamp(abs(c1 - c2) * 6.0, 0.0, 1.0), 5.0);
		albedo += vec3(0.85, 0.95, 0.9) * web * caustic_strength * under * lit;
	}
	ALBEDO = albedo * grade * lit;
	NORMAL_MAP = normal_map;
	NORMAL_MAP_DEPTH = normal_depth;
	ROUGHNESS = clamp(rough, 0.35, 1.0);
	if (has_ao) {
		AO = mix(occlusion, 1.0, rock);
		AO_LIGHT_AFFECT = 0.25;
	}
}
