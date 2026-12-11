shader_type spatial;
// A curtain of rain hanging under a rain or storm cloud (environment pass,
// roadmap 60): faint grey streaks falling down an open cylinder, thick in
// the middle and fraying at the edge, so a shower reads from across the
// island. Snow falls slower and whiter. The streak pattern is the artist's
// (WI-71, assets/textures/fx/rain_streaks.png) or drawn here.
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled;

global uniform vec4 sun_light;
global uniform vec4 sky_light;

uniform vec4 tint : source_color = vec4(0.62, 0.66, 0.72, 0.22);
uniform float fall_speed = 1.6;
// Thinned with the cloud when the camera is close or the cloud is fading.
uniform float fade = 1.0;
uniform bool has_streaks = false;
uniform sampler2D streaks : source_color, filter_linear_mipmap, repeat_enable;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float streak(vec2 uv) {
	// Columns of thin, broken lines.
	vec2 cell = vec2(floor(uv.x * 90.0), 0.0);
	float off = hash(cell);
	float y = fract(uv.y * 3.0 + off * 7.0);
	float line = smoothstep(0.35, 0.0, abs(fract(uv.x * 90.0) - 0.5)) * smoothstep(0.0, 0.2, y) * smoothstep(1.0, 0.55, y);
	return line * (0.5 + 0.5 * hash(cell + 3.0));
}

void fragment() {
	vec2 uv = vec2(UV.x, UV.y - TIME * fall_speed * 0.35);
	float a = has_streaks ? texture(streaks, uv * vec2(4.0, 1.0)).r : streak(uv) * 0.8 + streak(uv * vec2(1.3, 0.7) + 0.37) * 0.5;
	// Thin at the top, where it leaves the cloud, and where it meets the ground.
	float along = smoothstep(0.0, 0.18, UV.y) * smoothstep(1.0, 0.82, UV.y);
	// Fades where the curtain turns edge-on, so it reads as a volume.
	float facing = abs(dot(NORMAL, VIEW));
	float body = smoothstep(0.05, 0.6, facing);
	ALBEDO = tint.rgb * (sky_light.rgb * 0.8 + sun_light.rgb * 0.35);
	ALPHA = tint.a * fade * clamp(0.25 + a, 0.0, 1.0) * along * body;
}
