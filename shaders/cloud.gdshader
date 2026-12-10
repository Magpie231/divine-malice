shader_type spatial;
// A cloud: see-through vapour tinted by kind, thinning to nothing at its
// silhouette so it reads as a soft cloud rather than a floating stone.
render_mode blend_mix, depth_draw_never, cull_back, diffuse_lambert_wrap, specular_disabled;

uniform vec4 tint : source_color = vec4(0.7, 0.7, 0.7, 0.7);
// How far in from the outline the cloud reaches its full thickness.
uniform float edge_softness = 0.65;

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = tint.rgb;
	ROUGHNESS = 1.0;
	ALPHA = tint.a * smoothstep(0.0, edge_softness, facing);
}
