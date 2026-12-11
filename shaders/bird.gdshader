shader_type spatial;
// A flock's birds, drawn as one multimesh (BirdFlock). Each bird's wings
// beat by bending the mesh up and down with how far a vertex is from the
// body, so one flat mesh flies. Per bird: INSTANCE_CUSTOM.r is its wing
// phase (radians), .g how hard it is flapping (0 gliding or on the ground,
// 1 flat out), .b how far its wings are folded (1 on the ground).
render_mode cull_disabled, diffuse_burley;

uniform vec3 color : source_color = vec3(0.12, 0.10, 0.12);
uniform vec3 wing_tip : source_color = vec3(0.30, 0.27, 0.28);
uniform float beat_rate = 13.0;

varying float tip;

void vertex() {
	float span = abs(VERTEX.x);
	tip = clamp(span / 0.6, 0.0, 1.0);
	float fold = INSTANCE_CUSTOM.b;
	float beat = sin(TIME * beat_rate + INSTANCE_CUSTOM.r) * INSTANCE_CUSTOM.g;
	// Wings fold in towards the body on the ground.
	VERTEX.x *= mix(1.0, 0.25, fold);
	VERTEX.z += span * 0.3 * fold;
	VERTEX.y += span * (beat * 0.75 + 0.12 * (1.0 - fold));
}

void fragment() {
	ALBEDO = mix(color, wing_tip, tip * 0.6);
	ROUGHNESS = 0.9;
}
