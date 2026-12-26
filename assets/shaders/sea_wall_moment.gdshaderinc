// A moment of the water's clock in the three color channels of eight bits a picture keeps it in, in parts of a second that
// last for days of play, and back. The opacity is 0 where there is none.

const float PARTS = 64.0;

vec4 kept_moment(float seconds) {
	int parts = int(seconds * PARTS);
	return vec4(float(parts & 255), float((parts >> 8) & 255), float((parts >> 16) & 255), 255.0) / 255.0;
}

float moment_kept(vec4 kept) {
	ivec3 parts = ivec3(round(kept.rgb * 255.0));
	return float(parts.r + (parts.g << 8) + (parts.b << 16)) / PARTS;
}

// How long ago water was last on stone of the wall that nobody has seen lately, `up` px over its foot: the waves have wetted it all the
// while, up to a line that `ragged`, 0 to 1, moves, and it is the drier the further up. Under 0 it is dry.
float wetted_unseen(float up, float ragged) {
	float line = 1.0 + 10.0 * ragged;
	return up > line ? -1.0 : 4.0 + 8.0 * up / line;
}
