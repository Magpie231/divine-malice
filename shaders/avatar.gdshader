shader_type spatial;
// The Avatar: the god's own body, built of hoarded souls. Black basalt
// skin split by veins of the god's red that pulse slowly, a cold violet
// rim of souls at its silhouette, and a burning edge where it is still
// coming together or coming apart. Everything above cut_y (world height)
// is gone, eaten raggedly, so the body can burn away from the head down.
// Lit, so it sits in the world's light; it works on the Compatibility
// renderer.
render_mode cull_back;

uniform vec4 skin : source_color = vec4(0.07, 0.06, 0.07, 1.0);
uniform vec4 vein : source_color = vec4(0.95, 0.20, 0.30, 1.0);
uniform vec4 rim_color : source_color = vec4(0.86, 0.80, 1.0, 1.0);
// How hot the veins burn (rises with each stamp, then settles).
uniform float heat = 1.0;
// Everything above this world height is burned away (the dissolve).
uniform float cut_y = 10000.0;
// The size of the veins' pattern, in metres.
uniform float scale = 1.6;
// The art's own albedo (WI-43), darkened under the veins, if it has one.
uniform bool has_skin = false;
uniform sampler2D skin_tex : source_color, filter_linear_mipmap_anisotropic;
// The art's own normal, roughness and ambient-occlusion maps (WI-86), if
// it has them.
uniform bool has_normal = false;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform bool has_roughness = false;
uniform sampler2D roughness_tex : hint_roughness_r, filter_linear_mipmap_anisotropic;
uniform bool has_ao = false;
uniform sampler2D ao_tex : hint_default_white, filter_linear_mipmap;
// A painted vein mask in the art's UVs (white in the cracks, WI-86): the
// veins follow the sculpt's own cracks instead of the shader's pattern.
uniform bool has_veins = false;
uniform sampler2D veins_tex : hint_default_black, filter_linear_mipmap;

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

vec3 hash3(vec3 p) {
	p = vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)));
	return fract(sin(p) * 43758.5453);
}

// Distance to the nearest cell border of a 3D cellular pattern: small
// along the cracks between plates of stone.
float crack(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	float f1 = 8.0;
	float f2 = 8.0;
	for (int z = -1; z <= 1; z++) {
		for (int y = -1; y <= 1; y++) {
			for (int k = -1; k <= 1; k++) {
				vec3 g = vec3(float(k), float(y), float(z));
				vec3 r = g + hash3(i + g) - f;
				float d = dot(r, r);
				if (d < f1) {
					f2 = f1;
					f1 = d;
				} else if (d < f2) {
					f2 = d;
				}
			}
		}
	}
	return sqrt(f2) - sqrt(f1);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Ragged edge of the dissolve: burned away above it, glowing at it.
	float ragged = noise(world_pos * 0.9) * 1.6 + noise(world_pos * 3.1) * 0.5;
	float edge = cut_y - world_pos.y + ragged - 1.0;
	if (edge < 0.0) {
		discard;
	}
	float burning = 1.0 - smoothstep(0.0, 0.6, edge);

	// Veins: the cracks between plates of black stone, wavering a little.
	vec3 q = world_pos / scale + vec3(noise(world_pos * 0.7 + TIME * 0.1) * 0.4);
	float veins = 1.0 - smoothstep(0.03, 0.12, crack(q));
	if (has_veins) {
		veins = texture(veins_tex, UV).r;
	}
	float pulse = 0.7 + 0.3 * sin(TIME * 2.2 - world_pos.y * 0.4);

	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - facing, 3.0);

	ALBEDO = skin.rgb * (0.8 + 0.4 * noise(world_pos * 4.0));
	if (has_skin) {
		ALBEDO = texture(skin_tex, UV).rgb;
	}
	ROUGHNESS = has_roughness ? texture(roughness_tex, UV).r : 0.55;
	if (has_normal) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
	}
	if (has_ao) {
		AO = texture(ao_tex, UV).r;
		AO_LIGHT_AFFECT = 0.6;
	}
	METALLIC = 0.0;
	SPECULAR = 0.6;
	EMISSION = vein.rgb * veins * pulse * heat * 2.4
		+ rim_color.rgb * rim * 0.7
		+ mix(vein.rgb, vec3(1.0, 0.85, 0.6), 0.4) * burning * 3.0;
}
