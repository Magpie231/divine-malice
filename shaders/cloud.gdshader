shader_type spatial;
// A cloud (environment pass, roadmap 60): soft vapour lit by the sun from
// above, its belly in shadow, warm at dawn and dusk and dark by night,
// with wisps torn off its edge and a slow churn through it. It thins to
// nothing at its silhouette and near the camera, so it never hides what
// the god is looking at. The light comes from the global uniforms DayNight
// sets (sun_direction, sun_light, sky_light).
render_mode blend_mix, depth_draw_never, cull_back, unshaded, fog_disabled;

global uniform vec3 sun_direction;
global uniform vec4 sun_light;
global uniform vec4 sky_light;

// The kind's colour (rgb) and opacity (a): white-grey, rain grey, storm slate.
uniform vec4 tint : source_color = vec4(0.7, 0.7, 0.7, 0.7);
// How far in from the outline the cloud reaches its full thickness.
uniform float edge_softness = 0.65;
// How ragged the edge is, 0 to 1.
uniform float wisps = 0.6;

varying vec3 blob_normal;
varying vec3 world_pos;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float fbm(vec3 p) {
	return noise(p) * 0.55 + noise(p * 2.1 + 3.1) * 0.3 + noise(p * 4.3 + 7.7) * 0.15;
}

void vertex() {
	// A normal that bulges out from the cloud's middle, so it shades as one
	// soft heap whatever the mesh's own normals say.
	blob_normal = normalize((MODEL_MATRIX * vec4(VERTEX * vec3(1.0, 1.8, 1.0), 0.0)).xyz);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// A slow boil.
	float churn = noise(world_pos * 0.12 + vec3(0.0, TIME * 0.05, 0.0)) - 0.5;
	VERTEX += NORMAL * churn * 0.12;
}

void fragment() {
	vec3 n = normalize(blob_normal);
	vec3 view_n = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float facing = clamp(dot(view_n, VIEW), 0.0, 1.0);
	vec3 s = normalize(sun_direction);
	float day = smoothstep(-0.08, 0.12, s.y);
	// Wrapped light: the sunward side bright, the far side and belly dim.
	float lit = clamp((dot(n, s) + 0.45) / 1.45, 0.0, 1.0);
	float top = smoothstep(-0.6, 0.8, n.y);
	vec3 shade = sky_light.rgb * mix(0.55, 0.95, top);
	vec3 colour = tint.rgb * (shade + sun_light.rgb * lit * 0.85 * day);
	// The silver edge where the sun is behind it.
	colour += sun_light.rgb * pow(1.0 - facing, 3.0) * max(dot(-VIEW, (VIEW_MATRIX * vec4(s, 0.0)).xyz), 0.0) * 0.5 * day;
	float body = smoothstep(0.0, edge_softness, facing);
	float tear = fbm(world_pos * 0.09 + vec3(TIME * 0.02, 0.0, TIME * 0.015));
	float alpha = body * mix(1.0, smoothstep(0.25, 0.75, tear + body * 0.45), wisps);
	ALBEDO = colour;
	ALPHA = tint.a * clamp(alpha, 0.0, 1.0);
}
