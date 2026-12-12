shader_type canvas_item;
render_mode unshaded;
uniform bool enabled = true;
uniform float adaptation : hint_range(0.0,1.0) = 0.0;
uniform float brightness : hint_range(0.5,1.5) = 1.0;
const float bayer[16] = float[16](0.,8.,2.,10.,12.,4.,14.,6.,3.,11.,1.,9.,15.,7.,13.,5.);

void fragment() {
    vec4 pixel = texture(TEXTURE, UV);
    float luma = dot(pixel.rgb, vec3(0.299, 0.587, 0.114));
    float dark = adaptation * (1.0 - smoothstep(0.12, 0.52, luma));
    vec3 night = luma * vec3(0.85, 0.95, 1.10);
    pixel.rgb = mix(pixel.rgb, night, 0.6 * dark);
    pixel.rgb = pow(max(pixel.rgb, vec3(0.0)), vec3((1.0 - 0.115 * dark) / brightness));
    if (enabled) {
        vec2 texel = floor(UV / TEXTURE_PIXEL_SIZE);
        float grain = fract(52.982 * fract(dot(texel, vec2(0.06711, 0.00584)) + floor(TIME * 12.0) * 0.019));
        pixel.rgb += (grain - 0.5) * dark * 0.022 * smoothstep(0.0, 0.04, luma);
        // Keep the middle clear for the flashlight and lose a little light at the lens edge.
        vec2 lens = (UV - 0.5) * vec2(1.12, 1.0);
        pixel.rgb *= 1.0 - 0.30 * smoothstep(0.065, 0.56, dot(lens,lens));
        ivec2 cell = ivec2(UV / TEXTURE_PIXEL_SIZE) % 4;
        float threshold = (bayer[cell.x + cell.y * 4] + 0.5) / 16.0;
        pixel.rgb = floor(pixel.rgb * 31.0 + threshold) / 31.0;
    }
    COLOR = pixel;
}
