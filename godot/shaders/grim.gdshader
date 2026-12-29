shader_type canvas_item;
// Full-screen mood grade over the room; the HUD sits above it. Drains colour except fire and blood,
// rots the shadows, closes in from the edges, and gets worse as you die.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;
uniform float drain : hint_range(0.0, 1.0) = 0.5;
uniform float vignette : hint_range(0.0, 1.5) = 0.75;
uniform float grain : hint_range(0.0, 0.2) = 0.05;
uniform vec3 shadow_tint : source_color = vec3(0.16, 0.24, 0.2);
uniform vec3 light_tint : source_color = vec3(1.0, 0.93, 0.8);
uniform float dread : hint_range(0.0, 1.0) = 0.0; // 0 healthy, 1 nearly dead
uniform float pain : hint_range(0.0, 1.0) = 0.0; // spikes on a hit, then fades

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 from_mid = SCREEN_UV - 0.5;
	vec2 split = from_mid * pain * 0.012;
	vec3 c = texture(screen, SCREEN_UV).rgb;
	c.r = texture(screen, SCREEN_UV + split).r;
	c.b = texture(screen, SCREEN_UV - split).b;

	float grey = dot(c, vec3(0.299, 0.587, 0.114));
	float hot = smoothstep(0.26, 0.44, c.r - max(c.g, c.b)); // warnings and blood keep their colour
	c = mix(c, vec3(grey), (drain + 0.25 * dread) * (1.0 - hot));
	c *= mix(shadow_tint * 2.6, light_tint, smoothstep(0.0, 0.55, grey));
	c = mix(c, c * c * (3.0 - 2.0 * c), 0.55);

	float edge = dot(from_mid, from_mid) * 2.0;
	float beat = 0.5 + 0.5 * sin(TIME * 3.5); // about one slow pulse every two seconds, never a strobe
	c *= 1.0 - clamp(edge * (vignette + 0.5 * dread), 0.0, 0.92);
	c += vec3(0.32, 0.0, 0.02) * edge * (dread * (0.5 + 0.5 * beat) + pain);

	c += (hash(floor(FRAGCOORD.xy / 3.0) + floor(TIME * 10.0)) - 0.5) * grain;
	COLOR = vec4(c, 1.0);
}
