shader_type spatial;
render_mode cull_disabled;
varying vec3 local;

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
}
