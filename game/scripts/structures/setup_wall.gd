class_name SetupWall
extends Structure
## A lane setup's wall (P2-33, spec v1.24): a row of posts sharing one
## Health. Unlike a StoneWall it doesn't block the ground: each post is a
## lure, so walkers near it stop and beat on it, and are kept out of its
## stone, while the Well's constructs walk through. This node is the wall's
## Health; the posts are Structures beside it that hand their damage here.

const HEIGHT := 1.6

var post_count: int = 1
var post_radius: float = 1.0
var post_pull: float = 0.0
var posts: Array[Structure] = []


func _init() -> void:
	kind = &"setup_wall"
	counted = false
	lifetime_left = INF


## Stands the posts in a row across the lane (x), centred here.
func raise_posts(structures: Structures) -> void:
	for k in post_count:
		var post := Post.new()
		post.wall = self
		post.body_radius = post_radius
		post.pull_radius = post_pull
		posts.append(post)
		structures.add(post, position + Vector3((k - (post_count - 1) * 0.5) * post_radius * 2.0, 0.0, 0.0), 0)


func reach() -> float:
	return post_count * post_radius


func crumble(by_swarm: bool) -> void:
	if _gone:
		return
	for post in posts:
		if is_instance_valid(post):
			post.crumble(by_swarm)
	super(by_swarm)


class Post:
	extends Structure

	var wall: SetupWall

	func _init() -> void:
		kind = &"setup_post"
		counted = false
		lifetime_left = INF

	func _ready() -> void:
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(body_radius * 1.9, HEIGHT, body_radius)
		mesh.mesh = box
		mesh.position.y = HEIGHT * 0.5
		mesh.material_override = SetupSpot.bright(&"bone")
		add_child(mesh)

	func take_damage(amount: float) -> void:
		if is_instance_valid(wall):
			wall.take_damage(amount)
