shader_type spatial;
render_mode cull_disabled;
// A damaged building's surface. Structure swaps a building's materials for
// this shader the first time it is hurt, copying the albedo, normal map,
// roughness and emission of the artist's material, then adds the damage:
//  - holes: spheres in world space (xyz centre, w radius) where something
//    smashed through; the surface inside is gone, the rim is broken and dark,
//    and the inside of the walls shows through.
//  - char: walls blackened by fire, spreading in patches.
//  - burn: the building burned away, the top first, with glowing edges
//    while it is still alight.
//  - corruption: a purple-black stain creeping up the walls from the
//    ground, mauve at its edge (the corrupted ground under it).
// Must compile on the Compatibility renderer.

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool use_albedo_tex = false;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool use_normal_tex = false;
uniform float normal_scale = 1.0;
uniform sampler2D roughness_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool use_roughness_tex = false;
uniform int roughness_channel = 1;
uniform sampler2D ao_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool use_ao_tex = false;
uniform int ao_channel = 0;
uniform float ao_light_affect = 0.0;
uniform float roughness = 1.0;
uniform float metallic = 0.0;
uniform vec3 emission : source_color = vec3(0.0);
uniform float emission_energy = 0.0;
uniform vec3 uv_scale = vec3(1.0);
uniform vec3 uv_offset = vec3(0.0);

uniform vec4 holes[8];
uniform int hole_count = 0;
uniform float char_amount = 0.0;
uniform float burn = 0.0;
// World height of the building's base, and its height.
uniform vec2 span = vec2(0.0, 5.0);
// 1 while it is burning: the burned edges glow.
uniform float embers = 0.0;
// How corrupted the ground under it is, 0 to 1.
uniform float corruption = 0.0;

const vec3 BURNT = vec3(0.090, 0.070, 0.078);
const vec3 INSIDE = vec3(0.045, 0.035, 0.032);
const vec3 EMBER = vec3(1.0, 0.35, 0.06);
const vec3 CORRUPT_SCORCH = vec3(0.16, 0.10, 0.18);
const vec3 CORRUPT_ASH = vec3(0.55, 0.44, 0.53);

varying vec3 world_pos;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i + vec3(0, 0, 0)), hash(i + vec3(1, 0, 0)), f.x),
			mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x),
			mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	UV = UV * uv_scale.xy + uv_offset.xy;
}

void fragment() {
	float rough_n = noise(world_pos * 2.3);
	// Holes: anything inside one is gone; near the edge it is broken and dark.
	float rim = 0.0;
	for (int k = 0; k < 8; k++) {
		if (k >= hole_count) {
			break;
		}
		vec4 h = holes[k];
		float r = h.w * (0.7 + 0.45 * rough_n + 0.3 * noise(world_pos * 8.0));
		float d = distance(world_pos, h.xyz);
		if (d < r) {
			discard;
		}
		rim = max(rim, 1.0 - clamp((d - r) / 0.35, 0.0, 1.0));
	}
	// Burning away: the top goes first, in ragged patches.
	float height01 = clamp((world_pos.y - span.x) / max(span.y, 0.1), 0.0, 1.0);
	float patch = noise(world_pos * 0.9 + vec3(3.1, 0.0, 7.7)) * 0.65 + noise(world_pos * 3.1) * 0.35;
	float eaten = patch * 0.6 + (1.0 - height01) * 0.55;
	float burn_line = burn * 1.25 - 0.05;
	if (burn > 0.0 && eaten < burn_line) {
		discard;
	}
	// Blackened for a hand's width beyond the burn line, glowing right at it.
	float edge = burn > 0.0 ? 1.0 - clamp((eaten - burn_line) / 0.14, 0.0, 1.0) : 0.0;
	float glow_edge = burn > 0.0 ? 1.0 - clamp((eaten - burn_line) / 0.035, 0.0, 1.0) : 0.0;

	vec4 base = albedo;
	if (use_albedo_tex) {
		base *= texture(albedo_tex, UV);
	}
	vec3 color = base.rgb;
	// Fire blackens the walls in spreading patches, worst near the burn line.
	float charred = clamp((char_amount * 1.4 - noise(world_pos * 0.6)) * 3.0, 0.0, 1.0);
	charred = max(charred, edge);
	color = mix(color, BURNT, charred * 0.92);
	color = mix(color, BURNT, rim * 0.8);
	// Corruption climbs from the footings, in streaks, mauve where it is thin.
	float creep = corruption * 0.95 - height01 - noise(world_pos * vec3(1.8, 0.3, 1.8)) * 0.45 + 0.08;
	float stain = clamp(creep * 4.0, 0.0, 1.0);
	float bloom = clamp((creep + 0.18) * 4.0, 0.0, 1.0) * (1.0 - stain);
	color = mix(color, CORRUPT_ASH * (0.8 + 0.4 * rough_n), bloom * 0.6 * step(0.02, corruption));
	color = mix(color, CORRUPT_SCORCH, stain * 0.88);
	if (!FRONT_FACING) {
		// The inside of the walls, seen through a hole.
		color = INSIDE;
	}
	ALBEDO = color;
	float r_val = roughness;
	if (use_roughness_tex) {
		vec4 rt = texture(roughness_tex, UV);
		r_val *= roughness_channel == 0 ? rt.r : (roughness_channel == 1 ? rt.g : (roughness_channel == 2 ? rt.b : rt.a));
	}
	ROUGHNESS = clamp(mix(r_val, 1.0, charred), 0.0, 1.0);
	METALLIC = metallic;
	if (use_ao_tex) {
		vec4 at = texture(ao_tex, UV);
		AO = ao_channel == 0 ? at.r : (ao_channel == 1 ? at.g : (ao_channel == 2 ? at.b : at.a));
		AO_LIGHT_AFFECT = ao_light_affect;
	}
	if (use_normal_tex && FRONT_FACING) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
		NORMAL_MAP_DEPTH = normal_scale;
	}
	vec3 glow = emission * emission_energy * (1.0 - charred);
	glow += EMBER * embers * glow_edge * (1.1 + 0.5 * sin(TIME * 6.0 + rough_n * 12.0));
	EMISSION = glow;
}
