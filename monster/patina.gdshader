shader_type spatial;
render_mode cull_disabled, fog_disabled;

// Vertex pigments hold the large shadows. Keep the fine texture attached
// to each part, even when the player gets close enough to see the pores.
varying vec3 local;
uniform float shock = 0.0;
uniform float jaw_angle = 0.0;
uniform float fade_begin = 5.0;
uniform float fade_end = 13.0;

float grain(vec3 p) {
	vec3 a = fract(floor(p)*vec3(0.1031,0.1030,0.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x+a.y)*a.z);
}
void vertex() {
	local = VERTEX;
	// Same hinge as the rigid lower teeth, with a soft falloff at the cheeks.
	if (UV.y > 0.001) {
		float a = jaw_angle * UV.y;
		mat2 rot = mat2(vec2(cos(a), sin(a)),vec2(-sin(a),cos(a)));
		vec2 hinge = vec2(0.026,-0.01);
		VERTEX.yz = hinge + rot * (VERTEX.yz - hinge);
		NORMAL.yz = rot * NORMAL.yz;
	}
}
void fragment() {
	vec3 p = floor(local*480.0) / 480.0;
	float grit = grain(p*479.0);
	float patch = grain(p*42.0);
	float streak = grain(p*vec3(132.0,26.0,116.0));
	float shade = 0.69 + 0.34*grit + 0.21*patch + 0.12*streak;
	int surface = int(UV.x+0.5);
	float glow = 0.0;
	ROUGHNESS = 0.81;
	SPECULAR = 0.22;
	if (surface == 0) {
		float crease = sin(87.0*p.y+3.4*sin(p.x*28.0)+3.0*sin(p.z*24.0));
		shade *= 0.79+0.14*crease+0.16*streak;
		shade *= 1.0-0.54*step(patch,0.22)*streak;
		ROUGHNESS = 0.59+0.24*streak;
	} else if (surface == 1) {
		glow = 0.126;
		// Dirty stubble and sunken sockets in skull-local space.
		if (p.z < -0.06 && p.y > -0.08 && p.y < 0.19) {
			float beard = 1.0 - smoothstep(-0.009,0.039,p.y-abs(p.x)*0.38);
			shade *= 1.0 - beard*(0.11+0.47*step(0.65,grit));
			vec2 socket = vec2(abs(p.x)-0.046,p.y-0.104);
			shade *= 0.22+0.78*smoothstep(0.016,0.052,length(socket*vec2(0.84,1.18)));
		}
		shade *= 0.8+0.26*streak;
		shade *= 1.0-0.36*step(0.86,grit);
	} else if (surface == 2 || surface == 3) {
		METALLIC = surface == 2 ? 0.47 : 0.0;
		ROUGHNESS = 0.22+0.18*streak;
		SPECULAR = 0.51;
	} else if (surface == 5) {
		glow = 0.34;
		ROUGHNESS = 0.26;
		SPECULAR = 0.42;
	}
	float fade = 1.0 - smoothstep(fade_begin, fade_end, length(VERTEX));
	ALBEDO = COLOR.rgb * shade * vec3(0.85,0.91,0.95) * fade;
	float side = max(0.0, dot(NORMAL, normalize(vec3(-0.68,-0.53,0.51))));
	// The cold edge fades before the room does. No lights or AI inputs change.
	float near_weight = 1.0 - smoothstep(2.8,6.7,length(VERTEX));
	float rim = pow(1.0 - clamp(abs(dot(NORMAL,VIEW)),0.0,1.0),2.5);
	vec3 edge = vec3(0.004,0.006,0.009)*rim*near_weight;
	if (surface == 0) {
		glow = 0.065*near_weight;
	}
	EMISSION = edge + ALBEDO * (vec3(glow) + vec3(0.47,0.77,0.92)*shock*(0.2+side));
}
