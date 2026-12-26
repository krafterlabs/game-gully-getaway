// The lake beside the hill road: two drifting normal maps, the sky mirrored at a grazing angle and a sun path.
shader_type spatial;
render_mode unshaded;

global uniform float road_curve;
global uniform float road_travel;
global uniform vec4 rim_light : source_color;
global uniform sampler2D noise_tex : filter_linear, repeat_enable;

uniform vec3 deep : source_color = vec3(0.04, 0.16, 0.22);
uniform vec3 sun : source_color = vec3(1.0, 0.7, 0.36);

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float ahead = clamp(at.z, -110.0, 0.0);
	VERTEX.x += road_curve * ahead * ahead;
}

float ripple(vec2 p) {
	return textureLod(noise_tex, p / 32.0, 0.0).g;
}

void fragment() {
	vec2 p = vec2(at.x, at.z - road_travel);
	vec2 a = p * 0.45 + vec2(TIME * 0.35, TIME * 0.2);
	vec2 b = p * 0.9 - vec2(TIME * 0.25, TIME * 0.4);
	vec2 slope = vec2(ripple(a + vec2(0.3, 0.0)) - ripple(a), ripple(a + vec2(0.0, 0.3)) - ripple(a))
		+ vec2(ripple(b + vec2(0.3, 0.0)) - ripple(b), ripple(b + vec2(0.0, 0.3)) - ripple(b));
	vec3 normal = normalize(vec3(-slope.x, 0.55, -slope.y));
	vec3 view = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float fresnel = pow(1.0 - clamp(dot(normal, view), 0.0, 1.0), 3.0);
	vec3 colour = mix(deep, rim_light.rgb, clamp(0.18 + fresnel, 0.0, 1.0));
	vec3 bounce = reflect(-view, normal);
	colour += sun * pow(max(dot(bounce, normalize(vec3(-0.2, 0.12, -1.0))), 0.0), 40.0) * 2.2;
	// mist lies on the far water
	colour = mix(colour, rim_light.rgb * 1.05, smoothstep(30.0, 95.0, -at.z) * 0.75);
	ALBEDO = colour;
}
