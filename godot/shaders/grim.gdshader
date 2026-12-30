shader_type canvas_item;
// Over the room, under the HUD: colour splits when you are hit, the edges bleed as you die,
// and with the lights out only the ground around you is lit.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;
uniform float dread : hint_range(0.0, 1.0) = 0.0; // 0 healthy, 1 nearly dead
uniform float pain : hint_range(0.0, 1.0) = 0.0; // spikes on a hit, then fades
uniform float dark : hint_range(0.0, 1.0) = 0.0;
uniform vec2 eye; // the player, in game pixels
const float bayer[16] = {0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0};

void fragment() {
	vec2 from_mid = SCREEN_UV - 0.5;
	vec2 split = from_mid * pain * 0.012;
	vec3 c = textureLod(screen, SCREEN_UV, 0.0).rgb;
	c.r = textureLod(screen, SCREEN_UV + split, 0.0).r;
	c.b = textureLod(screen, SCREEN_UV - split, 0.0).b;
	vec2 px = floor(SCREEN_UV / SCREEN_PIXEL_SIZE);
	float lit = 2.0 - length((px - eye) * vec2(1.0, 1.15)) / 60.0; // full to 60 px, gone by 120
	lit = floor(clamp(lit, 0.0, 1.0) * 4.0 + bayer[int(px.y) % 4 * 4 + int(px.x) % 4] / 16.0) / 4.0;
	c *= mix(1.0, max(lit, 0.12), dark);
	float edge = dot(from_mid, from_mid) * 2.0;
	float beat = 0.5 + 0.5 * sin(TIME * 3.5); // about one slow pulse every two seconds, never a strobe
	c *= 1.0 - edge * 0.5 * dread;
	c += vec3(0.32, 0.0, 0.02) * edge * (dread * (0.5 + 0.5 * beat) + pain * 0.4);
	COLOR = vec4(c, 1.0);
}
