shader_type canvas_item;

uniform vec3 floor_color : source_color = vec3(0.3843, 0.3647, 0.2863);
uniform float floor_tolerance : hint_range(0.0, 0.25, 0.005) = 0.075;

void fragment() {
	vec4 sampled = texture(TEXTURE, UV);
	if (distance(sampled.rgb, floor_color) < floor_tolerance) {
		sampled.a = 0.0;
	}
	COLOR = sampled;
}
