shader_type spatial;
// The mark on the ground under the evil hand: where the god is pointing.
// A crooked ring of the god's red, turning, with four glints chasing round
// it, a pulsing ember at the heart and a few twinkles scattered inside.
// [code]active[/code] (0 to 1) brightens and tightens it when the hand is
// over something it can grab, or is holding something and shows where it
// would land. Drawn on a flat square, UV 0 to 1 across it, over everything
// (no depth test) so grass and crops can't hide it. Works on the
// Compatibility renderer.
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 glow : source_color = vec4(0.95, 0.20, 0.30, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.78, 0.55, 1.0);
uniform float active : hint_range(0.0, 1.0) = 0.0;
uniform float strength = 1.8;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	float r = length(c);
	float a = atan(c.y, c.x);
	float t = TIME;
	float pulse = 0.5 + 0.5 * sin(t * (3.0 + active * 3.0));

	// The ring: crooked (wobbling radius), broken into three arcs that turn.
	float ring_r = mix(0.72, 0.6, active) + 0.03 * sin(a * 7.0 + t * 1.3);
	float arcs = smoothstep(-0.2, 0.35, sin(a * 3.0 - t * 1.6));
	float ring = smoothstep(0.09, 0.0, abs(r - ring_r)) * mix(0.35, 1.0, arcs);
	// A faint outer halo.
	float halo = smoothstep(0.35, 0.0, abs(r - ring_r)) * 0.18;

	// Four glints chasing round the ring, each a small four-pointed star.
	float glints = 0.0;
	for (int k = 0; k < 4; k++) {
		float ga = t * 2.2 + float(k) * 1.5708;
		vec2 gp = vec2(cos(ga), sin(ga)) * ring_r;
		vec2 d = c - gp;
		float twinkle = 0.6 + 0.4 * sin(t * 9.0 + float(k) * 2.1);
		float star = 0.012 / (abs(d.x) * abs(d.y) * 60.0 + 0.012);
		glints += (star * smoothstep(0.22, 0.0, length(d)) + smoothstep(0.08, 0.0, length(d))) * twinkle;
	}

	// The ember at the heart.
	float core = smoothstep(0.2 + 0.06 * pulse, 0.0, r) * (0.55 + 0.45 * pulse);

	// Twinkles scattered inside the ring, blinking on and off.
	vec2 cell = floor(c * 6.0);
	vec2 f = fract(c * 6.0) - 0.5;
	float h = hash(cell);
	float blink = smoothstep(0.75, 1.0, sin(t * (2.0 + h * 4.0) + h * 40.0));
	float sparkle = smoothstep(0.12, 0.0, length(f - (vec2(hash(cell + 3.1), hash(cell + 7.7)) - 0.5) * 0.6))
		* blink * step(r, ring_r) * step(0.55, h);

	float body = ring + halo + core * 0.8 + sparkle * 0.7;
	vec3 col = glow.rgb * body + hot.rgb * (glints * 0.9 + core * 0.35 + sparkle * 0.4);
	col *= strength * (1.0 + active * 0.6);
	// Fade out at the square's edge so it can never show a hard border.
	col *= smoothstep(1.0, 0.85, r);
	ALBEDO = col;
}
