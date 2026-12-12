shader_type canvas_item;
render_mode unshaded;
uniform bool enabled = true;
const float bayer[16] = float[16](0.,8.,2.,10.,12.,4.,14.,6.,3.,11.,1.,9.,15.,7.,13.,5.);

void fragment() {
    vec4 pixel = texture(TEXTURE, UV);
    if (enabled) {
        // Keep the middle clear for the flashlight and lose a little light at the lens edge.
        vec2 lens = (UV - 0.5) * vec2(1.12, 1.0);
        pixel.rgb *= 1.0 - 0.30 * smoothstep(0.065, 0.56, dot(lens,lens));
        ivec2 cell = ivec2(UV / TEXTURE_PIXEL_SIZE) % 4;
        float threshold = (bayer[cell.x + cell.y * 4] + 0.5) / 16.0;
        pixel.rgb = floor(pixel.rgb * 31.0 + threshold) / 31.0;
    }
    COLOR = pixel;
}
