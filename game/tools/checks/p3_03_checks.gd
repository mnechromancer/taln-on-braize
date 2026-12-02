extends SceneTree
## P3-03 (the Shelf's kit and breaker) checks, run headless at a fixed 60 fps:
## every kit .glb and the breaker load with their node and material names and
## stay inside their triangle budgets; environment materials carry only
## environment palette colours; the breaker stands 3+ times Taln's height and
## leaves its trigger ring walkable; the site recolours its seams by state and
## lifts the beacon above it; and the kit encloses the CSG it dresses (every
## exposed CSG face has a kit face a little outside it, walkable tops within
## about 5 cm). Prints PASS/FAIL per check and exits with the number of
## failures. Meta state goes to user://checks_meta.json.
##
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p3_03_checks.gd

const SLICE := "res://scenes/braize_slice.tscn"
const TALN := "res://scenes/taln.tscn"
const PALETTE := "res://data/art/palette.tres"
const CHECKS_META := "user://checks_meta.json"
const KIT := "res://art/models/kit/%s.glb"
const KIT_BUDGET := 2000
const BREAKER := "res://art/models/shelf_breaker.glb"
const BREAKER_BUDGET := 30000
const BREAKER_SCALE_MIN := 3.0
## Every kit piece: the nodes code or the builder reads, and its materials.
const PIECES := {
	"ridge_a": [["RidgeA"], [&"Env_GroundBase"]],
	"ridge_b": [["RidgeB"], [&"Env_GroundBase"]],
	"ridge_c": [["RidgeC"], [&"Env_GroundBase"]],
	"wall_block": [["WallBlock"], [&"Env_GroundBase"]],
	"plateau": [["Plateau"], [&"Env_GroundBase", &"Env_WellGlow"]],
	"ledge_block": [["LedgeBlock"], [&"Env_GroundBase", &"Env_WellGlow"]],
	"ramp_20": [["Ramp20"], [&"Env_GroundBase"]],
	"crag_a": [["CragA", "Collider_Stump"], [&"Env_GroundBase", &"Env_WellGlow"]],
	"crag_b": [["CragB", "Collider_Base", "Collider_Stack"], [&"Env_GroundBase", &"Env_WellGlow"]],
	"pillar": [["Pillar", "Collider_Shaft"], [&"Env_GroundBase", &"Env_WellGlow"]],
}
const BREAKER_NODES := ["ShelfBreaker", "Collider_Foot0", "Collider_Foot1", "Collider_Foot2"]
const BREAKER_MATERIALS := [&"Env_GroundBase", &"Breaker_Seam"]
const COLOR_TOLERANCE := 2.5 / 255.0

## The CSG the kit dresses, and how far out its kit face may sit.
const DRESSED := ["RidgeI0", "RidgeI1", "RidgeI2", "ShelfPlateau", "ShelfPlateauRamp0", "ShelfPlateauRamp3",
		"ShelfPlateauRamp6", "ShelfLedge", "ShelfLedgeRamp", "ShelfWallA", "ShelfWallB"]
## Where Taln walks: the kit's top within this of the CSG's.
const WALKABLE := ["ShelfPlateau", "ShelfPlateauRamp0", "ShelfPlateauRamp3", "ShelfPlateauRamp6", "ShelfLedge",
		"ShelfLedgeRamp"]
const WALK_MAX := 0.06
## A kit face closer than this to the CSG's would z-fight.
const MIN_GAP := 0.005
const COVER_MAX := 1.0
const COLLIDER_COVER_MAX := 2.2
const SPACING := 0.5
const RIDGE_SPACING := 1.0
const EDGE_INSET := 0.04
const INSIDE_TOLERANCE := 0.01

var meta: Meta
var failures: int = 0


func _init() -> void:
	_run()


func _run() -> void:
	await process_frame
	await process_frame
	meta = Meta.state()
	meta.redirect(CHECKS_META)
	meta.wipe()
	var palette: Palette = load(PALETTE)
	_check_kit(palette)
	_check_breaker_model(palette)
	var slice: Node3D = (load(SLICE) as PackedScene).instantiate()
	_check_enclosure(slice)
	await _check_site(slice)
	slice.free()
	print("")
	print("MANUAL  rendered capture of the dressed Shelf and its breaker (CLAUDE.md recipe), judged in P3-05.")
	print("")
	meta.wipe()
	print("%d check(s) failed." % failures if failures > 0 else "All automated checks passed.")
	quit(failures)


func _check(label: String, ok: bool, detail: String) -> void:
	print("%s  %s  (%s)" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


# --- The models ---------------------------------------------------------------------------------------------------

func _check_kit(palette: Palette) -> void:
	var bad: Array[String] = []
	var counts: Array[String] = []
	var colours: Array[String] = []
	for piece: String in PIECES:
		var scene: PackedScene = load(KIT % piece)
		if scene == null:
			bad.append("%s doesn't load" % piece)
			continue
		var root: Node3D = scene.instantiate()
		bad.append_array(_names(piece, root, PIECES[piece][0], PIECES[piece][1]))
		var tris: int = _triangles(root)
		counts.append("%s %d" % [piece, tris])
		if tris > KIT_BUDGET:
			bad.append("%s has %d triangles" % [piece, tris])
		colours.append_array(_off_palette(piece, root, palette, false))
		root.free()
	_check("Every kit piece loads with its node and material names, within %d triangles" % KIT_BUDGET,
			bad.is_empty(), "; ".join(bad) if bad else ", ".join(counts))
	_check("Kit materials are environment roles in environment palette colours only", colours.is_empty(),
			"; ".join(colours) if colours else "%d pieces" % PIECES.size())


func _check_breaker_model(palette: Palette) -> void:
	var scene: PackedScene = load(BREAKER)
	if scene == null:
		_check("The Shelf's breaker loads", false, BREAKER)
		return
	var root: Node3D = scene.instantiate()
	var bad: Array[String] = _names("shelf_breaker", root, BREAKER_NODES, BREAKER_MATERIALS)
	var tris: int = _triangles(root)
	if tris > BREAKER_BUDGET:
		bad.append("%d triangles" % tris)
	_check("The breaker loads with its node and material names, within %d triangles" % BREAKER_BUDGET,
			bad.is_empty(), "; ".join(bad) if bad else "%d triangles" % tris)
	var colours: Array[String] = _off_palette("shelf_breaker", root, palette, true)
	_check("The breaker's body is environment colours; only its seams carry a signal hue", colours.is_empty(),
			"; ".join(colours) if colours else "Env_GroundBase body, Breaker_Seam in threat")

	var taln_height: float = _taln_height()
	var box := AABB()
	var low: Array[String] = []
	var radius: float = (load("res://data/tuning/region_tuning.tres") as RegionTuning).site_radius
	for mesh_instance: MeshInstance3D in _meshes(root):
		var xform: Transform3D = _relative(mesh_instance, root)
		box = box.merge(xform * mesh_instance.get_aabb())
		for v: Vector3 in mesh_instance.mesh.get_faces():
			var p: Vector3 = xform * v
			if Vector2(p.x, p.z).length() < radius and p.y < taln_height + 0.5 and low.size() < 3:
				low.append("%.2f m up at %.2f m out" % [p.y, Vector2(p.x, p.z).length()])
	_check("The breaker stands %.1f+ times Taln's height" % BREAKER_SCALE_MIN,
			box.end.y >= BREAKER_SCALE_MIN * taln_height,
			"%.1f m against Taln's %.1f m: x%.1f" % [box.end.y, taln_height, box.end.y / taln_height])
	_check("Inside the site's ring nothing of the breaker hangs below Taln's head + 0.5 m", low.is_empty(),
			"; ".join(low) if low else "ring radius %.1f m" % radius)
	root.free()


func _names(piece: String, root: Node, nodes: Array, materials: Array) -> Array[String]:
	var bad: Array[String] = []
	for node_name: String in nodes:
		if root.find_child(node_name, true, false) == null:
			bad.append("%s has no node %s" % [piece, node_name])
	var found: Array[StringName] = []
	for mesh_instance: MeshInstance3D in _meshes(root):
		for i in mesh_instance.mesh.get_surface_count():
			var mat: Material = mesh_instance.mesh.surface_get_material(i)
			var mat_name := StringName(mat.resource_name if mat else "")
			if not found.has(mat_name):
				found.append(mat_name)
	for mat_name: StringName in materials:
		if not found.has(mat_name):
			bad.append("%s has no material %s" % [piece, mat_name])
	for mat_name: StringName in found:
		if not materials.has(mat_name):
			bad.append("%s has an unexpected material '%s'" % [piece, mat_name])
	return bad


## Env_<Role> must be an environment role in its own colour; with seams_allowed,
## Breaker_Seam may be a signal role's colour; nothing else may appear.
func _off_palette(piece: String, root: Node, palette: Palette, seams_allowed: bool) -> Array[String]:
	var bad: Array[String] = []
	for mesh_instance: MeshInstance3D in _meshes(root):
		for i in mesh_instance.mesh.get_surface_count():
			var mat := mesh_instance.mesh.surface_get_material(i) as BaseMaterial3D
			if mat == null:
				bad.append("%s: a surface with no flat material" % piece)
				continue
			var colour: Color = mat.albedo_color
			if mat.resource_name.begins_with("Env_"):
				var role := StringName(mat.resource_name.trim_prefix("Env_").to_snake_case())
				if not palette.environment.has(role):
					bad.append("%s: %s isn't an environment role" % [piece, mat.resource_name])
				elif not _same(colour, palette.environment[role]):
					bad.append("%s: %s is #%s, not #%s" % [piece, mat.resource_name, colour.to_html(false),
							palette.environment[role].to_html(false)])
			elif seams_allowed and mat.resource_name == "Breaker_Seam":
				if not palette.signals.values().any(func(c: Color) -> bool: return _same(colour, c)):
					bad.append("%s: Breaker_Seam #%s isn't a signal colour" % [piece, colour.to_html(false)])
			else:
				bad.append("%s: '%s' isn't an environment material" % [piece, mat.resource_name])
	return bad


func _same(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) <= COLOR_TOLERANCE and absf(a.g - b.g) <= COLOR_TOLERANCE \
			and absf(a.b - b.b) <= COLOR_TOLERANCE


func _triangles(root: Node) -> int:
	var total: int = 0
	for mesh_instance: MeshInstance3D in _meshes(root):
		total += mesh_instance.mesh.get_faces().size() / 3
	return total


func _taln_height() -> float:
	var taln: Node = (load(TALN) as PackedScene).instantiate()
	var height: float = 0.0
	for shape: Node in taln.find_children("*", "CollisionShape3D", true, false):
		if (shape as CollisionShape3D).shape is CapsuleShape3D:
			height = maxf(height, ((shape as CollisionShape3D).shape as CapsuleShape3D).height)
	taln.free()
	return height


func _meshes(root: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		if (node as MeshInstance3D).mesh != null:
			out.append(node as MeshInstance3D)
	return out


## A node's transform relative to an ancestor (nothing here is in the tree).
func _relative(node: Node, ancestor: Node) -> Transform3D:
	var xform := Transform3D.IDENTITY
	var at: Node = node
	while at != ancestor and at != null:
		if at is Node3D:
			xform = (at as Node3D).transform * xform
		at = at.get_parent()
	return xform


# --- The site -----------------------------------------------------------------------------------------------------

func _check_site(slice: Node3D) -> void:
	var site := slice.get_node("TheShelf/BreakerSite") as BreakerSite
	var breaker := site.get_node_or_null("Breaker") as Node3D
	_check("The Shelf's breaker stands as a child of its site", breaker != null and _meshes(breaker).size() > 0,
			"TheShelf/BreakerSite/Breaker")
	if breaker == null:
		return
	site.get_parent().remove_child(site)
	site.owner = null
	root.add_child(site)
	await process_frame
	var seams: int = 0
	var dressed: int = 0
	for mesh_instance: MeshInstance3D in _meshes(breaker):
		for i in mesh_instance.mesh.get_surface_count():
			var mat: Material = mesh_instance.mesh.surface_get_material(i)
			var override: Material = mesh_instance.get_surface_override_material(i)
			if mat.resource_name == "Breaker_Seam":
				seams += 1 if override == site.state_material() else 0
			elif override is ShaderMaterial:
				dressed += 1
	var colours: Array[String] = []
	for state: BreakerSite.State in [BreakerSite.State.WAITING, BreakerSite.State.SIEGE, BreakerSite.State.FALLEN]:
		site.set_state(state)
		colours.append("#" + site.state_material().albedo_color.to_html(false))
	site.set_state(BreakerSite.State.WAITING)
	var palette: Palette = load("res://data/art/palette.tres")
	var threat: String = "#" + palette.color(&"threat").to_html(false)
	_check("The site gives the breaker's seams its state material (threat waiting and under siege, ash once fallen) and the body the pixel render's",
			seams > 0 and dressed > 0 and colours.size() == 3 and colours[0] == threat and colours[1] == threat
			and colours[2] != threat,
			"%d seam surface(s), %d body surface(s); waiting/siege/fallen %s" % [seams, dressed, "/".join(colours)])
	var top: float = 0.0
	for mesh_instance: MeshInstance3D in _meshes(breaker):
		top = maxf(top, (_relative(mesh_instance, site) * mesh_instance.get_aabb()).end.y)
	var beacon := site.get_node("Beacon") as MeshInstance3D
	var column := beacon.mesh as CylinderMesh
	var bottom: float = beacon.position.y - column.height * 0.5
	_check("The beacon starts above the breaker and still tops out at the beacon height",
			bottom >= top - 0.01 and is_equal_approx(bottom + column.height, site.tuning.beacon_height),
			"from %.1f m (breaker top %.1f m) to %.1f m" % [bottom, top, bottom + column.height])
	site.queue_free()
	await process_frame


# --- Enclosure ----------------------------------------------------------------------------------------------------

## Every exposed face of the dressed CSG (and of the crags', pillars' and
## breaker's collider cylinders) is sampled; from each sample a ray along the
## face's normal must meet a kit face pointing the same way, at least MIN_GAP
## out (no z-fight) and no further than its cover limit. Samples inside
## another dressed solid (where a ramp meets its plateau) are skipped.
func _check_enclosure(slice: Node3D) -> void:
	var raised: Node3D = slice.get_node("RaisedGeometry")
	var solids: Array[Dictionary] = []
	for csg_name: String in DRESSED:
		var node := raised.get_node_or_null(csg_name) as CSGShape3D
		if node == null:
			_check("The dressed CSG is there", false, "no %s" % csg_name)
			return
		solids.append(_solid(node, _relative(node, slice), WALKABLE.has(csg_name), COVER_MAX))
	for node: Node in raised.get_children():
		if node is CSGCylinder3D:
			solids.append(_solid(node as CSGShape3D, _relative(node, slice), false, COLLIDER_COVER_MAX))
	var kit: Array[Dictionary] = []
	for parent_path: String in ["ShelfDressing", "TheShelf/BreakerSite/Breaker"]:
		for mesh_instance: MeshInstance3D in _meshes(slice.get_node(parent_path)):
			kit.append(_kit_mesh(mesh_instance, _relative(mesh_instance, slice)))

	var report: Array[String] = []
	var walk_report: Array[String] = []
	var samples: int = 0
	var bad: int = 0
	var walk_samples: int = 0
	var walk_bad: int = 0
	var walk_worst: float = 0.0
	var colliders: int = 0
	for solid: Dictionary in solids:
		if solid.kind == &"cylinder":
			colliders += 1
		for sample: Array in _samples(solid):
			var p: Vector3 = sample[0]
			var n: Vector3 = sample[1]
			if p.y < EDGE_INSET or _inside_other(p, solid, solids):
				continue
			var walk: bool = solid.walkable and n.y > 0.5
			var limit: float = WALK_MAX if walk else solid.cover
			var gap: float = _cover(p, n, limit, kit)
			samples += 1
			if walk:
				walk_samples += 1
				walk_worst = maxf(walk_worst, gap)
			if gap < MIN_GAP or gap > limit:
				bad += 1
				if walk:
					walk_bad += 1
					if walk_report.size() < 4:
						walk_report.append("%s at (%.1f, %.2f, %.1f): %s" % [solid.name, p.x, p.y, p.z, _gap_text(gap)])
				elif report.size() < 6:
					report.append("%s at (%.1f, %.1f, %.1f) facing (%.1f, %.1f, %.1f): %s" % [solid.name, p.x, p.y,
							p.z, n.x, n.y, n.z, _gap_text(gap)])
	_check("The kit encloses the Shelf's CSG and every collider cylinder (a kit face %.3f-%.1f m out of each)" % [MIN_GAP,
			COVER_MAX], bad == 0, "; ".join(report + walk_report) if bad > 0 \
			else "%d samples over %d CSG pieces and %d colliders" % [samples, DRESSED.size(), colliders])
	_check("Walkable tops (plateau, ledge, ramps) stay within %.2f m of the CSG's" % WALK_MAX, walk_bad == 0,
			"; ".join(walk_report) if walk_bad > 0 else "%d samples, highest %.3f m" % [walk_samples, walk_worst])


func _gap_text(gap: float) -> String:
	if gap == INF:
		return "no kit face"
	return "%.3f m" % gap


## A CSG shape as the check reads it: kind, its transform from the slice, and
## what describes its local solid.
func _solid(node: CSGShape3D, xform: Transform3D, walkable: bool, cover: float) -> Dictionary:
	var solid := {"name": String(node.name), "xform": xform, "inverse": xform.affine_inverse(), "walkable": walkable,
			"cover": cover}
	if node is CSGBox3D:
		solid.kind = &"box"
		solid.size = (node as CSGBox3D).size
	elif node is CSGPolygon3D:
		solid.kind = &"polygon"
		solid.polygon = (node as CSGPolygon3D).polygon
		solid.depth = (node as CSGPolygon3D).depth
	else:
		solid.kind = &"cylinder"
		solid.radius = (node as CSGCylinder3D).radius
		solid.height = (node as CSGCylinder3D).height
	return solid


## Points on the solid's exposed faces (not its floor) with outward normals, in
## the slice's frame. A cylinder is sampled on its circumscribed circle, so a
## nine-sided CSG one is covered if that is.
func _samples(solid: Dictionary) -> Array[Array]:
	var local: Array[Array] = []
	var spacing: float = RIDGE_SPACING if solid.name.begins_with("Ridge") else SPACING
	match solid.kind:
		&"box":
			var h: Vector3 = solid.size * 0.5
			for axis in 3:
				for sign_: float in [-1.0, 1.0]:
					if axis == 1 and sign_ < 0.0:
						continue
					var u: int = (axis + 1) % 3
					var v: int = (axis + 2) % 3
					for a: float in _steps(-h[u], h[u], spacing):
						for b: float in _steps(-h[v], h[v], spacing):
							var p := Vector3.ZERO
							p[axis] = h[axis] * sign_
							p[u] = a
							p[v] = b
							var n := Vector3.ZERO
							n[axis] = sign_
							local.append([p, n])
		&"polygon":
			var poly: PackedVector2Array = solid.polygon
			var centre := Vector2.ZERO
			for q in poly:
				centre += q
			centre /= poly.size()
			for i in poly.size():
				var a: Vector2 = poly[i]
				var b: Vector2 = poly[(i + 1) % poly.size()]
				var normal := Vector2(b.y - a.y, -(b.x - a.x)).normalized()
				if normal.dot((a + b) * 0.5 - centre) < 0.0:
					normal = -normal
				for t: float in _steps(0.0, a.distance_to(b), spacing):
					var q: Vector2 = a + (b - a).normalized() * t
					for z: float in _steps(-solid.depth, 0.0, spacing):
						local.append([Vector3(q.x, q.y, z), Vector3(normal.x, normal.y, 0.0)])
			var lo := Vector2(INF, INF)
			var hi := Vector2(-INF, -INF)
			for q in poly:
				lo = lo.min(q)
				hi = hi.max(q)
			for x: float in _steps(lo.x, hi.x, spacing):
				for y: float in _steps(lo.y, hi.y, spacing):
					if _in_polygon(Vector2(x, y), poly, -EDGE_INSET):
						local.append([Vector3(x, y, 0.0), Vector3.BACK])
						local.append([Vector3(x, y, -solid.depth), Vector3.FORWARD])
		&"cylinder":
			var r: float = solid.radius
			var hh: float = solid.height * 0.5
			for k in 18:
				var a: float = TAU * k / 18.0
				var dir := Vector3(cos(a), 0.0, sin(a))
				for y: float in _steps(-hh, hh, 0.25):
					local.append([dir * r + Vector3.UP * y, dir])
			for ring: float in [0.0, 0.5, 0.95]:
				for k in 9:
					var a: float = TAU * k / 9.0
					local.append([Vector3(cos(a) * ring * r, hh, sin(a) * ring * r), Vector3.UP])
	var out: Array[Array] = []
	var xform: Transform3D = solid.xform
	var normal_basis: Basis = xform.basis.inverse().transposed()
	for s: Array in local:
		out.append([xform * (s[0] as Vector3), (normal_basis * (s[1] as Vector3)).normalized()])
	return out


## Evenly spaced points across [from, to], kept EDGE_INSET off its ends.
func _steps(from: float, to: float, spacing: float) -> Array[float]:
	var a: float = from + EDGE_INSET
	var b: float = to - EDGE_INSET
	var out: Array[float] = []
	if b <= a:
		out.append((from + to) * 0.5)
		return out
	var count: int = maxi(1, ceili((b - a) / spacing))
	for i in count + 1:
		out.append(a + (b - a) * i / count)
	return out


func _in_polygon(p: Vector2, poly: PackedVector2Array, grow: float) -> bool:
	var centre := Vector2.ZERO
	for q in poly:
		centre += q
	centre /= poly.size()
	for i in poly.size():
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		var normal := Vector2(b.y - a.y, -(b.x - a.x)).normalized()
		if normal.dot((a + b) * 0.5 - centre) < 0.0:
			normal = -normal
		if normal.dot(p - a) > grow:
			return false
	return true


func _inside_other(p: Vector3, self_solid: Dictionary, solids: Array[Dictionary]) -> bool:
	for solid: Dictionary in solids:
		if solid == self_solid:
			continue
		var q: Vector3 = (solid.inverse as Transform3D) * p
		var e: float = INSIDE_TOLERANCE
		match solid.kind:
			&"box":
				var h: Vector3 = solid.size * 0.5
				if absf(q.x) <= h.x + e and absf(q.y) <= h.y + e and absf(q.z) <= h.z + e:
					return true
			&"polygon":
				if q.z <= e and q.z >= -solid.depth - e and _in_polygon(Vector2(q.x, q.y), solid.polygon, e):
					return true
			&"cylinder":
				if absf(q.y) <= solid.height * 0.5 + e and Vector2(q.x, q.z).length() <= solid.radius + e:
					return true
	return false


## A kit mesh's triangles and outward normals in the slice's frame, and its box.
func _kit_mesh(mesh_instance: MeshInstance3D, xform: Transform3D) -> Dictionary:
	var faces: PackedVector3Array = mesh_instance.mesh.get_faces()
	var world := PackedVector3Array()
	var normals := PackedVector3Array()
	world.resize(faces.size())
	for i in faces.size():
		world[i] = xform * faces[i]
	for i in range(0, world.size(), 3):
		# Godot's front faces wind clockwise, so (c - a) x (b - a) points out.
		normals.append((world[i + 2] - world[i]).cross(world[i + 1] - world[i]).normalized())
	return {"tris": world, "normals": normals, "box": xform * mesh_instance.get_aabb()}


## How far along n from p the nearest kit face is, if an outward-facing kit
## face lies within reach (INF if none does). Kit pieces are unions of shells,
## so the nearest face may be one shell's inside; it still counts for z-fight.
func _cover(p: Vector3, n: Vector3, reach: float, kit: Array[Dictionary]) -> float:
	var from: Vector3 = p - n * 0.002
	var nearest: float = INF
	var nearest_out: float = INF
	for mesh: Dictionary in kit:
		if not (mesh.box as AABB).grow(reach + 0.1).has_point(p):
			continue
		var tris: PackedVector3Array = mesh.tris
		var normals: PackedVector3Array = mesh.normals
		for i in range(0, tris.size(), 3):
			var hit: Variant = Geometry3D.ray_intersects_triangle(from, n, tris[i], tris[i + 1], tris[i + 2])
			if hit == null:
				continue
			var d: float = ((hit as Vector3) - p).dot(n)
			nearest = minf(nearest, d)
			if normals[i / 3].dot(n) > 0.0:
				nearest_out = minf(nearest_out, d)
	if nearest_out > reach:
		return INF
	return nearest
