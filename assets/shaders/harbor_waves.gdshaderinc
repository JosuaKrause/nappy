// What the pictures of the harbor's water (`HarborWater`) have in common, so that all of them show the same water.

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
