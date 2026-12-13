shader_type sky;
// The sky over the island, day and night. DayNight sets the colours and
// the directions of the sun and moon; this draws the gradient, the sun's
// disc and glow, the moon's pocked disc and, at night, a field of stars.
// Stars and the moon's detail are left out of the lighting (cubemap) pass.

uniform vec3 top_color : source_color = vec3(0.17, 0.18, 0.22);
uniform vec3 horizon_color : source_color = vec3(0.52, 0.45, 0.38);
uniform vec3 ground_color : source_color = vec3(0.10, 0.11, 0.14);
uniform vec3 sun_dir = vec3(0.0, 0.7, 0.7);
uniform vec3 sun_color : source_color = vec3(1.0, 0.9, 0.75);
uniform float sun_strength = 1.0;
uniform vec3 moon_dir = vec3(0.0, -0.7, -0.7);
uniform vec3 moon_color : source_color = vec3(0.85, 0.88, 1.0);
uniform float moon_strength = 0.0;
uniform float stars = 0.0;
uniform bool has_moon_texture = false;
uniform sampler2D moon_texture : source_color, filter_linear_mipmap;
// Half-widths of the discs, as cosines of the angle (bigger than life).
uniform float sun_size = 0.99935;
// The high cloud layer (environment pass, roadmap 60): how much of the sky
// it covers (0 to 1), and the artist's texture for it (WI-71), if any.
uniform float cloud_cover = 0.35;
uniform vec2 cloud_drift = vec2(0.004, 0.002);
uniform bool has_cloud_texture = false;
uniform sampler2D cloud_texture : source_color, filter_linear_mipmap, repeat_enable;
// How much the low sun's haze and glare spread, 0 to 1 (more at dawn and dusk).
uniform float haze = 0.3;
uniform float moon_size = 0.99905;
// The comet (roadmap 73, island events): a pale head and a long tail
// pointing away from the sun, painted (comet.png) or drawn here.
uniform vec3 comet_dir = vec3(1.0, 0.3, 0.0);
uniform vec3 comet_tail = vec3(0.0, 1.0, 0.0);
uniform float comet_strength = 0.0;
uniform bool has_comet_texture = false;
uniform sampler2D comet_texture : source_color, filter_linear_mipmap;

float hash3(vec3 p) {
	p = fract(p * vec3(443.897, 441.423, 437.195));
	p += dot(p, p.yzx + 19.19);
	return fract((p.x + p.y) * p.z);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash3(vec3(i, 1.0));
	float b = hash3(vec3(i + vec2(1.0, 0.0), 1.0));
	float c = hash3(vec3(i + vec2(0.0, 1.0), 1.0));
	float d = hash3(vec3(i + vec2(1.0, 1.0), 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float up = d.y;
	vec3 col;
	if (up >= 0.0) {
		col = mix(horizon_color, top_color, smoothstep(0.0, 0.55, pow(up, 0.7)));
	} else {
		col = mix(horizon_color, ground_color, smoothstep(0.0, 0.25, -up));
	}

	// The sun: a hot disc, a tight glow, a wider glare and, low down, a haze
	// that floods the horizon on its side of the sky.
	vec3 s = normalize(sun_dir);
	float sd = max(dot(d, s), 0.0);
	float disc = smoothstep(sun_size - 0.00012, sun_size + 0.00006, sd);
	float near_horizon = 1.0 - smoothstep(0.0, 0.45, abs(up));
	col += sun_color * sun_strength * (disc * 6.0 + pow(sd, 350.0) * 0.8 + pow(sd, 40.0) * (0.25 + haze * 0.35) + pow(sd, 6.0) * (0.06 + haze * 0.22 * near_horizon));
	col = mix(col, col + sun_color * 0.18 * sun_strength * haze, near_horizon * pow(sd, 2.0));

	// High cloud: streaks of thin cloud on a dome, drifting, lit by the sun
	// (gold and rose at its rising and setting) and grey against the night.
	float cloud_amount = 0.0;
	if (up > 0.0 && cloud_cover > 0.0) {
		vec2 p = d.xz / (up + 0.12) * 0.35 + TIME * cloud_drift;
		float c;
		if (has_cloud_texture) {
			c = texture(cloud_texture, p * 0.5).r;
		} else {
			vec2 q = p * vec2(1.0, 3.2);
			c = noise2(q * 2.0) * 0.5 + noise2(q * 4.3 + 1.7) * 0.3 + noise2(q * 9.1 + 4.2) * 0.2;
		}
		float amount = smoothstep(1.0 - cloud_cover, 1.0 - cloud_cover + 0.35, c) * smoothstep(0.0, 0.12, up) * (1.0 - smoothstep(0.75, 1.0, up) * 0.5);
		vec3 lit = mix(horizon_color * 1.15, sun_color, 0.55 * sun_strength) * (0.7 + 0.6 * pow(sd, 3.0) * sun_strength);
		vec3 dark = top_color * 0.8 + moon_color * moon_strength * 0.12;
		vec3 cloud_col = mix(dark, lit, clamp(sun_strength + 0.1, 0.0, 1.0));
		cloud_amount = amount * 0.75;
		col = mix(col, cloud_col, cloud_amount);
	}

	// The moon: a pale, pocked disc with a faint halo.
	vec3 m = normalize(moon_dir);
	float md = dot(d, m);
	if (moon_strength > 0.0) {
		col += moon_color * moon_strength * pow(max(md, 0.0), 260.0) * 0.18;
		if (md > moon_size - 0.0002) {
			// Coordinates across the disc, -1 to 1.
			vec3 right = normalize(cross(m, vec3(0.0, 1.0, 0.0001)));
			vec3 top = cross(right, m);
			float r = sqrt(max(1.0 - moon_size * moon_size, 1e-6));
			vec2 uv = vec2(dot(d, right), dot(d, top)) / r;
			float edge = 1.0 - smoothstep(0.92, 1.0, length(uv));
			vec3 face;
			if (has_moon_texture) {
				vec4 t = texture(moon_texture, uv * 0.5 + 0.5);
				// Tinted by the moon's colour (a Blood Night turns it red).
				face = t.rgb * moon_color / vec3(0.85, 0.88, 1.0);
				edge *= t.a;
			} else {
				float pocks = noise2(uv * 3.0 + 7.0) * 0.6 + noise2(uv * 9.0 + 3.0) * 0.4;
				face = moon_color * mix(0.6, 1.0, smoothstep(0.35, 0.7, pocks));
			}
			if (!AT_CUBEMAP_PASS) {
				col = mix(col, face * (0.9 + 1.6 * moon_strength), edge * clamp(moon_strength * 2.0, 0.0, 1.0));
			}
		}
	}

	// The comet: across the tail (b) and along it from the head (a), in
	// radians; it reaches about 0.35 rad back from its head.
	if (!AT_CUBEMAP_PASS && comet_strength > 0.0) {
		vec3 c = normalize(comet_dir);
		vec3 t = normalize(comet_tail - c * dot(comet_tail, c));
		vec3 n = cross(c, t);
		if (dot(d, c) > 0.9) {
			float a = dot(d, t);
			float b = dot(d, n);
			vec3 comet_col = vec3(0.80, 0.90, 1.0);
			float glow;
			if (has_comet_texture) {
				vec2 uv = vec2(a / 0.38 + 0.05, b / 0.08 * 0.5 + 0.5);
				vec4 tx = (uv.x > 0.0 && uv.x < 1.0 && uv.y > 0.0 && uv.y < 1.0) ? texture(comet_texture, uv) : vec4(0.0);
				col += tx.rgb * tx.a * comet_strength * 1.6;
			} else {
				float width = 0.0035 + max(a, 0.0) * 0.11;
				float tail = smoothstep(-0.004, 0.012, a) * exp(-max(a, 0.0) / 0.16) * exp(-(b * b) / (width * width));
				float streak = noise2(vec2(a * 60.0 - TIME * 0.05, b / width * 2.0)) * 0.5 + 0.5;
				glow = tail * (0.45 + 0.55 * streak) * 0.9 + pow(max(dot(d, c), 0.0), 60000.0) * 3.5 + pow(max(dot(d, c), 0.0), 4000.0) * 0.5;
				col += comet_col * glow * comet_strength;
			}
		}
	}

	// Stars, once the sky is dark: scattered points that twinkle.
	if (!AT_CUBEMAP_PASS && stars > 0.0 && up > 0.0) {
		vec3 cell = floor(d * 260.0);
		float h = hash3(cell);
		if (h > 0.9955) {
			vec3 centre = (cell + 0.5) / 260.0;
			float near = 1.0 - smoothstep(0.0, 0.0028, length(d - normalize(centre)));
			float twinkle = 0.65 + 0.35 * sin(TIME * (1.5 + h * 40.0) + h * 300.0);
			float bright = (h - 0.9955) / 0.0045;
			col += vec3(0.85, 0.88, 1.0) * near * twinkle * (0.4 + bright * 1.4) * stars * smoothstep(0.0, 0.18, up) * (1.0 - cloud_amount);
		}
	}
	COLOR = col;
}
