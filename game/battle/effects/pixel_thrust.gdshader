shader_type canvas_item;
render_mode unshaded;

// Description: Color the pixels inside the streak and discards the rest.
// Input: UV coordinates
// Output: Pixel color inside the streak
void fragment() {
	vec2 grid = vec2(42.0, 10.0);
	vec2 uv = (floor(UV * grid) + 0.5) / grid;
	// The two slopes give the streak a long tail and a short pointed tip.
	float width = min(uv.x * 0.8, (1.0 - uv.x) * 1.5);
	float distance_to_axis = abs(uv.y - 0.5);
	if (distance_to_axis > width) {
		discard;
	}
	COLOR = mix(vec4(1.0, 0.98, 0.85, 1.0), vec4(0.48, 0.78, 1.0, 1.0),
		step(width * 0.55, distance_to_axis));
}
