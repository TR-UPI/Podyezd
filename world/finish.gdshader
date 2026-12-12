shader_type spatial;

// Box projection keeps a metre of masonry the same size across different CSG boxes.
// Hinged panels use their own space, so the grain follows the door.
uniform sampler2D surface_map : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D soffit : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform int kind = 0;
uniform float span = 2.0;
uniform float rough = 0.92;
varying vec3 pos;
varying vec3 norm;
varying vec3 local;

void vertex() {
	local = VERTEX;
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	norm = mat3(MODEL_MATRIX) * NORMAL;
	if (kind == 6 || kind == 7) {
		pos = VERTEX;
		norm = NORMAL;
	}
}

float rim(vec2 p, vec2 extent) {
	vec2 delta = extent - abs(p);
	return min(delta.x, delta.y);
}

void fragment() {
	vec3 axis = abs(norm);
	bool horizontal = axis.y > 0.71;
	vec2 coord = axis.x > axis.z ? pos.zy : pos.xy;
	if (horizontal) {
		coord = pos.xz;
	}
	vec2 uv = coord / span;
	float h = mod(pos.y + 0.002, 3.0);
	vec3 paint = texture(surface_map, uv).rgb * tint;
	float sheen = rough;
	if (kind == 1 || kind == 2) {
		// Dirt tends to settle at the base and at the ceiling joint.
		float grime = texture(soffit, coord * 0.22).g;
		paint *= 0.78 + 0.48 * grime;
		paint *= 0.52 + 0.48 * smoothstep(0.02, 0.55, min(h, 2.94-h));
		if (kind == 2 && !horizontal) {
			if (h < 0.105 || h > 1.346) { paint *= 0.36; }
			if (abs(h-1.309) < 0.008) { paint *= 1.45; }
			if (h < 0.035) { paint *= 0.52; }
		}
	}
	if (kind == 3 && norm.y < -0.7) {
		paint = texture(soffit, pos.xz / 3.3).rgb;
		if (fract(pos.x/1.99+0.5) < 0.009) { paint *= 0.51; }
		sheen = 0.98;
	}
	if (kind == 4) {
		if (horizontal) {
			float lip = abs(local.z);
			paint *= 0.73 + 0.35 * smoothstep(0.03,0.13,lip);
			if (lip > 0.137) { paint *= 1.35; }
			if (abs(local.x) > 0.838) { paint *= 0.5; }
		} else {
			paint *= 0.4 + 0.4 * smoothstep(-0.065,0.065,local.y);
			if (local.y > 0.059) { paint *= 1.35; }
		}
	}
	if (kind == 5) {
		vec2 panel = vec2(axis.x > axis.z ? local.z : local.x, local.y);
		float dist = rim(panel, vec2(0.495, 0.97));
		float groove = rim(vec2(panel.x, abs(panel.y)-0.45),vec2(0.375,0.34));
		if (dist < 0.0) { paint *= 0.57; }
		if (abs(groove) < 0.018) { paint *= groove > 0.0 ? 1.31 : 0.27; }
		paint *= 0.58 + 0.42 * smoothstep(0.0,0.34,1.05-abs(panel.y));
	}
	if (kind == 6 && axis.z > 0.9) {
		float edge = rim(UV-vec2(0.5),vec2(0.446,0.47));
		if (edge < 0.0) { paint *= 0.5; }
		if (abs(edge) < 0.01) { paint *= 0.32; }
		if (abs(local.x) < 0.009) { paint *= 0.16; }
		if (abs(abs(local.x)-0.06)<0.014 && abs(local.y)<0.11) { paint=vec3(0.36,0.23,0.08); }
	}
	if (kind == 7 && axis.z > 0.9) {
		float inset = rim(UV-vec2(0.5),vec2(0.43,0.46));
		if (inset < 0.0) { paint *= 0.57; }
		if (abs(inset) < 0.006) { paint *= 0.23; }
		if (length(local.xy-vec2(0.0,0.46))<0.027) { paint = vec3(0.015); }
	}
	if (kind == 8) {
		EMISSION = paint * 0.44;
	}
	if (kind == 9) {
		paint = texture(surface_map,local.xz / vec2(2.32,3.15)+0.5).rgb;
	}
	if (kind == 10 && horizontal) {
		paint *= 0.63 + texture(soffit, coord*0.17).g * 0.74;
		sheen = mix(0.5,0.91,smoothstep(0.16,0.59,paint.g));
	}
	ALBEDO = paint;
	ROUGHNESS = sheen;
}
