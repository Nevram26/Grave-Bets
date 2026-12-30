shader_type canvas_item;
// Last thing drawn: every pixel, HUD included, becomes the nearest colour of the approved palette.
// Same weights as snap() in docs/sketches/src/art.py. The colours come from Data.PAL.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec3 palette[45];

void fragment() {
	vec3 c = textureLod(screen, SCREEN_UV, 0.0).rgb;
	vec3 best = c;
	float near = 9.0;
	for (int i = 0; i < 45; i++) {
		vec3 d = c - palette[i];
		float q = dot(d * d, vec3(0.35, 0.5, 0.25));
		if (q < near) {
			near = q;
			best = palette[i];
		}
	}
	COLOR = vec4(best, 1.0);
}
