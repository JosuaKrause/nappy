// When water or splash was last drawn on each px of the wall: written wherever the picture has any, and kept
// everywhere else, since this picture is never cleared. A column that was not drawn a moment ago, since she comes to it only now, is
// stone the waves have wetted all the while, and is written so.

void main() {
	ivec2 at = ivec2(gl_FragCoord.xy);
	float ago = 0.0;
	if (texelFetch(picture, at, 0).a < 0.4) {
		ago = mod(gl_FragCoord.x - known_from, around) < known_wide ? -1.0
				: wetted_unseen(UP - float(at.y), texelFetch(noise, ivec2(at.x % 256, 38), 0).r);
		if (ago < 0.0) {
			discard;
		}
	}
	color = kept_moment(max(elapsed - ago, 0.0));
}
