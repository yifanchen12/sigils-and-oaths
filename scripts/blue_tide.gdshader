shader_type canvas_item;
render_mode unshaded;

// A second camera on the harbor painting. The water below the quay is
// rendered separately, so the roofs, the horizon and the UI stay still.
uniform bool still = false;
uniform bool wake = false;

float seed(vec2 p) {
	vec3 v = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

float noise2(vec2 p) {
	vec2 k = floor(p);
	vec2 u = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(seed(k), seed(k + vec2(1, 0)), u.x),
		mix(seed(k + vec2(0, 1)), seed(k + vec2(1)), u.x), u.y);
}

vec3 coast(sampler2D harbor, vec2 pos) {
	vec3 paint = texture(harbor, pos).rgb;
	float value = dot(paint, vec3(0.3, 0.55, 0.15));
	vec3 dark = mix(vec3(0.014, 0.031, 0.095), vec3(0.14, 0.22, 0.42), value);
	dark += paint * vec3(0.105, 0.13, 0.15);
	float sky = smoothstep(0.03, 0.26, paint.b - paint.r);
	dark += vec3(0.14, 0.035, 0.10) * sky;
	// Warm windows and their halo, restricted to the built side of the bay.
	float edge = mix(0.235, 0.432, smoothstep(0.385, 0.63, pos.x));
	float city = step(edge, pos.y) * (1.0 - smoothstep(0.68, 0.72, pos.x));
	vec2 grid = pos * vec2(141.0, 56.0);
	float lit = step(0.76, seed(floor(grid))) * city;
	float r = length((fract(grid) - 0.5) * vec2(1.0, 1.25));
	dark += vec3(1.0, 0.62, 0.23) * (1.05 * exp(-130.0*r*r) + 0.41 * exp(-11.0*r*r)) * lit;
	vec2 tower = (pos - vec2(0.694, 0.409)) * vec2(1.78, 1.0);
	dark += vec3(1.0, 0.67, 0.26) * (exp(-length(tower)*47.0) + exp(-length(tower)*190.0));
	return dark;
}

void fragment() {
	float t = still ? 1.9 : TIME * 0.62;
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float zoom = min(0.55, 0.414 * aspect);
	float x = 0.624 + (UV.x - 0.5) * zoom;
	float level = 0.382;
	float z = UV.y - level;
	float scale = zoom * 1.778 / aspect;
	float bank = 0.558 - 0.092 * smoothstep(0.73, 0.785, x);
	vec3 scene;
	if (z < 0.0) {
		scene = coast(TEXTURE, vec2(x, bank + z * scale));
	} else {
		// Expanding ripples with a moving, broken reflection.
		vec2 p = vec2(x * 122.0, log(1.0 + z * 15.0) * 56.0);
		float a = noise2(p * vec2(0.22, 0.58) + vec2(0.63, -1.18) * t);
		float b = noise2(p * vec2(0.65, 1.8) - vec2(0.85, -1.95) * t + a * 2.0);
		float ripple = (a - 0.5) * 0.71 + b - 0.5;
		float wobble = (0.005 + 0.11 * z) * ripple;
		vec2 reflected = vec2(x + wobble, bank - min(0.36, abs(z + 4.5 * wobble) * scale));
		vec3 mirror = coast(TEXTURE, reflected);
		scene = mix(mirror * vec3(0.63, 0.81, 0.91), vec3(0.008, 0.053, 0.13), smoothstep(0.0, 0.54, z) * 0.85);
		scene += vec3(0.075, 0.24, 0.33) * smoothstep(0.28, 0.67, ripple);
		if (wake) {
			// Trails widen towards the camera. Light is carried by the crests.
			float curve = 0.51 + 0.115 * sin(15.2*z - 1.58) + 0.065 * sin(z * 32.0);
			float span = 0.011 + 0.47*z;
			float d = abs((UV.x - curve + wobble * 1.5) / span);
			float ridge = exp(-4.5*d*d) + 0.54*exp(-26.0*(d-0.86)*(d-0.86));
			float trail = ridge * smoothstep(0.008, 0.082, z);
			scene += vec3(0.013, 0.9, 1.22) * trail * (0.28 + 1.3*smoothstep(-0.12, 0.38, ripple));
			scene += vec3(0.57, 0.94, 1.0) * smoothstep(0.54, 0.75, trail * (b + 0.17));
		}
	}
	float edge = smoothstep(0.25, 0.72, length(UV - vec2(0.5, 0.41)));
	COLOR = vec4(scene * (1.0 - edge * 0.49), 1.0);
}
