shader_type spatial;
// Molten lava, for a volcano's flows and the pool in its crater. A black
// crust broken into plates drifts on it, with the melt glowing yellow and
// orange in the cracks between. As it cools the cracks close and darken,
// until it is only black rock with a dull red seam or two.
//
// On a flow, UV.x runs along it in metres, UV.y across it (0 to 1) and
// UV2.x is when that part was laid, in the flow's own seconds: it cools from
// then, over cool_time, compared with now. In the crater ([code]pool[/code]),
// UV is the disc's own square, 0 to 1, and only heat counts.
// Ragged edges come from noise; [code]fade[/code] lets it go at the end.
// Works on the Compatibility renderer.
render_mode blend_mix, cull_disabled, depth_draw_never;

uniform vec4 crust : source_color = vec4(0.07, 0.055, 0.06, 1.0);
uniform vec4 molten : source_color = vec4(1.0, 0.36, 0.07, 1.0);
uniform vec4 white_hot : source_color = vec4(1.0, 0.86, 0.42, 1.0);
uniform float glow_strength = 2.4;
uniform float heat : hint_range(0.0, 1.0) = 1.0;
uniform float now = 0.0;
uniform float cool_time = 60.0;
uniform float speed = 0.6;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform bool pool = false;
// Optional albedo (WI-38): the crust's broken plates, tiling.
uniform bool has_texture = false;
uniform sampler2D crust_texture : source_color, filter_linear_mipmap, repeat_enable;

varying float laid;

void vertex() {
	laid = UV2.x;
}

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

// Distance to the nearest crack between the crust's plates (a Voronoi edge).
float cracks(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = hash2(cell + g);
			o = 0.5 + 0.42 * sin(TIME * 0.35 + 6.2831 * o);
			float d = length(g + o - f);
			if (d < d1) {
				d2 = d1;
				d1 = d;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return d2 - d1;
}

float wobble(float x) {
	return sin(x * 1.7) * 0.45 + sin(x * 4.9 + 1.3) * 0.3 + sin(x * 11.3 + 0.4) * 0.25;
}

void fragment() {
	float across;
	vec2 p;
	float h = heat;
	if (pool) {
		vec2 c = UV * 2.0 - 1.0;
		across = length(c);
		float angle = atan(c.y, c.x);
		float edge = 0.9 + wobble(angle * 3.0) * 0.08;
		if (across > edge) {
			discard;
		}
		across /= edge;
		// The pool churns slowly round.
		p = c * 3.2 + vec2(sin(TIME * 0.2), cos(TIME * 0.17)) * 0.6;
	} else {
		across = abs(UV.y * 2.0 - 1.0);
		float edge = 0.86 + wobble(UV.x * 0.6) * 0.12;
		if (across > edge) {
			discard;
		}
		across /= edge;
		h *= clamp(1.0 - (now - laid) / cool_time, 0.0, 1.0);
		// The crust drifts downhill, slower as it stiffens.
		p = vec2(UV.x * 0.55 - TIME * speed * h, UV.y * 2.2);
	}
	float seam = cracks(p);
	// Hot lava is mostly melt with islands of crust; cool, mostly crust.
	float open_width = mix(0.03, pool ? 0.6 : 0.42, h * h) * (1.0 - across * 0.5);
	float melt = smoothstep(open_width, open_width * 0.25, seam);
	// Edges crust over first.
	melt *= smoothstep(1.0, 0.55, across) * 0.7 + 0.3;
	float core = smoothstep(open_width * 0.5, 0.0, seam) * h;
	vec3 rock = crust.rgb;
	if (has_texture) {
		rock = texture(crust_texture, p * 0.5).rgb;
	}
	vec3 glow_col = mix(molten.rgb, white_hot.rgb, clamp(core * 0.8 + (h - 0.85) * 1.5, 0.0, 0.7));
	float flicker = 0.85 + 0.15 * sin(TIME * 3.1 + p.x * 2.0) * sin(TIME * 2.3 + p.y * 3.0);
	float glow = melt * mix(0.08, 1.0, smoothstep(0.0, 0.6, h)) * flicker;
	ALBEDO = mix(rock, glow_col * 0.4, melt * h);
	ROUGHNESS = mix(0.9, 0.5, melt);
	EMISSION = glow_col * glow * glow_strength * fade;
	ALPHA = fade * smoothstep(1.0, 0.9, across);
}
