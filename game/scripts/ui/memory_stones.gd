class_name MemoryStones
extends Control
## The ten notes of the music as ten stones (P2-87, spec v2.01), each as high as
## its note, with the picture of whose memory it is over it. One lights up as its
## note sounds. Nothing told yet: a shadow. Given up: broken off. The last is his.

const WIDE := 20.0
const APART := 4.0
const ICON := 16.0
const HIGH := 60.0
## The lowest stone, and how much a step of the scale (a semitone) adds.
const LEAST := 14.0
const STEP := 1.75
const LOWEST := -5
const TOP := 3.0
const STONE := Color("4a4652")
const EDGE := Color("6b6675")
const SHADOW := Color("322f3e")
const HIS := Color("6a4630")
const HIS_EDGE := Color("a8643a")
const HIS_LIT := Color("ffc58f")

var music: KitMusic


func _init(of: KitMusic) -> void:
	music = of
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	custom_minimum_size = Vector2(KitMusic.NOTES * (WIDE + APART) - APART, HIGH)


func _process(_delta: float) -> void:
	queue_redraw()


func stone(i: int) -> Rect2:
	var high: float = roundf(LEAST + (music.tuning.steps[i] - LOWEST) * STEP)
	return Rect2(i * (WIDE + APART), HIGH - high, WIDE, high)


func _draw() -> void:
	var there: Array[bool] = music.remembered()
	for i in KitMusic.NOTES:
		var his: bool = i == KitMusic.NOTES - 1
		var place: Rect2 = stone(i)
		var icon: AtlasTexture = KitIcons.texture(music.stands_for(i))
		draw_texture_rect_region(icon.atlas, Rect2(place.position + Vector2((WIDE - ICON) * 0.5, -ICON - 3.0), Vector2.ONE * ICON), icon.region,
				Color.WHITE if there[i] else Color(0.55, 0.55, 0.55))
		if not there[i]:
			if music.is_given(i):
				# What is left of it, broken off crooked.
				for step in 4:
					var left: float = 5.0 + [4.0, 6.0, 2.0, 0.0][step]
					draw_rect(Rect2(place.position.x + step * WIDE * 0.25, HIGH - left, WIDE * 0.25, left), STONE)
			else:
				draw_rect(place, SHADOW)
			continue
		var lit: float = music.sounds(i)
		draw_rect(place, (HIS if his else STONE).lerp(HIS_EDGE if his else MenuLook.HONOR, lit * 0.8))
		draw_rect(Rect2(place.position, Vector2(WIDE, TOP)), (HIS_EDGE if his else EDGE).lerp(HIS_LIT if his else MenuLook.HONOR, lit))
