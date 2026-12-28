shader_type spatial;

void fragment() {
	// Painted metal plates, a narrow recessed seam and four inset rivets per tile.
	vec2 p = UV * 20.0;
	vec2 tile = floor(p);
	vec2 q = abs(fract(p) - 0.5);
	float edge = max(q.x, q.y);
	float shade = fract(dot(tile, vec2(0.27, 0.43)));
	vec3 paint = mix(vec3(0.065, 0.11, 0.19), vec3(0.085, 0.152, 0.233), shade);
	paint += vec3(0.041) * smoothstep(0.473, 0.48, edge);
	paint = mix(paint, vec3(0.015, 0.025, 0.055), smoothstep(0.48, 0.495, edge));
	float d = distance(q, vec2(0.442));
	paint = mix(paint, vec3(0.018, 0.038, 0.078), 1.0 - smoothstep(0.012, 0.017, d));
	ALBEDO = paint;
	METALLIC = 0.18;
	ROUGHNESS = 0.64;
}
