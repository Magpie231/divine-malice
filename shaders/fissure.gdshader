shader_type spatial;
// The crack an earthquake tears in the land, drawn on a strip laid over the
// ground along the fault: torn red earth at its lips, falling away into
// black, with the god's red glowing far down along its middle, breathing.
// UV.x runs along the crack in metres, UV.y across it (0 to 1). Ragged
// edges come from noise along its length; [code]fade[/code] closes it up.
// Works on the Compatibility renderer.
render_mode blend_mix, cull_disabled, depth_draw_never;

uniform vec4 lip : source_color = vec4(0.40, 0.19, 0.11, 1.0);
uniform vec4 deep : source_color = vec4(0.03, 0.015, 0.02, 1.0);
uniform vec4 glow : source_color = vec4(0.95, 0.20, 0.30, 1.0);
uniform float glow_strength = 2.4;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
// Optional albedo (WI-37): torn earth and rock, tiling along the crack.
uniform bool has_texture = false;
uniform sampler2D earth : source_color, filter_linear_mipmap, repeat_enable;

float wobble(float x) {
	return sin(x * 2.1) * 0.45 + sin(x * 5.3 + 1.7) * 0.3 + sin(x * 13.1 + 0.4) * 0.25;
}

void fragment() {
	float across = abs(UV.y * 2.0 - 1.0);
	float edge = 0.82 + wobble(UV.x) * 0.14;
	float t = across / edge;
	if (t > 1.0) {
		discard;
	}
	vec3 rim = lip.rgb;
	if (has_texture) {
		rim = texture(earth, vec2(UV.x * 0.5, UV.y)).rgb;
	}
	vec3 col = mix(deep.rgb, rim, smoothstep(0.45, 0.95, t));
	float breath = 0.65 + 0.35 * sin(TIME * 1.3 + UV.x * 0.6) * sin(TIME * 0.7 + UV.x * 0.23);
	float core = smoothstep(0.2, 0.0, t) * breath;
	ALBEDO = col;
	ROUGHNESS = 1.0;
	EMISSION = glow.rgb * core * glow_strength * fade;
	ALPHA = fade * smoothstep(1.0, 0.86, t);
}
