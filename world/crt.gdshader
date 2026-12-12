shader_type spatial;
render_mode unshaded;
uniform float signal_gain = 0.0;

void fragment() {
    vec2 p = (UV - 0.5) * 2.0;
    vec2 cell = floor(UV * vec2(128.0, 96.0));
    float tick = floor(TIME * 22.0);
    float snow = fract(52.982 * fract(dot(cell, vec2(0.06711, 0.00584)) + tick * 0.129));
    float drift = smoothstep(0.8, 1.0, fract(UV.y + TIME * 0.46));
    float scan = 0.84 + 0.16 * mod(cell.y, 2.0);
    float edge = 1.0 - smoothstep(0.75, 1.0, pow(abs(p.x), 6.0) + pow(abs(p.y), 6.0));
    ALBEDO = vec3(0.003,0.005,0.006) + edge * vec3(0.36,0.56,0.82) * signal_gain * scan * (0.07 + snow * 0.84 + drift * 0.18);
}
