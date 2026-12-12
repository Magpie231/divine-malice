// The placement ghost's look (roadmap 67): the finished building drawn as a
// pale, see-through wash with a soft rim, lit only by a fixed sun so its
// form reads, and a faint band of light climbing it. It is the second pass
// of placement_ghost_depth.gdshader, which writes the ghost's depth first so
// only its nearest surface shows (no muddle of walls seen through walls).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 tint : source_color = vec4(0.96, 0.92, 0.84, 1.0);
// How see-through the faces turned to the camera are, and how bright the rim.
uniform float wash = 0.3;
uniform float rim = 0.7;
// How quickly it breathes: faster when it can't go there.
uniform float beat = 2.4;
// Cut-out surfaces (leaf cards, crops, fringes) keep their shape.
uniform bool use_cut = false;
uniform sampler2D cut : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 uv_scale = vec3(1.0);
uniform vec3 uv_offset = vec3(0.0);

varying vec3 world_normal;
varying float rise;

void vertex() {
	UV = UV * uv_scale.xy + uv_offset.xy;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	rise = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y - NODE_POSITION_WORLD.y;
}

void fragment() {
	if (use_cut && texture(cut, UV).a < 0.5) {
		discard;
	}
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float fresnel = pow(1.0 - facing, 2.2);
	vec3 n = normalize(world_normal) * (FRONT_FACING ? 1.0 : -1.0);
	float sun = 0.58 + 0.42 * clamp(dot(n, normalize(vec3(-0.45, 0.8, 0.4))), 0.0, 1.0);
	float breathe = 0.5 + 0.5 * sin(TIME * beat);
	float band = smoothstep(0.82, 1.0, fract(rise * 0.3 - TIME * 0.45)) * 0.4;
	ALBEDO = tint.rgb * (sun + fresnel * 0.55 + band);
	ALPHA = clamp(wash * (0.8 + 0.2 * breathe) + rim * fresnel + band * 0.3, 0.0, 0.9);
}
