shader_type spatial;

// Box projection keeps a metre of masonry the same size across different CSG boxes.
// Hinged panels use their own space, so the grain follows the door.
uniform sampler2D surface_map : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D soffit : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D limewash : source_color, filter_nearest_mipmap, repeat_enable;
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

// The opposite block is well behind the frosted pane. Project the view ray
// onto its facade so that the lights move behind the sash as the player turns.
vec3 courtyard(vec3 ray, vec2 pane, float ice) {
	vec2 far_wall = pane + 13.0 * ray.xy / max(-ray.z, 0.18);
	vec2 grid = (far_wall + vec2(0.6, 0.45)) / vec2(3.6, 3.0);
	vec2 cell = floor(grid);
	vec2 p = abs(fract(grid) - 0.5);
	float seed = fract(sin(dot(cell, vec2(42.17, 21.31))) * 197.63);
	float frame = 1.0 - smoothstep(-0.02, 0.05, max(p.x - 0.212, p.y - 0.232));
	float split = smoothstep(0.0, 0.04, p.x);
	float wall = smoothstep(-1.2, 0.1, far_wall.y) * (1.0 - smoothstep(14.6, 15.0, far_wall.y));
	vec3 light = seed > 0.81 ? vec3(0.49, 0.252, 0.094) : vec3(0.015, 0.036, 0.073);
	return wall * frame * split * light * (1.0 - 0.94 * ice);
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
	if (kind == 11) {
		// Track the two opposing ramps and meet on the half-landing.
		float rise = clamp(-pos.z, 0.0, 3.0) * 0.5;
		float above = mod(pos.y + (pos.x < 0.0 ? -rise : rise) + 0.005, 3.0);
		float chip = texture(soffit, coord * 0.37).g - 0.24;
		float stripe = above + 0.064 * chip;
		if (stripe > 1.39) {
			paint = texture(limewash, coord / 3.1).rgb;
			sheen = 0.94;
		} else if (stripe < 0.105 || stripe > 1.318) {
			paint *= 0.28;
		}
		paint *= 0.43 + 0.57 * smoothstep(0.0, 0.52, min(above, 2.87-above));
		paint *= 0.69 + 0.31 * smoothstep(0.0, 0.4, axis.x > 0.7 ? pos.z + 5.2 : 2.0-abs(pos.x));
	}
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
	if (kind == 3 && norm.y > 0.7 && abs(pos.x) < 4.01 && pos.y > -0.1) {
		float edge = pos.z < 0.0 ? min(2.0-abs(pos.x),pos.z+5.2) : min(4.0-abs(pos.x),3.9-pos.z);
		if (abs(pos.x) > 2.0) { edge = min(edge, pos.z); }
		paint *= 0.39 + 0.61 * smoothstep(0.0, 0.42, edge);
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
		float frost = 1.0 - smoothstep(0.0,0.27,UV.y);
		EMISSION = paint * vec3(0.72,1.0,1.38) * (0.66 + 0.45 * frost);
		if (pos.z < -5.0 && norm.z > 0.9) {
			float grain = texture(soffit, coord * 0.8).g;
			float border = min(1.23-abs(local.x), min(abs(local.x), abs(local.y-0.39)));
			border = min(border, min(0.94-local.y, (local.y+0.935)*0.46));
			float ice = 1.0 - smoothstep(0.025, 0.19, border - 0.37 * (grain-0.23));
			vec3 ray = normalize(pos - CAMERA_POSITION_WORLD);
			EMISSION = paint * vec3(0.39,0.64,1.07) * (0.64+ice);
			EMISSION += ice * grain * vec3(0.12,0.24,0.39);
			EMISSION += courtyard(ray, pos.xy, ice) * (0.27 + grain);
		}
	}
	if (kind == 9) {
		// The hanging rug uses its vertical plane, not a single row of floor texels.
		vec2 weave = axis.x > 0.71 ? local.zy / vec2(2.99,1.51) : local.xz / vec2(2.32,3.15);
		paint = texture(surface_map,weave+0.5).rgb;
		if (axis.x > 0.71) {
			paint *= 0.87 + 0.12*sin(29.0*local.z + 2.0*local.y);
		}
	}
	if (kind == 10 && horizontal) {
		paint *= 0.63 + texture(soffit, coord*0.17).g * 0.74;
		sheen = mix(0.5,0.91,smoothstep(0.16,0.59,paint.g));
	}
	// Project the two window panes and transom down across the tiled return.
	if ((kind == 3 || kind == 4) && norm.y > 0.7 && pos.z < -1.8 && abs(pos.x)<2.0) {
		float reach = pos.z + 5.15;
		float u = abs(pos.x - 0.38*reach);
		float v = mod(pos.y+3.0,3.0)-3.11 + reach*0.86;
		float edge = max(u-1.22, abs(v)-0.93);
		float pane = smoothstep(0.012,0.085,min(u,abs(v-0.39))) * (1.0-smoothstep(-0.08,0.08,edge));
		EMISSION += vec3(0.034,0.088,0.19)*paint*pane;
	}
	// The three flats use different window positions.
	if ((kind == 3 || kind == 9) && norm.y > 0.7 && pos.x > 4.2 && pos.y > 2.9 && pos.y < 9.1) {
		float reach = pos.z + 3.4;
		float window_x = pos.y < 4.5 ? 5.62 : (pos.y > 7.5 ? 8.04 : 9.78);
		float across = pos.x - window_x + 0.22*reach;
		float pane = (1.0-smoothstep(0.70,0.87,abs(across))) * smoothstep(0.02,0.13,abs(across));
		float ends = smoothstep(1.15,1.38,reach)*(1.0-smoothstep(3.85,4.12,reach));
		EMISSION += vec3(0.04,0.105,0.245)*paint*pane*ends;
	}
	ALBEDO = paint;
	ROUGHNESS = sheen;
}
