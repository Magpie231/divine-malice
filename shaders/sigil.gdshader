shader_type spatial;
// The sigil a ring of celebrants burns into the ground round an altar as
// they chant: two rings of the god's red with a band of crooked marks
// between them, spokes out to each kneeling place, and a seven-pointed star
// at the heart. It fades in, brightens and turns faster as the ring's power
// builds ([code]charge[/code]), and blazes when it is spent ([code]flare[/code]).
// Drawn on a flat square, UV 0 to 1 across it. Works on the Compatibility
// renderer.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 glow : source_color = vec4(0.95, 0.20, 0.30, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.62, 0.42, 1.0);
uniform float charge : hint_range(0.0, 1.0) = 0.0;
uniform float flare : hint_range(0.0, 1.0) = 0.0;
// Kneeling places round the ring, for the spokes.
uniform float spokes = 8.0;
// Optional (WI-39): a painted sigil, white on black, replacing the drawn one.
uniform bool has_texture = false;
uniform sampler2D sigil_texture : source_color, filter_linear_mipmap;

float line(float d, float width) {
	return smoothstep(width, width * 0.3, abs(d));
}

float hash(float n) {
	return fract(sin(n * 91.345) * 47453.5453);
}

void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	float r = length(c);
	if (r > 1.0) {
		discard;
	}
	float power = clamp(charge, 0.0, 1.0);
	float spin = TIME * (0.04 + power * 0.25);
	float a = atan(c.y, c.x);
	float mark = 0.0;
	if (has_texture) {
		float cs = cos(spin);
		float sn = sin(spin);
		vec2 turned = mat2(vec2(cs, -sn), vec2(sn, cs)) * c;
		mark = texture(sigil_texture, turned * 0.5 + 0.5).r;
	} else {
		// Two rings.
		mark = max(mark, line(r - 0.92, 0.012));
		mark = max(mark, line(r - 0.80, 0.008));
		mark = max(mark, line(r - 0.46, 0.010));
		// A band of crooked marks between the outer rings, turning.
		float seg = (a + spin) / 6.2831853 * 48.0;
		float id = floor(seg);
		float f = fract(seg);
		float h = hash(id);
		float in_band = step(0.81, r) * step(r, 0.91);
		float stroke = line(f - 0.5 + (r - 0.86) * (h - 0.5) * 8.0, 0.08);
		float bar = step(0.4, h) * line(r - (0.83 + h * 0.06), 0.006) * step(abs(f - 0.5), 0.35);
		mark = max(mark, in_band * max(stroke * step(0.25, h), bar));
		// Spokes out to the kneeling places.
		float sa = (a - spin * 0.5) / 6.2831853 * spokes;
		float spoke = line((fract(sa) - 0.5) * r * 6.2831853 / spokes, 0.01);
		mark = max(mark, spoke * step(0.46, r) * step(r, 0.80) * 0.7);
		// A seven-pointed star at the heart, turning the other way.
		float ss = sin(spin * 1.5);
		float sc = cos(spin * 1.5);
		vec2 pc = vec2(c.x * sc - c.y * ss, c.x * ss + c.y * sc);
		float best = 1.0;
		for (int i = 0; i < 7; i++) {
			float p0 = float(i) * 6.2831853 / 7.0 + 1.5707963;
			float p1 = float(i + 3) * 6.2831853 / 7.0 + 1.5707963;
			vec2 q0 = vec2(cos(p0), sin(p0)) * 0.44;
			vec2 q1 = vec2(cos(p1), sin(p1)) * 0.44;
			vec2 ba = q1 - q0;
			float t = clamp(dot(pc - q0, ba) / dot(ba, ba), 0.0, 1.0);
			best = min(best, length(pc - q0 - ba * t));
		}
		mark = max(mark, line(best, 0.008) * step(r, 0.46));
	}
	// Breathing, and brighter as the power builds.
	float breath = 0.8 + 0.2 * sin(TIME * (1.5 + power * 3.0));
	float strength = (smoothstep(0.0, 0.25, power) * (0.35 + power * 1.4) * breath + flare * 3.0);
	vec3 col = mix(glow.rgb, hot.rgb, clamp(power * power * 0.6 + flare, 0.0, 1.0));
	ALBEDO = col * mark * strength;
	ALPHA = clamp(mark * strength, 0.0, 1.0);
}
