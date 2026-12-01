shader_type canvas_item;
render_mode unshaded;

uniform float progress : hint_range(0.0, 1.0) = 0.0;

// Description: Use UV and progress to color the expanding blast over the enemy.
// Input: UV coordinates and animation progress
// Output: Pixel color inside the blast
void fragment() {
	vec2 point = (floor(UV * 40.0) + 0.5) / 40.0 - 0.5;
	float angle = atan(point.y, point.x);
	float outline = 0.39 + 0.045 * sin(7.0 * angle) + 0.035 * cos(11.0 * angle);
	float radius = length(point) / outline;
	float front = mix(0.12, 1.0, 1.0 - pow(1.0 - progress, 3.0));
	// Clear the center after the initial flash to leave an expanding ring.
	float hollow = smoothstep(0.35, 1.0, progress);
	if (radius > front || radius < hollow) {
		discard;
	}
	float band = (radius - hollow) / max(front - hollow, 0.001);
	vec3 fire = mix(vec3(1.0), vec3(1.0, 0.48, 0.06), step(0.40, band));
	COLOR = vec4(mix(fire, vec3(0.95, 0.10, 0.08), step(0.76, band)), 1.0);
}
