#include "swarm_server.h"

#include <algorithm>
#include <cmath>
#include <limits>

#include <godot_cpp/classes/engine.hpp>
#include <godot_cpp/classes/geometry_instance3d.hpp>
#include <godot_cpp/classes/time.hpp>
#include <godot_cpp/core/class_db.hpp>

namespace {

constexpr double kTau = 6.28318530717958647692;
// After a hitch, drop simulation time rather than spiral trying to catch up.
constexpr int kMaxStepsPerFrame = 4;
// MultiMesh buffer layout: a 3x4 transform, then custom data (phase, flash, age, rooted). Between the two, for those
// drawn as pictures, a colour that says where the picture is (figure_pictures.h).
constexpr int kFloatsPerInstance = 16;
constexpr int kFloatsPerPicture = 20;
// Drawn as pictures: how long a blow shows (s), slower than this it stands (m/s), and breaths a second then.
constexpr double kBlowShows = 0.35;
// How long before its blow it draws back, and from how far off (metres between the two of them).
constexpr double kDrawsBack = 0.3;
constexpr real_t kRushes = 1.6f;
// How near it is to whoever it goes for: 0, near enough to rush, right at him.
constexpr uint8_t kNear = 1;
constexpr uint8_t kAtHim = 2;
// This near its own goal it stands (m).
// How far over the ground, or under it, a blow along the ground still finds one that hovers.
constexpr real_t kReachesUp = 1.6f;
constexpr real_t kArrived = 0.3f;
constexpr real_t kStands = 0.35f;
constexpr double kBreaths = 0.5;
// Below these, a distance or speed counts as zero.
constexpr real_t kTiny = 1e-5f;
constexpr real_t kFacingSpeed = 0.05f;
// How fast an enemy thrown up comes down (m/s²).
constexpr real_t kGravity = 22.0f;
// A plate stops what comes from about 75 degrees either side of straight ahead;
// what breaks it keeps this share of itself, and staggers whoever held it.
constexpr real_t kPlateCosine = 0.25f;
constexpr double kPlateShare = 0.4;
constexpr double kPlateStagger = 0.8;

// A fixed direction per slot, for pushes between coincident points.
Vector2 fallback_direction(int p_index) {
	const real_t angle = real_t(p_index) * 2.39996323f; // Golden angle spreads neighbors apart.
	return Vector2(std::cos(angle), std::sin(angle));
}

} // namespace

SwarmServer::SwarmServer() :
		rng(std::random_device{}()) {
	worth_without.fill(1.0);
	worths.fill(0);
	_allocate();
}

void SwarmServer::_ready() {
	if (Engine::get_singleton()->is_editor_hint()) {
		set_process(false);
		set_physics_process(false);
		return;
	}
	if (tuning.is_null()) {
		ERR_PRINT("SwarmServer has no tuning; it will not simulate.");
	}
	set_process(true);
	set_physics_process(true);
}

void SwarmServer::_physics_process(double p_delta) {
	if (tuning.is_null() || tuning->get_step_rate() <= 0.0) {
		return;
	}
	if (frozen) {
		// Hold the drawn positions still: nothing between two steps to blend.
		for (int i = 0; i < capacity; ++i) {
			previous_position[i] = position[i];
		}
		accumulator = 0.0;
		last_tick_ms = 0.0;
		return;
	}
	const uint64_t start = Time::get_singleton()->get_ticks_usec();
	const double step = _step_length();
	// Rebuild the flow field only on ticks with no step, so the two costs never
	// land in the same tick (steps run at half the physics rate).
	_update_flow(p_delta, accumulator + p_delta + 1e-9 >= step);
	accumulator += p_delta;
	int steps = 0;
	while (accumulator + 1e-9 >= step && steps < kMaxStepsPerFrame) {
		_step(step);
		accumulator -= step;
		++steps;
	}
	if (accumulator >= step) {
		accumulator = std::fmod(accumulator, step);
	}
	last_tick_ms = double(Time::get_singleton()->get_ticks_usec() - start) / 1000.0;
}

// How far the render frame sits between the last two steps, including the
// time since the last physics tick. A slowed world has as many ticks, each
// of them shorter.
real_t SwarmServer::_seen_alpha() const {
	Engine *engine = Engine::get_singleton();
	const double since_tick = engine->get_physics_interpolation_fraction() * engine->get_time_scale() / engine->get_physics_ticks_per_second();
	return real_t(std::clamp((accumulator + since_tick) / _step_length(), 0.0, 1.0));
}

void SwarmServer::_process(double p_delta) {
	if (tuning.is_null() || tuning->get_step_rate() <= 0.0) {
		return;
	}
	const double step = _step_length();
	const real_t alpha = _seen_alpha();
	const double flash_time = tuning->get_hit_flash_time();
	const double root_fade = tuning->get_root_fade_time();

	std::vector<float *> writers(types.size());
	for (size_t t = 0; t < types.size(); ++t) {
		writers[t] = types[t].buffer.ptrw();
		types[t].drawn = 0;
	}
	// Everybody drawn as pictures first says which one, so that the missing ones are drawn together.
	if (pictures.is_valid()) {
		for (int i = 0; i < capacity; ++i) {
			if (alive[i] && types[type_index[i]].figure >= 0) {
				_want_picture(i, types[type_index[i]], previous_position[i].lerp(position[i], alpha), p_delta);
			}
		}
		pictures->draw_wanted();
	}
	for (int i = 0; i < capacity; ++i) {
		if (!alive[i]) {
			continue;
		}
		TypeSlot &slot = types[type_index[i]];
		float *w = writers[type_index[i]] + slot.drawn * slot.floats;
		const Vector3 p = previous_position[i].lerp(position[i], alpha);
		if (slot.figure >= 0) {
			if (wanted[i] == 0 || !pictures->place_wanted(wanted[i], shown[i], w + kFloatsPerInstance - 4)) {
				continue;
			}
			waited[i] = shown[i] == wanted[i] ? 0 : uint8_t(std::min(int(waited[i]) + 1, 250));
		}
		++slot.drawn;
		// Yaw about Y so the mesh's +Z (its front) points along facing.
		const float s = std::sin(facing[i]);
		const float c = std::cos(facing[i]);
		w[0] = c;
		w[1] = 0.0f;
		w[2] = s;
		w[3] = p.x;
		w[4] = 0.0f;
		w[5] = 1.0f;
		w[6] = 0.0f;
		w[7] = p.y;
		w[8] = -s;
		w[9] = 0.0f;
		w[10] = c;
		w[11] = p.z;
		w += slot.floats - kFloatsPerInstance;
		w[12] = phase[i];
		w[13] = flash_time > 0.0 ? float(hit_flash[i] / flash_time) : 0.0f;
		w[14] = float(shown_age(i, alpha));
		// Rooted amount: 1 while rooted, easing to 0 over the root's last root_fade_time;
		// plus 10 while a commander's buff holds and 20 while infected (the shader unpacks them).
		float rooted = 0.0f;
		if (root_time[i] > 0.0) {
			rooted = root_fade > 0.0 ? float(std::min(1.0, root_time[i] / root_fade)) : 1.0f;
		}
		w[15] = rooted + (buff_time[i] > 0.0 ? 10.0f : 0.0f) + (infected[i] ? 20.0f : 0.0f);
	}
	for (TypeSlot &slot : types) {
		slot.multimesh->set_buffer(slot.buffer);
		slot.multimesh->set_visible_instance_count(slot.drawn);
	}
}

// What somebody looks like now, from where the eye is: which of his figure's
// pictures. His legs go by the metre, not by the clock.
void SwarmServer::_want_picture(int p_index, const TypeSlot &p_slot, const Vector3 &p_at, double p_delta) {
	const int i = p_index;
	const real_t pace = Vector2(velocity[i].x, velocity[i].z).length();
	const double stride = p_slot.type->get_stride();
	const bool helpless = air[i] > 0.0f || stagger_time[i] > 0.0;
	// Whoever is right at him stands there, however hard it pushes.
	const bool walks = !helpless && root_time[i] <= 0.0 && pace > kStands && strikes_soon[i] < kAtHim;
	if (walks && stride > 0.0 && !frozen) {
		phase[i] = float(std::fmod(phase[i] + kTau * pace * p_delta / stride, kTau));
	}
	FigurePictures::Doing now = FigurePictures::DOING_STAND;
	double share = age[i] * kBreaths + phase[i] / kTau;
	if (helpless) {
		now = FigurePictures::DOING_THROWN;
	} else if (since_blow[i] < kBlowShows) {
		now = FigurePictures::DOING_STRIKE;
		share = since_blow[i] / kBlowShows;
	} else if (strikes_soon[i] && contact_cooldown[i] < kDrawsBack) {
		now = walks ? FigurePictures::DOING_RUSH : FigurePictures::DOING_READY;
		share = walks ? phase[i] / kTau : std::clamp(1.0 - contact_cooldown[i] / kDrawsBack, 0.0, 0.999);
	} else if (walks) {
		now = FigurePictures::DOING_WALK;
		share = phase[i] / kTau;
	}
	if (own_pose[i] >= 0) {
		now = FigurePictures::Doing(own_pose[i]);
		share = 0.0;
	}
	doing[i] = uint8_t(now);
	if (!pictures->in_sight(p_at)) {
		wanted[i] = 0;
		return;
	}
	// A figure faces -Z; facing is measured from +Z.
	const int figure = _figure_of(i);
	pictures->view_of(figure, p_at, facing[i] + float(kTau * 0.5), 1.0f, seen[i]);
	// The nearest first, but nobody waits long.
	const float first = pictures->away(p_at) / float(1 + waited[i]);
	wanted[i] = pictures->want(figure, now, float(share), seen[i], first);
}

// --- API ---------------------------------------------------------------------

void SwarmServer::set_ground(const PackedFloat32Array &p_heights, const PackedByteArray &p_blocked, int p_width,
		int p_depth, double p_cell_size, const Vector2 &p_origin) {
	const int cells = p_width * p_depth;
	ERR_FAIL_COND_MSG(p_width <= 0 || p_depth <= 0 || p_cell_size <= 0.0, "Ground needs a positive size.");
	ERR_FAIL_COND_MSG(p_heights.size() != cells || p_blocked.size() != cells,
			vformat("Ground arrays must hold %d cells.", cells));

	ground_width = p_width;
	ground_depth = p_depth;
	ground_cell_size = real_t(p_cell_size);
	ground_origin = p_origin;
	ground_heights.assign(p_heights.ptr(), p_heights.ptr() + cells);
	ground_blocked.assign(p_blocked.ptr(), p_blocked.ptr() + cells);
	has_ground = true;

	const auto [low, high] = std::minmax_element(ground_heights.begin(), ground_heights.end());
	ground_bounds = AABB(Vector3(p_origin.x, *low - 2.0f, p_origin.y),
			Vector3(p_width * ground_cell_size, *high - *low + 4.0f, p_depth * ground_cell_size));
	for (TypeSlot &slot : types) {
		slot.multimesh->set_custom_aabb(ground_bounds);
	}
	grid_dirty = true;
	// Keep the window where it is (clamped onto the new ground) with fresh cells.
	if (flow_window.has_area()) {
		const Rect2i window = flow_window.intersection(Rect2i(0, 0, ground_width, ground_depth));
		if (window.has_area()) {
			_load_flow_window(window);
		} else {
			flow_window = Rect2i();
		}
	}
	flow_dirty = true;
}

void SwarmServer::set_target(Node3D *p_target) {
	target_id = p_target ? ObjectID(p_target->get_instance_id()) : ObjectID();
	flow_dirty = true;
}

void SwarmServer::set_mote_server(MoteServer *p_motes) {
	motes_id = p_motes ? ObjectID(p_motes->get_instance_id()) : ObjectID();
}

MoteServer *SwarmServer::get_mote_server() const {
	if (motes_id.is_null()) {
		return nullptr;
	}
	return Object::cast_to<MoteServer>(ObjectDB::get_instance(uint64_t(motes_id)));
}

Node3D *SwarmServer::get_target() const {
	if (target_id.is_null()) {
		return nullptr;
	}
	return Object::cast_to<Node3D>(ObjectDB::get_instance(uint64_t(target_id)));
}

int SwarmServer::spawn(const Ref<SwarmType> &p_type, const Vector3 &p_position, double p_hp_mult, double p_dmg_mult) {
	ERR_FAIL_COND_V_MSG(p_type.is_null(), -1, "spawn() needs a SwarmType.");
	if (free_slots.empty()) {
		return -1;
	}
	const int t = _type_index(p_type);
	const int i = free_slots.back();
	free_slots.pop_back();

	Vector3 p = p_position;
	p.y = _ground_height(p.x, p.z, p.y);
	position[i] = p;
	previous_position[i] = p;
	velocity[i] = Vector3();
	impulse[i] = Vector3();
	hp[i] = p_type->get_hp() * p_hp_mult;
	hp_mult[i] = p_hp_mult;
	dmg_mult[i] = p_dmg_mult;
	type_index[i] = t;
	std::uniform_real_distribution<double> speed_roll(p_type->get_speed_min(),
			std::max(p_type->get_speed_min(), p_type->get_speed_max()));
	speed[i] = speed_roll(rng);
	contact_cooldown[i] = 0.0;
	hit_flash[i] = 0.0;
	phase[i] = std::uniform_real_distribution<float>(0.0f, float(kTau))(rng);
	age[i] = 0.0;
	seen[i] = FigurePictures::View();
	shown[i] = 0;
	since_blow[i] = kBlowShows;
	strikes_soon[i] = 0;
	facing[i] = 0.0f;
	root_time[i] = 0.0;
	slow_mult[i] = 1.0;
	slow_time[i] = 0.0;
	lifetime[i] = 0.0;
	buff_time[i] = 0.0;
	buff_speed[i] = 1.0;
	buff_damage[i] = 1.0;
	infected[i] = 0;
	infect_age[i] = 0.0;
	blight_kill[i] = 0;
	stagger_time[i] = 0.0;
	air[i] = 0.0f;
	air_speed[i] = 0.0f;
	serial[i] = ++spawned;
	has_own_goal[i] = 0;
	leap_left[i] = 0.0;
	arts[i] = 0;
	hover[i] = 0.0f;
	hover_to[i] = 0.0f;
	hover_speed[i] = 0.0f;
	own_pose[i] = -1;
	own_figure[i] = StringName();
	hurt_mult[i] = 1.0;
	dull_striker[i] = 0;
	dull_mult[i] = 1.0;
	plate[i] = p_type->get_plate_breaks() > 0.0 ? 1 : 0;
	forget_enemy_taken(i);
	wander_dir[i] = Vector2();
	wander_time[i] = 0.0;
	if (Node3D *target = get_target()) {
		const Vector3 to = target->get_global_position() - p;
		if (Vector2(to.x, to.z).length() > kTiny) {
			facing[i] = std::atan2(to.x, to.z);
		}
	}
	alive[i] = 1;
	++alive_count;
	grid_dirty = true;
	return i;
}

int SwarmServer::apply_damage_in_radius(const Vector3 &p_center, double p_radius, double p_amount, int p_type) {
	int hits = 0;
	_for_each_near(p_center.x, p_center.z, real_t(p_radius) + max_radius, [&](int i) {
		const real_t reach = real_t(p_radius) + _radius(i);
		const Vector2 d(position[i].x - p_center.x, position[i].z - p_center.z);
		if (hp[i] > 0.0 && d.length_squared() <= reach * reach && !_off_ground(i, p_center.y)) {
			_hit(i, p_amount, p_type);
			++hits;
		}
	});
	return hits;
}

int SwarmServer::apply_damage_in_cone(const Vector3 &p_origin, const Vector3 &p_direction, double p_angle_deg,
		double p_range, double p_amount, int p_type) {
	const Vector2 forward = Vector2(p_direction.x, p_direction.z).normalized();
	ERR_FAIL_COND_V_MSG(forward.is_zero_approx(), 0, "Cone direction needs an XZ component.");
	const real_t min_cos = std::cos(real_t(p_angle_deg * 0.5 * kTau / 360.0));
	int hits = 0;
	_for_each_near(p_origin.x, p_origin.z, real_t(p_range) + max_radius, [&](int i) {
		if (hp[i] > 0.0 && _in_cone(i, p_origin, forward, min_cos, real_t(p_range))) {
			_hit(i, p_amount, p_type);
			++hits;
		}
	});
	return hits;
}

int SwarmServer::apply_root_in_cone(const Vector3 &p_origin, const Vector3 &p_direction, double p_angle_deg,
		double p_range, double p_duration) {
	const Vector2 forward = Vector2(p_direction.x, p_direction.z).normalized();
	ERR_FAIL_COND_V_MSG(forward.is_zero_approx(), 0, "Cone direction needs an XZ component.");
	const real_t min_cos = std::cos(real_t(p_angle_deg * 0.5 * kTau / 360.0));
	int rooted = 0;
	_for_each_near(p_origin.x, p_origin.z, real_t(p_range) + max_radius, [&](int i) {
		if (hp[i] > 0.0 && _in_cone(i, p_origin, forward, min_cos, real_t(p_range))) {
			// A new root never shortens one already running.
			root_time[i] = std::max(root_time[i], p_duration);
			impulse[i] = Vector3();
			++rooted;
		}
	});
	return rooted;
}

int SwarmServer::apply_slow_in_radius(const Vector3 &p_center, double p_radius, double p_factor, double p_duration) {
	int slowed = 0;
	_for_each_near(p_center.x, p_center.z, real_t(p_radius) + max_radius, [&](int i) {
		const real_t reach = real_t(p_radius) + _radius(i);
		const Vector2 d(position[i].x - p_center.x, position[i].z - p_center.z);
		if (hp[i] <= 0.0 || d.length_squared() > reach * reach || _off_ground(i, p_center.y)) {
			return;
		}
		// The strongest slow wins and an equal one extends it; a weaker one is
		// ignored while a stronger one runs.
		if (slow_time[i] <= 0.0 || p_factor < slow_mult[i]) {
			slow_mult[i] = p_factor;
			slow_time[i] = p_duration;
		} else if (p_factor == slow_mult[i]) {
			slow_time[i] = std::max(slow_time[i], p_duration);
		}
		++slowed;
	});
	return slowed;
}

int SwarmServer::kill_in_radius(const Vector3 &p_center, double p_radius, double p_max_mass) {
	std::vector<Death> deaths;
	_for_each_near(p_center.x, p_center.z, real_t(p_radius) + max_radius, [&](int i) {
		const Ref<SwarmType> &type = types[type_index[i]].type;
		const real_t reach = real_t(p_radius) + _radius(i);
		const Vector2 d(position[i].x - p_center.x, position[i].z - p_center.z);
		if (hp[i] > 0.0 && type->get_mass() <= p_max_mass && d.length_squared() <= reach * reach) {
			deaths.push_back({ type->get_id(), position[i], false, false });
			_free(i);
		}
	});
	for (const Death &death : deaths) {
		emit_signal("enemy_died", death.type_id, death.position, death.rewarded);
	}
	return int(deaths.size());
}

// --- awareness, lures, commanders, the disease ---------------------------------

void SwarmServer::set_use_awareness(bool p_use) {
	use_awareness = p_use;
	flow_dirty = true;
}

bool SwarmServer::is_using_awareness() const {
	return use_awareness;
}

void SwarmServer::set_known_position(const Vector3 &p_position) {
	known_position = p_position;
}

void SwarmServer::set_known(bool p_known) {
	if (p_known && !known) {
		flow_dirty = true;
	}
	known = p_known;
}

bool SwarmServer::is_known() const {
	return known;
}

Vector3 SwarmServer::get_goal_position() const {
	Vector3 goal;
	return _goal(goal) ? goal : Vector3(INFINITY, INFINITY, INFINITY);
}

bool SwarmServer::_goal(Vector3 &r_goal) const {
	if (use_awareness) {
		r_goal = known_position;
		return known;
	}
	Node3D *target = get_target();
	if (target == nullptr || !target->is_inside_tree()) {
		return false;
	}
	r_goal = target->get_global_position();
	return true;
}

bool SwarmServer::has_line_of_sight(const Vector3 &p_from, const Vector3 &p_to) const {
	if (!has_ground) {
		return true;
	}
	// Sample the segment every half cell; any blocked cell on it hides the far end.
	const Vector2 from(p_from.x, p_from.z);
	const Vector2 to(p_to.x, p_to.z);
	const real_t length = from.distance_to(to);
	const int samples = std::max(1, int(std::ceil(length / (ground_cell_size * 0.5f))));
	for (int k = 1; k < samples; ++k) {
		const Vector2 at = from.lerp(to, real_t(k) / real_t(samples));
		if (_blocked_at(at.x, at.y)) {
			return false;
		}
	}
	return true;
}

int SwarmServer::count_spotters_seeing(const Vector3 &p_position, double p_range_mult) const {
	int seen = 0;
	for (int i = 0; i < capacity; ++i) {
		if (!alive[i] || hp[i] <= 0.0) {
			continue;
		}
		const Ref<SwarmType> &type = types[type_index[i]].type;
		if (!type->get_spotter()) {
			continue;
		}
		const real_t range = real_t(type->get_sight_range() * p_range_mult);
		const Vector2 d(position[i].x - p_position.x, position[i].z - p_position.z);
		if (d.length_squared() <= range * range && has_line_of_sight(position[i], p_position)) {
			++seen;
		}
	}
	return seen;
}

void SwarmServer::set_lures(const PackedVector3Array &p_positions, const PackedFloat32Array &p_pull_radii,
		const PackedFloat32Array &p_body_radii) {
	ERR_FAIL_COND_MSG(p_pull_radii.size() != p_positions.size() || p_body_radii.size() != p_positions.size(),
			"Every lure needs a position, a pull radius and a body radius.");
	lures.resize(size_t(p_positions.size()));
	for (int k = 0; k < p_positions.size(); ++k) {
		lures[k] = { p_positions[k], real_t(p_pull_radii[k]), real_t(p_body_radii[k]), 0.0, 1 };
	}
}

void SwarmServer::set_lure_groups(const PackedInt32Array &p_groups) {
	ERR_FAIL_COND_MSG(p_groups.size() != int64_t(lures.size()), "Every lure needs a group.");
	for (int k = 0; k < p_groups.size(); ++k) {
		lures[k].group = p_groups[k];
	}
}

int SwarmServer::_lure_for(int p_index) const {
	const Ref<SwarmType> &type = types[type_index[p_index]].type;
	const int ignores = type->get_ignores_lures();
	const real_t thrown = real_t(type->get_throw_range());
	int best = -1;
	real_t best_dist_sq = INFINITY;
	for (size_t k = 0; k < lures.size(); ++k) {
		if ((lures[k].group & ignores) != 0 || lures[k].pull <= 0.0f) {
			continue;
		}
		const real_t pull = thrown > 0.0f ? std::max(lures[k].pull, thrown + lures[k].body) : lures[k].pull;
		const Vector2 d(position[p_index].x - lures[k].position.x, position[p_index].z - lures[k].position.z);
		const real_t dist_sq = d.length_squared();
		if (dist_sq <= pull * pull && dist_sq < best_dist_sq) {
			best = int(k);
			best_dist_sq = dist_sq;
		}
	}
	return best;
}

PackedInt32Array SwarmServer::get_commander_slots() const {
	PackedInt32Array slots;
	for (int i = 0; i < capacity; ++i) {
		if (alive[i] && hp[i] > 0.0 && types[type_index[i]].type->is_commander()) {
			slots.push_back(i);
		}
	}
	return slots;
}

Vector3 SwarmServer::find_nearest_of_tier(const Vector3 &p_center, double p_radius, int p_tier) {
	int best = -1;
	real_t best_dist_sq = real_t(p_radius * p_radius);
	_for_each_near(p_center.x, p_center.z, real_t(p_radius), [&](int i) {
		if (hp[i] <= 0.0 || types[type_index[i]].type->get_tier() != p_tier) {
			return;
		}
		const Vector2 d(position[i].x - p_center.x, position[i].z - p_center.z);
		const real_t dist_sq = d.length_squared();
		if (dist_sq < best_dist_sq || (best < 0 && dist_sq == best_dist_sq)) {
			best = i;
			best_dist_sq = dist_sq;
		}
	});
	return best >= 0 ? position[best] : Vector3(INFINITY, INFINITY, INFINITY);
}

bool SwarmServer::is_enemy_buffed(int p_index) const {
	ERR_FAIL_INDEX_V(p_index, capacity, false);
	return alive[p_index] && buff_time[p_index] > 0.0;
}

int SwarmServer::infect_in_radius(const Vector3 &p_center, double p_radius) {
	int newly = 0;
	_for_each_near(p_center.x, p_center.z, real_t(p_radius) + max_radius, [&](int i) {
		const real_t reach = real_t(p_radius) + _radius(i);
		const Vector2 d(position[i].x - p_center.x, position[i].z - p_center.z);
		if (hp[i] > 0.0 && !infected[i] && d.length_squared() <= reach * reach) {
			_infect(i, _full_steps());
			++newly;
		}
	});
	return newly;
}

Vector3 SwarmServer::find_nearest_uninfected(const Vector3 &p_center, double p_radius) {
	int best = -1;
	real_t best_dist_sq = real_t(p_radius * p_radius);
	_for_each_near(p_center.x, p_center.z, real_t(p_radius), [&](int i) {
		if (hp[i] <= 0.0 || infected[i]) {
			return;
		}
		const Vector2 d(position[i].x - p_center.x, position[i].z - p_center.z);
		const real_t dist_sq = d.length_squared();
		if (dist_sq < best_dist_sq || (best < 0 && dist_sq == best_dist_sq)) {
			best = i;
			best_dist_sq = dist_sq;
		}
	});
	return best >= 0 ? position[best] : Vector3(INFINITY, INFINITY, INFINITY);
}

void SwarmServer::_infect(int p_index, int p_steps) {
	infected[p_index] = 1;
	infect_age[p_index] = 0.0;
	infect_steps[p_index] = p_steps;
	// A little sooner the first time, and not all at the same moment.
	const double interval = tuning.is_valid() ? tuning->get_blight_spread_interval() : 0.0;
	infect_pass[p_index] = interval > 0.0 ? interval * std::uniform_real_distribution<double>(0.6, 0.9)(rng) : 0.0;
	++infected_count;
}

int SwarmServer::_full_steps() const {
	const int steps = tuning.is_valid() ? tuning->get_blight_max_steps() : 0;
	return steps > 0 ? steps : std::numeric_limits<int>::max();
}

bool SwarmServer::_stands(int p_index) const {
	return p_index >= 0 && p_index < capacity && alive[p_index] && hp[p_index] > 0.0;
}

int SwarmServer::get_infected_count() const {
	return infected_count;
}

bool SwarmServer::is_enemy_infected(int p_index) const {
	ERR_FAIL_INDEX_V(p_index, capacity, false);
	return alive[p_index] && infected[p_index] != 0;
}

PackedVector3Array SwarmServer::bloom_in_radius(const Vector3 &p_center, double p_radius, double p_base,
		double p_per_second, double p_age_cap, double p_splash_radius, double p_splash_mult) {
	std::vector<int> burst;
	_for_each_near(p_center.x, p_center.z, real_t(p_radius) + max_radius, [&](int i) {
		const real_t reach = real_t(p_radius) + _radius(i);
		const Vector2 d(position[i].x - p_center.x, position[i].z - p_center.z);
		if (hp[i] > 0.0 && infected[i] && d.length_squared() <= reach * reach) {
			burst.push_back(i);
		}
	});
	PackedVector3Array at;
	at.resize(int64_t(burst.size()));
	std::vector<double> amount(burst.size());
	// Every burst is sized and its infection spent before any damage lands, so order doesn't matter.
	for (size_t k = 0; k < burst.size(); ++k) {
		const int i = burst[k];
		amount[k] = p_base + p_per_second * std::clamp(infect_age[i], 0.0, std::max(p_age_cap, 0.0));
		at.set(int64_t(k), position[i]);
		infected[i] = 0;
		infect_age[i] = 0.0;
		--infected_count;
	}
	const real_t splash = real_t(p_splash_radius);
	for (size_t k = 0; k < burst.size(); ++k) {
		const int i = burst[k];
		if (hp[i] > 0.0) {
			_blight_hit(i, amount[k]);
		}
		if (splash <= 0.0f || p_splash_mult <= 0.0) {
			continue;
		}
		const Vector3 c = at[int64_t(k)];
		_for_each_near(c.x, c.z, splash + max_radius, [&](int j) {
			if (j == i || hp[j] <= 0.0) {
				return;
			}
			const real_t reach = splash + _radius(j);
			const Vector2 d(position[j].x - c.x, position[j].z - c.z);
			if (d.length_squared() <= reach * reach) {
				_blight_hit(j, amount[k] * p_splash_mult);
			}
		});
	}
	return at;
}

void SwarmServer::_blight_hit(int p_index, double p_amount) {
	const Ref<SwarmType> &type = types[type_index[p_index]].type;
	const int tier = std::clamp(type->get_tier(), 0, 1);
	hp[p_index] -= _dulled(p_index, p_amount * blight_dps_mult * type->get_resist(SwarmType::DAMAGE_BLIGHT) * tier_damage_mult[tier],
			blight_striker);
	hit_flash[p_index] = tuning.is_valid() ? tuning->get_hit_flash_time() : 0.0;
	if (hp[p_index] <= 0.0) {
		blight_kill[p_index] = 1;
	}
}

void SwarmServer::set_blight_floor(double p_share) {
	blight_floor = std::clamp(p_share, 0.0, 1.0);
}

double SwarmServer::get_blight_floor() const {
	return blight_floor;
}

void SwarmServer::_apply_commanders(double p_dt) {
	for (int i = 0; i < capacity; ++i) {
		if (alive[i] && buff_time[i] > 0.0) {
			buff_time[i] -= p_dt;
			if (buff_time[i] <= 0.0) {
				buff_time[i] = 0.0;
				buff_speed[i] = 1.0;
				buff_damage[i] = 1.0;
			}
		}
	}
	const double linger = std::max(tuning->get_commander_buff_linger(), p_dt);
	for (int i = 0; i < capacity; ++i) {
		if (!alive[i] || hp[i] <= 0.0) {
			continue;
		}
		const Ref<SwarmType> &type = types[type_index[i]].type;
		if (!type->is_commander()) {
			continue;
		}
		const real_t radius = real_t(type->get_commander_radius());
		const Vector3 at = position[i];
		_for_each_near(at.x, at.z, radius + max_radius, [&](int j) {
			if (j == i || hp[j] <= 0.0) {
				return;
			}
			const Vector2 d(position[j].x - at.x, position[j].z - at.z);
			if (d.length_squared() > radius * radius) {
				return;
			}
			// The strongest aura wins where they overlap.
			buff_time[j] = linger;
			buff_speed[j] = std::max(buff_speed[j], type->get_commander_speed_mult());
			buff_damage[j] = std::max(buff_damage[j], type->get_commander_damage_mult());
		});
	}
}

void SwarmServer::_apply_blight(double p_dt) {
	if (infected_count == 0) {
		return;
	}
	const double incubation = tuning->get_blight_incubation();
	const double dps = tuning->get_blight_dps() * blight_dps_mult;
	const real_t spread = real_t(tuning->get_blight_spread_radius());
	const double chance = std::clamp(tuning->get_blight_spread_rate() * blight_spread_mult * p_dt, 0.0, 1.0);
	const double interval = tuning->get_blight_spread_interval();
	std::uniform_real_distribution<double> roll(0.0, 1.0);
	for (int i = 0; i < capacity; ++i) {
		if (!alive[i] || !infected[i] || hp[i] <= 0.0) {
			continue;
		}
		infect_age[i] += p_dt;
		if (infect_age[i] < incubation) {
			continue;
		}
		if (dps > 0.0) {
			const double drain = _dulled(
					i, dps * p_dt * types[type_index[i]].type->get_resist(SwarmType::DAMAGE_BLIGHT), blight_striker);
			if (blight_floor > 0.0) {
				// Held to a floor: the disease wears them down and the bloom finishes them.
				const double floor_hp = blight_floor * types[type_index[i]].type->get_hp() * hp_mult[i];
				if (hp[i] > floor_hp) {
					hp[i] = std::max(hp[i] - drain, floor_hp);
				}
			} else {
				hp[i] -= drain;
				if (hp[i] <= 0.0) {
					blight_kill[i] = 1;
				}
			}
		}
		if (spread <= 0.0f || infect_steps[i] <= 0) {
			continue;
		}
		const Vector3 at = position[i];
		if (interval > 0.0) {
			infect_pass[i] -= p_dt * blight_spread_mult;
			if (infect_pass[i] > 0.0) {
				continue;
			}
			infect_pass[i] = interval;
			int next = -1;
			real_t nearest = INFINITY;
			_for_each_near(at.x, at.z, spread + max_radius, [&](int j) {
				if (j == i || infected[j] || hp[j] <= 0.0) {
					return;
				}
				const real_t gap = Vector2(position[j].x - at.x, position[j].z - at.z).length() - _radius(j);
				if (gap <= spread && gap < nearest) {
					next = j;
					nearest = gap;
				}
			});
			if (next >= 0) {
				_infect(next, infect_steps[i] - 1);
			}
			continue;
		}
		if (chance <= 0.0) {
			continue;
		}
		_for_each_near(at.x, at.z, spread + max_radius, [&](int j) {
			if (j == i || infected[j] || hp[j] <= 0.0) {
				return;
			}
			const real_t reach = spread + _radius(j);
			const Vector2 d(position[j].x - at.x, position[j].z - at.z);
			if (d.length_squared() <= reach * reach && roll(rng) < chance) {
				_infect(j, infect_steps[i] - 1);
			}
		});
	}
}

void SwarmServer::set_frozen(bool p_frozen) {
	frozen = p_frozen;
}

bool SwarmServer::is_frozen() const {
	return frozen;
}

void SwarmServer::set_enemy_lifetime(int p_index, double p_seconds) {
	ERR_FAIL_INDEX(p_index, capacity);
	ERR_FAIL_COND_MSG(!alive[p_index], "No enemy in that slot.");
	lifetime[p_index] = std::max(0.0, p_seconds);
}

int SwarmServer::get_rooted_count() const {
	int count = 0;
	for (int i = 0; i < capacity; ++i) {
		if (alive[i] && root_time[i] > 0.0) {
			++count;
		}
	}
	return count;
}

// Nearest by XZ distance between centers.
Vector3 SwarmServer::find_nearest(const Vector3 &p_center, double p_radius) {
	int best = -1;
	real_t best_dist_sq = real_t(p_radius * p_radius);
	_for_each_near(p_center.x, p_center.z, real_t(p_radius), [&](int i) {
		const Vector2 d(position[i].x - p_center.x, position[i].z - p_center.z);
		const real_t dist_sq = d.length_squared();
		if (hp[i] > 0.0 && (dist_sq < best_dist_sq || (best < 0 && dist_sq == best_dist_sq))) {
			best = i;
			best_dist_sq = dist_sq;
		}
	});
	return best >= 0 ? position[best] : Vector3(INFINITY, INFINITY, INFINITY);
}

Vector3 SwarmServer::find_densest_direction(const Vector3 &p_origin, const Vector3 &p_forward, double p_half_angle_deg,
		double p_range, int p_sectors) {
	const Vector2 forward = Vector2(p_forward.x, p_forward.z).normalized();
	ERR_FAIL_COND_V_MSG(forward.is_zero_approx(), p_forward, "Forward needs an XZ component.");
	const Vector3 flat_forward(forward.x, 0.0f, forward.y);
	ERR_FAIL_COND_V_MSG(p_sectors <= 0, flat_forward, "Needs at least one sector.");
	const real_t half = real_t(p_half_angle_deg * kTau / 360.0);
	const real_t width = 2.0f * half / real_t(p_sectors);
	const real_t range_sq = real_t(p_range * p_range);
	std::vector<int> counts(size_t(p_sectors), 0);
	_for_each_near(p_origin.x, p_origin.z, real_t(p_range), [&](int i) {
		const Vector2 d(position[i].x - p_origin.x, position[i].z - p_origin.z);
		const real_t dist_sq = d.length_squared();
		if (hp[i] <= 0.0 || dist_sq > range_sq || dist_sq < kTiny * kTiny) {
			return;
		}
		// Signed angle from forward to d, in the same sense as Vector2::rotated().
		const real_t angle = std::atan2(forward.cross(d), forward.dot(d));
		if (angle >= -half && angle <= half) {
			++counts[size_t(std::clamp(int((angle + half) / width), 0, p_sectors - 1))];
		}
	});
	// Ties go to the bin nearest forward.
	int best = -1;
	for (int s = 0; s < p_sectors; ++s) {
		if (counts[s] == 0) {
			continue;
		}
		const bool closer = best >= 0 && std::abs(2 * s + 1 - p_sectors) < std::abs(2 * best + 1 - p_sectors);
		if (best < 0 || counts[s] > counts[best] || (counts[s] == counts[best] && closer)) {
			best = s;
		}
	}
	if (best < 0) {
		return flat_forward;
	}
	const Vector2 dir = forward.rotated(-half + width * (real_t(best) + 0.5f));
	return Vector3(dir.x, 0.0f, dir.y);
}

void SwarmServer::apply_impulse_in_radius(const Vector3 &p_center, double p_radius, double p_force) {
	if (tuning.is_null()) {
		return;
	}
	// Knockback distance = force / mass (spec §6.2). The kick decays by
	// exp(-decay * step) every step, so this start velocity travels exactly that far.
	// Kicks don't stack: one only tops up the knockback velocity along its own
	// direction, so calling this every tick while an enemy stays in range
	// still knocks it force / mass meters, not a multiple of that.
	const double step = _step_length();
	const double kick_per_distance = (1.0 - std::exp(-tuning->get_impulse_decay() * step)) / step;
	_for_each_near(p_center.x, p_center.z, real_t(p_radius) + max_radius, [&](int i) {
		const double mass = types[type_index[i]].type->get_mass();
		const real_t reach = real_t(p_radius) + _radius(i);
		Vector2 d(position[i].x - p_center.x, position[i].z - p_center.z);
		const real_t dist = d.length();
		if (mass <= 0.0 || hp[i] <= 0.0 || root_time[i] > 0.0 || dist > reach) {
			return;
		}
		const Vector2 dir = dist > kTiny ? d / dist : fallback_direction(i);
		const real_t kick = real_t(p_force / mass * kick_per_distance);
		const Vector3 along(dir.x, 0.0f, dir.y);
		const real_t current = impulse[i].dot(along);
		if (current < kick) {
			impulse[i] += along * (kick - current);
		}
	});
}

int SwarmServer::query_count_in_radius(const Vector3 &p_center, double p_radius) {
	int count = 0;
	_for_each_near(p_center.x, p_center.z, real_t(p_radius) + max_radius, [&](int i) {
		const real_t reach = real_t(p_radius) + _radius(i);
		const Vector2 d(position[i].x - p_center.x, position[i].z - p_center.z);
		if (hp[i] > 0.0 && d.length_squared() <= reach * reach) {
			++count;
		}
	});
	return count;
}

int SwarmServer::get_alive_count() const {
	return alive_count;
}

Vector3 SwarmServer::get_alive_centroid() const {
	if (alive_count == 0) {
		return Vector3(INFINITY, INFINITY, INFINITY);
	}
	Vector3 sum;
	for (int i = 0; i < capacity; ++i) {
		if (alive[i]) {
			sum += position[i];
		}
	}
	return sum / real_t(alive_count);
}

void SwarmServer::set_seed(int64_t p_seed) {
	rng.seed(uint32_t(uint64_t(p_seed) ^ (uint64_t(p_seed) >> 32)));
}

void SwarmServer::clear_all() {
	for (int i = 0; i < capacity; ++i) {
		if (alive[i]) {
			_free(i);
		}
	}
	rung.clear();
	accumulator = 0.0;
}

double SwarmServer::get_last_step_ms() const {
	return last_step_ms;
}

void SwarmServer::rebuild_flow_field() {
	Vector3 goal;
	ERR_FAIL_COND_MSG(!_goal(goal) || !has_ground, "The flow field needs a goal (a target in the tree) and ground.");
	_place_flow_window(goal);
	_build_flow(goal);
}

double SwarmServer::get_last_tick_ms() const {
	return last_tick_ms;
}

double SwarmServer::get_last_flow_build_ms() const {
	return last_flow_build_ms;
}

int SwarmServer::get_flow_build_count() const {
	return flow_builds;
}

Vector2i SwarmServer::get_flow_goal_cell() const {
	const int cell = flow.goal_cell();
	return cell >= 0 ? flow_window.position + Vector2i(cell % flow.get_width(), cell / flow.get_width())
					 : Vector2i(-1, -1);
}

Rect2i SwarmServer::get_flow_window() const {
	return flow_window;
}

int SwarmServer::get_flow_recenter_count() const {
	return flow_recenters;
}

double SwarmServer::get_flow_distance(const Vector3 &p_position) const {
	return flow.distance(flow.cell_at(p_position.x, p_position.z));
}

Vector3 SwarmServer::get_flow_direction(const Vector3 &p_position) const {
	const Vector2 dir = flow.direction(p_position.x, p_position.z);
	return Vector3(dir.x, 0.0f, dir.y);
}

bool SwarmServer::is_flow_line_clear(const Vector3 &p_position) {
	return flow.line_clear(flow.cell_at(p_position.x, p_position.z));
}

void SwarmServer::set_capacity(int p_capacity) {
	ERR_FAIL_COND_MSG(p_capacity < 0, "Capacity can't be negative.");
	capacity = p_capacity;
	_allocate();
}

int SwarmServer::get_capacity() const {
	return capacity;
}

bool SwarmServer::is_enemy_alive(int p_index) const {
	ERR_FAIL_INDEX_V(p_index, capacity, false);
	return alive[p_index] != 0;
}

Vector3 SwarmServer::get_enemy_position(int p_index) const {
	ERR_FAIL_INDEX_V(p_index, capacity, Vector3());
	return alive[p_index] ? position[p_index] : Vector3();
}

// Never more than 1: the cards' shader takes what is over that for somebody who is none of the swarm.
double SwarmServer::shown_age(int p_index, double p_alpha) const {
	return std::clamp(age[p_index] - (1.0 - p_alpha) * _step_length(), 0.0, 1.0);
}

double SwarmServer::get_enemy_shown_age(int p_index) const {
	ERR_FAIL_INDEX_V(p_index, capacity, 0.0);
	return alive[p_index] ? shown_age(p_index, 1.0) : 0.0;
}

Vector3 SwarmServer::get_enemy_seen(int p_index) const {
	ERR_FAIL_INDEX_V(p_index, capacity, Vector3());
	if (!alive[p_index] || tuning.is_null() || tuning->get_step_rate() <= 0.0) {
		return alive[p_index] ? position[p_index] : Vector3();
	}
	return previous_position[p_index].lerp(position[p_index], _seen_alpha());
}

double SwarmServer::get_enemy_root_time(int p_index) const {
	ERR_FAIL_INDEX_V(p_index, capacity, 0.0);
	return alive[p_index] ? root_time[p_index] : 0.0;
}

double SwarmServer::get_enemy_slow_time(int p_index) const {
	ERR_FAIL_INDEX_V(p_index, capacity, 0.0);
	return alive[p_index] ? slow_time[p_index] : 0.0;
}

StringName SwarmServer::get_enemy_type_id(int p_index) const {
	ERR_FAIL_INDEX_V(p_index, capacity, StringName());
	return alive[p_index] ? types[type_index[p_index]].type->get_id() : StringName();
}

double SwarmServer::get_enemy_hp(int p_index) const {
	ERR_FAIL_INDEX_V(p_index, capacity, 0.0);
	return alive[p_index] ? hp[p_index] : 0.0;
}

// --- one enemy at a time (P2-41) -----------------------------------------------

bool SwarmServer::strike(int p_index, double p_amount, int p_type, const Vector3 &p_push) {
	if (!_stands(p_index)) {
		return false;
	}
	_hit(p_index, p_amount, p_type, p_push);
	const double mass = types[type_index[p_index]].type->get_mass();
	if (mass > 0.0 && root_time[p_index] <= 0.0) {
		impulse[p_index] += Vector3(p_push.x, 0.0f, p_push.z) / real_t(mass);
	}
	return hp[p_index] <= 0.0;
}

int SwarmServer::blast(const Vector3 &p_center, double p_radius, double p_amount, int p_type, double p_push,
		double p_lift, double p_height) {
	int hits = 0;
	_for_each_near(p_center.x, p_center.z, real_t(p_radius) + max_radius, [&](int i) {
		const real_t reach = real_t(p_radius) + _radius(i);
		const Vector2 d(position[i].x - p_center.x, position[i].z - p_center.z);
		const real_t dist = d.length();
		if (hp[i] <= 0.0 || dist > reach || std::abs(position[i].y - p_center.y) > p_height) {
			return;
		}
		const double share = 1.2 - 0.7 * std::min(1.0, double(dist) / p_radius);
		_hit(i, p_amount * share, p_type, dist > kTiny ? Vector3(d.x, 0.0f, d.y) : Vector3());
		++hits;
		const double mass = types[type_index[i]].type->get_mass();
		if (mass <= 0.0 || root_time[i] > 0.0) {
			return;
		}
		const Vector2 out = (dist > kTiny ? d / dist : fallback_direction(i)) * real_t(p_push * share / mass);
		impulse[i] += Vector3(out.x, 0.0f, out.y);
		lift_enemy(i, p_lift * share);
	});
	return hits;
}

void SwarmServer::stagger(int p_index, double p_seconds) {
	if (_stands(p_index)) {
		stagger_time[p_index] = std::max(stagger_time[p_index], p_seconds);
	}
}

int SwarmServer::stagger_in_radius(const Vector3 &p_center, double p_radius, double p_seconds) {
	const PackedInt32Array slots = indices_in_radius(p_center, p_radius);
	for (int i : slots) {
		stagger(i, p_seconds);
	}
	return int(slots.size());
}

void SwarmServer::slow_enemy(int p_index, double p_factor, double p_duration) {
	if (!_stands(p_index)) {
		return;
	}
	if (slow_time[p_index] <= 0.0 || p_factor < slow_mult[p_index]) {
		slow_mult[p_index] = p_factor;
		slow_time[p_index] = p_duration;
	} else if (p_factor == slow_mult[p_index]) {
		slow_time[p_index] = std::max(slow_time[p_index], p_duration);
	}
}

void SwarmServer::lift_enemy(int p_index, double p_speed) {
	if (!_stands(p_index) || root_time[p_index] > 0.0 || leap_left[p_index] > 0.0) {
		return;
	}
	const double mass = types[type_index[p_index]].type->get_mass();
	const real_t up = real_t(p_speed / std::max(mass, 0.1));
	// A lift too small to see would only break its step.
	if (up > 1.0f) {
		air_speed[p_index] = std::max(air_speed[p_index], up);
	}
}

bool SwarmServer::infect_enemy(int p_index, int p_steps) {
	if (!_stands(p_index)) {
		return false;
	}
	if (art > 0) {
		arts[p_index] |= 1u << art;
	}
	if (infected[p_index]) {
		return false;
	}
	_infect(p_index, p_steps < 0 ? _full_steps() : p_steps);
	return true;
}

double SwarmServer::move_enemy(int p_index, const Vector3 &p_delta) {
	if (!_stands(p_index) || leap_left[p_index] > 0.0) {
		return 0.0;
	}
	const Vector3 from = position[p_index];
	_slide(p_index, p_delta.x, p_delta.z);
	grid_dirty = true;
	const Vector2 wanted(p_delta.x, p_delta.z);
	const Vector2 made(position[p_index].x - from.x, position[p_index].z - from.z);
	const real_t length = wanted.length();
	return length > kTiny ? std::clamp(double(made.dot(wanted) / (length * length)), 0.0, 1.0) : 1.0;
}

int SwarmServer::find_nearest_index(const Vector3 &p_center, double p_radius) {
	return find_nearest_index_of_tier(p_center, p_radius, -1);
}

int SwarmServer::find_nearest_index_of_tier(const Vector3 &p_center, double p_radius, int p_tier) {
	int best = -1;
	real_t nearest = real_t(p_radius);
	_for_each_near(p_center.x, p_center.z, real_t(p_radius), [&](int i) {
		if (hp[i] <= 0.0 || (p_tier >= 0 && types[type_index[i]].type->get_tier() != p_tier) ||
				_off_ground(i, p_center.y)) {
			return;
		}
		const real_t dist = Vector2(position[i].x - p_center.x, position[i].z - p_center.z).length();
		if (dist <= nearest) {
			best = i;
			nearest = dist;
		}
	});
	return best;
}

PackedInt32Array SwarmServer::indices_in_radius(const Vector3 &p_center, double p_radius) {
	PackedInt32Array slots;
	_for_each_near(p_center.x, p_center.z, real_t(p_radius) + max_radius, [&](int i) {
		const real_t reach = real_t(p_radius) + _radius(i);
		const Vector2 d(position[i].x - p_center.x, position[i].z - p_center.z);
		if (hp[i] > 0.0 && d.length_squared() <= reach * reach && !_off_ground(i, p_center.y)) {
			slots.push_back(i);
		}
	});
	return slots;
}

PackedInt32Array SwarmServer::indices_in_box(const Vector3 &p_center, const Vector3 &p_forward, double p_half_width,
		double p_half_depth) {
	PackedInt32Array slots;
	const Vector2 forward = Vector2(p_forward.x, p_forward.z).normalized();
	ERR_FAIL_COND_V_MSG(forward.is_zero_approx(), slots, "Forward needs an XZ component.");
	const Vector2 side(-forward.y, forward.x);
	const real_t around = real_t(std::hypot(p_half_width, p_half_depth));
	_for_each_near(p_center.x, p_center.z, around + max_radius, [&](int i) {
		const real_t r = _radius(i);
		const Vector2 d(position[i].x - p_center.x, position[i].z - p_center.z);
		if (hp[i] > 0.0 && std::abs(d.dot(forward)) <= p_half_depth + r && std::abs(d.dot(side)) <= p_half_width + r &&
				!_off_ground(i, p_center.y)) {
			slots.push_back(i);
		}
	});
	return slots;
}

// --- one with a mind of its own (P2-49) ------------------------------------------

int64_t SwarmServer::get_enemy_serial(int p_index) const {
	return p_index >= 0 && p_index < capacity && alive[p_index] ? serial[p_index] : 0;
}

void SwarmServer::set_enemy_goal(int p_index, const Vector3 &p_goal) {
	if (_stands(p_index)) {
		has_own_goal[p_index] = 1;
		own_goal[p_index] = p_goal;
	}
}

void SwarmServer::clear_enemy_goal(int p_index) {
	if (_stands(p_index)) {
		has_own_goal[p_index] = 0;
	}
}

void SwarmServer::leap_enemy(int p_index, const Vector3 &p_to, double p_seconds, double p_height) {
	if (!_stands(p_index) || p_seconds <= 0.0) {
		return;
	}
	leap_from[p_index] = position[p_index] - Vector3(0.0f, hover[p_index] + air[p_index], 0.0f);
	leap_to[p_index] = Vector3(p_to.x, _ground_height(p_to.x, p_to.z, p_to.y), p_to.z);
	leap_left[p_index] = p_seconds;
	leap_all[p_index] = p_seconds;
	leap_height[p_index] = p_height;
	air_speed[p_index] = 0.0f;
	impulse[p_index] = Vector3();
}

bool SwarmServer::is_enemy_leaping(int p_index) const {
	return _stands(p_index) && leap_left[p_index] > 0.0;
}

void SwarmServer::hover_enemy(int p_index, double p_height, double p_speed) {
	if (!_stands(p_index)) {
		return;
	}
	hover_to[p_index] = real_t(p_height);
	hover_speed[p_index] = real_t(std::max(p_speed, 0.0));
}

double SwarmServer::get_enemy_hover(int p_index) const {
	return _stands(p_index) ? hover[p_index] : 0.0;
}

bool SwarmServer::_off_ground(int p_index, real_t p_y) const {
	if (hover[p_index] == 0.0f) {
		return false;
	}
	return std::abs(position[p_index].y - p_y) > kReachesUp;
}

double SwarmServer::get_enemy_hp_full(int p_index) const {
	return _stands(p_index) ? types[type_index[p_index]].type->get_hp() * hp_mult[p_index] : 0.0;
}

void SwarmServer::heal_enemy(int p_index, double p_amount) {
	if (_stands(p_index)) {
		hp[p_index] = std::max(hp[p_index], std::min(hp[p_index] + p_amount, get_enemy_hp_full(p_index)));
	}
}

void SwarmServer::set_enemy_pose(int p_index, int p_doing) {
	ERR_FAIL_COND(p_doing >= FigurePictures::DOINGS);
	if (_stands(p_index)) {
		own_pose[p_index] = int8_t(std::max(p_doing, -1));
	}
}

void SwarmServer::set_enemy_figure(int p_index, const StringName &p_figure) {
	if (_stands(p_index)) {
		own_figure[p_index] = p_figure;
	}
}

int SwarmServer::_figure_of(int p_index) const {
	const TypeSlot &slot = types[type_index[p_index]];
	StringName other = own_figure[p_index];
	if (other.is_empty() && slot.type->get_plate_breaks() > 0.0 && !plate[p_index]) {
		other = slot.type->get_bare_figure();
	}
	const int found = other.is_empty() ? -1 : pictures->find_figure(other);
	return found >= 0 ? found : slot.figure;
}

void SwarmServer::set_enemy_hurt_mult(int p_index, double p_mult) {
	if (_stands(p_index)) {
		hurt_mult[p_index] = std::max(p_mult, 0.0);
	}
}

double SwarmServer::get_enemy_hurt_mult(int p_index) const {
	return _stands(p_index) ? hurt_mult[p_index] : 1.0;
}

void SwarmServer::set_striker(int p_striker) {
	striker = std::clamp(p_striker, 0, STRIKERS - 1);
	art = 0;
}

void SwarmServer::set_art(int p_art) {
	art = std::clamp(p_art, 0, 31);
}

void SwarmServer::set_worth(int p_worth, const Vector3 &p_from, double p_past) {
	worth = std::clamp(p_worth, 0, WORTHS - 1);
	worth_from = p_from;
	worth_past = real_t(p_past);
}

void SwarmServer::set_worth_without(int p_striker, double p_share) {
	ERR_FAIL_INDEX(p_striker, STRIKERS);
	worth_without[p_striker] = std::clamp(p_share, 0.0, 1.0);
}

PackedInt32Array SwarmServer::take_worths() {
	PackedInt32Array out;
	out.resize(WORTHS);
	for (int i = 0; i < WORTHS; ++i) {
		out.set(i, worths[i]);
		worths[i] = 0;
	}
	return out;
}

// Who has just fallen to a blow of so much, and had so much left before it.
void SwarmServer::_count_worth(int p_index, double p_had, double p_took) {
	if (striker > 0 && p_had > p_took * worth_without[striker]) {
		++worths[striker];
	}
	if (worth > 0 && (worth_past <= 0.0f ||
			Vector2(position[p_index].x - worth_from.x, position[p_index].z - worth_from.z).length_squared() > worth_past * worth_past)) {
		++worths[worth];
	}
}

int SwarmServer::take_enemy_arts(int p_index) {
	if (!_stands(p_index)) {
		return 0;
	}
	const int had = int(arts[p_index]);
	arts[p_index] = 0;
	return had;
}

void SwarmServer::set_blight_striker(int p_striker) {
	blight_striker = std::clamp(p_striker, 0, STRIKERS - 1);
}

double SwarmServer::get_enemy_taken(int p_index, int p_striker) const {
	ERR_FAIL_INDEX_V(p_striker, STRIKERS, 0.0);
	return _stands(p_index) ? taken[size_t(p_index) * STRIKERS + p_striker] : 0.0;
}

void SwarmServer::forget_enemy_taken(int p_index) {
	ERR_FAIL_INDEX(p_index, capacity);
	std::fill_n(taken.begin() + int64_t(p_index) * STRIKERS, STRIKERS, 0.0);
}

void SwarmServer::set_enemy_dull(int p_index, int p_striker, double p_mult) {
	if (_stands(p_index)) {
		dull_striker[p_index] = std::clamp(p_striker, 0, STRIKERS - 1);
		dull_mult[p_index] = p_mult;
	}
}

void SwarmServer::cure_enemy(int p_index) {
	if (_stands(p_index) && infected[p_index]) {
		infected[p_index] = 0;
		infect_age[p_index] = 0.0;
		--infected_count;
	}
}

bool SwarmServer::has_plate(int p_index) const {
	return _stands(p_index) && plate[p_index] != 0;
}

bool SwarmServer::is_covered(int p_index, const Vector3 &p_direction) const {
	const Vector2 way(p_direction.x, p_direction.z);
	const real_t length = way.length();
	if (!has_plate(p_index) || length <= kTiny) {
		return false;
	}
	return (way.x * std::sin(facing[p_index]) + way.y * std::cos(facing[p_index])) / length < -kPlateCosine;
}

void SwarmServer::break_plate(int p_index) {
	if (has_plate(p_index)) {
		plate[p_index] = 0;
		stagger_time[p_index] = std::max(stagger_time[p_index], kPlateStagger);
		rung.push_back({ position[p_index], true });
	}
}

double SwarmServer::_dulled(int p_index, double p_amount, int p_striker) {
	double amount = p_amount * hurt_mult[p_index];
	if (p_striker > 0) {
		if (p_striker == dull_striker[p_index]) {
			return amount * dull_mult[p_index];
		}
		taken[size_t(p_index) * STRIKERS + p_striker] += amount;
	}
	return amount;
}

Vector3 SwarmServer::get_enemy_eye(int p_index) const {
	ERR_FAIL_INDEX_V(p_index, capacity, Vector3());
	if (!alive[p_index]) {
		return Vector3();
	}
	const Ref<SwarmType> &type = types[type_index[p_index]].type;
	const real_t ahead = real_t(type->get_eye_ahead());
	return position[p_index] + Vector3(std::sin(facing[p_index]) * ahead, real_t(type->get_eye_height()),
									   std::cos(facing[p_index]) * ahead);
}

PackedFloat32Array SwarmServer::ray_hits(const Vector3 &p_from, const Vector3 &p_direction, double p_length,
		double p_pad) {
	struct Found {
		int index;
		real_t along;
		bool eye;
	};
	PackedFloat32Array out;
	const Vector3 dir = p_direction.normalized();
	ERR_FAIL_COND_V_MSG(dir.is_zero_approx(), out, "A ray needs a direction.");
	const Vector3 middle = p_from + dir * real_t(p_length * 0.5);
	const real_t half = Vector2(dir.x, dir.z).length() * real_t(p_length * 0.5);
	const real_t pad = real_t(p_pad);
	const Vector2 flat(dir.x, dir.z);
	const real_t flat_sq = flat.length_squared();
	std::vector<Found> found;
	_for_each_near(middle.x, middle.z, half + max_radius + pad, [&](int i) {
		if (hp[i] <= 0.0) {
			return;
		}
		const Ref<SwarmType> &type = types[type_index[i]].type;
		// The eye: a ball.
		const Vector3 to_eye = get_enemy_eye(i) - p_from;
		const real_t eye_r = real_t(type->get_eye_radius()) + pad;
		const real_t eye_along = to_eye.dot(dir);
		const bool on_eye = eye_along >= 0.0f && to_eye.length_squared() - eye_along * eye_along <= eye_r * eye_r;
		// The body: a post. Nearest pass on XZ, then the height there.
		bool body = false;
		real_t along = 0.0f;
		const Vector2 to(position[i].x - p_from.x, position[i].z - p_from.z);
		const real_t r = _radius(i) + pad;
		if (flat_sq > kTiny) {
			along = std::clamp(to.dot(flat) / flat_sq, 0.0f, real_t(p_length));
			const Vector2 off = to - flat * along;
			const real_t y = p_from.y + dir.y * along - position[i].y;
			body = off.length_squared() <= r * r && y >= -pad && y <= real_t(type->get_body_height()) + pad;
		}
		// A wide one's eye can lie past the end of a ray that already touches it.
		const bool eye = on_eye && (eye_along <= p_length || (body && eye_along <= p_length + r));
		if (eye || body) {
			found.push_back({ i, eye ? std::min(eye_along, real_t(p_length)) : along, eye });
		}
	});
	std::sort(found.begin(), found.end(), [](const Found &a, const Found &b) { return a.along < b.along; });
	out.resize(int64_t(found.size()) * 3);
	for (size_t k = 0; k < found.size(); ++k) {
		out.set(int64_t(k) * 3, float(found[k].index));
		out.set(int64_t(k) * 3 + 1, found[k].along);
		out.set(int64_t(k) * 3 + 2, found[k].eye ? 1.0f : 0.0f);
	}
	return out;
}

Vector3 SwarmServer::get_enemy_velocity(int p_index) const {
	ERR_FAIL_INDEX_V(p_index, capacity, Vector3());
	return alive[p_index] ? velocity[p_index] : Vector3();
}

Ref<SwarmType> SwarmServer::get_enemy_type(int p_index) const {
	ERR_FAIL_INDEX_V(p_index, capacity, Ref<SwarmType>());
	return alive[p_index] ? types[type_index[p_index]].type : Ref<SwarmType>();
}

double SwarmServer::get_enemy_stagger_time(int p_index) const {
	ERR_FAIL_INDEX_V(p_index, capacity, 0.0);
	return alive[p_index] ? stagger_time[p_index] : 0.0;
}

void SwarmServer::set_target_untouchable(bool p_untouchable) {
	target_untouchable = p_untouchable;
}

bool SwarmServer::is_target_untouchable() const {
	return target_untouchable;
}

// --- simulation --------------------------------------------------------------

void SwarmServer::_step(double p_dt) {
	const uint64_t start = Time::get_singleton()->get_ticks_usec();
	const real_t dt = real_t(p_dt);
	_rebuild_grid();

	Node3D *target = get_target();
	const bool has_target = target != nullptr && target->is_inside_tree();
	// Taln himself (contact, despawn) and what the swarm hunts (him, or Awareness's known position).
	const Vector3 taln = has_target ? target->get_global_position() : Vector3();
	Vector3 goal;
	const bool has_goal = _goal(goal);
	const double top_speed = tuning->get_max_speed_ratio() * target_move_speed;
	const real_t decay = real_t(std::exp(-tuning->get_impulse_decay() * p_dt));
	const real_t wander_ratio = real_t(tuning->get_wander_speed_ratio());
	const real_t blight_speed = real_t(tuning->get_blight_speed_mult());
	std::uniform_real_distribution<real_t> wander_angle(0.0f, real_t(kTau));
	std::uniform_real_distribution<double> wander_hold(1.0, 3.0);

	_apply_commanders(p_dt);
	_apply_blight(p_dt);

	std::vector<Throw> throws;
	// Steer: seek the goal (or a lure, or wander) at the enemy's own speed, plus separation, plus impulse.
	for (int i = 0; i < capacity; ++i) {
		if (!alive[i]) {
			continue;
		}
		previous_position[i] = position[i];
		contact_cooldown[i] -= p_dt;
		since_blow[i] += p_dt;
		strikes_soon[i] = 0;
		hit_flash[i] = std::max(0.0, hit_flash[i] - p_dt);
		age[i] += p_dt;
		if (hover[i] != hover_to[i]) {
			const real_t most = hover_speed[i] * dt;
			hover[i] += std::clamp(hover_to[i] - hover[i], -most, most);
		}
		if (slow_time[i] > 0.0) {
			slow_time[i] -= p_dt;
			if (slow_time[i] <= 0.0) {
				slow_time[i] = 0.0;
				slow_mult[i] = 1.0;
			}
		}
		if (root_time[i] > 0.0) {
			root_time[i] = std::max(0.0, root_time[i] - p_dt);
			velocity[i] = Vector3();
			impulse[i] = Vector3();
			continue;
		}
		if (leap_left[i] > 0.0) {
			leap_left[i] = std::max(0.0, leap_left[i] - p_dt);
			const real_t share = real_t(1.0 - leap_left[i] / leap_all[i]);
			const Vector3 at = leap_from[i].lerp(leap_to[i], share);
			air[i] = leap_left[i] > 0.0 ? real_t(leap_height[i] * std::sin(share * kTau * 0.5)) : 0.0f;
			position[i] = Vector3(at.x, at.y + air[i] + hover[i], at.z);
			velocity[i] = Vector3();
			impulse[i] = Vector3();
			continue;
		}
		if (air[i] > 0.0f || air_speed[i] > 0.0f) {
			// Thrown up: it goes where it was pushed until it comes down.
			air_speed[i] -= kGravity * dt;
			air[i] = std::max(0.0f, air[i] + air_speed[i] * dt);
			if (air[i] <= 0.0f) {
				air_speed[i] = 0.0f;
			}
			velocity[i] = impulse[i];
			continue;
		}
		if (stagger_time[i] > 0.0) {
			stagger_time[i] = std::max(0.0, stagger_time[i] - p_dt);
			velocity[i] = impulse[i];
			impulse[i] *= decay;
			continue;
		}

		// Buffs multiply after the cap: a commander's or the disease's crowd outruns Taln.
		const Ref<SwarmType> &own = types[type_index[i]].type;
		const double capped = own->get_outruns() ? speed[i] : std::min(speed[i], top_speed);
		real_t max_speed = real_t(capped * slow_mult[i] * buff_speed[i]);
		if (infected[i]) {
			max_speed *= blight_speed;
		}
		Vector2 seek;
		const int lure = has_own_goal[i] ? -1 : _lure_for(i);
		if (has_own_goal[i]) {
			const Vector2 to(own_goal[i].x - position[i].x, own_goal[i].z - position[i].z);
			seek = to.length() > kArrived ? to.normalized() : Vector2();
		} else if (lure >= 0) {
			const Vector2 to(lures[lure].position.x - position[i].x, lures[lure].position.z - position[i].z);
			seek = to.length() > kTiny ? to.normalized() : Vector2();
			if (own->get_throw_range() > 0.0 && to.length() <= real_t(own->get_throw_range()) + lures[lure].body) {
				// Near enough to throw: it stands, facing it.
				facing[i] = std::atan2(to.x, to.y);
				seek = Vector2();
				strikes_soon[i] = kNear;
				if (contact_cooldown[i] <= 0.0 && hp[i] > 0.0) {
					throws.push_back({ i, lure });
				}
			}
		} else if (has_goal) {
			seek = _seek_direction(position[i], goal);
		} else if (use_awareness && wander_ratio > 0.0f) {
			// Lost him. (With no target at all, as before, they stand.)
			wander_time[i] -= p_dt;
			if (wander_time[i] <= 0.0) {
				const real_t angle = wander_angle(rng);
				wander_dir[i] = Vector2(std::cos(angle), std::sin(angle));
				wander_time[i] = wander_hold(rng);
			}
			seek = wander_dir[i] * wander_ratio;
		}
		const real_t weight = real_t(own->get_separation_weight());
		const Vector2 steer = ((seek + _separation(i) * weight) * max_speed).limit_length(max_speed);
		velocity[i] = Vector3(steer.x, 0.0f, steer.y) + impulse[i];
		impulse[i] *= decay;
	}

	// Move, one axis at a time so enemies slide along blocked cells.
	for (int i = 0; i < capacity; ++i) {
		if (!alive[i]) {
			continue;
		}
		if (leap_left[i] > 0.0) {
			continue;  // It is where its leap has it.
		}
		_slide(i, velocity[i].x * dt, velocity[i].z * dt);
		const Vector2 moved(velocity[i].x, velocity[i].z);
		const Ref<SwarmType> &own = types[type_index[i]].type;
		const Vector2 him(taln.x - position[i].x, taln.z - position[i].z);
		const bool watches = own->get_watch_range() > 0.0 && has_target && !target_untouchable &&
				stagger_time[i] <= 0.0 && him.length() <= real_t(own->get_watch_range()) && him.length() > kTiny;
		if (!watches && moved.length() <= kFacingSpeed) {
			continue;
		}
		const float to = watches ? std::atan2(him.x, him.y) : std::atan2(moved.x, moved.y);
		if (own->get_turn_rate() <= 0.0) {
			facing[i] = to;
			continue;
		}
		const float most = float(own->get_turn_rate() * p_dt);
		facing[i] += std::clamp(std::remainder(to - facing[i], float(kTau)), -most, most);
	}

	// Push out of Taln's radius (Taln isn't pushed back); touching enemies deal contact damage.
	std::vector<Contact> contacts;
	const real_t blight_damage = real_t(tuning->get_blight_damage_mult());
	const auto contact_damage = [&](int i) {
		const Ref<SwarmType> &type = types[type_index[i]].type;
		return type->get_contact_damage() * dmg_mult[i] * buff_damage[i] * (infected[i] ? blight_damage : 1.0);
	};
	// Who can't bite this step: staggered, or in the air.
	const auto helpless = [&](int i) { return stagger_time[i] > 0.0 || air[i] > 0.0f; };
	if (has_target && !target_untouchable) {
		const real_t reach_up = real_t(tuning->get_contact_height());
		for (int i = 0; i < capacity; ++i) {
			if (!alive[i] || hp[i] <= 0.0) {
				continue;
			}
			// Above or below the swarm (a launch, a ledge): no touch.
			if (reach_up > 0.0f && std::abs(position[i].y - taln.y) > reach_up) {
				continue;
			}
			const real_t touch = real_t(target_radius) + _radius(i);
			const Vector2 d(position[i].x - taln.x, position[i].z - taln.z);
			const real_t dist = d.length();
			if (dist > touch) {
				if (dist <= touch + kRushes) {
					strikes_soon[i] = kNear;
				}
				continue;
			}
			strikes_soon[i] = kAtHim;
			const Vector2 out = (dist > kTiny ? d / dist : fallback_direction(i)) * (touch - dist);
			_slide(i, out.x, out.y);
			if (contact_cooldown[i] <= 0.0 && !helpless(i)) {
				contacts.push_back({ contact_damage(i), types[type_index[i]].type->get_contact_damage_type() });
				contact_cooldown[i] = tuning->get_contact_cooldown();
				since_blow[i] = 0.0;
			}
		}
	}
	// The same against every lure: pushed out of its body, hitting it on the contact cooldown.
	const auto lure_damage = [&](int i) {
		return contact_damage(i) * types[type_index[i]].type->get_structure_damage_mult();
	};
	for (Lure &lure : lures) {
		lure.damage = 0.0;
		_for_each_near(lure.position.x, lure.position.z, lure.body + max_radius, [&](int i) {
			if (hp[i] <= 0.0 || (lure.group & types[type_index[i]].type->get_ignores_lures()) != 0 ||
					_off_ground(i, lure.position.y)) {
				return;
			}
			const real_t touch = lure.body + _radius(i);
			const Vector2 d(position[i].x - lure.position.x, position[i].z - lure.position.z);
			const real_t dist = d.length();
			if (dist > touch) {
				return;
			}
			strikes_soon[i] = kAtHim;
			const Vector2 out = (dist > kTiny ? d / dist : fallback_direction(i)) * (touch - dist);
			_slide(i, out.x, out.y);
			if (contact_cooldown[i] <= 0.0 && !helpless(i)) {
				lure.damage += lure_damage(i);
				contact_cooldown[i] = tuning->get_contact_cooldown();
				since_blow[i] = 0.0;
				if (lure_infects && !infected[i]) {
					_infect(i, _full_steps());
				}
			}
		});
	}

	// What was thrown lands at once, unless it is lobbed: then whoever listens lands it.
	std::vector<Thrown> landed;
	for (const Throw &thrown : throws) {
		if (contact_cooldown[thrown.index] > 0.0) {
			continue;  // It hit something at arm's length this tick.
		}
		if (!types[type_index[thrown.index]].type->get_lobs()) {
			lures[thrown.lure].damage += lure_damage(thrown.index);
		}
		contact_cooldown[thrown.index] = types[type_index[thrown.index]].type->get_throw_interval();
		since_blow[thrown.index] = 0.0;
		landed.push_back({ position[thrown.index], lures[thrown.lure].position });
	}

	// Kills are rewarded: they drop their mote. Expiries and despawns aren't (spec v1.2 #5).
	std::vector<Death> deaths;
	const real_t despawn = has_target ? real_t(tuning->get_despawn_distance()) : 0.0f;
	MoteServer *motes = get_mote_server();
	for (int i = 0; i < capacity; ++i) {
		if (!alive[i]) {
			continue;
		}
		const Ref<SwarmType> &type = types[type_index[i]].type;
		if (hp[i] <= 0.0) {
			Death death = { type->get_id(), position[i], true, blight_kill[i] != 0 };
			float place[4];
			if (pictures.is_valid() && shown[i] != 0 && wanted[i] != 0 && pictures->place_shown(shown[i], place)) {
				death.seen = true;
				death.picture = Color(place[0], place[1], place[2], place[3]);
				death.going = velocity[i] + impulse[i] + Vector3(0, air_speed[i], 0);
			}
			deaths.push_back(death);
			if (motes && type->get_investiture_drop() > 0.0) {
				motes->spawn(position[i], type->get_investiture_drop(),
						type->is_commander() ? SwarmType::MOTE_TAG_COMMANDER : type->get_tier());
			}
			_free(i);
		} else if (despawn > 0.0f && type->get_tier() == SwarmType::TIER_SWARM &&
				Vector2(position[i].x - taln.x, position[i].z - taln.z).length_squared() > despawn * despawn) {
			// Left far behind on a big map (spec v1.4 #5): not a kill.
			deaths.push_back({ type->get_id(), position[i], false, false });
			_free(i);
		} else if (lifetime[i] > 0.0) {
			lifetime[i] -= p_dt;
			if (lifetime[i] <= 0.0) {
				deaths.push_back({ type->get_id(), position[i], false, false });
				_free(i);
			}
		}
	}

	grid_dirty = true;
	last_step_ms = double(Time::get_singleton()->get_ticks_usec() - start) / 1000.0;

	std::vector<Rung> plates;
	plates.swap(rung);
	// Signals last, so listeners that call back in see a finished step.
	for (const Rung &one : plates) {
		emit_signal("plate_struck", one.at, one.broke);
	}
	for (const Contact &contact : contacts) {
		emit_signal("taln_contacted", contact.damage, contact.type);
	}
	for (const Thrown &thrown : landed) {
		emit_signal("enemy_threw", thrown.from, thrown.to);
	}
	for (size_t k = 0; k < lures.size(); ++k) {
		if (lures[k].damage > 0.0) {
			emit_signal("lure_contacted", int(k), lures[k].damage);
		}
	}
	for (const Death &death : deaths) {
		if (death.blighted) {
			emit_signal("enemy_blighted", death.type_id, death.position);
		}
		emit_signal("enemy_died", death.type_id, death.position, death.rewarded);
		if (death.seen) {
			emit_signal("enemy_broke", death.type_id, death.position, death.going, death.picture);
		}
	}
}

void SwarmServer::_update_flow(double p_delta, bool p_step_due) {
	flow_since_build += p_delta;
	Vector3 goal;
	if (p_step_due || !has_ground || !_goal(goal)) {
		return;
	}
	if (_place_flow_window(goal)) {
		_build_flow(goal);
		return;
	}
	int x = 0;
	int z = 0;
	flow.clamped_cell(goal.x, goal.z, x, z);
	const bool moved = z * flow.get_width() + x != flow.goal_cell();
	if (flow_dirty || (moved && flow_since_build + 1e-9 >= tuning->get_flow_rebuild_interval())) {
		_build_flow(goal);
	}
}

bool SwarmServer::_place_flow_window(const Vector3 &p_goal) {
	if (!has_ground) {
		return false;
	}
	const int cells = tuning->get_flow_window_cells();
	const Vector2i size = cells > 0 ? Vector2i(std::min(cells, ground_width), std::min(cells, ground_depth))
									: Vector2i(ground_width, ground_depth);
	const int gx = std::clamp(int(std::floor((p_goal.x - ground_origin.x) / ground_cell_size)), 0, ground_width - 1);
	const int gz = std::clamp(int(std::floor((p_goal.z - ground_origin.y) / ground_cell_size)), 0, ground_depth - 1);
	if (flow_window.size == size) {
		const int margin = tuning->get_flow_window_margin();
		const Vector2i low = flow_window.position;
		const Vector2i high = flow_window.position + flow_window.size - Vector2i(1, 1);
		const bool near_edge = gx - low.x < margin || high.x - gx < margin || gz - low.y < margin || high.y - gz < margin;
		if (!near_edge) {
			return false;
		}
	}
	// Centered on the goal, clamped onto the ground. At the ground's own edge
	// the clamp leaves it where it was, and nothing moves.
	const Vector2i position(std::clamp(gx - size.x / 2, 0, ground_width - size.x),
			std::clamp(gz - size.y / 2, 0, ground_depth - size.y));
	const Rect2i window(position, size);
	if (window == flow_window) {
		return false;
	}
	_load_flow_window(window);
	++flow_recenters;
	return true;
}

void SwarmServer::_load_flow_window(const Rect2i &p_window) {
	flow_window = p_window;
	const int w = p_window.size.x;
	const int d = p_window.size.y;
	flow_window_blocked.resize(size_t(w) * size_t(d));
	for (int z = 0; z < d; ++z) {
		const uint8_t *row = ground_blocked.data() + size_t(p_window.position.y + z) * ground_width + p_window.position.x;
		std::copy(row, row + w, flow_window_blocked.data() + size_t(z) * w);
	}
	const Vector2 origin = ground_origin + Vector2(real_t(p_window.position.x), real_t(p_window.position.y)) * ground_cell_size;
	flow.set_grid(flow_window_blocked.data(), w, d, ground_cell_size, origin);
	flow_dirty = true;
}

void SwarmServer::_build_flow(const Vector3 &p_goal) {
	const uint64_t start = Time::get_singleton()->get_ticks_usec();
	int x = 0;
	int z = 0;
	flow.clamped_cell(p_goal.x, p_goal.z, x, z);
	flow.build(x, z);
	flow_dirty = false;
	flow_since_build = 0.0;
	++flow_builds;
	last_flow_build_ms = double(Time::get_singleton()->get_ticks_usec() - start) / 1000.0;
}

Vector2 SwarmServer::_seek_direction(const Vector3 &p_position, const Vector3 &p_goal) {
	const Vector2 to(p_goal.x - p_position.x, p_goal.z - p_position.z);
	const real_t dist = to.length();
	const Vector2 direct = dist > kTiny ? to / dist : Vector2();
	const int cell = flow.is_built() ? flow.cell_at(p_position.x, p_position.z) : -1;
	if (cell < 0) {
		return direct;
	}
	// Close along the field (not just in a straight line, which could be up a
	// cliff), in plain sight, or unable to reach Taln: head straight for him.
	const real_t along = flow.distance(cell);
	if (along < 0.0f || along <= real_t(tuning->get_flow_direct_range()) || flow.line_clear(cell)) {
		return direct;
	}
	const Vector2 follow = flow.direction(p_position.x, p_position.z);
	return follow.is_zero_approx() ? direct : follow;
}

Vector2 SwarmServer::_separation(int p_index) {
	const Vector3 p = position[p_index];
	const real_t r = _radius(p_index);
	const real_t range_radii = real_t(tuning->get_separation_range());
	Vector2 push;
	_for_each_near(p.x, p.z, range_radii * 0.5f * (r + max_radius), [&](int j) {
		if (j == p_index) {
			return;
		}
		// Twice the radius for two of the same type.
		const real_t range = range_radii * 0.5f * (r + _radius(j));
		const Vector2 d(p.x - position[j].x, p.z - position[j].z);
		const real_t dist = d.length();
		if (dist >= range) {
			return;
		}
		const Vector2 away = dist > kTiny ? d / dist : fallback_direction(p_index);
		push += away * (1.0f - dist / range);
	});
	return push;
}

void SwarmServer::_slide(int p_index, real_t p_dx, real_t p_dz) {
	Vector3 &p = position[p_index];
	// Sub-steps of at most half a cell, so a fast knockback can't hop a thin blocked band.
	const real_t longest = std::max(std::abs(p_dx), std::abs(p_dz));
	const int parts = has_ground ? std::max(1, int(std::ceil(longest / (ground_cell_size * 0.5f)))) : 1;
	const real_t dx = p_dx / real_t(parts);
	const real_t dz = p_dz / real_t(parts);
	bool x_open = true;
	bool z_open = true;
	for (int k = 0; k < parts; ++k) {
		// An enemy already inside a blocked cell may move anywhere, so it can get out.
		const bool stuck = _blocked_at(p.x, p.z);
		if (x_open && (stuck || !_blocked_at(p.x + dx, p.z))) {
			p.x += dx;
		} else {
			x_open = false;
			impulse[p_index].x = 0.0f;
		}
		if (z_open && (stuck || !_blocked_at(p.x, p.z + dz))) {
			p.z += dz;
		} else {
			z_open = false;
			impulse[p_index].z = 0.0f;
		}
	}
	p.y = _ground_height(p.x, p.z, p.y) + air[p_index] + hover[p_index];
}

void SwarmServer::_free(int p_index) {
	alive[p_index] = 0;
	hp[p_index] = 0.0;
	if (infected[p_index]) {
		infected[p_index] = 0;
		--infected_count;
	}
	blight_kill[p_index] = 0;
	buff_time[p_index] = 0.0;
	free_slots.push_back(p_index);
	--alive_count;
	grid_dirty = true;
}

void SwarmServer::_hit(int p_index, double p_amount, int p_type, const Vector3 &p_way) {
	const Ref<SwarmType> &type = types[type_index[p_index]].type;
	if (plate[p_index]) {
		const bool covered = is_covered(p_index, p_way);
		if (p_amount >= type->get_plate_breaks()) {
			break_plate(p_index);
			p_amount *= covered ? kPlateShare : 1.0;
		} else if (covered) {
			rung.push_back({ position[p_index], false });
			return;
		}
	}
	if (art > 0) {
		arts[p_index] |= 1u << art;
	}
	const int tier = std::clamp(type->get_tier(), 0, 1);
	const double had = hp[p_index];
	const double took = _dulled(p_index, p_amount * type->get_resist(p_type) * tier_damage_mult[tier], striker);
	hp[p_index] -= took;
	if (had > 0.0 && hp[p_index] <= 0.0) {
		_count_worth(p_index, had, took);
	}
	hit_flash[p_index] = tuning.is_valid() ? tuning->get_hit_flash_time() : 0.0;
	// A struck enemy dies of the blow, not the disease.
	blight_kill[p_index] = 0;
	if (hit_infect_chance > 0.0 && !infected[p_index] && hp[p_index] > 0.0 &&
			std::uniform_real_distribution<double>(0.0, 1.0)(rng) < hit_infect_chance) {
		_infect(p_index, _full_steps());
	}
}

void SwarmServer::set_tier_damage_mult(int p_tier, double p_mult) {
	ERR_FAIL_INDEX(p_tier, 2);
	tier_damage_mult[p_tier] = p_mult;
}

double SwarmServer::get_tier_damage_mult(int p_tier) const {
	ERR_FAIL_INDEX_V(p_tier, 2, 1.0);
	return tier_damage_mult[p_tier];
}

void SwarmServer::set_hit_infect_chance(double p_chance) {
	hit_infect_chance = std::clamp(p_chance, 0.0, 1.0);
}

double SwarmServer::get_hit_infect_chance() const {
	return hit_infect_chance;
}

void SwarmServer::set_lure_infects(bool p_infects) {
	lure_infects = p_infects;
}

bool SwarmServer::get_lure_infects() const {
	return lure_infects;
}

void SwarmServer::set_blight_mults(double p_dps_mult, double p_spread_mult) {
	blight_dps_mult = p_dps_mult;
	blight_spread_mult = p_spread_mult;
}

bool SwarmServer::_in_cone(int p_index, const Vector3 &p_origin, const Vector2 &p_forward, real_t p_min_cos,
		real_t p_range) const {
	const real_t r = _radius(p_index);
	const Vector2 d(position[p_index].x - p_origin.x, position[p_index].z - p_origin.z);
	const real_t dist = d.length();
	return dist <= p_range + r && (dist <= r || d.dot(p_forward) / dist >= p_min_cos);
}

// --- ground --------------------------------------------------------------------

bool SwarmServer::_blocked_at(real_t p_x, real_t p_z) const {
	if (!has_ground) {
		return false;
	}
	const int x = int(std::floor((p_x - ground_origin.x) / ground_cell_size));
	const int z = int(std::floor((p_z - ground_origin.y) / ground_cell_size));
	if (x < 0 || z < 0 || x >= ground_width || z >= ground_depth) {
		return true;
	}
	return ground_blocked[z * ground_width + x] != 0;
}

// Bilinear between the four nearest cell centers, skipping blocked ones so a
// wall top or the far side of a cliff doesn't lift or sink the enemy.
real_t SwarmServer::_ground_height(real_t p_x, real_t p_z, real_t p_fallback) const {
	if (!has_ground) {
		return p_fallback;
	}
	const real_t gx = (p_x - ground_origin.x) / ground_cell_size - 0.5f;
	const real_t gz = (p_z - ground_origin.y) / ground_cell_size - 0.5f;
	const int x0 = int(std::floor(gx));
	const int z0 = int(std::floor(gz));
	const real_t fx = gx - real_t(x0);
	const real_t fz = gz - real_t(z0);
	real_t sum = 0.0f;
	real_t weight_sum = 0.0f;
	for (int k = 0; k < 4; ++k) {
		const int x = std::clamp(x0 + (k & 1), 0, ground_width - 1);
		const int z = std::clamp(z0 + (k >> 1), 0, ground_depth - 1);
		const int cell = z * ground_width + x;
		const real_t weight = ((k & 1) ? fx : 1.0f - fx) * ((k >> 1) ? fz : 1.0f - fz);
		if (ground_blocked[cell] == 0 && weight > 0.0f) {
			sum += ground_heights[cell] * weight;
			weight_sum += weight;
		}
	}
	if (weight_sum > kTiny) {
		return sum / weight_sum;
	}
	const int x = std::clamp(int(std::floor(gx + 0.5f)), 0, ground_width - 1);
	const int z = std::clamp(int(std::floor(gz + 0.5f)), 0, ground_depth - 1);
	return ground_heights[z * ground_width + x];
}

// --- spatial grid --------------------------------------------------------------

void SwarmServer::_rebuild_grid() {
	grid_dirty = false;
	if (!has_ground || tuning.is_null() || tuning->get_grid_cell_size() <= 0.0) {
		grid_cols = 0;
		return;
	}
	grid_cell_size = real_t(tuning->get_grid_cell_size());
	grid_cols = std::max(1, int(std::ceil(ground_width * ground_cell_size / grid_cell_size)));
	grid_rows = std::max(1, int(std::ceil(ground_depth * ground_cell_size / grid_cell_size)));
	grid_start.assign(size_t(grid_cols) * grid_rows + 1, 0);
	for (int i = 0; i < capacity; ++i) {
		if (alive[i]) {
			grid_cell_of[i] = _grid_cell(position[i].x, position[i].z);
			++grid_start[grid_cell_of[i] + 1];
		}
	}
	for (size_t c = 1; c < grid_start.size(); ++c) {
		grid_start[c] += grid_start[c - 1];
	}
	std::vector<int> fill(grid_start.begin(), grid_start.end() - 1);
	for (int i = 0; i < capacity; ++i) {
		if (alive[i]) {
			grid_items[fill[grid_cell_of[i]]++] = i;
		}
	}
}

// Enemies off the ground land in the nearest edge cell.
int SwarmServer::_grid_cell(real_t p_x, real_t p_z) const {
	const int x = std::clamp(int(std::floor((p_x - ground_origin.x) / grid_cell_size)), 0, grid_cols - 1);
	const int z = std::clamp(int(std::floor((p_z - ground_origin.y) / grid_cell_size)), 0, grid_rows - 1);
	return z * grid_cols + x;
}

template <typename Visit>
void SwarmServer::_for_each_near(real_t p_x, real_t p_z, real_t p_reach, Visit &&p_visit) {
	if (grid_dirty) {
		_rebuild_grid();
	}
	if (grid_cols == 0) {
		for (int i = 0; i < capacity; ++i) {
			if (alive[i]) {
				p_visit(i);
			}
		}
		return;
	}
	const auto column = [&](real_t x) {
		return std::clamp(int(std::floor((x - ground_origin.x) / grid_cell_size)), 0, grid_cols - 1);
	};
	const auto row = [&](real_t z) {
		return std::clamp(int(std::floor((z - ground_origin.y) / grid_cell_size)), 0, grid_rows - 1);
	};
	const int x_end = column(p_x + p_reach);
	const int z_end = row(p_z + p_reach);
	for (int z = row(p_z - p_reach); z <= z_end; ++z) {
		for (int x = column(p_x - p_reach); x <= x_end; ++x) {
			const int cell = z * grid_cols + x;
			for (int k = grid_start[cell]; k < grid_start[cell + 1]; ++k) {
				// Skip enemies that died after the grid was built.
				if (alive[grid_items[k]]) {
					p_visit(grid_items[k]);
				}
			}
		}
	}
}

// --- bookkeeping ---------------------------------------------------------------

void SwarmServer::_allocate() {
	const size_t n = size_t(capacity);
	position.assign(n, Vector3());
	previous_position.assign(n, Vector3());
	velocity.assign(n, Vector3());
	impulse.assign(n, Vector3());
	hp.assign(n, 0.0);
	hp_mult.assign(n, 1.0);
	dmg_mult.assign(n, 1.0);
	type_index.assign(n, -1);
	speed.assign(n, 0.0);
	contact_cooldown.assign(n, 0.0);
	hit_flash.assign(n, 0.0);
	phase.assign(n, 0.0f);
	seen.assign(n, FigurePictures::View());
	shown.assign(n, 0);
	since_blow.assign(n, 0.0);
	strikes_soon.assign(n, 0);
	doing.assign(n, FigurePictures::DOING_STAND);
	wanted.assign(n, 0);
	waited.assign(n, 0);
	age.assign(n, 0.0);
	facing.assign(n, 0.0f);
	root_time.assign(n, 0.0);
	slow_mult.assign(n, 1.0);
	slow_time.assign(n, 0.0);
	lifetime.assign(n, 0.0);
	buff_time.assign(n, 0.0);
	buff_speed.assign(n, 1.0);
	buff_damage.assign(n, 1.0);
	infected.assign(n, 0);
	infect_age.assign(n, 0.0);
	blight_kill.assign(n, 0);
	infect_steps.assign(n, 0);
	infect_pass.assign(n, 0.0);
	stagger_time.assign(n, 0.0);
	air.assign(n, 0.0f);
	air_speed.assign(n, 0.0f);
	serial.assign(n, 0);
	has_own_goal.assign(n, 0);
	own_goal.assign(n, Vector3());
	leap_from.assign(n, Vector3());
	leap_to.assign(n, Vector3());
	leap_left.assign(n, 0.0);
	leap_all.assign(n, 1.0);
	leap_height.assign(n, 0.0);
	arts.assign(n, 0);
	hover.assign(n, 0.0f);
	hover_to.assign(n, 0.0f);
	hover_speed.assign(n, 0.0f);
	own_pose.assign(n, -1);
	own_figure.assign(n, StringName());
	hurt_mult.assign(n, 1.0);
	dull_striker.assign(n, 0);
	dull_mult.assign(n, 1.0);
	taken.assign(n * STRIKERS, 0.0);
	plate.assign(n, 0);
	rung.clear();
	wander_dir.assign(n, Vector2());
	wander_time.assign(n, 0.0);
	infected_count = 0;
	alive.assign(n, 0);
	grid_items.assign(n, 0);
	grid_cell_of.assign(n, 0);
	free_slots.clear();
	free_slots.reserve(n);
	// Reversed so the lowest slot is handed out first.
	for (int i = capacity - 1; i >= 0; --i) {
		free_slots.push_back(i);
	}
	alive_count = 0;
	grid_dirty = true;
	for (TypeSlot &slot : types) {
		_size_multimesh(slot);
	}
}

int SwarmServer::_type_index(const Ref<SwarmType> &p_type) {
	for (size_t t = 0; t < types.size(); ++t) {
		if (types[t].type == p_type) {
			return int(t);
		}
	}
	TypeSlot slot;
	slot.type = p_type;
	slot.multimesh.instantiate();
	slot.multimesh->set_transform_format(MultiMesh::TRANSFORM_3D);
	slot.multimesh->set_use_custom_data(true);
	if (has_ground) {
		slot.multimesh->set_custom_aabb(ground_bounds);
	}

	slot.instance = memnew(MultiMeshInstance3D);
	slot.instance->set_name(String(p_type->get_id()));
	// Enemy positions are in world space.
	slot.instance->set_as_top_level(true);
	// _process() already interpolates between simulation steps. Engine physics
	// interpolation would blend each instance index with its previous frame's
	// transform, but indices shift whenever an enemy dies (live enemies are
	// packed), so it smeared instances between two different enemies: the
	// flicker seen in P2-03.
	slot.instance->set_physics_interpolation_mode(Node::PHYSICS_INTERPOLATION_MODE_OFF);
	slot.instance->set_multimesh(slot.multimesh);
	add_child(slot.instance);
	_dress(slot);

	max_radius = std::max(max_radius, real_t(p_type->get_radius()));
	types.push_back(slot);
	return int(types.size() - 1);
}

// As its mesh, or as pictures of its figure.
void SwarmServer::_dress(TypeSlot &p_slot) {
	const StringName figure = p_slot.type->get_figure();
	p_slot.figure = pictures.is_valid() && !figure.is_empty() ? pictures->find_figure(figure) : -1;
	const bool drawn = p_slot.figure >= 0;
	p_slot.floats = drawn ? kFloatsPerPicture : kFloatsPerInstance;
	p_slot.multimesh->set_instance_count(0);
	p_slot.multimesh->set_use_colors(drawn);
	p_slot.multimesh->set_mesh(drawn ? pictures->get_card_mesh() : p_slot.type->get_mesh());
	p_slot.instance->set_material_override(drawn ? pictures->get_card_material() : p_slot.type->get_material());
	_size_multimesh(p_slot);
}

void SwarmServer::set_pictures(const Ref<FigurePictures> &p_pictures) {
	pictures = p_pictures;
	for (TypeSlot &slot : types) {
		_dress(slot);
	}
}

int SwarmServer::get_enemy_doing(int p_index) const {
	if (p_index < 0 || p_index >= capacity || !alive[p_index] || types[type_index[p_index]].figure < 0) {
		return -1;
	}
	return doing[p_index];
}

void SwarmServer::_size_multimesh(TypeSlot &p_slot) {
	p_slot.multimesh->set_instance_count(capacity);
	p_slot.multimesh->set_visible_instance_count(0);
	p_slot.buffer.resize(int64_t(capacity) * p_slot.floats);
	p_slot.buffer.fill(0.0f);
}

real_t SwarmServer::_radius(int p_index) const {
	return real_t(types[type_index[p_index]].type->get_radius());
}

double SwarmServer::_step_length() const {
	return 1.0 / tuning->get_step_rate();
}

void SwarmServer::_bind_methods() {
	ClassDB::bind_method(D_METHOD("set_ground", "heights", "blocked", "width", "depth", "cell_size", "origin"),
			&SwarmServer::set_ground);
	ClassDB::bind_method(D_METHOD("set_target", "node"), &SwarmServer::set_target);
	ClassDB::bind_method(D_METHOD("get_target"), &SwarmServer::get_target);
	ClassDB::bind_method(D_METHOD("set_pictures", "pictures"), &SwarmServer::set_pictures);
	ClassDB::bind_method(D_METHOD("get_pictures"), &SwarmServer::get_pictures);
	ClassDB::bind_method(D_METHOD("get_enemy_doing", "index"), &SwarmServer::get_enemy_doing);
	ClassDB::bind_method(D_METHOD("set_mote_server", "motes"), &SwarmServer::set_mote_server);
	ClassDB::bind_method(D_METHOD("get_mote_server"), &SwarmServer::get_mote_server);
	ClassDB::bind_method(D_METHOD("spawn", "type", "position", "hp_mult", "dmg_mult"), &SwarmServer::spawn);
	ClassDB::bind_method(D_METHOD("apply_damage_in_radius", "center", "radius", "amount", "type"),
			&SwarmServer::apply_damage_in_radius);
	ClassDB::bind_method(D_METHOD("apply_damage_in_cone", "origin", "direction", "angle_deg", "range", "amount", "type"),
			&SwarmServer::apply_damage_in_cone);
	ClassDB::bind_method(D_METHOD("apply_impulse_in_radius", "center", "radius", "force"),
			&SwarmServer::apply_impulse_in_radius);
	ClassDB::bind_method(D_METHOD("query_count_in_radius", "center", "radius"), &SwarmServer::query_count_in_radius);
	ClassDB::bind_method(
			D_METHOD("apply_root_in_cone", "origin", "direction", "angle_deg", "range", "duration"),
			&SwarmServer::apply_root_in_cone);
	ClassDB::bind_method(D_METHOD("apply_slow_in_radius", "center", "radius", "factor", "duration"),
			&SwarmServer::apply_slow_in_radius);
	ClassDB::bind_method(D_METHOD("set_enemy_lifetime", "index", "seconds"), &SwarmServer::set_enemy_lifetime);
	ClassDB::bind_method(D_METHOD("kill_in_radius", "center", "radius", "max_mass"), &SwarmServer::kill_in_radius);
	ClassDB::bind_method(D_METHOD("set_frozen", "frozen"), &SwarmServer::set_frozen);
	ClassDB::bind_method(D_METHOD("is_frozen"), &SwarmServer::is_frozen);
	ClassDB::bind_method(D_METHOD("get_rooted_count"), &SwarmServer::get_rooted_count);
	ClassDB::bind_method(D_METHOD("find_nearest", "center", "radius"), &SwarmServer::find_nearest);
	ClassDB::bind_method(
			D_METHOD("find_densest_direction", "origin", "forward", "half_angle_deg", "range", "sectors"),
			&SwarmServer::find_densest_direction);
	ClassDB::bind_method(D_METHOD("get_alive_count"), &SwarmServer::get_alive_count);
	ClassDB::bind_method(D_METHOD("get_alive_centroid"), &SwarmServer::get_alive_centroid);
	ClassDB::bind_method(D_METHOD("clear_all"), &SwarmServer::clear_all);
	ClassDB::bind_method(D_METHOD("set_seed", "seed"), &SwarmServer::set_seed);
	ClassDB::bind_method(D_METHOD("get_last_step_ms"), &SwarmServer::get_last_step_ms);
	ClassDB::bind_method(D_METHOD("rebuild_flow_field"), &SwarmServer::rebuild_flow_field);
	ClassDB::bind_method(D_METHOD("get_last_tick_ms"), &SwarmServer::get_last_tick_ms);
	ClassDB::bind_method(D_METHOD("get_last_flow_build_ms"), &SwarmServer::get_last_flow_build_ms);
	ClassDB::bind_method(D_METHOD("get_flow_build_count"), &SwarmServer::get_flow_build_count);
	ClassDB::bind_method(D_METHOD("get_flow_goal_cell"), &SwarmServer::get_flow_goal_cell);
	ClassDB::bind_method(D_METHOD("get_flow_window"), &SwarmServer::get_flow_window);
	ClassDB::bind_method(D_METHOD("get_flow_recenter_count"), &SwarmServer::get_flow_recenter_count);
	ClassDB::bind_method(D_METHOD("get_flow_distance", "position"), &SwarmServer::get_flow_distance);
	ClassDB::bind_method(D_METHOD("get_flow_direction", "position"), &SwarmServer::get_flow_direction);
	ClassDB::bind_method(D_METHOD("is_flow_line_clear", "position"), &SwarmServer::is_flow_line_clear);
	ClassDB::bind_method(D_METHOD("is_enemy_alive", "index"), &SwarmServer::is_enemy_alive);
	ClassDB::bind_method(D_METHOD("get_enemy_position", "index"), &SwarmServer::get_enemy_position);
	ClassDB::bind_method(D_METHOD("get_enemy_seen", "index"), &SwarmServer::get_enemy_seen);
	ClassDB::bind_method(D_METHOD("get_enemy_shown_age", "index"), &SwarmServer::get_enemy_shown_age);
	ClassDB::bind_method(D_METHOD("get_enemy_root_time", "index"), &SwarmServer::get_enemy_root_time);
	ClassDB::bind_method(D_METHOD("get_enemy_slow_time", "index"), &SwarmServer::get_enemy_slow_time);
	ClassDB::bind_method(D_METHOD("get_enemy_type_id", "index"), &SwarmServer::get_enemy_type_id);
	ClassDB::bind_method(D_METHOD("get_enemy_hp", "index"), &SwarmServer::get_enemy_hp);
	ClassDB::bind_method(D_METHOD("set_use_awareness", "use"), &SwarmServer::set_use_awareness);
	ClassDB::bind_method(D_METHOD("is_using_awareness"), &SwarmServer::is_using_awareness);
	ClassDB::bind_method(D_METHOD("set_known_position", "position"), &SwarmServer::set_known_position);
	ClassDB::bind_method(D_METHOD("set_known", "known"), &SwarmServer::set_known);
	ClassDB::bind_method(D_METHOD("is_known"), &SwarmServer::is_known);
	ClassDB::bind_method(D_METHOD("get_goal_position"), &SwarmServer::get_goal_position);
	ClassDB::bind_method(D_METHOD("has_line_of_sight", "from", "to"), &SwarmServer::has_line_of_sight);
	ClassDB::bind_method(D_METHOD("count_spotters_seeing", "position", "range_mult"),
			&SwarmServer::count_spotters_seeing);
	ClassDB::bind_method(D_METHOD("set_lures", "positions", "pull_radii", "body_radii"), &SwarmServer::set_lures);
	ClassDB::bind_method(D_METHOD("set_lure_groups", "groups"), &SwarmServer::set_lure_groups);
	ClassDB::bind_method(D_METHOD("get_commander_slots"), &SwarmServer::get_commander_slots);
	ClassDB::bind_method(D_METHOD("find_nearest_of_tier", "center", "radius", "tier"),
			&SwarmServer::find_nearest_of_tier);
	ClassDB::bind_method(D_METHOD("is_enemy_buffed", "index"), &SwarmServer::is_enemy_buffed);
	ClassDB::bind_method(D_METHOD("infect_in_radius", "center", "radius"), &SwarmServer::infect_in_radius);
	ClassDB::bind_method(D_METHOD("find_nearest_uninfected", "center", "radius"), &SwarmServer::find_nearest_uninfected);
	ClassDB::bind_method(D_METHOD("set_tier_damage_mult", "tier", "mult"), &SwarmServer::set_tier_damage_mult);
	ClassDB::bind_method(D_METHOD("get_tier_damage_mult", "tier"), &SwarmServer::get_tier_damage_mult);
	ClassDB::bind_method(D_METHOD("set_hit_infect_chance", "chance"), &SwarmServer::set_hit_infect_chance);
	ClassDB::bind_method(D_METHOD("get_hit_infect_chance"), &SwarmServer::get_hit_infect_chance);
	ClassDB::bind_method(D_METHOD("set_lure_infects", "infects"), &SwarmServer::set_lure_infects);
	ClassDB::bind_method(D_METHOD("get_lure_infects"), &SwarmServer::get_lure_infects);
	ClassDB::bind_method(D_METHOD("set_blight_mults", "dps_mult", "spread_mult"), &SwarmServer::set_blight_mults);
	ClassDB::bind_method(D_METHOD("get_infected_count"), &SwarmServer::get_infected_count);
	ClassDB::bind_method(D_METHOD("is_enemy_infected", "index"), &SwarmServer::is_enemy_infected);
	ClassDB::bind_method(D_METHOD("bloom_in_radius", "center", "radius", "base", "per_second", "age_cap", "splash_radius",
								 "splash_mult"),
			&SwarmServer::bloom_in_radius);
	ClassDB::bind_method(D_METHOD("set_blight_floor", "share"), &SwarmServer::set_blight_floor);
	ClassDB::bind_method(D_METHOD("get_blight_floor"), &SwarmServer::get_blight_floor);

	ClassDB::bind_method(D_METHOD("strike", "index", "amount", "type", "push"), &SwarmServer::strike);
	ClassDB::bind_method(D_METHOD("blast", "center", "radius", "amount", "type", "push", "lift", "height"),
			&SwarmServer::blast);
	ClassDB::bind_method(D_METHOD("stagger", "index", "seconds"), &SwarmServer::stagger);
	ClassDB::bind_method(D_METHOD("stagger_in_radius", "center", "radius", "seconds"),
			&SwarmServer::stagger_in_radius);
	ClassDB::bind_method(D_METHOD("slow_enemy", "index", "factor", "duration"), &SwarmServer::slow_enemy);
	ClassDB::bind_method(D_METHOD("lift_enemy", "index", "speed"), &SwarmServer::lift_enemy);
	ClassDB::bind_method(D_METHOD("infect_enemy", "index", "steps"), &SwarmServer::infect_enemy);
	ClassDB::bind_method(D_METHOD("move_enemy", "index", "delta"), &SwarmServer::move_enemy);
	ClassDB::bind_method(D_METHOD("find_nearest_index", "center", "radius"), &SwarmServer::find_nearest_index);
	ClassDB::bind_method(D_METHOD("find_nearest_index_of_tier", "center", "radius", "tier"),
			&SwarmServer::find_nearest_index_of_tier);
	ClassDB::bind_method(D_METHOD("indices_in_radius", "center", "radius"), &SwarmServer::indices_in_radius);
	ClassDB::bind_method(D_METHOD("indices_in_box", "center", "forward", "half_width", "half_depth"),
			&SwarmServer::indices_in_box);
	ClassDB::bind_method(D_METHOD("ray_hits", "from", "direction", "length", "pad"), &SwarmServer::ray_hits);
	ClassDB::bind_method(D_METHOD("get_enemy_eye", "index"), &SwarmServer::get_enemy_eye);
	ClassDB::bind_method(D_METHOD("get_enemy_velocity", "index"), &SwarmServer::get_enemy_velocity);
	ClassDB::bind_method(D_METHOD("get_enemy_type", "index"), &SwarmServer::get_enemy_type);
	ClassDB::bind_method(D_METHOD("get_enemy_stagger_time", "index"), &SwarmServer::get_enemy_stagger_time);
	ClassDB::bind_method(D_METHOD("set_target_untouchable", "untouchable"), &SwarmServer::set_target_untouchable);
	ClassDB::bind_method(D_METHOD("is_target_untouchable"), &SwarmServer::is_target_untouchable);

	ClassDB::bind_method(D_METHOD("set_capacity", "capacity"), &SwarmServer::set_capacity);
	ClassDB::bind_method(D_METHOD("get_capacity"), &SwarmServer::get_capacity);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "capacity", PROPERTY_HINT_RANGE, "0,4000,1"), "set_capacity",
			"get_capacity");
	SWARM_BIND_PROPERTY(SwarmServer, Variant::OBJECT, tuning, PROPERTY_HINT_RESOURCE_TYPE, "SwarmTuning");
	ADD_GROUP("Target", "target_");
	// Set from Taln's tuning by whoever wires the server up; top speed follows it (spec §8.2).
	SWARM_BIND_PROPERTY(SwarmServer, Variant::FLOAT, target_move_speed, PROPERTY_HINT_RANGE, "0,20,0.1,suffix:m/s");
	SWARM_BIND_PROPERTY(SwarmServer, Variant::FLOAT, target_radius, PROPERTY_HINT_RANGE, "0,5,0.01,suffix:m");

	// rewarded is false for deaths that aren't kills (a Notice hunter's time
	// running out): they drop nothing and don't count as kills.
	ClassDB::bind_method(D_METHOD("get_enemy_serial", "index"), &SwarmServer::get_enemy_serial);
	ClassDB::bind_method(D_METHOD("set_enemy_goal", "index", "goal"), &SwarmServer::set_enemy_goal);
	ClassDB::bind_method(D_METHOD("clear_enemy_goal", "index"), &SwarmServer::clear_enemy_goal);
	ClassDB::bind_method(D_METHOD("leap_enemy", "index", "to", "seconds", "height"), &SwarmServer::leap_enemy);
	ClassDB::bind_method(D_METHOD("is_enemy_leaping", "index"), &SwarmServer::is_enemy_leaping);
	ClassDB::bind_method(D_METHOD("hover_enemy", "index", "height", "speed"), &SwarmServer::hover_enemy);
	ClassDB::bind_method(D_METHOD("get_enemy_hover", "index"), &SwarmServer::get_enemy_hover);
	ClassDB::bind_method(D_METHOD("heal_enemy", "index", "amount"), &SwarmServer::heal_enemy);
	ClassDB::bind_method(D_METHOD("get_enemy_hp_full", "index"), &SwarmServer::get_enemy_hp_full);
	ClassDB::bind_method(D_METHOD("set_enemy_pose", "index", "doing"), &SwarmServer::set_enemy_pose);
	ClassDB::bind_method(D_METHOD("set_enemy_figure", "index", "figure"), &SwarmServer::set_enemy_figure);
	ClassDB::bind_method(D_METHOD("set_enemy_hurt_mult", "index", "mult"), &SwarmServer::set_enemy_hurt_mult);
	ClassDB::bind_method(D_METHOD("get_enemy_hurt_mult", "index"), &SwarmServer::get_enemy_hurt_mult);
	ClassDB::bind_method(D_METHOD("set_striker", "striker"), &SwarmServer::set_striker);
	ClassDB::bind_method(D_METHOD("get_striker"), &SwarmServer::get_striker);
	ClassDB::bind_method(D_METHOD("set_art", "art"), &SwarmServer::set_art);
	ClassDB::bind_method(D_METHOD("get_art"), &SwarmServer::get_art);
	ClassDB::bind_method(D_METHOD("set_worth", "worth", "from", "past"), &SwarmServer::set_worth, DEFVAL(Vector3()), DEFVAL(0.0));
	ClassDB::bind_method(D_METHOD("set_worth_without", "striker", "share"), &SwarmServer::set_worth_without);
	ClassDB::bind_method(D_METHOD("take_worths"), &SwarmServer::take_worths);
	ClassDB::bind_method(D_METHOD("take_enemy_arts", "index"), &SwarmServer::take_enemy_arts);
	ClassDB::bind_method(D_METHOD("set_blight_striker", "striker"), &SwarmServer::set_blight_striker);
	ClassDB::bind_method(D_METHOD("get_blight_striker"), &SwarmServer::get_blight_striker);
	ClassDB::bind_method(D_METHOD("get_enemy_taken", "index", "striker"), &SwarmServer::get_enemy_taken);
	ClassDB::bind_method(D_METHOD("forget_enemy_taken", "index"), &SwarmServer::forget_enemy_taken);
	ClassDB::bind_method(D_METHOD("set_enemy_dull", "index", "striker", "mult"), &SwarmServer::set_enemy_dull);
	ClassDB::bind_method(D_METHOD("cure_enemy", "index"), &SwarmServer::cure_enemy);
	ClassDB::bind_method(D_METHOD("has_plate", "index"), &SwarmServer::has_plate);
	ClassDB::bind_method(D_METHOD("is_covered", "index", "direction"), &SwarmServer::is_covered);
	ClassDB::bind_method(D_METHOD("break_plate", "index"), &SwarmServer::break_plate);
	// Somebody's plate stopped a blow, or broke.
	ADD_SIGNAL(MethodInfo("plate_struck", PropertyInfo(Variant::VECTOR3, "position"), PropertyInfo(Variant::BOOL, "broke")));
	ADD_SIGNAL(MethodInfo("enemy_broke", PropertyInfo(Variant::STRING_NAME, "type_id"),
			PropertyInfo(Variant::VECTOR3, "at"), PropertyInfo(Variant::VECTOR3, "going"), PropertyInfo(Variant::COLOR, "picture")));
	ADD_SIGNAL(MethodInfo("enemy_died", PropertyInfo(Variant::STRING_NAME, "type_id"),
			PropertyInfo(Variant::VECTOR3, "position"), PropertyInfo(Variant::BOOL, "rewarded")));
	ADD_SIGNAL(MethodInfo("taln_contacted", PropertyInfo(Variant::FLOAT, "damage"), PropertyInfo(Variant::INT, "type")));
	// An enemy with a throw_range threw at a lure; the damage is in lure_contacted.
	ADD_SIGNAL(MethodInfo("enemy_threw", PropertyInfo(Variant::VECTOR3, "from"), PropertyInfo(Variant::VECTOR3, "to")));
	// A lure (by index in the last set_lures) took this much contact damage this step.
	ADD_SIGNAL(MethodInfo("lure_contacted", PropertyInfo(Variant::INT, "index"), PropertyInfo(Variant::FLOAT, "damage")));
	// The disease took this enemy; its enemy_died (rewarded) follows at once.
	ADD_SIGNAL(MethodInfo("enemy_blighted", PropertyInfo(Variant::STRING_NAME, "type_id"),
			PropertyInfo(Variant::VECTOR3, "position")));
}
