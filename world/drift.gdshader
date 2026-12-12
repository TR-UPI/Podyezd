shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// One draw per volume. Use the scene clock so a pause also freezes the wind.
uniform vec3 extent;
uniform vec3 porch;
uniform bool snow = false;
uniform float clock = 0.0;
varying vec4 tint;

void vertex() {
	vec4 seed = INSTANCE_CUSTOM;
	vec3 p = MODEL_MATRIX[3].xyz;
	float rate = mix(0.85, 1.45, seed.y) * (snow ? 1.0 : 0.068);
	float drift = sin(clock * 1.25 + seed.w * 38.0);
	float phase = fract(seed.y + clock * rate / extent.y);
	float x = seed.x + (snow ? clock * 0.44 + drift * 0.28 : drift * 0.12) / extent.x;
	p += (vec3(fract(x), 1.0 - phase, seed.z) - 0.5) * extent;
	float d = distance(p, CAMERA_POSITION_WORLD);
	float alpha = smoothstep(0.42, 1.55, d) * smoothstep(0.0, 0.10, min(phase,1.0-phase));
	float width = mix(0.008, 0.021, seed.w) * (snow ? 1.0 : 0.42);
	width = max(width, d * (snow ? 0.0038 : 0.0028));
	if (snow) {
		float amber = 1.0 - smoothstep(0.6,3.6,distance(p,porch));
		tint = vec4(mix(vec3(0.42,0.59,0.81),vec3(1.0,0.64,0.24),amber),
			alpha * (0.34 + 0.27 * seed.w) * (1.0 - smoothstep(5.0,17.0,d)));
	} else {
		tint = vec4(0.54,0.64,0.73,alpha * (0.14 + 0.08 * drift) * (1.0-smoothstep(2.0,6.0,d)));
	}
	vec4 eye = VIEW_MATRIX * vec4(p,1.0);
	eye.xy += VERTEX.xy * width * vec2(1.0, snow ? 1.45 : 1.0);
	POSITION = PROJECTION_MATRIX * eye;
}
void fragment() {
	ALBEDO = tint.rgb;
	ALPHA = tint.a * (1.0-smoothstep(0.22,0.5,length(UV-0.5)));
}
