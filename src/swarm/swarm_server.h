#pragma once

#include <array>
#include <cstdint>
#include <random>
#include <vector>

#include <godot_cpp/classes/multi_mesh.hpp>
#include <godot_cpp/classes/multi_mesh_instance3d.hpp>
#include <godot_cpp/classes/node3d.hpp>

#include "figure_pictures.h"
#include "flow_field.h"
#include "mote_server.h"
#include "swarm_tuning.h"
#include "swarm_type.h"

using namespace godot;

// Swarm-tier enemies as data (spec §11.2): parallel arrays allocated once for
// `capacity` enemies, a free-list for dead slots, a fixed-rate simulation run
// from _physics_process, and one MultiMeshInstance3D per swarm type drawn with
// positions interpolated between simulation steps. There is no node or script
// per enemy.
//
// The ground comes from StationGround via set_ground(): per-cell heights and a
// blocked mask. Enemies never step into blocked cells and stand on the heights.
//
// A flow field over the same cells (spec §11.1) routes enemies around walls
// and cliffs toward Taln. It covers a window of flow_window_cells around Taln
// (spec v1.4 #5) that recenters when he nears its edge, or the whole ground
// when that's smaller. It rebuilds when Taln changes cell (at most once per
// flow_rebuild_interval), when the window recenters, and whenever the ground
// or target changes, on the next physics tick that runs no simulation step.
// Outside the window enemies seek Taln directly; swarm-tier ones beyond
// despawn_distance are removed unrewarded. Enemies follow it
// unless they're within flow_direct_range of Taln along it, can see his cell
// in a straight grid line, or can't reach him at all; then they seek directly.
// Rooted enemies don't steer, so they ignore it.
//
// Awareness (spec v1.4 #6, P2-13): with use_awareness on, the swarm hunts a
// known position set from GDScript instead of Taln himself, and with none
// known (set_known(false)) it wanders. Contact, despawn and spotting always
// use Taln's real position. Lures (P2-11): structures the swarm attacks.
// Enemies within a lure's pull radius seek it instead and deal their contact
// damage to it (lure_contacted). Commanders (P2-13) buff the enemies in
// their aura; the Ashynite disease (P2-15) buffs the infected, kills them
// after its incubation and spreads through the crowd.
class SwarmServer : public Node3D {
	GDCLASS(SwarmServer, Node3D);

public:
	SwarmServer();

	void _ready() override;
	void _physics_process(double p_delta) override;
	void _process(double p_delta) override;

	void set_ground(const PackedFloat32Array &p_heights, const PackedByteArray &p_blocked, int p_width, int p_depth,
			double p_cell_size, const Vector2 &p_origin);
	void set_target(Node3D *p_target);
	Node3D *get_target() const;
	// Rewarded kills drop a mote of their type's investiture_drop here.
	// Types that name a figure in it are drawn as its pictures (P2-44); without it, as their meshes.
	void set_pictures(const Ref<FigurePictures> &p_pictures);
	Ref<FigurePictures> get_pictures() const { return pictures; }
	// What an enemy drawn as pictures was last shown doing (FigurePictures::Doing), or -1.
	int get_enemy_doing(int p_index) const;
	void set_mote_server(MoteServer *p_motes);
	MoteServer *get_mote_server() const;

	int spawn(const Ref<SwarmType> &p_type, const Vector3 &p_position, double p_hp_mult, double p_dmg_mult);
	int apply_damage_in_radius(const Vector3 &p_center, double p_radius, double p_amount, int p_type);
	int apply_damage_in_cone(const Vector3 &p_origin, const Vector3 &p_direction, double p_angle_deg, double p_range,
			double p_amount, int p_type);
	void apply_impulse_in_radius(const Vector3 &p_center, double p_radius, double p_force);
	int query_count_in_radius(const Vector3 &p_center, double p_radius);
	int apply_root_in_cone(const Vector3 &p_origin, const Vector3 &p_direction, double p_angle_deg, double p_range,
			double p_duration);
	int apply_slow_in_radius(const Vector3 &p_center, double p_radius, double p_factor, double p_duration);
	// Kills every live enemy of mass up to p_max_mass within p_radius at once,
	// unrewarded (enemy_died(..., false), no mote): the Return's reform
	// shockwave (spec §6.6). Returns how many died.
	int kill_in_radius(const Vector3 &p_center, double p_radius, double p_max_mass);
	// While frozen nothing steps: no movement, contact damage, root or slow
	// timers or lifetimes. Drawing continues (the Return sequence).
	void set_frozen(bool p_frozen);
	bool is_frozen() const;
	// The enemy in this slot expires after p_seconds (0 clears it): it is
	// removed with enemy_died(..., rewarded = false), since nothing killed it.
	void set_enemy_lifetime(int p_index, double p_seconds);
	int get_rooted_count() const;
	Vector3 find_nearest(const Vector3 &p_center, double p_radius);
	Vector3 find_densest_direction(const Vector3 &p_origin, const Vector3 &p_forward, double p_half_angle_deg,
			double p_range, int p_sectors);
	int get_alive_count() const;
	// Mean position of every live enemy; Vector3.INF if there are none.
	Vector3 get_alive_centroid() const;
	void clear_all();
	// Reseeds the random rolls (spawn speeds, animation phases) for reproducible runs (spec §11.5).
	void set_seed(int64_t p_seed);
	double get_last_step_ms() const;
	// Everything the last physics tick cost: steps plus any flow rebuild.
	double get_last_tick_ms() const;
	// Flow field: rebuild now toward the target's cell; time and count of
	// rebuilds; path distance in meters from the cell under a point to the
	// goal (negative if unreachable); the flow there; whether that cell sees
	// the goal in a straight grid line. For checks and debugging.
	void rebuild_flow_field();
	double get_last_flow_build_ms() const;
	int get_flow_build_count() const;
	Vector2i get_flow_goal_cell() const;
	// The flow window in ground cells, and how many times it has recentered.
	Rect2i get_flow_window() const;
	int get_flow_recenter_count() const;
	double get_flow_distance(const Vector3 &p_position) const;
	Vector3 get_flow_direction(const Vector3 &p_position) const;
	bool is_flow_line_clear(const Vector3 &p_position);
	// Debugging and checks: whether the slot holds a live enemy, and where it
	// stands (zero if the slot is free).
	bool is_enemy_alive(int p_index) const;
	Vector3 get_enemy_position(int p_index) const;
	// Where it is drawn in this frame, between its last two steps: whatever is
	// shown on it or over it goes by this one, or it moves in jerks.
	Vector3 get_enemy_seen(int p_index) const;
	double shown_age(int p_index, double p_alpha) const;
	double get_enemy_shown_age(int p_index) const;
	// Checks: seconds of root and slow left on the enemy in this slot.
	double get_enemy_root_time(int p_index) const;
	double get_enemy_slow_time(int p_index) const;
	StringName get_enemy_type_id(int p_index) const;
	double get_enemy_hp(int p_index) const;

	// Awareness: the position the swarm hunts, or none (then it wanders).
	// Off (the default) it hunts Taln every tick, as before.
	void set_use_awareness(bool p_use);
	bool is_using_awareness() const;
	void set_known_position(const Vector3 &p_position);
	void set_known(bool p_known);
	bool is_known() const;
	// Where the swarm is heading (Taln, the known position); INF with none.
	Vector3 get_goal_position() const;
	// True if the straight line between two points crosses no blocked cell.
	bool has_line_of_sight(const Vector3 &p_from, const Vector3 &p_to) const;
	// Spotters whose sight_range × p_range_mult reaches p_position in a clear line.
	int count_spotters_seeing(const Vector3 &p_position, double p_range_mult) const;
	// Lures: one position, pull radius and body radius per lure, replacing
	// the last set (an empty set clears them).
	void set_lures(const PackedVector3Array &p_positions, const PackedFloat32Array &p_pull_radii,
			const PackedFloat32Array &p_body_radii);
	// One group bit per lure of the last set (1 until told); an enemy type
	// passes by the groups in its ignores_lures.
	void set_lure_groups(const PackedInt32Array &p_groups);
	// Commanders alive, by slot; the nearest live enemy of a tier within a
	// radius (INF if none).
	PackedInt32Array get_commander_slots() const;
	Vector3 find_nearest_of_tier(const Vector3 &p_center, double p_radius, int p_tier);
	bool is_enemy_buffed(int p_index) const;
	// The disease: infects every live enemy in the radius (returns how many
	// were newly infected); counts and per-slot state.
	int infect_in_radius(const Vector3 &p_center, double p_radius);
	// Boon hooks (P2-16): damage to a tier is multiplied; a hit may infect;
	// touching a lure infects; the disease's damage and spread are multiplied.
	void set_tier_damage_mult(int p_tier, double p_mult);
	double get_tier_damage_mult(int p_tier) const;
	void set_hit_infect_chance(double p_chance);
	double get_hit_infect_chance() const;
	void set_lure_infects(bool p_infects);
	bool get_lure_infects() const;
	void set_blight_mults(double p_dps_mult, double p_spread_mult);
	// The nearest live enemy in the radius that isn't infected yet (INF if none).
	Vector3 find_nearest_uninfected(const Vector3 &p_center, double p_radius);
	int get_infected_count() const;
	bool is_enemy_infected(int p_index) const;
	// The bloom (P2-30): every infected enemy within the radius bursts at once.
	// Each takes p_base + p_per_second × min(seconds infected, p_age_cap)
	// Blight damage and deals p_splash_mult of that to every other live enemy
	// within p_splash_radius; the infection is spent. Its kills are blight
	// kills. Returns where each burst was.
	PackedVector3Array bloom_in_radius(const Vector3 &p_center, double p_radius, double p_base, double p_per_second,
			double p_age_cap, double p_splash_radius, double p_splash_mult);
	// The disease's own drain stops at this share of an enemy's full Health;
	// 0 lets it kill (P2-30: the Bloom holds it to a floor).
	void set_blight_floor(double p_share);
	double get_blight_floor() const;

	// One enemy at a time (P2-41): the kits pick out single enemies by slot, for
	// a thorn through an eye or a wall pushed into a line of them. A slot that
	// holds nobody (or somebody already down) does nothing.
	// Damage plus a push (m/s for a mass of 1; a heavier enemy moves less);
	// true if it brought the enemy down.
	bool strike(int p_index, double p_amount, int p_type, const Vector3 &p_push);
	// A blow around a point: full at the center and a fifth more, falling to
	// half at the edge; push out from the center and up, both in m/s for a mass
	// of 1. Only enemies within p_height of the center's height. Returns how many it hit.
	int blast(const Vector3 &p_center, double p_radius, double p_amount, int p_type, double p_push, double p_lift,
			double p_height);
	// Staggered enemies neither walk nor bite, but a push still moves them.
	void stagger(int p_index, double p_seconds);
	int stagger_in_radius(const Vector3 &p_center, double p_radius, double p_seconds);
	void slow_enemy(int p_index, double p_factor, double p_duration);
	// Throws the enemy up at this speed (m/s for a mass of 1); it comes down by itself.
	void lift_enemy(int p_index, double p_speed);
	// Makes one enemy ill; the disease may pass this many more times down the
	// line from it (blight_max_steps when negative). True if it was well before.
	bool infect_enemy(int p_index, int p_steps);
	// Shoves one enemy by p_delta at once, sliding along the ground's walls;
	// returns the share of the move it could make (0 against a wall).
	double move_enemy(int p_index, const Vector3 &p_delta);
	// The nearest live enemy's slot within the radius, or -1; the same among
	// the tier given; every live enemy's slot in the radius.
	int find_nearest_index(const Vector3 &p_center, double p_radius);
	int find_nearest_index_of_tier(const Vector3 &p_center, double p_radius, int p_tier);
	PackedInt32Array indices_in_radius(const Vector3 &p_center, double p_radius);
	// Live enemies in a box on the ground: p_forward is its depth axis.
	PackedInt32Array indices_in_box(const Vector3 &p_center, const Vector3 &p_forward, double p_half_width,
			double p_half_depth);
	// Everybody a straight shot goes through, nearest first, as triples: slot,
	// distance along the ray, and 1 if it went through the eye (0 the body).
	// p_pad widens both (aim help).
	PackedFloat32Array ray_hits(const Vector3 &p_from, const Vector3 &p_direction, double p_length, double p_pad);
	Vector3 get_enemy_eye(int p_index) const;
	Vector3 get_enemy_velocity(int p_index) const;
	Ref<SwarmType> get_enemy_type(int p_index) const;
	double get_enemy_stagger_time(int p_index) const;
	// One enemy with a mind of its own (P2-49): whoever runs the elites says for
	// one slot where it goes, how it stands and what hurts it. All of it is gone
	// with that enemy: a new one in the slot starts without.
	//
	// Counts up with every spawn, so that a slot remembered can be told from the
	// next one's to use it.
	int64_t get_enemy_serial(int p_index) const;
	// Where it goes instead of the swarm's goal and past every lure; its own
	// place makes it stand.
	void set_enemy_goal(int p_index, const Vector3 &p_goal);
	void clear_enemy_goal(int p_index);
	// It leaves the ground here and comes down there, this much later, at most
	// this high up. Nothing moves it meanwhile, and it bites nobody.
	void leap_enemy(int p_index, const Vector3 &p_to, double p_seconds, double p_height);
	bool is_enemy_leaping(int p_index) const;
	// Off the ground (P2-173): it goes to this height over it, or below it where
	// that is less than nothing, at so much a second. Whatever strikes along the
	// ground passes under one that hovers, and over one that is under; nor does
	// it bite anybody but whoever is up or down there with it.
	void hover_enemy(int p_index, double p_height, double p_speed);
	double get_enemy_hover(int p_index) const;
	// Some of its Health back, never more than it came with.
	void heal_enemy(int p_index, double p_amount);
	double get_enemy_hp_full(int p_index) const;
	// Shown doing this (FigurePictures::Doing) whatever it does, or -1; and as
	// this figure instead of its type's, or none.
	void set_enemy_pose(int p_index, int p_doing);
	void set_enemy_figure(int p_index, const StringName &p_figure);
	// Every blow does this many times its damage.
	void set_enemy_hurt_mult(int p_index, double p_mult);
	double get_enemy_hurt_mult(int p_index) const;
	// Whoever strikes next, 1 to STRIKERS - 1 (0: nobody in particular), and
	// who the disease's own drain counts for.
	static constexpr int STRIKERS = 8;
	void set_striker(int p_striker);
	int get_striker() const { return striker; }
	void set_blight_striker(int p_striker);
	int get_blight_striker() const { return blight_striker; }
	// What he does to them now by his own hand, 1 to 31, or 0 (P2-173). Whoever
	// strikes next (set_striker) does it with nothing of the kind. One enemy
	// remembers with which of them it was struck: a bit for each, until somebody
	// asks.
	void set_art(int p_art);
	int get_art() const { return art; }
	// What of his made the blow, by a number of the game's own: who falls to it is counted
	// under it, only those farther than past from a place if he says one. Numbers up to
	// the last striker's are for how much harder a striker hits: those who would have
	// stood at share of the blow.
	void set_worth(int p_worth, const Vector3 &p_from = Vector3(), double p_past = 0.0);
	void set_worth_without(int p_striker, double p_share);
	PackedInt32Array take_worths();
	int take_enemy_arts(int p_index);
	// What one enemy took from a striker since the last time it was forgotten.
	double get_enemy_taken(int p_index, int p_striker) const;
	void forget_enemy_taken(int p_index);
	// This striker's blows do this many times their damage (0: nobody's do).
	void set_enemy_dull(int p_index, int p_striker, double p_mult);
	// Well again.
	void cure_enemy(int p_index);
	// Its plate (SwarmType::plate_breaks): whether it still has one, whether that
	// is in the way of a blow going this way, and off with it.
	bool has_plate(int p_index) const;
	bool is_covered(int p_index, const Vector3 &p_direction) const;
	void break_plate(int p_index);
	// Whether the swarm touches the target at all (off while Taln is under the map).
	void set_target_untouchable(bool p_untouchable);
	bool is_target_untouchable() const;

	void set_capacity(int p_capacity);
	int get_capacity() const;
	SWARM_ACCESSORS(Ref<SwarmTuning>, tuning)
	SWARM_ACCESSORS(double, target_move_speed)
	SWARM_ACCESSORS(double, target_radius)

protected:
	static void _bind_methods();

private:
	struct TypeSlot {
		Ref<SwarmType> type;
		MultiMeshInstance3D *instance = nullptr;
		Ref<MultiMesh> multimesh;
		PackedFloat32Array buffer;
		int drawn = 0;
		// Its figure in pictures (-1: drawn as its mesh), and how much there is to say about each instance.
		int figure = -1;
		int floats = 16;
	};

	struct Contact {
		double damage;
		int type;
	};

	struct Death {
		StringName type_id;
		Vector3 position;
		bool rewarded;
		bool blighted;
		// The picture shown of it last and how it was going, if it was in sight.
		bool seen = false;
		Color picture;
		Vector3 going;
	};

	struct Lure {
		Vector3 position;
		real_t pull;
		real_t body;
		double damage;
		int group;
	};

	// An enemy (by index) throwing at a lure this step, and where it went.
	struct Throw {
		int index;
		int lure;
	};
	struct Thrown {
		Vector3 from;
		Vector3 to;
	};

	void _allocate();
	int _type_index(const Ref<SwarmType> &p_type);
	void _dress(TypeSlot &p_slot);
	void _want_picture(int p_index, const TypeSlot &p_slot, const Vector3 &p_at, double p_delta);
	void _size_multimesh(TypeSlot &p_slot);
	void _step(double p_dt);
	// p_step_due: a step runs this tick, so any rebuild waits for the next one.
	void _update_flow(double p_delta, bool p_step_due);
	void _build_flow(const Vector3 &p_goal);
	// Moves the flow window to cover the goal if it isn't placed yet or the
	// goal is within the margin of an inner edge; true if it moved.
	bool _place_flow_window(const Vector3 &p_goal);
	// Copies the window's blocked cells into the flow field.
	void _load_flow_window(const Rect2i &p_window);
	// Unit direction an enemy at p_position steers toward p_goal: the flow,
	// or straight at it (see the class comment).
	Vector2 _seek_direction(const Vector3 &p_position, const Vector3 &p_goal);
	// The position the swarm hunts this tick; false if there is none.
	bool _goal(Vector3 &r_goal) const;
	// Index of the lure pulling the enemy, or -1.
	int _lure_for(int p_index) const;
	// Commander auras onto their neighbors; the disease's damage and spread.
	void _apply_commanders(double p_dt);
	void _apply_blight(double p_dt);
	// p_steps: how many more times it may pass on from here.
	void _infect(int p_index, int p_steps);
	int _full_steps() const;
	// Alive with Health left: what the one-at-a-time calls act on.
	bool _stands(int p_index) const;
	void _blight_hit(int p_index, double p_amount);
	void _free(int p_index);
	// p_way: which way the blow goes, zero for none in particular.
	// Too far over or under this height for a blow along the ground.
	bool _off_ground(int p_index, real_t p_y) const;
	void _hit(int p_index, double p_amount, int p_type, const Vector3 &p_way = Vector3());
	void _count_worth(int p_index, double p_had, double p_took);
	// What is left of a blow by the striker now set, noted down.
	double _dulled(int p_index, double p_amount, int p_striker);
	int _figure_of(int p_index) const;
	// Inside the range, and either within the angle or overlapping the origin.
	bool _in_cone(int p_index, const Vector3 &p_origin, const Vector2 &p_forward, real_t p_min_cos, real_t p_range) const;
	Vector2 _separation(int p_index);
	void _slide(int p_index, real_t p_dx, real_t p_dz);
	bool _blocked_at(real_t p_x, real_t p_z) const;
	real_t _ground_height(real_t p_x, real_t p_z, real_t p_fallback) const;
	real_t _radius(int p_index) const;
	double _step_length() const;
	real_t _seen_alpha() const;

	void _rebuild_grid();
	int _grid_cell(real_t p_x, real_t p_z) const;
	// Calls p_visit(index) for every live enemy that may lie within p_reach of
	// (p_x, p_z) on XZ. Callers still check the exact distance.
	template <typename Visit>
	void _for_each_near(real_t p_x, real_t p_z, real_t p_reach, Visit &&p_visit);

	int capacity = 800;
	Ref<SwarmTuning> tuning;
	ObjectID target_id;
	ObjectID motes_id;
	Ref<FigurePictures> pictures;
	double target_move_speed = 0.0;
	double target_radius = 0.0;

	// Per-enemy data, indexed by slot.
	std::vector<Vector3> position;
	std::vector<Vector3> previous_position;
	std::vector<Vector3> velocity;
	std::vector<Vector3> impulse;
	std::vector<double> hp;
	std::vector<double> hp_mult;
	std::vector<double> dmg_mult;
	std::vector<int> type_index;
	std::vector<double> speed;
	std::vector<double> contact_cooldown;
	std::vector<double> hit_flash;
	std::vector<float> phase;
	// For those drawn as pictures: from where it is seen, the picture shown last, and seconds since its last blow.
	std::vector<FigurePictures::View> seen;
	std::vector<uint64_t> shown;
	std::vector<double> since_blow;
	std::vector<uint8_t> strikes_soon; // How near it is to whoever it strikes as soon as it can again (kNear, kAtHim).
	std::vector<uint8_t> doing;
	std::vector<uint64_t> wanted; // 0: out of sight.
	std::vector<uint8_t> waited; // Frames without the picture it wants.
	std::vector<double> age;
	std::vector<float> facing;
	// Rooted enemies don't seek or separate and ignore impulses; they still
	// deal contact damage.
	std::vector<double> root_time;
	// Speed multiplier while slow_time > 0.
	std::vector<double> slow_mult;
	std::vector<double> slow_time;
	// Seconds left to live; 0 means no limit.
	std::vector<double> lifetime;
	// A commander's buff: seconds left, and the multipliers it gave.
	std::vector<double> buff_time;
	std::vector<double> buff_speed;
	std::vector<double> buff_damage;
	// The disease: infected, seconds since infection, and whether the last
	// hit that would kill came from it.
	std::vector<uint8_t> infected;
	std::vector<double> infect_age;
	std::vector<uint8_t> blight_kill;
	// How many more times the disease may pass on from this one, and the
	// seconds until it does (blight_spread_interval).
	std::vector<int> infect_steps;
	std::vector<double> infect_pass;
	// Staggered: neither walks nor bites. Thrown up: height over the ground and
	// its speed; an enemy in the air doesn't steer.
	std::vector<double> stagger_time;
	std::vector<real_t> air;
	std::vector<real_t> air_speed;
	// Wandering with nothing known: a direction and how long to hold it.
	std::vector<Vector2> wander_dir;
	std::vector<double> wander_time;
	// One with a mind of its own (P2-49).
	std::vector<int64_t> serial;
	std::vector<uint8_t> has_own_goal;
	std::vector<Vector3> own_goal;
	std::vector<Vector3> leap_from;
	std::vector<Vector3> leap_to;
	std::vector<double> leap_left; // 0: on the ground.
	std::vector<double> leap_all;
	std::vector<double> leap_height;
	std::vector<uint32_t> arts;
	std::vector<real_t> hover; // Over the ground, less than 0 under it.
	std::vector<real_t> hover_to;
	std::vector<real_t> hover_speed;
	std::vector<int8_t> own_pose;
	std::vector<StringName> own_figure;
	std::vector<double> hurt_mult;
	std::vector<int> dull_striker;
	std::vector<double> dull_mult;
	std::vector<double> taken; // STRIKERS for each slot.
	std::vector<uint8_t> plate;
	// Plates struck since the last step: where, and whether that broke it.
	struct Rung {
		Vector3 at;
		bool broke;
	};
	std::vector<Rung> rung;
	int64_t spawned = 0;
	int striker = 0;
	int art = 0;
	static constexpr int WORTHS = 64;
	int worth = 0;
	Vector3 worth_from;
	real_t worth_past = 0.0f;
	std::array<double, STRIKERS> worth_without;
	std::array<int, WORTHS> worths;
	int blight_striker = 0;
	std::vector<uint8_t> alive;
	std::vector<int> free_slots;
	int alive_count = 0;

	std::vector<TypeSlot> types;
	real_t max_radius = 0.0;

	// Ground copy from StationGround.
	bool has_ground = false;
	std::vector<float> ground_heights;
	std::vector<uint8_t> ground_blocked;
	int ground_width = 0;
	int ground_depth = 0;
	real_t ground_cell_size = 1.0;
	Vector2 ground_origin;
	AABB ground_bounds;

	// Spatial grid over the ground bounds (counting sort by cell).
	int grid_cols = 0;
	int grid_rows = 0;
	real_t grid_cell_size = 0.0;
	std::vector<int> grid_start;
	std::vector<int> grid_items;
	std::vector<int> grid_cell_of;
	bool grid_dirty = true;

	FlowField flow;
	// In ground cells; empty until placed.
	Rect2i flow_window;
	std::vector<uint8_t> flow_window_blocked;
	int flow_recenters = 0;
	bool flow_dirty = true;
	double flow_since_build = 0.0;
	double last_flow_build_ms = 0.0;
	int flow_builds = 0;

	bool use_awareness = false;
	bool known = false;
	Vector3 known_position;
	std::vector<Lure> lures;
	int infected_count = 0;
	double tier_damage_mult[2] = { 1.0, 1.0 };
	double hit_infect_chance = 0.0;
	bool lure_infects = false;
	double blight_dps_mult = 1.0;
	double blight_spread_mult = 1.0;
	double blight_floor = 0.0;
	bool target_untouchable = false;

	bool frozen = false;
	double accumulator = 0.0;
	double last_step_ms = 0.0;
	double last_tick_ms = 0.0;
	std::mt19937 rng;
};
