shader_type spatial;
// The room fog hides walls at arm's length; the tenant fades out on his own, further away,
// so a lit or pale figure stands out of the black before the corridor around him does.
render_mode cull_disabled, fog_disabled;
varying vec3 local;
// Pale skin barely glows, so the face shows out of total darkness at close range; cloth does not.
uniform float skin_glow = 0.08;
uniform float shock = 0.0;
uniform float fade_begin = 5.0;
uniform float fade_end = 13.0;

float grain(vec3 p) {
	vec3 a = fract(floor(p)*vec3(0.1031,0.1030,0.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x+a.y)*a.z);
}
void vertex() {
	local = VERTEX;
}
void fragment() {
	vec3 cell = floor(local*310.0)/310.0;
	float flecks = grain(cell*309.0);
	float stain = grain(cell*29.0);
	float wear = grain(cell*vec3(79.0,16.0,72.0));
	float shade = 0.46 + 0.36*flecks + 0.23*stain + 0.18*wear;
	float folds = sin(66.0*cell.y+3.4*sin(cell.x*27.0)+3.0*sin(cell.z*22.0));
	bool cloth = max(COLOR.r,COLOR.g)<0.072;
	if (cloth) {
		shade *= 0.75+0.22*folds;
		shade += step(0.95,wear)*flecks*0.52;
	}
	ALBEDO = COLOR.rgb * shade * vec3(0.83,0.9,0.94);
	ROUGHNESS = cloth ? 0.52+0.25*wear : 0.89;
	SPECULAR = cloth ? 0.31 : 0.17;
	float fade = 1.0 - smoothstep(fade_begin, fade_end, length(VERTEX));
	EMISSION = cloth ? vec3(0.0) : ALBEDO * skin_glow * fade;
	// Cold off-axis fill on the face during capture. Keep the sockets dark.
	float side = max(0.0, dot(NORMAL, normalize(vec3(-0.68, -0.53, 0.51))));
	EMISSION += ALBEDO * vec3(0.47, 0.77, 0.92) * shock * (0.2 + side);
	ALBEDO *= fade;
}
