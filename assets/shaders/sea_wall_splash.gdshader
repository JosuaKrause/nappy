shader_type canvas_item;
// The south water risen up the foot of the sea wall's face. Under its edge it is the water's own tile, read in the world's
// coordinates as the water below reads it, so the two are one water and an outline crosses the waterline
// without a seam (`SceneryWater` draws it filtered too). Where that edge stands, the splash over it and the wet stone are `SeaWallWater`'s picture's.

uniform sampler2D water : filter_linear, repeat_enable;
uniform sampler2D wall_water : filter_linear, repeat_enable;
// The water's blue and its outlines' white with their opacity in the alpha, as its tile has them.
uniform vec4 base_color : source_color;
uniform vec4 line_color : source_color;
// The two pictures' sizes in world pixels, where the wall's foot is, and the row of the wall's picture it lies at:
// `SeaWallSplash` sets them.
uniform vec2 water_size;
uniform vec2 picture_size;
uniform float foot;
uniform float foot_row;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	// How white, how much of the water's own drawing, how much covered, and how dark the stone.
	vec4 wall = texture(wall_water, vec2(world.x, world.y - foot + foot_row) / picture_size);
	// No outline of the water's shows through the splash.
	vec3 color = mix(base_color.rgb, texture(water, world / water_size).rgb, wall.g);
	color = mix(color, line_color.rgb, wall.r * line_color.a);
	COLOR = vec4(color * wall.b / max(wall.b + wall.a, 1e-4), wall.b + wall.a);
}
