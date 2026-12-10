shader_type spatial;
// Sea surface. Reads the terrain heightmap to know how deep the water is,
// so the shallows show the sand and the shoreline gets foam. Kept simple so
// it runs on both the Forward+ and Compatibility renderers.
render_mode blend_mix, cull_back, depth_draw_opaque, specular_schlick_ggx;

uniform vec4 shallow_color : source_color = vec4(0.18, 0.48, 0.50, 1.0);
uniform vec4 deep_color : source_color = vec4(0.05, 0.13, 0.22, 1.0);
uniform vec4 foam_color : source_color = vec4(0.93, 0.96, 0.95, 1.0);
uniform float wave_height = 0.22;
uniform float wave_speed = 0.7;
uniform sampler2D terrain_heights : filter_linear, repeat_disable;
uniform vec2 terrain_origin = vec2(-256.0);
uniform float terrain_size = 512.0;
uniform float sea_floor = -18.0;
// A cold snap freezes the shallows, 0 (open water) to 1 (hard frost).
uniform float ice = 0.0;
uniform vec4 ice_color : source_color = vec4(0.79, 0.86, 0.90, 1.0);

varying vec3 world_pos;

float ground_height(vec2 xz) {
	vec2 uv = (xz - terrain_origin) / terrain_size;
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
		return sea_floor;
	}
	return texture(terrain_heights, uv).r;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * wave_speed;
	float w = sin(world_pos.x * 0.07 + t) * cos(world_pos.z * 0.06 + t * 0.8)
		+ 0.5 * sin((world_pos.x + world_pos.z) * 0.15 - t * 1.3);
	VERTEX.y += w * wave_height;
	world_pos.y += w * wave_height;
}

void fragment() {
	float depth = world_pos.y - ground_height(world_pos.xz);
	float deep = smoothstep(0.0, 10.0, depth);
	vec3 col = mix(shallow_color.rgb, deep_color.rgb, deep);
	float ripple = sin(world_pos.x * 0.9 + TIME * 1.7) * sin(world_pos.z * 0.8 - TIME * 1.3);
	float foam = 1.0 - smoothstep(0.0, 0.9 + ripple * 0.25, depth);
	col = mix(col, foam_color.rgb, foam * 0.85);
	// Ice creeps out from the shore as the cold bites, ragged at its edge.
	float edge = 0.6 + 2.4 * ice + ripple * 0.3;
	float frozen = ice * (1.0 - smoothstep(edge - 0.6, edge, depth));
	col = mix(col, ice_color.rgb, frozen);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = col;
	ROUGHNESS = mix(0.06, 0.45, frozen);
	SPECULAR = 0.55;
	ALPHA = clamp(mix(0.45, 1.0, deep) + foam * 0.5 + fresnel * 0.3 + frozen, 0.0, 1.0);
}
