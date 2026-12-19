shader_type canvas_item;

uniform sampler2D background_texture : repeat_enable, filter_nearest_mipmap;
uniform float contrast : hint_range(0.0, 2.0) = 0.5;
uniform float tile_size_pixels = 384.0;

void fragment() {
	vec2 tile_uv = SCREEN_UV / (vec2(tile_size_pixels) * SCREEN_PIXEL_SIZE);
	vec3 grass = texture(background_texture, tile_uv).rgb;
	vec3 softened = (grass - vec3(0.5)) * contrast + vec3(0.5);
	COLOR = vec4(softened, 1.0);
}
