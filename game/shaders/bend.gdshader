// PBR surface that also bends the world sideways with distance, so the road curves.
// Gameplay stays on a straight line; only the drawing is bent.
shader_type spatial;

global uniform float road_curve;

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float normal_strength = 0.0;
uniform float roughness = 0.8;
uniform float metallic = 0.0;
uniform float clearcoat = 0.0;
uniform vec3 emission : source_color = vec3(0.0);
uniform float emission_energy = 0.0;
uniform vec2 uv_scale = vec2(1.0);
uniform float scroll = 0.0;
uniform bool object_uv = false;

varying vec2 st;

void vertex() {
	if (object_uv) {
		vec3 n = abs(NORMAL);
		st = (n.y > 0.5 ? VERTEX.xz : (n.x > 0.5 ? VERTEX.zy : VERTEX.xy)) * uv_scale;
	} else {
		st = UV * uv_scale + vec2(0.0, scroll);
	}
	float ahead = min((MODEL_MATRIX * vec4(VERTEX, 1.0)).z, 0.0);
	VERTEX += (inverse(MODEL_MATRIX) * vec4(road_curve * ahead * ahead, 0.0, 0.0, 0.0)).xyz;
}

void fragment() {
	ALBEDO = albedo.rgb * texture(albedo_tex, st).rgb;
	ROUGHNESS = roughness * texture(rough_tex, st).r;
	METALLIC = metallic;
	CLEARCOAT = clearcoat;
	CLEARCOAT_ROUGHNESS = 0.15;
	EMISSION = emission * emission_energy;
	if (normal_strength > 0.0) {
		NORMAL_MAP = texture(normal_tex, st).rgb;
		NORMAL_MAP_DEPTH = normal_strength;
	}
}
