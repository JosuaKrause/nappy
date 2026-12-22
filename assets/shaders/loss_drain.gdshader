shader_type canvas_item;
// The colour drained from the world on a lost day, and its edges darkened (`LossDrain`): the screen drawn so far (the world,
// its crowd, its events and its rims) is read back and mixed toward its own brightness by `drained`,
// 0 for the frame as it is, 1 for grey. The layer that draws it stands under the HUD, so the meters
// and the summary above it keep their colour, and so does the cause's own picture, drawn over this
// layer (`LossCauseCopy`).
//
// The screen texture is the one thing a canvas item can read of what is already drawn on the
// Compatibility renderer (the desktop's and the Web build's alike): one copy of the back buffer
// when the layer is first drawn, which is why a layer exists only while the grey is wanted: for the
// beat, and behind a loss's screen while it is up.

uniform sampler2D screen : hint_screen_texture, filter_nearest;
// How much of the colour is gone, from 0 to 1.
uniform float drained : hint_range(0.0, 1.0) = 0.0;
// How dark the corners are, from 0 (clear) to 1 (black): a soft radial vignette, clear over the middle
// of the screen and darkest at the corners, drawn in this same pass.
uniform float vignette : hint_range(0.0, 1.0) = 0.0;
// How much of each half of the screen, along its own axis, the vignette leaves clear: an ellipse
// of this share of the screen's half width and half height around its centre.
uniform float clear_share : hint_range(0.0, 1.0) = 0.35;

void fragment() {
	vec3 seen = texture(screen, SCREEN_UV).rgb;
	// Rec. 601 luma, the weights the eye gives red, green and blue.
	float grey = dot(seen, vec3(0.299, 0.587, 0.114));
	vec3 shown = mix(seen, vec3(grey), drained);
	// 0 at the screen's centre, 1 at the middle of each side, sqrt(2) at the corners; nothing
	// darkens inside the clear ellipse.
	float edge = smoothstep(clear_share, sqrt(2.0), length((SCREEN_UV - vec2(0.5)) * 2.0));
	COLOR = vec4(shown * (1.0 - vignette * edge), 1.0);
}
