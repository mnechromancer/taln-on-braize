#pragma once

#include <atomic>
#include <cstdint>
#include <unordered_map>
#include <vector>

#include <godot_cpp/classes/image.hpp>
#include <godot_cpp/classes/image_texture.hpp>
#include <godot_cpp/classes/material.hpp>
#include <godot_cpp/classes/mesh.hpp>
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/classes/texture2d_array.hpp>
#include <godot_cpp/variant/color.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_color_array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>
#include <godot_cpp/variant/vector3.hpp>
#include <godot_cpp/variant/vector3i.hpp>

using namespace godot;

// Draws low-poly figures as small pixel pictures while the game runs (P2-44).
//
// A figure is a handful of triangles, each with an ink (a flat colour and what
// kind it is) and a body part. Whoever wants one shown says from which side,
// how high, how big a pixel is and in what pose; the picture is drawn the first
// time it is asked for and kept in one texture array, the layer nobody has
// looked at for longest making room for new ones. Pixels are GRAIN metres wide,
// or twice, four and eight times that farther off.
//
// A pixel looks at nine points of the model and takes the ink most of them
// agree on, so no colour is ever a blend and an edge is an edge. In a texel, red
// is the ink (0: nothing there), green and blue which way the surface looks along
// the card's right and up (128 is none), alpha how far toward the eye it is (128
// is the card's own plane, GRAIN metres a step). kit_card.gdshader lights them.
//
// The swarm says first, for everybody, what it wants to show (want), then all
// that is missing is drawn at once on every core (draw_wanted), and only then is
// it shown (place_wanted). One picture by itself (place) is drawn on the spot.
//
// Where a picture is comes as four floats, for a MultiMesh's colour:
//   r  x + 256 y            its lower left texel in its layer
//   g  wide + 256 high
//   b  layer + 4096 size
//   a  (ox + 128) + 256 (oy + 128): that corner, in texels from the feet
class FigurePictures : public RefCounted {
	GDCLASS(FigurePictures, RefCounted);

public:
	static constexpr int LAYER_SIDE = 256;
	static constexpr int SIZES = 4;
	// Numbers in a pose: thighs, shins, arms and forearms (left, right), head, cloth, lean, raised.
	static constexpr int POSE_NUMBERS = 12;

	// What a figure of the swarm is doing: which of its frames.
	// The last three are only shown when told to (SwarmServer::set_enemy_pose).
	enum Doing { DOING_WALK, DOING_STAND, DOING_STRIKE, DOING_THROWN, DOING_CROUCH, DOING_LEAP, DOING_OPEN, DOING_READY, DOING_RUSH, DOINGS };

	struct View {
		int8_t side = -1;
		int8_t lift = 0;
		int8_t size = -1;
	};

	// How many layers the array holds, and how long a frame may wait for the swarm's new pictures.
	void set_room(int p_layers, double p_ms_a_frame);
	void set_grain(double p_metres);
	double get_grain() const { return grain; }
	void set_sides(int p_sides);
	int get_sides() const { return sides; }
	// Degrees between two heights a figure is drawn from.
	void set_lift_step(double p_degrees);
	double get_lift_step() const { return lift_step; }

	// An ink; the same one twice gets the same number. Alpha is its kind, as the shader reads it.
	int add_ink(const Color &p_color, int p_kind, bool p_lit);
	// Whoever is added from here on shares no ink with those before: by its number the shader knows whose it is.
	void next_side() { side_from = inks.size(); }
	// A figure facing -Z: three corners a triangle, an ink and a part each triangle, and hip, knee, shoulder, elbow,
	// neck and cloth as (y, z). coarse: doublings of its pixels at every distance.
	int add_figure(const StringName &p_name, const PackedVector3Array &p_corners, const PackedByteArray &p_inks,
			const PackedByteArray &p_parts, const PackedFloat32Array &p_joints, int p_coarse);
	int find_figure(const StringName &p_name) const;
	int figure_count() const { return int(figures.size()); }
	double get_height(int p_figure) const;
	// Frames of a figure's own doing (walk, stand, strike, thrown), one pose after another, for the swarm.
	void set_frames(int p_figure, int p_doing, const PackedFloat32Array &p_poses);
	int count_frames(int p_figure, int p_doing) const;

	// Once a frame, before anybody asks: where the eye is, and how many pixels of the picture a metre covers a metre off.
	void look(const Vector3 &p_eye, double p_pixels);
	// After look: which way, and the cosine of how far to the side the eye sees. Nothing new is drawn for whoever is
	// outside of that. Until it is called the eye sees all round.
	void set_sight(const Vector3 &p_ahead, double p_cosine);
	bool in_sight(const Vector3 &p_at) const;
	float away(const Vector3 &p_at) const { return float(eye.distance_to(p_at)); }
	// Sends what was drawn since the last time to the graphics card.
	void flush();

	// Which side, height and size somebody at p_at sees now; before is what it was (-1: none), so nobody flickers
	// between two.
	Vector3i view(int p_figure, const Vector3 &p_at, double p_yaw, double p_scale, const Vector3i &p_before) const;
	// Where the picture is, drawn now if it has to be; all zero when there is no room.
	Color place(int p_figure, const PackedFloat32Array &p_pose, int p_side, int p_lift, int p_size);

	// For the swarm: the same two, without Variants.
	void view_of(int p_figure, const Vector3 &p_at, float p_yaw, float p_scale, View &r_view) const;
	// share: how far along, a whole round being 1. first: who is drawn first when there is no time for all, least first.
	// The picture's key, or 0 for a figure with nothing to show.
	uint64_t want(int p_figure, int p_doing, float p_share, const View &p_view, float p_first);
	void draw_wanted();
	// shown is what it was shown as last, which stands in when there was no time. False with neither.
	bool place_wanted(uint64_t p_key, uint64_t &r_shown, float *r_floats);
	// Where a picture that was shown is, if it is still kept.
	bool place_shown(uint64_t p_shown, float *r_floats);
	// The quad and the material every picture is shown with.
	void set_card(const Ref<Mesh> &p_mesh, const Ref<Material> &p_material);
	Ref<Mesh> get_card_mesh() const { return card_mesh; }
	Ref<Material> get_card_material() const { return card_material; }

	Ref<Texture2DArray> get_texture() const { return texture; }
	Ref<ImageTexture> get_inks() const { return ink_texture; }
	// One layer as it stands, for checks and for looking at.
	Ref<Image> layer_image(int p_layer) const;
	// {pictures, layers, filled}: now kept, and how much of those layers is taken. {drawn, refused, draw_ms, wait_ms}:
	// since the start, draw_ms on all cores together and wait_ms what the game waited for.
	Dictionary counts() const;
	void forget();

	FigurePictures();

protected:
	static void _bind_methods();

private:
	struct Corner {
		float x, y, z;
	};
	struct Pose {
		float n[POSE_NUMBERS];
	};
	struct Figure {
		StringName name;
		// Each place once for each part it belongs to, and three of them a triangle.
		std::vector<Corner> points;
		std::vector<uint8_t> parts;
		std::vector<uint16_t> corners;
		std::vector<uint8_t> inks; // One a triangle.
		float joints[12];
		int coarse = 0;
		float height = 0.0f;
		std::vector<Pose> frames[DOINGS];
	};
	struct Slot {
		uint16_t layer = 0;
		uint8_t x = 0, y = 0;
		uint16_t w = 0, h = 0;
		int16_t ox = 0, oy = 0;
		uint8_t size = 0; // With the figure's own doublings.
	};
	struct Shelf {
		int y, h, x;
	};
	struct Layer {
		std::vector<Shelf> shelves;
		int top = 0;
		uint64_t seen = 0;
		bool dirty = false;
		std::vector<uint64_t> keys;
		PackedByteArray texels;
	};

	// How each part is moved, in the plane it walks in: y and z out of y and z.
	struct Move {
		float yy, yz, y, zy, zz, z;
	};
	// Kept between pictures so nothing is allocated for one; each core has its own.
	struct Table {
		std::vector<Corner> turned;
		std::vector<Corner> looks;
		std::vector<float> depth;
		std::vector<int> face;
		std::vector<uint8_t> cut;
	};
	// A picture somebody wants. pose is in whole steps.
	struct Job {
		uint64_t key = 0;
		int figure = 0;
		Pose pose;
		int side = 0, lift = 0, size = 0;
		float first = 0.0f;
		bool done = false;
		Slot slot;
		std::vector<uint8_t> texels;
	};
	static void _moves(const Figure &p_figure, const Pose &p_pose, Move *r_moves);
	// Into the table's cut (w * h * 4 bytes, bottom row first). Many cores do this at once: it changes nothing else.
	void _draw(const Job &p_job, Slot &r_slot, Table &r_table) const;
	void _draw_some(int p_core);
	static void _draw_some_of(void *p_pictures, uint32_t p_core);
	bool _find_room(Slot &r_slot);
	const Slot *_keep(uint64_t p_key, const Slot &p_slot, const uint8_t *p_texels);
	static uint64_t _key(int p_figure, const Pose &p_pose, int p_side, int p_lift, int p_size);
	static void _write(const Slot &p_slot, float *r_floats);

	double grain = 0.03;
	int sides = 32;
	double lift_step = 15.0;
	uint64_t usec_a_frame = 2000;
	Vector3 eye;
	Vector3 ahead;
	float sight = -2.0f; // Under -1: all round.
	float pixels = 400.0f;
	uint64_t frame = 1;

	std::vector<Figure> figures;
	std::vector<Color> inks; // From 1.
	std::vector<uint8_t> lit;
	size_t side_from = 1;
	std::vector<Layer> layers;
	std::vector<int> open; // Being filled, the newest first.
	std::unordered_map<uint64_t, Slot> known;
	Ref<Texture2DArray> texture;
	Ref<ImageTexture> ink_texture;
	bool inks_dirty = false;
	Ref<Mesh> card_mesh;
	Ref<Material> card_material;

	uint64_t drawn = 0;
	uint64_t refused = 0;
	std::atomic<uint64_t> draw_usec{ 0 };
	uint64_t wait_usec = 0;

	// Jobs stay allocated; the first `asked` of them are this frame's, `order` is who comes first.
	std::vector<Job> jobs;
	size_t asked = 0;
	std::vector<uint32_t> order;
	std::unordered_map<uint64_t, uint32_t> asked_for;
	std::atomic<uint32_t> next_job{ 0 };
	uint64_t started = 0;
	std::vector<Table> tables; // One a core.
};

VARIANT_ENUM_CAST(FigurePictures::Doing);
