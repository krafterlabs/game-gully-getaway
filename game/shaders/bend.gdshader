// PBR surface that also bends the world sideways with distance, so the road curves.
// Gameplay stays on a straight line; only the drawing is bent.
shader_type spatial;
// leaves, fronds and the pothole are single sheets, seen from either side
render_mode cull_disabled;

global uniform float road_curve;
// lamps, windows and lights: faint by day, bright at night
global uniform float lamp_glow;

// vertex alpha 1.0 means this much glow; keep equal to look.gd
const float GLOW_RANGE = 4.0;

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : filter_linear_mipmap, repeat_enable, hint_default_white;
// ambient occlusion path-traced in Blender, one per model (tools/modelkit.py)
uniform sampler2D ao_tex : filter_linear_mipmap, hint_default_white;
uniform float normal_strength = 0.0;
uniform float roughness = 0.8;
uniform float metallic = 0.0;
uniform float clearcoat = 0.0;
uniform vec3 emission : source_color = vec3(0.0);
uniform float emission_energy = 0.0;
uniform vec2 uv_scale = vec2(1.0);
uniform float scroll = 0.0;
uniform bool object_uv = false;
// merged models carry their colour, roughness, metal and glow per vertex (scripts/look.gd)
uniform bool baked = false;

varying vec2 st;
varying vec4 tint;
varying vec2 surface;

void vertex() {
	vec3 linear = mix(pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
	tint = vec4(linear, COLOR.a);
	surface = UV2;
	if (object_uv) {
		vec3 n = abs(NORMAL);
		st = (n.y > 0.5 ? VERTEX.xz : (n.x > 0.5 ? VERTEX.zy : VERTEX.xy)) * uv_scale;
	} else {
		st = UV * uv_scale + vec2(0.0, scroll);
	}
	// roughness and metal arrive per vertex; a metal of 2 marks a leaf, which sways in the breeze
	if (baked && UV2.y > 1.5) {
		vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		VERTEX.xz += vec2(sin(TIME * 1.7 + at.z * 0.6 + at.y * 2.0), cos(TIME * 1.3 + at.x + at.y)) * 0.03;
		surface.y = 0.0;
	}
	float ahead = clamp((MODEL_MATRIX * vec4(VERTEX, 1.0)).z, -110.0, 0.0);
	VERTEX += (inverse(MODEL_MATRIX) * vec4(road_curve * ahead * ahead, 0.0, 0.0, 0.0)).xyz;
}

void fragment() {
	float ao = texture(ao_tex, UV).r;
	ALBEDO = albedo.rgb * texture(albedo_tex, st).rgb * mix(1.0, ao, 0.3);
	AO = ao;
	AO_LIGHT_AFFECT = 0.35;
	ROUGHNESS = roughness * texture(rough_tex, st).r;
	METALLIC = baked ? surface.y : metallic;
	if (baked) {
		ALBEDO = tint.rgb * mix(1.0, ao, 0.3);
		ROUGHNESS = surface.x;
	}
	CLEARCOAT = clearcoat;
	CLEARCOAT_ROUGHNESS = 0.15;
	EMISSION = (baked ? tint.rgb * tint.a * GLOW_RANGE : emission * emission_energy) * lamp_glow;
	if (normal_strength > 0.0) {
		NORMAL_MAP = texture(normal_tex, st).rgb;
		NORMAL_MAP_DEPTH = normal_strength;
	}
}
