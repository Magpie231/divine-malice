shader_type spatial;
// A shade of the soul host: a harvested soul given a body again for a
// while. Drawn see-through and glowing, brightest at its edges, with slow
// bands of light climbing through it and a flicker, so it reads from the
// high camera as something not quite there. It fades out as it comes apart
// (fade 1 to 0). Unshaded and additive, so it needs no lights and works on
// the Compatibility renderer.
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.86, 0.80, 1.0, 1.0);
// The god's red, showing through the core.
uniform vec4 core : source_color = vec4(0.95, 0.20, 0.30, 1.0);
uniform float strength = 1.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
// A struck shade flares for a moment (1 at the blow, back to 0).
uniform float flare : hint_range(0.0, 1.0) = 0.0;
// Optional noise (WI-36): grey, tiling, scrolled up through the body.
uniform bool has_noise = false;
uniform sampler2D noise : hint_default_white, filter_linear_mipmap, repeat_enable;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - facing, 2.0);
	float bands = 0.5 + 0.5 * sin(world_pos.y * 7.0 - TIME * 3.5 + sin(world_pos.x * 2.3 + TIME * 0.7) * 1.5);
	float flicker = 0.82 + 0.18 * sin(TIME * 11.0 + world_pos.x * 5.0 + world_pos.z * 3.0);
	float grain = 1.0;
	if (has_noise) {
		grain = texture(noise, vec2(world_pos.x * 0.35 + world_pos.z * 0.2, world_pos.y * 0.35 - TIME * 0.4)).r * 1.4;
	}
	float body = (0.12 + rim * 0.95) * (0.65 + 0.35 * bands) * flicker * grain;
	vec3 color = mix(core.rgb * 0.5, tint.rgb, clamp(rim * 1.6 + 0.35, 0.0, 1.0));
	ALBEDO = color * body * strength * fade + tint.rgb * flare * 0.8;
}
