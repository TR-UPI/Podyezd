shader_type spatial;
render_mode cull_disabled;

uniform sampler2D veneer : source_color, filter_nearest_mipmap, repeat_enable;
uniform bool cabinet = false;
uniform bool powered = false;
uniform float glint = 0.0;
varying vec3 local;

float noise_cell(vec3 p) {
	vec3 a = fract(floor(p) * vec3(0.1031,0.1030,0.0973));
	a += dot(a,a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}
void vertex() {
	local = VERTEX;
	// Inside, only the hide spot's own sliding panels may obstruct the camera.
	if (cabinet) {
		vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD,1.0)).xyz;
		if (all(lessThan(abs(eye),vec3(0.55,1.05,0.45)))) {
			VERTEX = vec3(0.0);
		}
	}
}
void fragment() {
	int finish = int(UV.x + 0.5);
	vec3 p = floor(local*520.0)/520.0;
	float grain = noise_cell(p*518.0);
	float wear = noise_cell(p*vec3(139.0,64.0,127.0));
	float dust = noise_cell(p*32.0);
	float shade = 0.65 + grain*0.26 + wear*0.19 + dust*0.17;
	vec3 base = COLOR.rgb;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
	if (finish == 2) {
		float oxide = smoothstep(0.81,1.0,0.47*dust+0.33*wear+0.2*grain);
		base = mix(base, vec3(0.133,0.048,0.019),oxide*0.9);
		METALLIC = 0.41-0.27*oxide;
		ROUGHNESS = 0.38+wear*0.25+oxide*0.29;
		SPECULAR = 0.48;
	} else if (finish == 3) {
		ROUGHNESS = base.g < 0.015 ? 0.44 : 0.15+0.15*wear;
		SPECULAR = 0.59;
		float rim = pow(1.0-abs(dot(VIEW,NORMAL)),3.0);
		base += vec3(0.05,0.12,0.085)*rim;
	} else if (finish == 7) {
		vec3 streaks = texture(veneer, local.xy*vec2(1.64,0.78)).rgb;
		base *= 0.43 + 3.4*streaks.r;
		ROUGHNESS = 0.51 + wear*0.2;
	} else if (finish == 6 && !powered) {
		base *= 0.039;
	}
	ALBEDO = base*shade;
	EMISSION = ALBEDO * (finish == 6 && powered ? 1.5 : glint);
}
