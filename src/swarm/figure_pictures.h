#pragma once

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
	enum Doing { DOING_WALK, DOING_STAND, DOING_STRIKE, DOING_THROWN, DOINGS };

	struct View {
		int8_t side = -1;
		int8_t lift = 0;
		int8_t size = -1;
	};

	// How many layers the array holds, and how long new pictures for the swarm may take in one frame.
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
	// A figure facing -Z: three corners a triangle, an ink and a part each triangle, and hip, knee, shoulder, elbow,
	// neck and cloth as (y, z). coarse: doublings of its pixels at every distance.
	int add_figure(const StringName &p_name, const PackedVector3Array &p_corners, const PackedByteArray &p_inks,
			const PackedByteArray &p_parts, const PackedFloat32Array &p_joints, int p_coarse);
	int find_figure(const StringName &p_name) const;
	int figure_count() const { return int(figures.size()); }
	double get_height(int p_figure) const;
	// Frames of a figure's own doing (walk, stand, strike, thrown), one pose after another, for the swarm.
	void set_frames(int p_figure, int p_doing, const PackedFloat32Array &p_poses);

	// Once a frame, before anybody asks: where the eye is, and how many pixels of the picture a metre covers a metre off.
	void look(const Vector3 &p_eye, double p_pixels);
	// Sends what was drawn since the last time to the graphics card.
	void flush();

	// Which side, height and size somebody at p_at sees now; before is what it was (-1: none), so nobody flickers
	// between two.
	Vector3i view(int p_figure, const Vector3 &p_at, double p_yaw, double p_scale, const Vector3i &p_before) const;
	// Where the picture is, drawn now if it has to be; all zero when there is no room.
	Color place(int p_figure, const PackedFloat32Array &p_pose, int p_side, int p_lift, int p_size);

	// For the swarm: the same two, without Variants.
	void view_of(int p_figure, const Vector3 &p_at, float p_yaw, float p_scale, View &r_view) const;
	// share: how far along, a whole round being 1. key is what it was shown as last, which stands in when there is no
	// time for a new one.
	bool place_frame(int p_figure, int p_doing, float p_share, const View &p_view, uint64_t &r_key, float *r_floats);
	// The quad and the material every picture is shown with.
	void set_card(const Ref<Mesh> &p_mesh, const Ref<Material> &p_material);
	Ref<Mesh> get_card_mesh() const { return card_mesh; }
	Ref<Material> get_card_material() const { return card_material; }

	Ref<Texture2DArray> get_texture() const { return texture; }
	Ref<ImageTexture> get_inks() const { return ink_texture; }
	// One layer as it stands, for checks and for looking at.
	Ref<Image> layer_image(int p_layer) const;
	// {pictures, drawn, refused, layers, draw_ms}: now kept, and since the start.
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
	static void _moves(const Figure &p_figure, const Pose &p_pose, Move *r_moves);
	// Draws into cut (w * h * 4 bytes, bottom row first).
	void _draw(const Figure &p_figure, const Pose &p_pose, int p_side, int p_lift, int p_size, Slot &r_slot);
	bool _find_room(Slot &r_slot);
	const Slot *_picture(uint64_t p_key, int p_figure, const Pose &p_pose, int p_side, int p_lift, int p_size, bool p_now);
	static uint64_t _key(int p_figure, const Pose &p_pose, int p_side, int p_lift, int p_size);
	static void _write(const Slot &p_slot, float *r_floats);

	double grain = 0.03;
	int sides = 32;
	double lift_step = 15.0;
	uint64_t usec_a_frame = 2000;
	uint64_t spent = 0;
	Vector3 eye;
	float pixels = 400.0f;
	uint64_t frame = 1;

	std::vector<Figure> figures;
	std::vector<Color> inks; // From 1.
	std::vector<uint8_t> lit;
	std::vector<Layer> layers;
	int open = 0;
	std::unordered_map<uint64_t, Slot> known;
	Ref<Texture2DArray> texture;
	Ref<ImageTexture> ink_texture;
	bool inks_dirty = false;
	Ref<Mesh> card_mesh;
	Ref<Material> card_material;

	uint64_t drawn = 0;
	uint64_t refused = 0;
	uint64_t draw_usec = 0;

	// Kept between pictures so nothing is allocated for one.
	std::vector<Corner> turned;
	std::vector<Corner> looks;
	std::vector<float> depth;
	std::vector<int> face;
	std::vector<uint8_t> cut;
};

VARIANT_ENUM_CAST(FigurePictures::Doing);
