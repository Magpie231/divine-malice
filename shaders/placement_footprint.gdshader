// The ground under the placement ghost (roadmap 67): the footprint's
// outline and a faint fill, draped over the land, with the door side marked
// by a bright threshold and chevrons running out of it. UV runs 0 to 1
// across the footprint; the door is on the V = 1 side (the building's +Z).
// Drawn over the grass (no depth test), like the hand's pointer.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 tint : source_color = vec4(0.96, 0.92, 0.84, 1.0);
// The footprint in metres, so the lines keep their width on any building.
uniform vec2 size = vec2(6.0, 5.0);
uniform float beat = 2.4;

void fragment() {
	vec2 m = UV * size;
	float edge = min(min(m.x, size.x - m.x), min(m.y, size.y - m.y));
	float line = 1.0 - smoothstep(0.1, 0.2, edge);
	// Brighter corner brackets.
	vec2 corner = min(m, size - m);
	float bracket = line * (1.0 - smoothstep(0.9, 1.3, max(corner.x, corner.y)));
	// The door: a threshold on the +Z edge and chevrons stepping out of it.
	float across = abs(m.x - size.x * 0.5);
	float in_from_door = size.y - m.y;
	float threshold = (1.0 - smoothstep(0.75, 0.85, across)) * (1.0 - smoothstep(0.22, 0.34, in_from_door));
	float chevrons = 0.0;
	for (int k = 0; k < 2; k++) {
		float step_in = 0.55 + float(k) * 0.55 - fract(TIME * 0.6) * 0.55;
		float arm = abs(in_from_door - (step_in + across * 0.75));
		float fade = smoothstep(0.0, 0.25, step_in) * (1.0 - smoothstep(1.1, 1.4, step_in));
		chevrons = max(chevrons, (1.0 - smoothstep(0.07, 0.13, arm)) * (1.0 - smoothstep(0.65, 0.75, across)) * fade);
	}
	float breathe = 0.5 + 0.5 * sin(TIME * beat);
	float alpha = 0.1 + line * (0.55 + 0.15 * breathe) + bracket * 0.3 + threshold * 0.85 + chevrons * 0.75;
	ALBEDO = tint.rgb * (1.0 + 0.4 * (threshold + chevrons));
	ALPHA = clamp(alpha, 0.0, 0.95);
}
