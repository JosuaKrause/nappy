#version 300 es
// The px of a picture that fades toward an edge that is not upright: the px that lies there, at its share of its own
// strength. What comes out has its colors times its cover, as the other pictures' do.
precision highp float;
precision highp int;
in vec2 at;
in float share;
flat in uint is_rim;
flat in vec3 light;
uniform highp sampler2D read0;
out vec4 color;

void main() {
	vec4 seen = texelFetch(read0, ivec2(floor(at)), 0);
	if (is_rim == 1u) {
		seen.rgb = vec3(1.0);
	}
	seen = clamp(seen * vec4(light, share), 0.0, 1.0);
	color = vec4(seen.rgb * seen.a, seen.a);
}
