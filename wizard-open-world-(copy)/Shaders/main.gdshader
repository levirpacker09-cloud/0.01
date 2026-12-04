shader_type spatial;

uniform vec4 base_color : source_color = vec4(0.75, 0.75, 0.75, 1.0);
uniform vec4 line_color : source_color = vec4(0.2, 0.2, 0.2, 1.0);
uniform float grid_size = 1.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 coord = world_pos.xz / grid_size;
	// Distance to the nearest grid line, scaled so lines stay about 1 pixel wide
	vec2 g = abs(fract(coord - 0.5) - 0.5) / fwidth(coord);
	float line = 1.0 - min(min(g.x, g.y), 1.0);
	ALBEDO = mix(base_color.rgb, line_color.rgb, line);
}