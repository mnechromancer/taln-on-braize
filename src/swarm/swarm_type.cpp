#include "swarm_type.h"

double SwarmType::get_resist(int p_damage_type) const {
	switch (p_damage_type) {
		case DAMAGE_KINETIC:
			return resist_kinetic;
		case DAMAGE_VOID:
			return resist_void;
		case DAMAGE_BLIGHT:
			return resist_blight;
		default:
			ERR_FAIL_V_MSG(1.0, vformat("Unknown damage type %d.", p_damage_type));
	}
}

void SwarmType::_bind_methods() {
	BIND_ENUM_CONSTANT(BEHAVIOR_SEEK);
	BIND_ENUM_CONSTANT(TIER_SWARM);
	BIND_ENUM_CONSTANT(TIER_ELITE);
	BIND_ENUM_CONSTANT(MOTE_TAG_SWARM);
	BIND_ENUM_CONSTANT(MOTE_TAG_ELITE);
	BIND_ENUM_CONSTANT(MOTE_TAG_COMMANDER);
	BIND_ENUM_CONSTANT(DAMAGE_KINETIC);
	BIND_ENUM_CONSTANT(DAMAGE_VOID);
	BIND_ENUM_CONSTANT(DAMAGE_BLIGHT);

	ClassDB::bind_method(D_METHOD("get_resist", "damage_type"), &SwarmType::get_resist);

	SWARM_BIND_PROPERTY(SwarmType, Variant::STRING_NAME, id, PROPERTY_HINT_NONE, "");
	SWARM_BIND_PROPERTY(SwarmType, Variant::INT, family, PROPERTY_HINT_RANGE, "0,8,1");
	SWARM_BIND_PROPERTY(SwarmType, Variant::INT, tier, PROPERTY_HINT_ENUM, "Swarm,Elite");
	SWARM_BIND_PROPERTY(SwarmType, Variant::FLOAT, hp, PROPERTY_HINT_RANGE, "0,10000,0.1");
	SWARM_BIND_PROPERTY(SwarmType, Variant::FLOAT, contact_damage, PROPERTY_HINT_RANGE, "0,1000,0.1");
	SWARM_BIND_PROPERTY(SwarmType, Variant::INT, contact_damage_type, PROPERTY_HINT_ENUM, "Kinetic,Void,Blight");
	SWARM_BIND_PROPERTY(SwarmType, Variant::FLOAT, speed_min, PROPERTY_HINT_RANGE, "0,20,0.1,suffix:m/s");
	SWARM_BIND_PROPERTY(SwarmType, Variant::FLOAT, speed_max, PROPERTY_HINT_RANGE, "0,20,0.1,suffix:m/s");
	SWARM_BIND_PROPERTY(SwarmType, Variant::FLOAT, mass, PROPERTY_HINT_RANGE, "0,100,0.1");
	SWARM_BIND_PROPERTY(SwarmType, Variant::FLOAT, radius, PROPERTY_HINT_RANGE, "0,5,0.01,suffix:m");
	SWARM_BIND_PROPERTY(SwarmType, Variant::FLOAT, separation_weight, PROPERTY_HINT_RANGE, "0,10,0.05");
	ADD_GROUP("Resistances", "resist_");
	SWARM_BIND_PROPERTY(SwarmType, Variant::FLOAT, resist_kinetic, PROPERTY_HINT_RANGE, "0,5,0.05");
	SWARM_BIND_PROPERTY(SwarmType, Variant::FLOAT, resist_void, PROPERTY_HINT_RANGE, "0,5,0.05");
	SWARM_BIND_PROPERTY(SwarmType, Variant::FLOAT, resist_blight, PROPERTY_HINT_RANGE, "0,5,0.05");
	ADD_GROUP("", "");
	SWARM_BIND_PROPERTY(SwarmType, Variant::INT, spawn_cost, PROPERTY_HINT_RANGE, "0,100,1");
	SWARM_BIND_PROPERTY(SwarmType, Variant::INT, behavior, PROPERTY_HINT_ENUM, "Seek");
	SWARM_BIND_PROPERTY(SwarmType, Variant::FLOAT, investiture_drop, PROPERTY_HINT_RANGE, "0,1000,0.5");
	ADD_GROUP("Commander", "commander_");
	SWARM_BIND_PROPERTY(SwarmType, Variant::FLOAT, commander_radius, PROPERTY_HINT_RANGE, "0,50,0.5,suffix:m");
	SWARM_BIND_PROPERTY(SwarmType, Variant::FLOAT, commander_speed_mult, PROPERTY_HINT_RANGE, "0,5,0.05");
	SWARM_BIND_PROPERTY(SwarmType, Variant::FLOAT, commander_damage_mult, PROPERTY_HINT_RANGE, "0,5,0.05");
	ADD_GROUP("Awareness", "");
	SWARM_BIND_PROPERTY(SwarmType, Variant::BOOL, spotter, PROPERTY_HINT_NONE, "");
	SWARM_BIND_PROPERTY(SwarmType, Variant::FLOAT, sight_range, PROPERTY_HINT_RANGE, "0,100,0.5,suffix:m");
	ADD_GROUP("Lures", "");
	SWARM_BIND_PROPERTY(SwarmType, Variant::FLOAT, structure_damage_mult, PROPERTY_HINT_RANGE, "0,100,0.1");
	SWARM_BIND_PROPERTY(SwarmType, Variant::INT, ignores_lures, PROPERTY_HINT_FLAGS, "Structures,Constructs,Taln");
	SWARM_BIND_PROPERTY(SwarmType, Variant::BOOL, outruns, PROPERTY_HINT_NONE, "");
	SWARM_BIND_PROPERTY(SwarmType, Variant::FLOAT, throw_range, PROPERTY_HINT_RANGE, "0,50,0.5,suffix:m");
	SWARM_BIND_PROPERTY(SwarmType, Variant::FLOAT, throw_interval, PROPERTY_HINT_RANGE, "0.05,20,0.05,suffix:s");
	SWARM_BIND_PROPERTY(SwarmType, Variant::BOOL, lobs, PROPERTY_HINT_NONE, "");
	ADD_GROUP("Aim", "");
	SWARM_BIND_PROPERTY(SwarmType, Variant::FLOAT, body_height, PROPERTY_HINT_RANGE, "0,10,0.05,suffix:m");
	SWARM_BIND_PROPERTY(SwarmType, Variant::FLOAT, eye_height, PROPERTY_HINT_RANGE, "0,10,0.05,suffix:m");
	SWARM_BIND_PROPERTY(SwarmType, Variant::FLOAT, eye_ahead, PROPERTY_HINT_RANGE, "0,5,0.05,suffix:m");
	SWARM_BIND_PROPERTY(SwarmType, Variant::FLOAT, eye_radius, PROPERTY_HINT_RANGE, "0,5,0.01,suffix:m");
	ADD_GROUP("Plate", "");
	SWARM_BIND_PROPERTY(SwarmType, Variant::FLOAT, plate_breaks, PROPERTY_HINT_RANGE, "0,1000,0.5");
	SWARM_BIND_PROPERTY(SwarmType, Variant::STRING_NAME, bare_figure, PROPERTY_HINT_NONE, "");
	SWARM_BIND_PROPERTY(SwarmType, Variant::FLOAT, turn_rate, PROPERTY_HINT_RANGE, "0,50,0.1,suffix:rad/s");
	SWARM_BIND_PROPERTY(SwarmType, Variant::FLOAT, watch_range, PROPERTY_HINT_RANGE, "0,100,0.5,suffix:m");
	ADD_GROUP("Rendering", "");
	SWARM_BIND_PROPERTY(SwarmType, Variant::STRING_NAME, figure, PROPERTY_HINT_NONE, "");
	SWARM_BIND_PROPERTY(SwarmType, Variant::FLOAT, stride, PROPERTY_HINT_RANGE, "0,10,0.05,suffix:m");
	SWARM_BIND_PROPERTY(SwarmType, Variant::OBJECT, mesh, PROPERTY_HINT_RESOURCE_TYPE, "Mesh");
	SWARM_BIND_PROPERTY(SwarmType, Variant::OBJECT, material, PROPERTY_HINT_RESOURCE_TYPE, "Material");
}
