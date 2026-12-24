// The whole sky in one cheap pass: gradient, sun or moon, stars and drifting cloud.
shader_type sky;

uniform vec3 top : source_color = vec3(0.12, 0.44, 0.84);
uniform vec3 horizon : source_color = vec3(0.75, 0.9, 1.0);
uniform vec3 glow : source_color = vec3(1.0, 0.95, 0.8);
// where the sun or moon hangs, ahead of the road
uniform vec3 orb = vec3(-0.2, 0.26, -1.0);
uniform float night = 0.0;
uniform float cloud = 0.45;
uniform float brightness = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void sky() {
	float up = clamp(EYEDIR.y, 0.0, 1.0);
	vec3 colour = mix(horizon, top, pow(up, 0.55));
	// haze thickens toward the horizon
	colour = mix(colour, horizon * 1.06, pow(1.0 - up, 8.0));

	float facing = max(dot(EYEDIR, normalize(orb)), 0.0);
	float disc = smoothstep(0.99935, 0.99965, facing);
	// the moon is a disc with a bite out of it and a much fainter halo
	float bite = smoothstep(0.99935, 0.99965, max(dot(EYEDIR, normalize(orb + vec3(0.02, 0.012, 0.0))), 0.0));
	disc *= 1.0 - bite * night * 0.85;
	colour += glow * (pow(facing, 40.0) * 0.35 + pow(facing, 600.0) * 0.6) * (1.0 - night * 0.8);
	colour = mix(colour, glow * 1.6, disc);

	vec2 ground = EYEDIR.xz / (EYEDIR.y + 0.16);
	vec2 drift = ground * 1.3 + vec2(TIME * 0.008, 0.0);
	float puff = noise(drift) * 0.6 + noise(drift * 2.3 + 7.0) * 0.28 + noise(drift * 5.1) * 0.12;
	float cover = smoothstep(1.0 - cloud, 1.0 - cloud + 0.25, puff) * smoothstep(0.02, 0.18, EYEDIR.y);
	vec3 lit = mix(horizon * 1.15, vec3(1.0), 0.55 * (1.0 - night)) * mix(1.0, 0.45, night);
	colour = mix(colour, lit + glow * pow(facing, 12.0) * 0.25, cover * 0.85);

	if (night > 0.01) {
		vec2 cell = floor(ground * 90.0);
		float star = step(0.992, hash(cell)) * (0.5 + 0.5 * sin(TIME * 2.0 + hash(cell + 3.0) * 30.0));
		colour += vec3(star) * night * (1.0 - cover) * smoothstep(0.05, 0.25, EYEDIR.y);
	}
	COLOR = colour * brightness;
}
