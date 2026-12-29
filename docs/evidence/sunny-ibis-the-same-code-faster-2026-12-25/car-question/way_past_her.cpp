#include "way_past_her.h"
#include "core/object/class_db.h"

namespace {
constexpr double NOTICES_WITHIN = 2.0 / 30.0, RUN_SPEED = 226.8, NEARS_HER_AT = RUN_SPEED / 2.0, STANDS_SHORT = 6.0;
constexpr double FASTEST = 185.0, BODY = 14.0, TURNS_AT = 12.0, TOUCHES_WITHIN = 1.0, SEES_HER_COME = 0.6;
constexpr double ACCELERATION = 945.0, FRICTION = 1640.0, PLACES_EVERY = 4.0;
constexpr int HALVINGS = 6, WALKS_IN_STEPS = 10, WALKS_PAST_ITS_WAY = 3;
enum { NONE, BACK, FRONT_OR_SIDE };
inline double mn(double a, double b) { return a < b ? a : b; }
inline double mx(double a, double b) { return a > b ? a : b; }
inline double cl(double v, double lo, double hi) { return v < lo ? lo : (v > hi ? hi : v); }
}

double NativeWayPastHer::Her::reach_of_it() const {
	return has_pram ? mx(BODY, (double)at.distance_to(pram_at) + pram_radius) : BODY;
}
Vector2 NativeWayPastHer::core_extents(Vector2 h) const {
	double pace = h != Vector2() ? (double)h.length() / (double)Vector2(h.x, (double)h.y / up_the_screen).length() : 1.0;
	return Vector2((double)vehicle_core.x * pace, (double)vehicle_core.y * (1.0 * up_the_screen) / pace);
}
void NativeWayPastHer::add(Vector2 from, Vector2 heading, double length) {
	Vector2 core = core_extents(heading);
	pieces.push_back({ from, heading, length, way_length, core + Vector2(rounding, rounding), core, NAN });
}
void NativeWayPastHer::use_vehicle(Vector2 p_core, double p_rounding, double p_up, double p_hard, double p_gently, double p_crawl) {
	vehicle_core = p_core;
	rounding = p_rounding;
	up_the_screen = p_up;
	vehicle_reach = (double)p_core.length() + p_rounding;
	hard = p_hard;
	gently = p_gently;
	crawl = p_crawl;
}
void NativeWayPastHer::begin() {
	pieces.clear();
	crossings.clear();
	way_length = 0;
	has_arcs = onto_up = onto_across = holds_ = has_no_pace = false;
	pace_ = room_ = INFINITY;
	may_set_off_ = true;
}
void NativeWayPastHer::passes(Vector2 p_at, Vector2 p_heading) {
	arcs = has_arcs ? arcs.expand(p_at) : Rect2(p_at, Vector2());
	has_arcs = true;
	add(p_at, p_heading, 0.0);
	way_length += PLACES_EVERY;
}
void NativeWayPastHer::turns_onto(bool p_runs_up) {
	onto_up = onto_up || p_runs_up;
	onto_across = onto_across || !p_runs_up;
}
void NativeWayPastHer::her_at(Vector2 p_at, Vector2 p_pram_at, double p_pram_radius, Vector2 p_going) {
	her = { p_at, p_pram_at, p_pram_radius, p_pram_at != Vector2(INFINITY, INFINITY), 0.0 };
	her.reach = her.reach_of_it();
	going = p_going;
}
void NativeWayPastHer::comes_near(Rect2 p_ground, bool p_runs_up, double p_hers_in, bool p_wants, bool p_is_on_it) {
	crossings.push_back({ p_ground, p_runs_up, p_wants, p_is_on_it, p_hers_in });
}

// ---- brakes
double NativeWayPastHer::stands_in(double s) const { return s > NOTICES_WITHIN ? crawl + hard * (s - NOTICES_WITHIN) : 0.0; }
double NativeWayPastHer::stands_after(double v) const { return NOTICES_WITHIN + mx(0.0, v - crawl) / hard; }
double NativeWayPastHer::stands_within(double road) const {
	if (road <= 0.0) {
		return 0.0;
	}
	double notices = hard * NOTICES_WITHIN;
	return Math::sqrt(notices * notices + crawl * crawl + 2.0 * hard * road) - notices;
}
double NativeWayPastHer::comes_down_to(double speed, double road) const { return Math::sqrt(speed * speed + 2.0 * gently * road); }

// ---- her
double NativeWayPastHer::seconds_to_cover(double way, double pace, double quickness) const {
	if (way <= 0.0) {
		return 0.0;
	}
	double speeding = (RUN_SPEED - pace) / quickness;
	double covered = (pace + RUN_SPEED) * 0.5 * speeding;
	if (way >= covered) {
		return speeding + (way - covered) / RUN_SPEED;
	}
	return (Math::sqrt(pace * pace + 2.0 * quickness * way) - pace) / quickness;
}
double NativeWayPastHer::reaches_in(double s, double turned, double pace, double quickness) const {
	double speeding = mn(s, (RUN_SPEED - pace) / quickness);
	double covered = pace * speeding + quickness * speeding * speeding * 0.5 + RUN_SPEED * (s - speeding);
	if (!her.has_pram) {
		return covered + BODY;
	}
	double left = mx(0.0, turned - TURNS_AT * s);
	return covered + mx(BODY, (double)her.at.distance_to(her.pram_at) * Math::cos(left) + her.pram_radius);
}
double NativeWayPastHer::seconds_to_reach(double way, Vector2 toward) const {
	Vector2 faces = her.has_pram ? her.at.direction_to(her.pram_at) : toward;
	double turned = Math::abs((double)faces.angle_to(toward));
	double pace = cl((double)going.dot(toward), 0.0, RUN_SPEED);
	double quickness = going == Vector2() ? ACCELERATION
										  : Math::lerp(FRICTION, ACCELERATION, mx((double)going.normalized().dot(toward.normalized()), 0.0));
	double now = reaches_in(0.0, turned, pace, quickness);
	if (now >= way) {
		return 0.0;
	}
	double soonest = seconds_to_cover(way - her.reach, pace, quickness);
	double latest = seconds_to_cover(way - now, pace, quickness);
	for (int i = 0; i < HALVINGS; i++) {
		double m = (soonest + latest) * 0.5;
		if (reaches_in(m, turned, pace, quickness) >= way) {
			latest = m;
		} else {
			soonest = m;
		}
	}
	return soonest;
}

// ---- touching her
static inline Vector2 seen_from(Vector2 at, Vector2 heading, Vector3 c) { return (Vector2(c.x, c.y) - at).rotated(-heading.angle()); }
double NativeWayPastHer::gap_to(Vector2 local, double radius, Vector2 core) const {
	Vector2 beyond = local.abs() - core;
	double outside = beyond.max(Vector2()).length();
	return (outside > 0.0 ? outside : mn(0.0, mx((double)beyond.x, (double)beyond.y))) - rounding - radius;
}
int NativeWayPastHer::side_touched(Vector2 at, Vector2 heading, Vector2 core, const Her &h) const {
	int found = NONE;
	for (int i = 0; i < h.circles(); i++) {
		Vector3 c = h.circle(i);
		Vector2 local = seen_from(at, heading, c);
		if (gap_to(local, c.z, core) > TOUCHES_WITHIN) {
			continue;
		}
		if (!is_behind(local, core)) {
			return FRONT_OR_SIDE;
		}
		found = BACK;
	}
	return found;
}
double NativeWayPastHer::straight_on_until(Vector2 at, Vector2 heading, Vector2 core, const Her &h) const {
	double least = INFINITY;
	for (int i = 0; i < h.circles(); i++) {
		Vector3 c = h.circle(i);
		Vector2 local = seen_from(at, heading, c);
		double reach = rounding + (double)c.z + TOUCHES_WITHIN;
		double beside = mx(0.0, Math::abs((double)local.y) - (double)core.y);
		if (beside > reach || is_behind(local, core)) {
			continue;
		}
		double round_of_it = Math::sqrt(reach * reach - beside * beside);
		if (local.x < -core.x - round_of_it) {
			continue;
		}
		least = mn(least, mx(0.0, (double)local.x - (double)core.x - round_of_it));
	}
	return least;
}
bool NativeWayPastHer::is_past(Vector2 at, Vector2 heading, Vector2 core) const {
	for (int i = 0; i < her.circles(); i++) {
		if (!is_behind(seen_from(at, heading, her.circle(i)), core)) {
			return false;
		}
	}
	return true;
}
double NativeWayPastHer::seconds_until_against(Vector2 low, Vector2 high, Vector2 at, Vector2 heading) const {
	Vector2 local = (her.at - at).rotated(-heading.angle());
	Vector2 nearest = at + local.clamp(low, high).rotated(heading.angle()) - her.at;
	return seconds_to_reach((double)nearest.length() - rounding - TOUCHES_WITHIN, nearest.normalized());
}
double NativeWayPastHer::clear_beside(Vector2 at, Vector2 heading, Vector2 half) const {
	double across = Math::abs((double)(her.at - at).dot(heading.orthogonal()));
	return mx(0.0, across - (double)half.y - her.reach - TOUCHES_WITHIN);
}
static Vector2 straight_out(Vector2 local, Vector2 core) {
	Vector2 away = local - local.clamp(-core, core);
	if (away != Vector2()) {
		return away.normalized();
	}
	Vector2 left = core - local.abs();
	return left.y <= left.x ? Vector2(0.0, local.y >= 0.0 ? 1.0 : -1.0) : Vector2(local.x >= 0.0 ? 1.0 : -1.0, 0.0);
}
NativeWayPastHer::Her NativeWayPastHer::pushed_off(Vector2 at, Vector2 heading, Vector2 core, const Her &h) const {
	Her off = h;
	for (int i = 0; i < h.circles(); i++) {
		Vector3 c = off.circle(i);
		Vector2 local = seen_from(at, heading, c);
		double into = gap_to(local, c.z, core);
		if (into < 0.0) {
			off = off.moved_to(off.at - straight_out(local, core).rotated(heading.angle()) * into);
		}
	}
	return off;
}

// ---- the way
Vector2 NativeWayPastHer::over(const Piece &p, const Rect2 &ground, Vector2 half) const {
	Vector2 along = p.heading.abs();
	Vector2 reaches((double)along.x * half.x + (double)along.y * half.y, (double)along.y * half.x + (double)along.x * half.y);
	if (p.length == 0.0) {
		return Rect2(ground.position - reaches, ground.size + reaches * 2.0).has_point(p.from) ? Vector2() : Vector2(0.0, -1.0);
	}
	double enters = 0.0, leaves = p.length;
	Vector2 end = ground.get_end();
	for (int a = 0; a < 2; a++) {
		double low = (double)ground.position[a] - (double)reaches[a], high = (double)end[a] + (double)reaches[a], step = p.heading[a];
		double from = p.from[a];
		if (Math::abs(step) < 0.001) {
			if (from <= low || from >= high) {
				return Vector2(0.0, -1.0);
			}
			continue;
		}
		double one = (low - from) / step, other = (high - from) / step;
		enters = mx(enters, mn(one, other));
		leaves = mn(leaves, mx(one, other));
	}
	return Vector2(enters, leaves);
}
bool NativeWayPastHer::way_touches(const Her &h, double road) const {
	for (const Piece &p : pieces) {
		double left = mn(p.length, road - p.begins);
		if (left < 0.0) {
			return false;
		}
		if (straight_on_until(p.place(0.0), p.heading, p.core, h) <= left) {
			return true;
		}
	}
	return false;
}
bool NativeWayPastHer::meets_her(double road) const {
	if (way_touches(her, road)) {
		return true;
	}
	double pace = going.length();
	if (pace < 1.0) { // VehicleTouch.MOVES_FROM: where_she_walks() is empty
		return false;
	}
	const Piece &here = pieces[0];
	Vector2 at = here.place(0.0);
	auto out_of_reach = [&](double way, double within) {
		for (int i = 0; i < her.circles(); i++) {
			Vector3 c = her.circle(i);
			if ((double)at.distance_to(Vector2(c.x, c.y)) <= way + vehicle_reach + (double)c.z + within) {
				return false;
			}
		}
		return true;
	};
	bool slides = !out_of_reach(pace * SEES_HER_COME, 0.0), comes_to_it = !out_of_reach(pace * SEES_HER_COME, TOUCHES_WITHIN);
	Her last = her;
	for (int i = 0; i < WALKS_IN_STEPS; i++) {
		last = last.moved_to(last.at + going * (SEES_HER_COME / WALKS_IN_STEPS));
		if (slides) {
			last = pushed_off(at, here.heading, here.core, last);
		}
		if ((comes_to_it && side_touched(at, here.heading, here.core, last) == FRONT_OR_SIDE) || ((i % WALKS_PAST_ITS_WAY == WALKS_PAST_ITS_WAY - 1 || i == WALKS_IN_STEPS - 1) && way_touches(last, road))) {
			return true;
		}
	}
	return false;
}

// ---- the question
double NativeWayPastHer::seconds_at(const Piece &p, double on, double sooner_no) const {
	Vector2 at = p.place(on);
	if (side_touched(at, p.heading, p.core, her) == BACK) {
		return INFINITY;
	}
	return mx(sooner_no, seconds_until_against(-p.core, p.core, at, p.heading));
}
double NativeWayPastHer::tightest(const Piece &p, double first, double last, double at_last, double sooner_no) const {
	double near_ = first, far_ = last;
	if (stands_in(at_last) >= stands_within(p.begins + far_)) {
		return stands_in(at_last);
	}
	for (int i = 0; i < (far_ > near_ ? HALVINGS : 0); i++) {
		double m = (near_ + far_) * 0.5;
		if (stands_in(seconds_at(p, m, sooner_no)) >= stands_within(p.begins + m)) {
			near_ = m;
		} else {
			far_ = m;
		}
	}
	return stands_within(p.begins + near_);
}
bool NativeWayPastHer::stands_before_her(const Piece &p, double on, double sooner_no) const {
	double there = mx(sooner_no, seconds_until_against(Vector2(0.0, -p.core.y), p.core, p.place(on), p.heading));
	return stands_in(there) >= stands_within(p.begins + on);
}
double NativeWayPastHer::before_she_is_in_front(const Piece &p, Vector2 ov, double sooner_no) const {
	double near_ = ov.x, far_ = ov.y;
	if (stands_before_her(p, far_, sooner_no)) {
		return INFINITY;
	}
	for (int i = 0; i < (far_ > near_ ? HALVINGS : 0); i++) {
		double m = (near_ + far_) * 0.5;
		if (stands_before_her(p, m, sooner_no)) {
			near_ = m;
		} else {
			far_ = m;
		}
	}
	return stands_within(p.begins + near_);
}
void NativeWayPastHer::ask_one(const Crossing &c) {
	Rect2 ground = c.ground;
	if (c.is_on_it) {
		Vector2 along = c.runs_up ? Vector2(0, 1) : Vector2(1, 0);
		for (int i = 0; i < her.circles(); i++) {
			Vector3 k = her.circle(i);
			Vector2 m = c.nearest_to(Vector2(k.x, k.y)) * (Vector2(1, 1) - along) + Vector2(k.x, k.y) * along;
			ground = ground.expand(m - along * k.z).expand(m + along * k.z);
		}
	}
	double comes_over_it = INFINITY;
	Rect2 leans_over = c.ground.grow(her.reach + STANDS_SHORT);
	bool places = !has_arcs || arcs.grow(vehicle_reach).intersects(leans_over);
	for (const Piece &p : pieces) {
		if (!places && !(p.length > 0.0)) {
			continue;
		}
		Vector2 ov = over(p, ground, p.half);
		if (ov.x <= ov.y) {
			comes_over_it = p.begins + (double)ov.x;
			break;
		}
	}
	if (comes_over_it == INFINITY) {
		return;
	}
	double hers_in = (c.runs_up ? onto_up : onto_across) ? 0.0 : c.hers_in;
	if (hers_in == INFINITY || (hers_in > 0.0 && stands_in(hers_in) >= FASTEST)) {
		return;
	}
	Vector2 to_it = c.nearest_to(her.at) - her.at;
	double sooner_no = mx(hers_in, to_it == Vector2() ? 0.0 : seconds_to_reach(mx(0.0, (double)to_it.length() - her.reach), to_it.normalized()));
	bool is_past_her = true, no_pace = false;
	double goes_on_at = 0.0;
	for (Piece &p : pieces) {
		bool is_a_place = p.length == 0.0;
		if ((!places && !(p.length > 0.0)) || (is_a_place && p.begins < goes_on_at)) {
			continue;
		}
		Vector2 ov = over(p, leans_over, p.half);
		if (ov.x > ov.y) {
			continue;
		}
		double ahead = (her.at - p.place(0.0)).dot(p.heading);
		double level = cl(ahead - (double)p.half.x + (double)p.half.y, ov.x, ov.y);
		if (is_past(p.place(ov.x), p.heading, p.core)) {
			pace_ = mn(pace_, before_she_is_in_front(p, ov, sooner_no));
			continue;
		}
		is_past_her = false;
		double nearest = cl(ahead, ov.x, level);
		double gap = (double)p.place(nearest).distance_to(her.at) - vehicle_reach - her.reach;
		if (gap > 0.0 && stands_in(gap / RUN_SPEED) >= FASTEST) {
			continue;
		}
		double soonest;
		if (is_a_place) {
			if (Math::is_nan(p.touched)) {
				p.touched = seconds_at(p, 0.0, 0.0);
			}
			soonest = mx(sooner_no, p.touched);
		} else {
			soonest = seconds_at(p, level, sooner_no);
		}
		no_pace = no_pace || soonest <= NOTICES_WITHIN;
		pace_ = mn(pace_, comes_down_to(stands_in(soonest), p.begins + level));
		if (is_a_place) {
			double needs = stands_after(mn(pace_, FASTEST));
			goes_on_at = soonest < INFINITY ? p.begins + (soonest - needs) * NEARS_HER_AT : 0.0;
		} else if (mx(stands_in(soonest), stands_within(p.begins + (double)ov.x)) < mn(pace_, FASTEST)) {
			pace_ = mn(pace_, tightest(p, ov.x, level, soonest, sooner_no));
		}
	}
	if (is_past_her || hers_in > 0.0) {
		return;
	}
	holds_ = holds_ || c.wants;
	has_no_pace = has_no_pace || no_pace;
	if (c.is_on_it) {
		const Piece &here = pieces[0];
		Vector2 side = here.heading.orthogonal();
		bool walks_off = clear_beside(here.place(0.0), here.heading, here.half) > 0.0 && (double)(her.at - here.place(0.0)).dot(side) * (double)going.dot(side) > 0.0;
		if (!walks_off) {
			room_ = mn(room_, mx(0.0, comes_over_it - STANDS_SHORT));
		}
	}
}
void NativeWayPastHer::ask() {
	bool steps_out = false;
	for (const Crossing &c : crossings) {
		ask_one(c);
		steps_out = steps_out || c.is_on_it;
	}
	if (!steps_out && crawl > 0.0 && (has_no_pace || pace_ < crawl) && !meets_her(way_length)) {
		pace_ = mx(pace_, crawl);
		has_no_pace = false;
	}
	holds_ = holds_ || has_no_pace;
}

#ifdef NAPPY_COUNT
extern int64_t nappy_ops[256];
extern int64_t nappy_calls, nappy_slots, nappy_args;
#endif
// How often the interpreter was entered, the slots it laid out, the arguments, then every instruction by its number.
PackedInt64Array NativeWayPastHer::counts() {
	PackedInt64Array found;
#ifdef NAPPY_COUNT
	found.append(nappy_calls);
	found.append(nappy_slots);
	found.append(nappy_args);
	for (int64_t n : nappy_ops) {
		found.append(n);
	}
#endif
	return found;
}

void NativeWayPastHer::_bind_methods() {
	ClassDB::bind_static_method("NativeWayPastHer", D_METHOD("counts"), &NativeWayPastHer::counts);
	ClassDB::bind_method(D_METHOD("use_vehicle", "core", "rounding", "up_the_screen", "hard", "gently", "crawl"), &NativeWayPastHer::use_vehicle);
	ClassDB::bind_method(D_METHOD("begin"), &NativeWayPastHer::begin);
	ClassDB::bind_method(D_METHOD("goes_straight", "from", "heading", "length"), &NativeWayPastHer::goes_straight);
	ClassDB::bind_method(D_METHOD("passes", "at", "heading"), &NativeWayPastHer::passes);
	ClassDB::bind_method(D_METHOD("turns_onto", "runs_up"), &NativeWayPastHer::turns_onto);
	ClassDB::bind_method(D_METHOD("length"), &NativeWayPastHer::length);
	ClassDB::bind_method(D_METHOD("her_at", "at", "pram_at", "pram_radius", "going"), &NativeWayPastHer::her_at);
	ClassDB::bind_method(D_METHOD("comes_near", "ground", "runs_up", "hers_in", "wants", "is_on_it"), &NativeWayPastHer::comes_near);
	ClassDB::bind_method(D_METHOD("ask"), &NativeWayPastHer::ask);
	ClassDB::bind_method(D_METHOD("ask_to_set_off", "road"), &NativeWayPastHer::ask_to_set_off);
	ClassDB::bind_method(D_METHOD("pace"), &NativeWayPastHer::pace);
	ClassDB::bind_method(D_METHOD("room"), &NativeWayPastHer::room);
	ClassDB::bind_method(D_METHOD("holds_before_the_junction"), &NativeWayPastHer::holds_before_the_junction);
	ClassDB::bind_method(D_METHOD("may_set_off"), &NativeWayPastHer::may_set_off);
	ClassDB::bind_method(D_METHOD("has_no_pace_at_all"), &NativeWayPastHer::has_no_pace_at_all);
}
