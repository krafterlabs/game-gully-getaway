// PBR surface that also bends the world sideways with distance, so the road curves.
// Gameplay stays on a straight line; only the drawing is bent.
shader_type spatial;
// leaves, fronds and the pothole are single sheets, seen from either side
render_mode cull_disabled;

global uniform float road_curve;
// metres driven, so marks on the road stay where they are
global uniform float road_travel;
global uniform vec4 rim_light : source_color;
// 1 on the asphalt: repair patches, cracks, dust and tar of different ages
uniform float wear = 0.0;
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
varying vec2 road;
varying float above;

// random texels from tools/make_media.py: a read is far cheaper on a phone than hashing
global uniform sampler2D noise_tex : filter_linear, repeat_enable;

float hash(vec2 cell) {
	return textureLod(noise_tex, (cell + 0.5) / 256.0, 0.0).r;
}

// smooth value noise in one read: the filter does the four-corner mix
float noise(vec2 p) {
	vec2 f = fract(p);
	return hash(floor(p) + f * f * (3.0 - 2.0 * f));
}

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
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	road = vec2(world.x, world.z - road_travel);
	above = world.y;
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
	if (wear > 0.0) {
		// each long stretch was laid by a different contractor
		float age = noise(vec2(road.y / 45.0, 3.0));
		ALBEDO *= mix(vec3(0.82, 0.84, 0.9), vec3(1.25, 1.12, 0.98), age);
		// repair patches: ragged rectangles of newer black tar or pale concrete
		vec2 cell = floor(road / vec2(2.3, 5.5));
		vec2 in_cell = fract(road / vec2(2.3, 5.5)) + (noise(road * 2.0) - 0.5) * 0.12;
		float kind = hash(cell);
		vec2 half_size = vec2(0.16 + 0.26 * hash(cell + 1.0), 0.1 + 0.28 * hash(cell + 2.0));
		vec2 d = abs(in_cell - 0.5) - half_size;
		float patched = step(0.78, kind) * (1.0 - smoothstep(0.0, 0.03, max(d.x, d.y)));
		ALBEDO = mix(ALBEDO, ALBEDO * (kind > 0.9 ? 1.6 : 0.5), patched);
		ROUGHNESS = mix(ROUGHNESS, kind > 0.9 ? 1.0 : 0.6, patched);
		// cracks follow the ridges of a noise field, only in worn places
		float ridge = abs(noise(road * vec2(1.4, 0.7) + (noise(road * 7.0) - 0.5) * 0.35) - 0.5);
		ALBEDO *= 1.0 - (1.0 - smoothstep(0.0, 0.006, ridge)) * step(0.62, noise(road / 7.0)) * step(0.35, noise(road * 3.0)) * 0.45;
		// dust drifts in from the kerbs and lies in blotches
		float edge = smoothstep(1.8, 3.6, abs(road.x) + noise(road * 0.8) * 1.2);
		float blown = smoothstep(0.55, 0.85, noise(road / vec2(2.5, 9.0)));
		float dust = clamp(edge * 0.85 + blown * 0.45, 0.0, 1.0) * (0.35 + 0.65 * noise(road * 5.0));
		ALBEDO = mix(ALBEDO, vec3(0.36, 0.27, 0.17), dust * 0.6 * wear);
		ROUGHNESS = mix(ROUGHNESS, 1.0, dust);
	}
	if (baked) {
		// less light reaches the foot of a wall or the sill of a vehicle, and street grime settles there
		ALBEDO *= mix(0.62, 1.0, smoothstep(0.0, 1.4, above));
		// edges seen at a grazing angle pick up the sky
		float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
		EMISSION += rim_light.rgb * rim * 0.22 * (1.0 - ROUGHNESS * 0.6);
	}
	CLEARCOAT = clearcoat;
	CLEARCOAT_ROUGHNESS = 0.15;
	// added, not assigned, or the rim light above is lost
	EMISSION += (baked ? tint.rgb * tint.a * GLOW_RANGE : emission * emission_energy) * lamp_glow;
	// the phone renderer draws no clear coat, so paint mirrors a painted sky and horizon line itself
	if (clearcoat > 0.0) {
		vec3 bounce = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL);
		float sky = smoothstep(-0.05, 0.6, bounce.y);
		float horizon = 1.0 - smoothstep(0.0, 0.12, abs(bounce.y - 0.12));
		float fresnel = 0.05 + 0.95 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		EMISSION += rim_light.rgb * (sky * 0.6 + horizon * 0.5) * (0.12 + fresnel) * clearcoat * ao * 0.45;
	}
	if (normal_strength > 0.0) {
		NORMAL_MAP = texture(normal_tex, st).rgb;
		NORMAL_MAP_DEPTH = normal_strength;
	}
}
