class_name KitWatchers
extends Node3D
## Nine people who stand at the back of The Parting and look at him (P2-56, spec
## v1.71). One of them waves. Nobody is there: whoever he gets near is gone, and
## nothing hits them. They only show.

const WAVES := 4
const BEAT := 0.42

var run: KitRun

var _cards: Array[FigureCard] = []
var _stand: PackedFloat32Array = FigurePoses.pose(Vector2(0.03, -0.03), Vector2(-0.05, -0.04), Vector2(0.03, -0.03), Vector2(0.16, 0.18))
var _wave: Array[PackedFloat32Array] = [
	FigurePoses.pose(Vector2(0.03, -0.03), Vector2(-0.05, -0.04), Vector2(0.03, 2.75), Vector2(0.16, 0.1)),
	FigurePoses.pose(Vector2(0.03, -0.03), Vector2(-0.05, -0.04), Vector2(0.03, 2.75), Vector2(0.16, 0.75)),
]
var _clock: float = 0.0


func _init(of: KitRun) -> void:
	name = "KitWatchers"
	run = of
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	for at in run.story.station.watchers:
		var place := Node3D.new()
		add_child(place)
		place.global_position = KitMapLayout.on_ground(at)
		if run.figures.pictures:
			var card := FigureCard.new()
			card.set_up(run.figures.pictures, &"taln")
			place.add_child(card)
			_cards.append(card)


## How many of them he can still see.
func left() -> int:
	return get_child_count()


func _process(delta: float) -> void:
	_clock += delta
	var me: Vector3 = run.taln().global_position
	for i in range(_cards.size() - 1, -1, -1):
		var card: FigureCard = _cards[i]
		var at: Vector3 = card.global_position
		card.face = KitTaln.bearing_of(me - at)
		var beat: int = int(_clock / BEAT)
		# The one in the middle, now and then.
		var waves: bool = i == 0 and beat % (WAVES * 4) < WAVES
		card.take(&"wave" if waves else &"stand", _wave[beat % 2] if waves else _stand, 0.15)
		card.show_now(delta)


func _physics_process(_delta: float) -> void:
	var me: Vector3 = run.taln().global_position
	for i in range(get_child_count() - 1, -1, -1):
		var place: Node3D = get_child(i)
		if place.global_position.distance_to(me) < run.story.station.watchers_go:
			run.fx.puff(place.global_position + Vector3.UP, 8, KitLook.PALETTE.color(&"well_glow"), 2.0, 0.3, 1.0)
			_cards = _cards.filter(func(card: FigureCard) -> bool: return card.get_parent() != place)
			remove_child(place)
			place.queue_free()
