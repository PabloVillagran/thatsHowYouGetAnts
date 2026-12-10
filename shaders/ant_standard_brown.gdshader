shader_type canvas_item;

uniform vec4 standard_brown : source_color = vec4(0.57, 0.25, 0.08, 1.0);
uniform vec4 detail_brown : source_color = vec4(0.30, 0.16, 0.07, 1.0);

void fragment() {
	vec4 texel = texture(TEXTURE, UV);
	float source_brightness = dot(texel.rgb, vec3(0.299, 0.587, 0.114));
	vec3 brown = source_brightness < 0.08 ? detail_brown.rgb : standard_brown.rgb;
	COLOR = vec4(brown * COLOR.rgb, texel.a * COLOR.a);
}
