extends RefCounted
## **The leash meets the hand that holds it and the collar it is tied to in every picture** (`Leash`): the places the code
## has for the two are on the figures the pages hold, in every picture of every way the leash is drawn with. A leash that
## ends in the air beside a hand is what this fails on; how it hangs is judged by eye.

const BakedRegions := preload("res://tests/baked_regions.gd")
## How far from the nearest drawn pixel of the figure an end may lie, in px.
const TOUCHES := 1.0

func run(t: TestRunner) -> void:
	var men := AtlasLibrary.new().page_image(ModelledFigure.ATLAS_GROUP)
	var dogs := AtlasLibrary.new().page_image(ModelledFigure.DOGS_ATLAS_GROUP)
	_test_an_end(t, men, "the walker's hand", ModelledFigure.dog_walker(), [ModelledFigure.Pose.WALKING], Leash.HAND, 0.0)
	_test_an_end(t, dogs, "the walked dog's collar", ModelledFigure.walked_dog(),
			[ModelledFigure.Pose.WALKING, ModelledFigure.Pose.WALKING_BARKING], Leash.WALKED_COLLAR, 0.0)
	_test_an_end(t, dogs, "the loose dog's collar", ModelledFigure.loose_dog(),
			[ModelledFigure.Pose.RUNNING, ModelledFigure.Pose.RUNNING_BARKING], Leash.LOOSE_COLLAR, Leash.RUNNING_BOB)

func _test_an_end(t: TestRunner, page: Image, named: String, figure: ModelledFigure, poses: Array[ModelledFigure.Pose],
		ends: Array[Vector2], bobs: float) -> void:
	var asked := 0
	var astray: Array[String] = []
	for pose in poses:
		for sector in 8:
			var seen := {}
			for tenth in 1000:
				var name := figure.picture(pose, sector, tenth * 0.1)
				if seen.has(name):
					continue
				seen[name] = true
				var image := BakedRegions.picture(page, StringName(name))
				if figure.is_mirrored(pose, sector):
					image.flip_x()
				asked += 1
				var stands := Vector2(image.get_width() * 0.5, image.get_height()) - figure.foot()
				if _from_the_figure(image, stands + ends[sector]) > TOUCHES + bobs:
					astray.append("%s going %s" % [name, GroundShadow.WAYS[sector]])
	t.check(asked > 100, "there were pictures to ask of %s (%d)" % [named, asked])
	t.check(astray.is_empty(), "the leash ends at %s in every picture (%d do not: %s)"
			% [named, astray.size(), astray.slice(0, 5)])

## How far `at` is from the nearest pixel drawn in `image`, `INF` with none near.
static func _from_the_figure(image: Image, at: Vector2) -> float:
	var nearest := INF
	for x in range(maxi(int(at.x) - 4, 0), mini(int(at.x) + 5, image.get_width())):
		for y in range(maxi(int(at.y) - 4, 0), mini(int(at.y) + 5, image.get_height())):
			if image.get_pixel(x, y).a > 0.5:
				nearest = minf(nearest, at.distance_to(Vector2(x + 0.5, y + 0.5)))
	return nearest
