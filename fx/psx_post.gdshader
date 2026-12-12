shader_type canvas_item;
render_mode unshaded;
uniform bool enabled = true;
const float bayer[16] = float[16](0.,8.,2.,10.,12.,4.,14.,6.,3.,11.,1.,9.,15.,7.,13.,5.);

void fragment() {
    vec4 pixel = texture(TEXTURE, UV);
    if (enabled) {
        ivec2 cell = ivec2(UV / TEXTURE_PIXEL_SIZE) % 4;
        float threshold = (bayer[cell.x + cell.y * 4] + 0.5) / 16.0;
        pixel.rgb = floor(pixel.rgb * 31.0 + threshold) / 31.0;
    }
    COLOR = pixel;
}
