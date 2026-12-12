// The placement ghost's first pass (roadmap 67): draws nothing, but writes
// the ghost's depth, so the see-through pass after it (placement_ghost.gdshader,
// its next pass, drawn at a higher priority) shows only the nearest surface.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_disabled, shadows_disabled, fog_disabled;

uniform bool use_cut = false;
uniform sampler2D cut : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 uv_scale = vec3(1.0);
uniform vec3 uv_offset = vec3(0.0);

void vertex() {
	UV = UV * uv_scale.xy + uv_offset.xy;
}

void fragment() {
	if (use_cut && texture(cut, UV).a < 0.5) {
		discard;
	}
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
}
