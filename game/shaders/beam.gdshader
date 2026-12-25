// A headlight pool on the road: cheap, no real light, and only there after dark.
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, shadows_disabled;

global uniform float road_curve;
global uniform float night;

void vertex() {
	float ahead = clamp((MODEL_MATRIX * vec4(VERTEX, 1.0)).z, -110.0, 0.0);
	VERTEX += (inverse(MODEL_MATRIX) * vec4(road_curve * ahead * ahead, 0.0, 0.0, 0.0)).xyz;
}

void fragment() {
	// UV.y runs from the far end of the pool to the bumper
	float spread = mix(0.5, 0.18, UV.y);
	float side = 1.0 - smoothstep(spread * 0.4, spread, abs(UV.x - 0.5));
	float along = smoothstep(0.0, 0.5, UV.y) * (1.0 - smoothstep(0.9, 1.0, UV.y));
	ALBEDO = vec3(1.0, 0.92, 0.7);
	ALPHA = 0.45 * night * side * along;
}
