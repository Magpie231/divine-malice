shader_type spatial;
// The island's grass: thousands of tufts drawn as one multimesh per patch
// (Grass). Each tuft sways with the wind, parts round the god hand when it
// comes low, rimes over in frost and shrinks into the ground with distance
// from the camera, so the edge of the drawn grass is never seen. The
// lighting uses the ground's normal (straight up), so a tuft is lit like
// the earth it stands on and the field reads as one surface from the sky.
//
// Per tuft (multimesh): COLOR tints it (the ground's own colour, varied),
// INSTANCE_CUSTOM.r is its sway phase (0 to 1), .g its height in metres.
// The tuft mesh's UV.y runs from 1 at the base to 0 at the tips (WI-51).
render_mode world_vertex_coords, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec3 base_color : source_color = vec3(0.17, 0.19, 0.08);
uniform vec3 tip_color : source_color = vec3(0.47, 0.47, 0.24);
// Wind in m/s (x, z); the sway grows with it.
uniform vec2 wind = vec2(2.0, 0.0);
uniform float sway = 1.0;
// The god hand: xyz its palm, w how strongly it presses (0 when high up).
uniform vec4 hand = vec4(0.0, -1000.0, 0.0, 0.0);
uniform float hand_radius = 6.0;
uniform float frost = 0.0;
// The season's tint (roadmap 64): rgb, and how much.
uniform vec4 season = vec4(1.0, 1.0, 1.0, 0.0);
uniform vec3 frost_color : source_color = vec3(0.86, 0.89, 0.92);
// Tufts shrink away, and take on the ground's colour, between these
// distances from the middle of the drawn grass (metres, flat).
uniform vec2 centre = vec2(0.0);
uniform float fade_near = 60.0;
uniform float fade_far = 90.0;
// The artist's blade texture (WI-51), if any: alpha cuts the blades.
uniform sampler2D blades : source_color, filter_linear_mipmap, repeat_disable;
uniform bool has_blades = false;
// Drawn as wildflowers (roadmap 53): stalks in the grass colours, the heads
// (UV.y near 0) in the instance's colour.
uniform bool flowers = false;
// Drawn as undergrowth (roadmap 60): lit by its own rounded shape rather
// than the ground's, so a bush reads as a bush.
uniform bool keep_normals = false;

varying float tipness;
varying vec3 tint;
uniform float draw_time = 0.0;

varying float faded;
varying float coverage;

void vertex() {
	tipness = clamp(1.0 - UV.y, 0.0, 1.0);
	tint = COLOR.rgb;
	float height = max(INSTANCE_CUSTOM.g, 0.05);
	float bend = tipness * tipness;
	// Shrink into the ground towards the edge of the drawn grass, ragged so
	// the edge is no circle.
	float radial_distance = length(VERTEX.xz - centre);
	float offset = (0.5 + 0.5 * sin(VERTEX.x * 0.21) * sin(VERTEX.z * 0.17)) * (fade_far - fade_near) * 0.25;
	float keep = 1.0 - smoothstep(fade_near - offset, fade_far, radial_distance);
	float born = INSTANCE_CUSTOM.b * 16.0 + INSTANCE_CUSTOM.a;
	float arrival = (flowers || keep_normals) ? 1.0 : smoothstep(0.0, 0.55, draw_time - born);
	coverage = keep * arrival;
	faded = 1.0 - keep;
	VERTEX.y -= tipness * height * (1.0 - keep);
	// Sway: a slow lean with the wind and a quicker flutter, in waves that
	// roll across the field.
	float phase = INSTANCE_CUSTOM.r * 6.2832;
	float strength = clamp(length(wind) / 10.0, 0.08, 1.6) * sway;
	vec2 dir = length(wind) > 0.01 ? normalize(wind) : vec2(1.0, 0.0);
	float wave = sin(TIME * 1.3 + dot(VERTEX.xz, dir) * 0.18 + phase * 0.3) * 0.5 + 0.5;
	float flutter = sin(TIME * 4.7 + phase) * 0.12;
	vec2 lean = dir * (0.15 + wave * 0.85) * strength * 0.45 + vec2(-dir.y, dir.x) * flutter * strength;
	// The hand parts the grass beneath it.
	vec2 away = VERTEX.xz - hand.xz;
	float near = (1.0 - smoothstep(0.0, hand_radius, length(away))) * hand.w;
	lean += (length(away) > 0.01 ? normalize(away) : vec2(0.0)) * near * 0.9;
	VERTEX.xz += lean * bend * height;
	VERTEX.y -= length(lean) * bend * height * 0.35;
	if (!keep_normals) {
		NORMAL = vec3(0.0, 1.0, 0.0);
	}
}

void fragment() {
	// Screen-door coverage keeps depth writes and alpha-cut blades on Compatibility.
	float threshold = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
	if (coverage <= threshold) {
		discard;
	}
	vec3 colour = mix(base_color, tip_color, tipness) * (flowers ? vec3(1.0) : tint * 2.0);
	if (flowers && tipness > 0.95) {
		colour = tint;
	}
	// The base sits in its own shadow, a little.
	colour *= mix(0.78, 1.0, smoothstep(0.0, 0.6, tipness));
	// Far out it settles into the ground's own colour.
	colour = mix(colour, mix(base_color, tip_color, 0.45) * (flowers ? vec3(1.0) : tint * 2.0), faded);
	if (has_blades) {
		vec4 t = texture(blades, UV);
		// Thin blades fade out of the smaller mipmaps and the alpha test
		// would eat them, leaving only the dark clump at the base; raise the
		// alpha with the mip level so they hold their coverage far off.
		vec2 texel = UV * vec2(textureSize(blades, 0));
		vec2 dx = dFdx(texel);
		vec2 dy = dFdy(texel);
		float lod = max(0.5 * log2(max(dot(dx, dx), dot(dy, dy))), 0.0);
		if (t.a * (1.0 + lod * 0.3) < 0.5) {
			discard;
		}
		colour *= t.rgb * 1.6;
	}
	if (!flowers || UV.y > 0.05) {
		float lum = dot(colour, vec3(0.3, 0.55, 0.15));
		colour = mix(colour, lum * season.rgb * 1.15, season.a);
	}
	colour = mix(colour, frost_color, frost * smoothstep(0.2, 0.9, tipness) * 0.75);
	ALBEDO = colour;
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
	BACKLIGHT = vec3(0.18, 0.2, 0.06) * tipness;
}
