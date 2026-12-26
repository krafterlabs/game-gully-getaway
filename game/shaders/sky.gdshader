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

// tools/make_media.py: red and blue are random texels, green is four octaves of cloud noise
global uniform sampler2D noise_tex : filter_linear, repeat_enable;

float fbm(vec2 p) {
	return textureLod(noise_tex, p / 32.0, 0.0).g;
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
	float cover = 0.0;
	// the reflection pass needs only the colours, not the clouds
	if (!AT_CUBEMAP_PASS && EYEDIR.y > 0.0) {
		vec2 sunward = normalize(vec2(orb.x, orb.z)) * 0.09;
		float fade = smoothstep(0.02, 0.16, EYEDIR.y);
		// high streaks first, then heaped cloud in front of them
		float streak = fbm(ground * vec2(0.7, 2.6) + vec2(TIME * 0.004, 5.0));
		colour = mix(colour, mix(horizon, vec3(1.0), 0.5 * (1.0 - night)), smoothstep(0.5, 0.85, streak) * 0.45 * fade * (1.0 - night * 0.7));
		// three slices stacked upwards give the heaps a height: dark flat bases, lit rounded tops
		for (int slice = 0; slice < 3; slice++) {
			float up_in = float(slice) / 2.0;
			vec2 drift = ground * (1.1 - 0.14 * up_in) + vec2(TIME * 0.01, 0.0);
			float puff = fbm(drift);
			float edge = 1.0 - cloud + up_in * 0.09;
			float thick = smoothstep(edge, edge + 0.16, puff) * fade;
			// thinner toward the sun means lit
			float lit_side = clamp((puff - fbm(drift + sunward)) * 5.0 + 0.3 + up_in * 0.5, 0.0, 1.0);
			vec3 shade = mix(horizon, top, 0.35) * mix(0.9, 0.7, night);
			vec3 bright = mix(vec3(1.14, 1.11, 1.06), glow * 1.25, 0.35) * mix(1.0, 0.4, night);
			vec3 body = mix(shade, bright, lit_side);
			// the silver lining round a sun behind cloud
			body += glow * pow(facing, 10.0) * (1.0 - smoothstep(0.0, 0.5, thick)) * 0.8;
			colour = mix(colour, body, thick * 0.85);
			cover = max(cover, thick);
		}
	}

	if (night > 0.01) {
		vec2 cell = floor(ground * 90.0);
		vec2 seed = textureLod(noise_tex, (cell + 0.5) / 256.0, 0.0).rb;
		float star = step(0.992, seed.x) * (0.5 + 0.5 * sin(TIME * 2.0 + seed.y * 30.0));
		colour += vec3(star) * night * (1.0 - cover) * smoothstep(0.05, 0.25, EYEDIR.y);
	}
	COLOR = colour * brightness;
}
