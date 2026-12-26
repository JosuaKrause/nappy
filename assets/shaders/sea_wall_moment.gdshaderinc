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
