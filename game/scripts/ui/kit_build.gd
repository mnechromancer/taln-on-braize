class_name KitBuild
extends HBoxContainer
## What he has in a Desolation run or the Final Desolation, as pictures: each kit, and
## beside it everything he has for it (P2-178).

const BETWEEN := 26
const CLOSE := 6
## With more than this their pictures are small.
const MANY := 14


## gains: "kit.node", more than once for what he can have more than once. ways: those he
## learned from the Fused.
func _init(kits: Array[StringName], gains: Array[StringName], ways: Array[StringName] = []) -> void:
	add_theme_constant_override(&"separation", BETWEEN)
	alignment = BoxContainer.ALIGNMENT_CENTER
	var big: int = 1 + int(gains.size() + ways.size() <= MANY)
	for kit in kits:
		var one := HBoxContainer.new()
		one.add_theme_constant_override(&"separation", CLOSE)
		one.add_child(KitIcons.image(kit, 2))
		var seen: Array[StringName] = []
		for id in gains:
			if StringName(String(id).get_slice(".", 0)) != kit or seen.has(id):
				continue
			seen.append(id)
			one.add_child(KitIcons.image(KitTree.icon(kit, StringName(String(id).get_slice(".", 1))), big))
			if gains.count(id) > 1:
				one.add_child(MenuLook.label("x%d" % gains.count(id), 14, MenuLook.TEXT))
		for way in ways:
			if KitKnack.kit_of(way) == kit:
				one.add_child(KitIcons.image(way, big))
		_put(one)
	# What two of them do together stands at the end.
	var pairs: Array[StringName] = gains.filter(KitPair.is_one)
	if not pairs.is_empty():
		var both := HBoxContainer.new()
		both.add_theme_constant_override(&"separation", CLOSE)
		for id in pairs:
			both.add_child(KitIcons.image(id, 2))
		_put(both)


func _put(one: HBoxContainer) -> void:
	for picture in one.get_children():
		(picture as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(one)
