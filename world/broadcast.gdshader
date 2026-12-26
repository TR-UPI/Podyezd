shader_type spatial;
render_mode unshaded;
uniform sampler2D broadcast : source_color, filter_linear, repeat_disable;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float edge = 1.0 - smoothstep(0.84, 1.15, pow(abs(p.x), 10.0) + pow(abs(p.y), 10.0));
	float lines = 0.93 + 0.07 * sin(UV.y * 440.0);
	vec3 picture = texture(broadcast, UV).rgb;
	ALBEDO = vec3(0.004, 0.007, 0.012) + picture * vec3(0.91, 0.99, 1.08) * edge * lines;
}
