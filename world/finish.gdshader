shader_type spatial;

// Box projection keeps a metre of masonry the same size across different CSG boxes.
// Hinged panels use their own space, so the grain follows the door.
uniform sampler2D surface_map : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D soffit : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D limewash : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float visitor = -1.0;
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

// Faded paint on the plaster above each flight. Coordinates in metres.
float stroke(vec2 p, vec2 a, vec2 b) {
	vec2 v = b - a;
	return length(p - a - v * clamp(dot(p-a,v) / dot(v,v), 0.0, 1.0));
}

float stencil(vec2 p, int n) {
	float d;
	if (n == 1) {
		d = min(stroke(p, vec2(-0.092,0.09), vec2(0.02,0.17)), stroke(p, vec2(0.02,0.17), vec2(0.02,-0.17)));
	} else if (n == 4) {
		d = min(stroke(p, vec2(0.03,0.17), vec2(-0.12,-0.055)), stroke(p, vec2(-0.12,-0.055), vec2(0.13,-0.055)));
		d = min(d, stroke(p, vec2(0.075,0.07), vec2(0.075,-0.17)));
	} else {
		if (n == 5) { p.x = -p.x; }
		d = length(vec2(max(abs(p.x)-0.10,0.0),abs(p.y)-0.17));
		d = min(d, length(vec2(max(abs(p.x)-0.10,0.0),p.y)));
		d = min(d, stroke(p,vec2(0.1,0.0),vec2(0.1,0.17)));
		d = min(d, stroke(p,vec2(n==3 ? 0.1 : -0.1,0.0),vec2(n==3 ? 0.1 : -0.1,-0.17)));
	}
	float ring = abs(length(p)-0.281);
	return 1.0 - smoothstep(0.023,0.036,min(d, abs(p.x)>0.014 ? ring+0.017 : 1.0));
}

// Alternate the boots and let the last wet treads fade towards the stairs.
float tracks(vec2 p) {
	float step_id = floor(p.y / 0.46);
	float side = mod(step_id,2.0)*2.0 - 1.0;
	p.y -= (step_id+0.5)*0.46;
	p.x -= -1.08 + step_id*0.175 + side*0.103;
	p.x -= p.y*(0.34 - side*0.15);
	float toe = length((p-vec2(0.0,-0.06))/vec2(0.065,0.105));
	float heel = length((p-vec2(0.0,0.091))/vec2(0.053,0.056));
	float sole = min(toe,heel);
	float tread = step(0.32, fract((p.y+abs(p.x)*0.53)*30.0));
	return (1.0-smoothstep(0.88,1.05,sole)) * (0.31+0.12*step_id) * max(0.37+0.54*tread,step(0.78,sole));
}

float flurries(vec2 p) {
	vec2 cell = floor(p);
	float seed = fract(sin(dot(cell,vec2(63.1,17.7)))*137.72);
	vec2 flake = fract(p) - 0.19 - 0.62*vec2(seed,fract(seed*43.7));
	return smoothstep(0.52,1.0,seed)*(1.0-smoothstep(0.02,0.13,length(flake*vec2(1.25,0.78))));
}

// A blurred coat and bowed head just beyond the ice.
float passing_shadow(vec2 p) {
	p.x -= mix(1.73,-1.73,visitor);
	p.y += 0.033*sin(visitor*28.0);
	float head = length((p-vec2(-0.09,0.12))/vec2(0.136,0.19));
	float shoulder = length((p-vec2(0.03,-0.25))/vec2(0.345,0.22));
	float coat = max(abs(p.x-0.03)/(0.33-0.09*p.y),1.0+(p.y+0.25)*4.0);
	float neck = length((p-vec2(-0.024,-0.06))/vec2(0.108,0.189));
	return 1.0-smoothstep(0.73,1.21,min(min(neck,head),min(shoulder,coat)));
}

// A partial palm mark in the condensation, with one finger dragged down.
float palm_mark(vec2 p) {
	p.x += p.y*0.18;
	float palm = length((p-vec2(0.0,-0.019))/vec2(0.055,0.062));
	float thumb = stroke(p,vec2(-0.04,-0.022),vec2(-0.086,0.026))/0.016;
	float index = stroke(p,vec2(-0.034,0.029),vec2(-0.051,0.115))/0.012;
	float middle = stroke(p,vec2(-0.009,0.036),vec2(-0.012,0.134))/0.012;
	float ring = stroke(p,vec2(0.016,0.029),vec2(0.024,0.117))/0.011;
	float little = stroke(p,vec2(0.039,0.015),vec2(0.062,0.082))/0.010;
	float fingers = min(min(index,middle),min(ring,little));
	float contact = 1.0-smoothstep(0.71,1.14,min(palm,min(thumb,fingers)));
	float smear = 1.0-smoothstep(0.004,0.014,stroke(p,vec2(0.059,0.07),vec2(0.046,-0.136)));
	return max(contact,smear*0.42*smoothstep(-0.14,0.025,p.y));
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
		if (axis.x > 0.9 && abs(pos.z+0.75) < 0.33) {
			vec2 mark = vec2(sign(pos.x)*(pos.z+0.75),h-1.99+sign(pos.x)*0.375);
			if (abs(mark.y) < 0.33) {
				float ink = stencil(mark,int(floor(pos.y/3.0))+1);
				paint = mix(paint,vec3(0.048,0.021,0.016),ink*clamp(0.94-chip*1.6,0.35,0.99));
			}
		}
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
		if (abs(pos.y) < 0.03 && pos.z > 0.0 && pos.z < 2.76 && abs(pos.x)<1.4) {
			float wet = tracks(pos.xz);
			paint *= 1.0 - 0.89*wet;
			sheen = mix(sheen,0.19,wet);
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
		float frost = 1.0 - smoothstep(0.0,0.27,UV.y);
		EMISSION = paint * vec3(0.72,1.0,1.38) * (0.66 + 0.45 * frost);
		if (pos.z < -5.0 && norm.z > 0.9) {
			float grain = texture(soffit, coord * 0.8).g;
			float border = min(1.23-abs(local.x), min(abs(local.x), abs(local.y-0.39)));
			border = min(border, min(0.94-local.y, (local.y+0.935)*0.46));
			float ice = 1.0 - smoothstep(0.025, 0.19, border - 0.37 * (grain-0.23));
			// Thin frozen runs start at the crossbar. Vary them between landings.
			if (local.y < 0.39 && local.y > -0.26) {
				float col = local.x*18.0 + floor(pos.y/3.0+0.4)*2.61;
				float seed = fract(sin(floor(col)*17.21)*321.7);
				float drip = abs(fract(col)-0.5+(grain-0.23)*0.24);
				float depth = 0.39-local.y;
				float run = 1.0-smoothstep(0.025,0.13+0.16*ice,drip);
				float end = 0.12 + 0.44*seed*seed;
				ice = max(ice,run*(1.0-smoothstep(0.07,end,depth))*0.78);
			}
			vec3 ray = normalize(pos - CAMERA_POSITION_WORLD);
			EMISSION = paint * vec3(0.39,0.64,1.07) * (0.64+ice);
			EMISSION += ice * grain * vec3(0.12,0.24,0.39);
			EMISSION += courtyard(ray, pos.xy, ice) * (0.27 + grain);
			float snow = flurries(pos.xy*6.0 + vec2(-1.2,3.7)*TIME);
			snow += 0.54*flurries(pos.xy*9.5 + vec2(-0.5,2.9)*TIME);
			EMISSION += vec3(0.33,0.48,0.66)*snow*(1.0-ice);
			// Only the fourth landing. Keep the silhouette window unobstructed.
			if (pos.y > 8.0 && pos.y < 9.1 && abs(local.x+0.46) < 0.19) {
				float mark = palm_mark(local.xy-vec2(-0.46,-0.26));
				float pressure = mark*clamp(0.91-grain*0.66,0.26,0.89);
				EMISSION *= 1.0-pressure;
				paint *= 1.0-pressure;
			}
			if (visitor >= 0.0) {
				float shadow = passing_shadow(local.xy+0.036*(grain-0.24))*(0.96-0.65*ice);
				EMISSION *= 1.0-shadow;
				paint *= 1.0-shadow;
			}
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
