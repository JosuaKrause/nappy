#version 300 es
// The color drained from everything drawn so far, and its edges darkened: on a lost day.
precision highp float;
uniform highp sampler2D read0;
// How much of the color is gone, how dark the corners are, how much of each half stays clear; then the place and the size of
// what is drained, in px of the canvas from its foot.
uniform vec4 numbers[2];
out vec4 color;

void main() {
	vec3 seen = texelFetch(read0, ivec2(gl_FragCoord.xy), 0).rgb;
	// Rec. 601 luma, the weights the eye gives red, green and blue.
	float gray = dot(seen, vec3(0.299, 0.587, 0.114));
	vec3 shown = mix(seen, vec3(gray), numbers[0].x);
	vec2 off = ((gl_FragCoord.xy - numbers[1].xy) / numbers[1].zw - 0.5) * 2.0;
	float edge = smoothstep(numbers[0].z, sqrt(2.0), length(off));
	color = vec4(shown * (1.0 - numbers[0].y * edge), 1.0);
}
