shader_type canvas_item;
// Grave mist crawling over the floor, in chunky world pixels.

uniform vec4 tint : source_color = vec4(0.45, 0.52, 0.48, 1.0);
uniform float density : hint_range(0.0, 1.0) = 0.3;
uniform vec2 room = vec2(480.0, 288.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = floor(UV * room / 2.0) * 2.0 / 46.0;
	float n = noise(p + vec2(TIME * 0.10, TIME * 0.03)) * 0.65 + noise(p * 2.3 - vec2(TIME * 0.07, 0.0)) * 0.35;
	n = floor(smoothstep(0.42, 0.85, n) * 5.0) / 5.0; // banded, to match the pixel art
	COLOR = vec4(tint.rgb, n * density);
}
