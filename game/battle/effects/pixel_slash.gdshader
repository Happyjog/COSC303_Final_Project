// Adapted from nitricswight's Pixel Slash shader (CC0).
// https://godotshaders.com/shader/pixel-slash-shader/
shader_type canvas_item;
render_mode unshaded;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float pixel_grid = 40.0;
uniform vec4 edge_color : source_color = vec4(0.48, 0.78, 1.0, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.98, 0.85, 1.0);

// Description: Use UV and progress to color the visible part of the pixel arc.
// Input: UV coordinates and animation progress
// Output: Pixel color inside the visible arc
void fragment() {
	vec2 cell = floor(UV * pixel_grid);
	vec2 point = (cell + 0.5) / pixel_grid - vec2(0.5, 0.73);
	// Trace the upper arc from its right tip to its left tip.
	float angle = atan(point.x, -point.y + 0.00001);
	float along = (1.20 - angle) / 2.40;
	// Reveal the leading edge first, then let the trailing edge erase the arc.
	float head = min(progress / 0.55, 1.0);
	float tail = max((progress - 0.55) / 0.45, 0.0);
	float taper = sin(PI * clamp(along, 0.0, 1.0));
	float jitter = fract(sin(dot(cell, vec2(13.1, 71.7))) * 4193.7);
	float width = 0.008 + taper * 0.045 + jitter * 0.008;
	float radius_error = abs(length(point) - 0.34);
	if (along <= tail || along >= head || radius_error > width) {
		discard;
	}
	COLOR = mix(core_color, edge_color, smoothstep(0.35, 0.9, radius_error / width));
}
