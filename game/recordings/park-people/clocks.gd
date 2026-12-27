extends RefCounted
## The clocks of the people, asked alone: many rolls of every kind, run on to later and later moments, asked when they
## may get up, and got up; and the swing's rounds. `crates/park-people/src/old_game.rs` reads `clocks.answers`:
##   c <kind> <roll> <play> <together>           a clock begins
##   a <now> <changed> <pose> <look> <up> <next>   run on to `now`
##   g <from> <at>                               the first moment from `from` on at which they may get up
##   u                                           they get up
##   o <pose> : <pose> <seconds> ...             the seat left in `pose`
##   r <pose of swinging or pushing> <pace> : <pose> <seconds> ...   one round of that pace

const Lines := preload("lines.gd")

const SMALL_CLOCKS := 60
const LARGE_CLOCKS := 3000


func record(folder: String, large: bool, _root: Node) -> void:
	var out := FileAccess.open(folder.path_join("clocks.answers"), FileAccess.WRITE)
	var chance := RandomNumberGenerator.new()
	chance.seed = 20261227
	for number in LARGE_CLOCKS if large else SMALL_CLOCKS:
		var kind := number % 5
		var roll := hash("a clock:%d" % number)
		var play := ParkPersonClock.PLAYS[(number / 5) % 2]
		var together := hash("a swing:%d" % (number / 5)) if kind >= 3 else 0
		out.store_line("c %d %d %s %d" % [kind, roll, play, together])
		var clock := ParkPersonClock.new(kind as ParkPeople.Pose, roll, play, together)
		var now := 0.0
		var gets_up := chance.randi_range(10, 30)
		for moment in 45:
			# Mostly small steps, as frames come, and now and then a long time out of her view.
			now += chance.randf_range(0.01, 0.4) if moment % 9 != 8 else chance.randf_range(5.0, 90.0)
			var changed := clock.run_to(now)
			out.store_line("a %s %d %s %s %d %s" % [Lines.f64(now), int(changed), clock.pose(), clock.look(),
					int(clock.breathes_in()), Lines.f64(clock.next_change())])
			if moment % 4 == 0 and moment < gets_up:
				var from := now + chance.randf_range(0.0, 8.0)
				out.store_line("g %s %s" % [Lines.f64(from), Lines.f64(clock.gets_up_at(from))])
			if moment == gets_up:
				clock.get_up()
				out.store_line("u")
	for number in ParkSwing.PICTURES:
		var pose := StringName("swings_%d" % number)
		out.store_line("o %s : %s" % [pose, _held(ParkSwing.swinging_out(pose))])
	for pace: float in [ParkSwing.PACE.x, 1.0, 1.0172, ParkSwing.PACE.y]:
		out.store_line("r swings %s : %s" % [Lines.f64(pace), _held(ParkSwing.swinging(pace))])
		out.store_line("r pushes %s : %s" % [Lines.f64(pace), _held(ParkSwing.pushing(pace))])
	out.close()


func _held(round_of: Array[ParkPersonClock.Held]) -> String:
	var words := PackedStringArray()
	for held in round_of:
		words.append("%s %s" % [held.pose(), Lines.f64(held.seconds())])
	return " ".join(words)
