#pragma once

#include <godot_cpp/classes/material.hpp>
#include <godot_cpp/classes/mesh.hpp>
#include <godot_cpp/classes/resource.hpp>

#include "property_macros.h"

using namespace godot;

// One swarm enemy type as data (spec §11.2, §11.4). SwarmServer simulates
// every enemy of this type from these numbers; there is no per-enemy script.
class SwarmType : public Resource {
	GDCLASS(SwarmType, Resource);

public:
	enum Behavior {
		BEHAVIOR_SEEK,
	};

	// Enemy tier (spec §8.1) for the tiers SwarmServer simulates.
	enum Tier {
		TIER_SWARM,
		TIER_ELITE,
	};

	// What a kill's mote is tagged with (P2-21): its tier, or a commander
	// (an elite counted apart in the income log).
	enum MoteTag {
		MOTE_TAG_SWARM = TIER_SWARM,
		MOTE_TAG_ELITE = TIER_ELITE,
		MOTE_TAG_COMMANDER,
	};

	// Same order as Damage.Type in GDScript (spec §6.2).
	enum DamageType {
		DAMAGE_KINETIC,
		DAMAGE_VOID,
		DAMAGE_BLIGHT,
	};

	SWARM_ACCESSORS(StringName, id)
	SWARM_ACCESSORS(int, family)
	SWARM_ACCESSORS(int, tier)
	SWARM_ACCESSORS(double, hp)
	SWARM_ACCESSORS(double, contact_damage)
	SWARM_ACCESSORS(int, contact_damage_type)
	SWARM_ACCESSORS(double, speed_min)
	SWARM_ACCESSORS(double, speed_max)
	SWARM_ACCESSORS(double, mass)
	SWARM_ACCESSORS(double, radius)
	SWARM_ACCESSORS(double, separation_weight)
	SWARM_ACCESSORS(double, resist_kinetic)
	SWARM_ACCESSORS(double, resist_void)
	SWARM_ACCESSORS(double, resist_blight)
	SWARM_ACCESSORS(int, spawn_cost)
	SWARM_ACCESSORS(int, behavior)
	SWARM_ACCESSORS(double, investiture_drop)
	SWARM_ACCESSORS(double, commander_radius)
	SWARM_ACCESSORS(double, commander_speed_mult)
	SWARM_ACCESSORS(double, commander_damage_mult)
	SWARM_ACCESSORS(bool, spotter)
	SWARM_ACCESSORS(double, sight_range)
	SWARM_ACCESSORS(double, structure_damage_mult)
	SWARM_ACCESSORS(int, ignores_lures)
	SWARM_ACCESSORS(bool, outruns)
	SWARM_ACCESSORS(double, throw_range)
	SWARM_ACCESSORS(double, throw_interval)
	SWARM_ACCESSORS(bool, lobs)
	SWARM_ACCESSORS(double, body_height)
	SWARM_ACCESSORS(double, eye_height)
	SWARM_ACCESSORS(double, eye_ahead)
	SWARM_ACCESSORS(double, eye_radius)
	SWARM_ACCESSORS(double, plate_breaks)
	SWARM_ACCESSORS(StringName, bare_figure)
	SWARM_ACCESSORS(double, turn_rate)
	SWARM_ACCESSORS(double, watch_range)
	SWARM_ACCESSORS(StringName, figure)
	SWARM_ACCESSORS(double, stride)
	SWARM_ACCESSORS(Ref<Mesh>, mesh)

	bool is_commander() const { return commander_radius > 0.0; }
	SWARM_ACCESSORS(Ref<Material>, material)

	// Multiplier for damage of the given DamageType.
	double get_resist(int p_damage_type) const;

protected:
	static void _bind_methods();

private:
	// Numbers default to zero (resistances to neutral); values live in .tres files.
	StringName id;
	int family = 0;
	int tier = TIER_SWARM;
	double hp = 0.0;
	double contact_damage = 0.0;
	int contact_damage_type = DAMAGE_KINETIC;
	double speed_min = 0.0;
	double speed_max = 0.0;
	double mass = 0.0;
	double radius = 0.0;
	double separation_weight = 0.0;
	double resist_kinetic = 1.0;
	double resist_void = 1.0;
	double resist_blight = 1.0;
	int spawn_cost = 0;
	int behavior = BEHAVIOR_SEEK;
	// Base Investiture in the one mote a rewarded kill drops (spec §2.3); 0 drops none.
	double investiture_drop = 0.0;
	// Commanders (spec v1.4 #7, P2-13): enemies within commander_radius move
	// commander_speed_mult faster and hit commander_damage_mult harder; 0
	// means not a commander.
	double commander_radius = 0.0;
	double commander_speed_mult = 1.0;
	double commander_damage_mult = 1.0;
	// Spotters report Taln to the swarm's Awareness when he's within
	// sight_range with a clear line over the ground (spec v1.4 #6).
	bool spotter = false;
	double sight_range = 0.0;
	// What it does to lures (the lane map's enemies, spec v1.27). Its damage to
	// a lure is multiplied by structure_damage_mult; lures whose group bit
	// (SwarmServer::set_lure_groups) is in ignores_lures neither draw it nor
	// stop it. outruns lifts the cap that keeps the swarm slower than Taln.
	double structure_damage_mult = 1.0;
	int ignores_lures = 0;
	bool outruns = false;
	// With a throw_range it stops this far from a lure's body, whatever the
	// lure's pull, and deals its damage from there every throw_interval.
	double throw_range = 0.0;
	double throw_interval = 1.0;
	// With lobs on, a throw only says where it went (enemy_threw): whoever
	// listens flies the stone and deals what it does when it lands.
	bool lobs = false;
	// Where a straight shot can hit it (P2-41, SwarmServer::ray_hits): a post
	// of its radius and this height, and an eye of this radius at this height,
	// this far out in front of its middle.
	double body_height = 1.6;
	double eye_height = 1.4;
	double eye_ahead = 0.2;
	double eye_radius = 0.25;
	// A plate held in front of it (P2-49): a blow from the front that is weaker
	// than this does nothing, a harder one from any side breaks the plate and
	// loses most of itself doing so. 0 means it has none. Once the plate is gone
	// it is drawn as bare_figure.
	double plate_breaks = 0.0;
	StringName bare_figure;
	// How fast it turns (0: at once), and how near Taln has to be for it to
	// keep its front to him, whichever way it walks (0: never).
	double turn_rate = 0.0;
	double watch_range = 0.0;
	// Drawn as pictures of this figure, when the server has pictures (P2-44, SwarmServer::set_pictures), and the metres
	// it covers in two steps. Without either it is drawn as its mesh, as before.
	StringName figure;
	double stride = 0.0;
	Ref<Mesh> mesh;
	Ref<Material> material;
};

VARIANT_ENUM_CAST(SwarmType::Behavior);
VARIANT_ENUM_CAST(SwarmType::Tier);
VARIANT_ENUM_CAST(SwarmType::MoteTag);
VARIANT_ENUM_CAST(SwarmType::DamageType);
