#version 300 es
// What the pictures of the harbor's water have in common, so that all of them show the same water.
precision highp float;
precision highp int;
out vec4 color;
uniform highp sampler2D read0, read1, read2, read3, read4;
#define waves read0
#define foam read1
#define picture read2
#define mark read3
#define noise read4
// Four numbers in a line, one table for all of the water's programs.
uniform vec4 numbers[56];
#define around numbers[0].x
#define back_step numbers[0].y
#define wall_row numbers[0].z
#define stone_row numbers[0].w
// The water's clock taken round before it grows large, and as it is; the columns the mark was told of a moment ago.
#define now numbers[1].x
#define elapsed numbers[1].y
#define known_from numbers[1].z
#define known_wide numbers[1].w
// The waves, one sum: how fast the phase of each grows along the wall and out from it, both together, and how high it is.
const int WAVES = 27;
#define wave(i) numbers[2 + (i)]
// Where each stands now, kept small by the caller, and how fast that grows, a second. A line each: a card under Windows works
// out a part of a line named by a changing number the slow way, and says so.
#define phase(i) numbers[29 + (i)].x
#define turn(i) numbers[29 + (i)].y


// How much of a wave the wall throws back, and how far from the wall that is lost.
const float BACK = 0.5;
const float BACK_DIES = 45.0;
// The water stands this far over the wall's foot in the middle, and the pictures reach this far up the wall, in px.
const float LEVEL = 5.2;
const float UP = 28.0;
// How slowly the splash falls: a second each second, in px.
const float FALL = 62.0;
// The ranges the pictures keep their heights and speeds in, one to the other of the channel.
const float HIGH = 24.0;
const float RISES = 28.0;
const float ASIDE = 16.0;

// How fast a splash leaves the wall where the water rises at `rise`: everywhere it rises, and faster where it rises faster.
float thrown(float rise, float rough) {
	return rise < 1.5 ? 0.0 : min((6.0 + 2.0 * (rise - 1.5)) * rough, 46.0);
}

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
