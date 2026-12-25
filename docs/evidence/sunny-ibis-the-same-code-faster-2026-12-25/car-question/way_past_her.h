#pragma once
// What she means to a vehicle on the way it will drive from here: WayPastHer.of() and ask_to_set_off() of
// src/world/way_past_her.gd, with what they ask of VehicleTouch, HerGround, DrivenWay and HerCrossing. Every sum in the
// same precision and order as there: a GDScript float is a double, a Vector2's parts are floats.
#include "core/math/math_funcs.h"
#include "core/math/rect2.h"
#include "core/object/ref_counted.h"
#include "core/templates/local_vector.h"

class NativeWayPastHer : public RefCounted {
	GDCLASS(NativeWayPastHer, RefCounted);

	struct Piece {
		Vector2 from, heading;
		double length, begins;
		Vector2 half, core; // of the vehicle along this heading
		double touched; // _touched_at(), NAN for not asked yet
		Vector2 place(double on) const { return from + heading * on; }
	};
	struct Her {
		Vector2 at, pram_at;
		double pram_radius;
		bool has_pram;
		double reach;
		Her moved_to(Vector2 to) const {
			Her h = *this;
			if (has_pram) {
				h.pram_at = pram_at + (to - at);
			}
			h.at = to;
			h.reach = h.reach_of_it();
			return h;
		}
		double reach_of_it() const;
		int circles() const { return has_pram ? 2 : 1; }
		Vector3 circle(int i) const { return i == 0 ? Vector3(at.x, at.y, 14.0) : Vector3(pram_at.x, pram_at.y, pram_radius); }
	};
	struct Crossing {
		Rect2 ground;
		bool runs_up, wants, is_on_it;
		double hers_in;
		Vector2 nearest_to(Vector2 p) const { return p.clamp(ground.position, ground.get_end()); }
	};

	Vector2 vehicle_core;
	double rounding = 0, up_the_screen = 1, vehicle_reach = 0;
	double hard = 0, gently = 0, crawl = 0;
	LocalVector<Piece> pieces;
	double way_length = 0;
	Rect2 arcs;
	bool has_arcs = false, onto_up = false, onto_across = false;
	Her her;
	Vector2 going;
	LocalVector<Crossing> crossings;

	double pace_ = INFINITY, room_ = INFINITY;
	bool holds_ = false, has_no_pace = false, may_set_off_ = true;

	Vector2 core_extents(Vector2 heading) const;
	void add(Vector2 from, Vector2 heading, double length);
	double stands_in(double s) const;
	double stands_after(double v) const;
	double stands_within(double road) const;
	double comes_down_to(double speed, double road) const;
	double seconds_to_cover(double way, double pace, double quickness) const;
	double reaches_in(double s, double turned, double pace, double quickness) const;
	double seconds_to_reach(double way, Vector2 toward) const;
	double gap_to(Vector2 local, double radius, Vector2 core) const;
	bool is_behind(Vector2 local, Vector2 core) const { return local.x < -core.x - rounding; }
	int side_touched(Vector2 at, Vector2 heading, Vector2 core, const Her &h) const;
	double straight_on_until(Vector2 at, Vector2 heading, Vector2 core, const Her &h) const;
	bool is_past(Vector2 at, Vector2 heading, Vector2 core) const;
	double seconds_until_against(Vector2 low, Vector2 high, Vector2 at, Vector2 heading) const;
	double clear_beside(Vector2 at, Vector2 heading, Vector2 half) const;
	Her pushed_off(Vector2 at, Vector2 heading, Vector2 core, const Her &h) const;
	bool way_touches(const Her &h, double road) const;
	bool meets_her(double road) const;
	Vector2 over(const Piece &p, const Rect2 &ground, Vector2 half) const;
	double seconds_at(const Piece &p, double on, double sooner_no) const;
	double tightest(const Piece &p, double first, double last, double at_last, double sooner_no) const;
	bool stands_before_her(const Piece &p, double on, double sooner_no) const;
	double before_she_is_in_front(const Piece &p, Vector2 ov, double sooner_no) const;
	void ask_one(const Crossing &c);

protected:
	static void _bind_methods();

public:
	void use_vehicle(Vector2 p_core, double p_rounding, double p_up, double p_hard, double p_gently, double p_crawl);
	void begin();
	void goes_straight(Vector2 p_from, Vector2 p_heading, double p_length) { add(p_from, p_heading, p_length); way_length += p_length; }
	void passes(Vector2 p_at, Vector2 p_heading);
	void turns_onto(bool p_runs_up);
	double length() const { return way_length; }
	void her_at(Vector2 p_at, Vector2 p_pram_at, double p_pram_radius, Vector2 p_going);
	void comes_near(Rect2 p_ground, bool p_runs_up, double p_hers_in, bool p_wants, bool p_is_on_it);
	void ask();
	void ask_to_set_off(double p_road) { may_set_off_ = !meets_her(p_road); }
	static PackedInt64Array counts();
	double pace() const { return pace_; }
	double room() const { return room_; }
	bool holds_before_the_junction() const { return holds_; }
	bool may_set_off() const { return may_set_off_; }
	bool has_no_pace_at_all() const { return has_no_pace; }
};
