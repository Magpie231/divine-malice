shader_type canvas_item;
// A heatwave's shimmer (environment pass, roadmap 60): the view wavers
// gently, most near the bottom of the screen where the ground is closest,
// and the light warms. Drawn under the interface.
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform float strength = 0.0;
uniform bool has_map = false;
uniform sampler2D haze_map : filter_linear_mipmap, repeat_enable;

void fragment() {
	vec2 uv = SCREEN_UV;
	float low = smoothstep(0.15, 1.0, uv.y);
	vec2 wobble;
	if (has_map) {
		vec2 n = texture(haze_map, uv * vec2(3.0, 2.0) + vec2(0.0, -TIME * 0.12)).rg - 0.5;
		wobble = n;
	} else {
		wobble = vec2(sin(uv.y * 90.0 - TIME * 3.1 + sin(uv.x * 23.0) * 2.0), cos(uv.y * 70.0 - TIME * 2.3 + uv.x * 17.0)) * 0.5;
	}
	vec2 offset = wobble * 0.0022 * strength * low;
	vec3 c = textureLod(screen, uv + offset, 0.0).rgb;
	c = mix(c, c * vec3(1.06, 1.0, 0.9) + vec3(0.03, 0.015, 0.0), strength * 0.6);
	COLOR = vec4(c, 1.0);
}
