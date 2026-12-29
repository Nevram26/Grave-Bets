shader_type canvas_item;
// Corpses rot away from the inside, with a smouldering edge.

uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform vec3 ember : source_color = vec3(0.85, 0.16, 0.08);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

void fragment() {
	vec2 px = floor(UV / TEXTURE_PIXEL_SIZE);
	float n = hash(px) * 0.4 + hash(floor(px / 3.0)) * 0.6;
	if (n < amount * 1.01) {
		discard;
	}
	COLOR.rgb = mix(COLOR.rgb, ember, step(n, amount + 0.12) * step(0.001, amount));
}
