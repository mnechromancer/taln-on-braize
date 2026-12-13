class_name BoonDef
extends Resource
## One bargain's data record (Design Doc v2.0 §11, spec v1.4 #10–11,
## P2-16): what Sja-Anat left in Taln, offered through the two things she
## Enlightened. Run-scoped, no slot. Toa'uma's bargains carry their cost in
## what they do (Strain, noise, attention); the culture's carry a separate
## bane. Boon .tres files live under data/boons/.
##
## effects and bane map effect keys to numbers; the Boons node applies them
## (see its EFFECTS list). Multipliers default to 1, amounts to 0.

enum Source { TOAUMA, CULTURE }

@export var id: StringName = &""
@export var display_name: String = ""
@export var source: Source = Source.TOAUMA
## One stat line under the name on the offer (P2-18: numbers, not prose).
@export var line: String = ""
## The bane as a stat line, on its own row after "Bane:"; empty for Toa'uma's bargains.
@export var bane_line: String = ""
@export var tags: Array[StringName] = []
## The button role this bargain feeds (spec v1.12 #5, v1.14 #2).
@export var role: SkillDef.Role = SkillDef.Role.NONE
@export var effects: Dictionary = {}
## The culture's price (same keys); empty for Toa'uma's bargains.
@export var bane: Dictionary = {}


## Both halves of the bargain together.
func all_effects() -> Dictionary:
	var out: Dictionary = effects.duplicate()
	out.merge(bane, true)
	return out
