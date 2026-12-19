shader_type canvas_item;

uniform sampler2D background_texture : repeat_enable, filter_nearest_mipmap;
uniform vec2 camera_position = vec2(0.0, 0.0);
uniform vec2 camera_zoom = vec2(1.0, 1.0);
uniform vec2 view_size = vec2(720.0, 1280.0);
uniform float texture_world_size = 128.0;

void fragment() {
	vec2 screen_offset = (SCREEN_UV - vec2(0.5)) * view_size;
	vec2 world_position = camera_position + screen_offset / camera_zoom;
	vec2 tile_uv = world_position / texture_world_size;
	COLOR = texture(background_texture, tile_uv);
}
