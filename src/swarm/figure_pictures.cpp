#include "figure_pictures.h"

#include <algorithm>
#include <cmath>
#include <cstring>
#include <string>

#include <godot_cpp/classes/os.hpp>
#include <godot_cpp/classes/time.hpp>
#include <godot_cpp/classes/worker_thread_pool.hpp>
#include <godot_cpp/core/class_db.hpp>

namespace {

constexpr float kTau = 6.28318530717958647692f;
// Samples along one side of a pixel.
constexpr int kFine = 3;
constexpr int kNine = kFine * kFine;
// Half the pixel has to be covered, or two points of it lit.
constexpr int kCovered = 4;
constexpr int kLitEnough = 2;
// What is lit counts for more, or eyes would come and go.
constexpr float kLitCounts = 1.6f;
// Angles are kept in steps this fine, so two poses that look the same are the same picture.
constexpr float kAngleStep = 0.03f;
// How far past the middle between two sides, heights or sizes somebody turns before the picture changes.
constexpr float kStick = 0.62f;
constexpr float kSizeStick = 0.12f;
// A pixel of a picture covers at least about this many of the screen's.
constexpr float kLeastPixels = 1.0f;
// Metres a figure may reach into the view from outside of it.
constexpr float kWide = 3.0f;
// Layers being filled at once.
constexpr int kOpen = 6;
// No more cores than this draw at once.
constexpr int kCores = 8;

enum Part { BODY, THIGH_L, THIGH_R, SHIN_L, SHIN_R, ARM_L, ARM_R, FORE_L, FORE_R, HEAD, CLOTH, PARTS };
enum Number { P_THIGH = 0, P_SHIN = 2, P_ARM = 4, P_FORE = 6, P_HEAD = 8, P_CLOTH = 9, P_LEAN = 10, P_RAISED = 11 };

// The next whole number, for what is not under -1.
inline int up_to(float p_at) {
	const int whole = int(p_at);
	return whole + (p_at > float(whole));
}

} // namespace

FigurePictures::FigurePictures() {
	inks.push_back(Color(0, 0, 0, 0));
	// One is left for the rest of the game.
	tables.resize(std::clamp(int(OS::get_singleton()->get_processor_count()) - 1, 1, kCores));
	lit.push_back(0);
	set_room(64, 2.0);
}

void FigurePictures::set_room(int p_layers, double p_ms_a_frame) {
	ERR_FAIL_COND(p_layers < 1 || p_layers > 2048);
	usec_a_frame = uint64_t(std::max(p_ms_a_frame, 0.0) * 1000.0);
	known.clear();
	layers.assign(p_layers, Layer());
	TypedArray<Image> images;
	for (Layer &layer : layers) {
		layer.texels.resize(LAYER_SIDE * LAYER_SIDE * 4);
		layer.texels.fill(0);
		images.push_back(Image::create_from_data(LAYER_SIDE, LAYER_SIDE, false, Image::FORMAT_RGBA8, layer.texels));
	}
	open.assign(1, 0);
	texture.instantiate();
	texture->create_from_images(images);
	if (ink_texture.is_null()) {
		ink_texture = ImageTexture::create_from_image(Image::create_empty(256, 1, false, Image::FORMAT_RGBA8));
	}
}

void FigurePictures::set_card(const Ref<Mesh> &p_mesh, const Ref<Material> &p_material) {
	card_mesh = p_mesh;
	card_material = p_material;
}

void FigurePictures::set_grain(double p_metres) {
	ERR_FAIL_COND(p_metres <= 0.0);
	grain = p_metres;
	forget();
}

void FigurePictures::set_sides(int p_sides) {
	ERR_FAIL_COND(p_sides < 4 || p_sides > 64);
	sides = p_sides;
	forget();
}

void FigurePictures::set_lift_step(double p_degrees) {
	ERR_FAIL_COND(p_degrees < 2.0);
	lift_step = p_degrees;
	forget();
}

// Every picture, not the figures.
void FigurePictures::forget() {
	known.clear();
	for (Layer &layer : layers) {
		layer.shelves.clear();
		layer.keys.clear();
		layer.top = 0;
		layer.seen = 0;
	}
	open.assign(1, 0);
}

int FigurePictures::add_ink(const Color &p_color, int p_kind, bool p_lit) {
	const Color ink(p_color.r, p_color.g, p_color.b, float(p_kind * 51) / 255.0f);
	for (size_t i = side_from; i < inks.size(); ++i) {
		if (inks[i].is_equal_approx(ink) && lit[i] == uint8_t(p_lit)) {
			return int(i);
		}
	}
	ERR_FAIL_COND_V_MSG(inks.size() >= 256, 0, "No more than 255 inks.");
	inks.push_back(ink);
	lit.push_back(p_lit ? 1 : 0);
	inks_dirty = true;
	return int(inks.size() - 1);
}

int FigurePictures::add_figure(const StringName &p_name, const PackedVector3Array &p_corners, const PackedByteArray &p_inks,
		const PackedByteArray &p_parts, const PackedFloat32Array &p_joints, int p_coarse) {
	const int faces = int(p_corners.size() / 3);
	ERR_FAIL_COND_V(faces == 0 || p_corners.size() % 3 != 0, -1);
	ERR_FAIL_COND_V(p_inks.size() != faces || p_parts.size() != faces || p_joints.size() != 12, -1);
	Figure figure;
	figure.name = p_name;
	figure.coarse = std::clamp(p_coarse, 0, SIZES - 1);
	figure.inks.assign(p_inks.ptr(), p_inks.ptr() + faces);
	std::unordered_map<std::string, uint16_t> met;
	for (int i = 0; i < int(p_corners.size()); ++i) {
		const Vector3 at = p_corners[i];
		const Corner point = { float(at.x), float(at.y), float(at.z) };
		const uint8_t part = std::min<uint8_t>(p_parts[i / 3], CLOTH);
		std::string key(reinterpret_cast<const char *>(&point), sizeof(point));
		key.push_back(char(part));
		const auto found = met.find(key);
		if (found != met.end()) {
			figure.corners.push_back(found->second);
			continue;
		}
		ERR_FAIL_COND_V_MSG(figure.points.size() >= 65535, -1, "A figure has no more than 65535 corners.");
		met[key] = uint16_t(figure.points.size());
		figure.corners.push_back(uint16_t(figure.points.size()));
		figure.points.push_back(point);
		figure.parts.push_back(part);
		figure.height = std::max(figure.height, point.y);
	}
	for (int i = 0; i < 12; ++i) {
		figure.joints[i] = p_joints[i];
	}
	figures.push_back(figure);
	return int(figures.size() - 1);
}

int FigurePictures::find_figure(const StringName &p_name) const {
	for (size_t i = 0; i < figures.size(); ++i) {
		if (figures[i].name == p_name) {
			return int(i);
		}
	}
	return -1;
}

double FigurePictures::get_height(int p_figure) const {
	ERR_FAIL_INDEX_V(p_figure, int(figures.size()), 0.0);
	return figures[p_figure].height;
}

void FigurePictures::set_frames(int p_figure, int p_doing, const PackedFloat32Array &p_poses) {
	ERR_FAIL_INDEX(p_figure, int(figures.size()));
	ERR_FAIL_INDEX(p_doing, DOINGS);
	ERR_FAIL_COND(p_poses.size() % POSE_NUMBERS != 0);
	std::vector<Pose> &frames = figures[p_figure].frames[p_doing];
	frames.resize(p_poses.size() / POSE_NUMBERS);
	for (size_t f = 0; f < frames.size(); ++f) {
		for (int i = 0; i < POSE_NUMBERS; ++i) {
			frames[f].n[i] = p_poses[int(f) * POSE_NUMBERS + i];
		}
	}
}

int FigurePictures::count_frames(int p_figure, int p_doing) const {
	ERR_FAIL_INDEX_V(p_figure, int(figures.size()), 0);
	ERR_FAIL_INDEX_V(p_doing, DOINGS, 0);
	return int(figures[p_figure].frames[p_doing].size());
}

// --- which picture -----------------------------------------------------------

void FigurePictures::look(const Vector3 &p_eye, double p_pixels) {
	eye = p_eye;
	pixels = float(std::max(p_pixels, 1.0));
	sight = -2.0f;
	++frame;
}

void FigurePictures::set_sight(const Vector3 &p_ahead, double p_cosine) {
	ahead = p_ahead.normalized();
	sight = float(p_cosine);
}

bool FigurePictures::in_sight(const Vector3 &p_at) const {
	if (sight < -1.0f) {
		return true;
	}
	const Vector3 to = p_at - eye;
	return float(to.dot(ahead)) >= sight * float(to.length()) - kWide;
}

void FigurePictures::view_of(int p_figure, const Vector3 &p_at, float p_yaw, float p_scale, View &r_view) const {
	const Figure &figure = figures[p_figure];
	const float dx = float(eye.x - p_at.x);
	const float dy = float(eye.y - p_at.y) - figure.height * p_scale * 0.5f;
	const float dz = float(eye.z - p_at.z);
	const float flat = std::sqrt(dx * dx + dz * dz);
	const float away = std::sqrt(flat * flat + dy * dy);
	// Side 0 is seen from behind it.
	const float around = (std::atan2(dx, dz) - p_yaw) / kTau * float(sides);
	float off = around - float(r_view.side);
	off -= std::round(off / float(sides)) * float(sides);
	if (r_view.side < 0 || std::fabs(off) > kStick) {
		const int side = int(std::lround(around)) % sides;
		r_view.side = int8_t(side < 0 ? side + sides : side);
	}
	const float most = std::floor(80.0f / float(lift_step));
	const float up = std::atan2(dy, std::max(flat, 0.01f)) * 360.0f / kTau / float(lift_step);
	if (r_view.size < 0 || std::fabs(up - float(r_view.lift)) > kStick) {
		r_view.lift = int8_t(std::clamp(std::round(up), -most, most));
	}
	const float metres = float(grain) * p_scale * float(1 << figure.coarse);
	const float far = std::log2(std::max(kLeastPixels * away / (metres * pixels), 0.0001f));
	if (r_view.size < 0 || far > float(r_view.size) + kSizeStick || far < float(r_view.size) - 1.0f - kSizeStick) {
		r_view.size = int8_t(std::clamp(int(std::ceil(far)), 0, SIZES - 1 - figure.coarse));
	}
}

Vector3i FigurePictures::view(int p_figure, const Vector3 &p_at, double p_yaw, double p_scale, const Vector3i &p_before) const {
	ERR_FAIL_INDEX_V(p_figure, int(figures.size()), p_before);
	View now;
	now.side = int8_t(p_before.x);
	now.lift = int8_t(p_before.y);
	now.size = int8_t(p_before.z);
	view_of(p_figure, p_at, float(p_yaw), float(p_scale), now);
	return Vector3i(now.side, now.lift, now.size);
}

// FNV over what makes one picture differ from another.
uint64_t FigurePictures::_key(int p_figure, const Pose &p_pose, int p_side, int p_lift, int p_size) {
	uint64_t key = 14695981039346656037ull;
	const auto mix = [&](int p_value) {
		key = (key ^ uint64_t(uint32_t(p_value))) * 1099511628211ull;
	};
	mix(p_figure);
	mix(p_side);
	mix(p_lift);
	mix(p_size);
	for (int i = 0; i < POSE_NUMBERS; ++i) {
		mix(int(p_pose.n[i]));
	}
	return key;
}

const FigurePictures::Slot *FigurePictures::_keep(uint64_t p_key, const Slot &p_slot, const uint8_t *p_texels) {
	Slot slot = p_slot;
	if (!_find_room(slot)) {
		return nullptr;
	}
	Layer &layer = layers[slot.layer];
	uint8_t *to = layer.texels.ptrw() + (int(slot.y) * LAYER_SIDE + int(slot.x)) * 4;
	for (int row = 0; row < slot.h; ++row) {
		std::memcpy(to + row * LAYER_SIDE * 4, p_texels + row * slot.w * 4, size_t(slot.w) * 4);
	}
	layer.dirty = true;
	layer.seen = frame;
	layer.keys.push_back(p_key);
	++drawn;
	return &(known[p_key] = slot);
}

// A shelf that fits it well or room for a new one, in the few layers being filled; or else the layer nobody has looked at
// for longest, wiped. Several at once, because figures of different heights leave gaps in each other's.
bool FigurePictures::_find_room(Slot &r_slot) {
	if (r_slot.w > LAYER_SIDE - 1 || r_slot.h > LAYER_SIDE - 1) {
		return false;
	}
	const auto take = [&](int p_layer, Shelf &p_shelf) {
		r_slot.layer = uint16_t(p_layer);
		r_slot.x = uint8_t(p_shelf.x);
		r_slot.y = uint8_t(p_shelf.y);
		p_shelf.x += r_slot.w;
		return true;
	};
	for (int turn = 0; turn < 2; ++turn) {
		for (const int at : open) {
			for (Shelf &shelf : layers[at].shelves) {
				if (r_slot.h <= shelf.h && r_slot.h * 5 >= shelf.h * 4 && shelf.x + r_slot.w <= LAYER_SIDE) {
					return take(at, shelf);
				}
			}
		}
		for (const int at : open) {
			Layer &layer = layers[at];
			if (layer.top + r_slot.h <= LAYER_SIDE) {
				layer.shelves.push_back({ layer.top, r_slot.h, 0 });
				layer.top += r_slot.h;
				return take(at, layer.shelves.back());
			}
		}
		int oldest = -1;
		for (int i = 0; i < int(layers.size()); ++i) {
			if ((oldest < 0 || layers[i].seen < layers[oldest].seen) && std::find(open.begin(), open.end(), i) == open.end()) {
				oldest = i;
			}
		}
		// What is on the screen now, or was a frame ago, stays.
		if (oldest < 0 || (layers[oldest].seen + 1 >= frame && !layers[oldest].keys.empty())) {
			return false;
		}
		Layer &wiped = layers[oldest];
		for (const uint64_t key : wiped.keys) {
			known.erase(key);
		}
		wiped.keys.clear();
		wiped.shelves.clear();
		wiped.top = 0;
		if (int(open.size()) >= std::clamp(int(layers.size()) / 2, 1, kOpen)) {
			open.pop_back();
		}
		open.insert(open.begin(), oldest);
	}
	return false;
}

void FigurePictures::_write(const Slot &p_slot, float *r_floats) {
	r_floats[0] = float(int(p_slot.x) + 256 * int(p_slot.y));
	r_floats[1] = float(int(p_slot.w) + 256 * int(p_slot.h));
	r_floats[2] = float(int(p_slot.layer) + 4096 * int(p_slot.size));
	r_floats[3] = float((int(p_slot.ox) + 128) + 256 * (int(p_slot.oy) + 128));
}

Color FigurePictures::place(int p_figure, const PackedFloat32Array &p_pose, int p_side, int p_lift, int p_size) {
	ERR_FAIL_INDEX_V(p_figure, int(figures.size()), Color(0, 0, 0, 0));
	ERR_FAIL_COND_V(p_pose.size() != POSE_NUMBERS, Color(0, 0, 0, 0));
	Job job;
	for (int i = 0; i < POSE_NUMBERS; ++i) {
		job.pose.n[i] = std::round(p_pose[i] / kAngleStep);
	}
	job.figure = p_figure;
	job.side = p_side;
	job.lift = p_lift;
	job.size = p_size;
	job.key = _key(p_figure, job.pose, p_side, p_lift, p_size);
	const Slot *slot = nullptr;
	const auto at = known.find(job.key);
	if (at != known.end()) {
		slot = &at->second;
		layers[slot->layer].seen = frame;
	} else {
		const uint64_t start = Time::get_singleton()->get_ticks_usec();
		_draw(job, job.slot, tables[0]);
		slot = _keep(job.key, job.slot, tables[0].cut.data());
		const uint64_t took = Time::get_singleton()->get_ticks_usec() - start;
		draw_usec += took;
		wait_usec += took;
	}
	if (!slot) {
		++refused;
		return Color(0, 0, 0, 0);
	}
	float out[4];
	_write(*slot, out);
	return Color(out[0], out[1], out[2], out[3]);
}

uint64_t FigurePictures::want(int p_figure, int p_doing, float p_share, const View &p_view, float p_first) {
	const Figure &figure = figures[p_figure];
	const std::vector<Pose> &frames = figure.frames[p_doing].empty() ? figure.frames[0] : figure.frames[p_doing];
	if (frames.empty()) {
		return 0;
	}
	const int n = int(frames.size());
	const int at = std::clamp(int((p_share - std::floor(p_share)) * float(n)), 0, n - 1);
	Pose pose;
	for (int i = 0; i < POSE_NUMBERS; ++i) {
		pose.n[i] = std::round(frames[at].n[i] / kAngleStep);
	}
	const uint64_t key = _key(p_figure, pose, p_view.side, p_view.lift, p_view.size);
	const auto kept = known.find(key);
	if (kept != known.end()) {
		layers[kept->second.layer].seen = frame;
		return key;
	}
	const auto before = asked_for.find(key);
	if (before != asked_for.end()) {
		Job &job = jobs[before->second];
		job.first = std::min(job.first, p_first);
		return key;
	}
	if (asked == jobs.size()) {
		jobs.emplace_back();
	}
	Job &job = jobs[asked];
	job.key = key;
	job.figure = p_figure;
	job.pose = pose;
	job.side = p_view.side;
	job.lift = p_view.lift;
	job.size = p_view.size;
	job.first = p_first;
	job.done = false;
	asked_for[key] = uint32_t(asked);
	++asked;
	return key;
}

void FigurePictures::draw_wanted() {
	if (asked == 0) {
		return;
	}
	started = Time::get_singleton()->get_ticks_usec();
	order.resize(asked);
	for (size_t i = 0; i < asked; ++i) {
		order[i] = uint32_t(i);
	}
	std::sort(order.begin(), order.end(), [this](uint32_t p_a, uint32_t p_b) { return jobs[p_a].first < jobs[p_b].first; });
	next_job = 0;
	// This core draws too. Whoever starts late finds nothing left, or no time.
	const int helpers = std::min(int(tables.size()), int(asked)) - 1;
	if (helpers > 0 && usec_a_frame > 0) {
		WorkerThreadPool *pool = WorkerThreadPool::get_singleton();
		const int64_t group = pool->add_native_group_task(&FigurePictures::_draw_some_of, this, helpers, helpers, true, "Figure pictures");
		_draw_some(0);
		pool->wait_for_group_task_completion(group);
	} else {
		_draw_some(0);
	}
	for (size_t i = 0; i < asked; ++i) {
		Job &job = jobs[order[i]];
		if (job.done) {
			_keep(job.key, job.slot, job.texels.data());
		}
	}
	asked = 0;
	asked_for.clear();
	wait_usec += Time::get_singleton()->get_ticks_usec() - started;
}

void FigurePictures::_draw_some_of(void *p_pictures, uint32_t p_core) {
	static_cast<FigurePictures *>(p_pictures)->_draw_some(int(p_core) + 1);
}

void FigurePictures::_draw_some(int p_core) {
	Time *time = Time::get_singleton();
	const uint64_t start = time->get_ticks_usec();
	Table &table = tables[p_core];
	while (time->get_ticks_usec() - started < usec_a_frame) {
		const uint32_t at = next_job.fetch_add(1);
		if (at >= asked) {
			break;
		}
		Job &job = jobs[order[at]];
		_draw(job, job.slot, table);
		job.texels.assign(table.cut.data(), table.cut.data() + size_t(job.slot.w) * job.slot.h * 4);
		job.done = true;
	}
	draw_usec += time->get_ticks_usec() - start;
}

bool FigurePictures::place_wanted(uint64_t p_key, uint64_t &r_shown, float *r_floats) {
	auto at = known.find(p_key);
	if (at != known.end()) {
		r_shown = p_key;
	} else {
		++refused;
		at = known.find(r_shown);
		if (at == known.end()) {
			return false;
		}
	}
	layers[at->second.layer].seen = frame;
	_write(at->second, r_floats);
	return true;
}

bool FigurePictures::place_shown(uint64_t p_shown, float *r_floats) {
	const auto at = known.find(p_shown);
	if (at == known.end()) {
		return false;
	}
	layers[at->second.layer].seen = frame;
	_write(at->second, r_floats);
	return true;
}

// --- drawing one -------------------------------------------------------------

void FigurePictures::_moves(const Figure &p_figure, const Pose &p_pose, Move *r_moves) {
	const float *j = p_figure.joints;
	const float *hip = j, *knee = j + 2, *shoulder = j + 4, *elbow = j + 6, *neck = j + 8, *cloth = j + 10;
	// About a joint (y, z): more is forward and up.
	const auto turn = [](Move &m, const float *p_joint, float p_angle) {
		const float c = std::cos(p_angle), s = std::sin(p_angle);
		const float y = m.y - p_joint[0], z = m.z - p_joint[1];
		m = { c * m.yy - s * m.zy, c * m.yz - s * m.zz, p_joint[0] + c * y - s * z, s * m.yy + c * m.zy,
			s * m.yz + c * m.zz, p_joint[1] + s * y + c * z };
	};
	for (int part = BODY; part < PARTS; ++part) {
		Move &m = r_moves[part];
		m = { 1.0f, 0.0f, 0.0f, 0.0f, 1.0f, 0.0f };
		const int side = part == BODY || part >= HEAD ? 0 : (part - 1) % 2;
		switch (part) {
			case SHIN_L:
			case SHIN_R:
				turn(m, knee, p_pose.n[P_SHIN + side]);
				[[fallthrough]];
			case THIGH_L:
			case THIGH_R:
				turn(m, hip, p_pose.n[P_THIGH + side]);
				break;
			case FORE_L:
			case FORE_R:
				turn(m, elbow, p_pose.n[P_FORE + side]);
				[[fallthrough]];
			case ARM_L:
			case ARM_R:
				turn(m, shoulder, p_pose.n[P_ARM + side]);
				break;
			case HEAD:
				turn(m, neck, p_pose.n[P_HEAD]);
				break;
			case CLOTH:
				turn(m, cloth, p_pose.n[P_CLOTH]);
				break;
			default:
				break;
		}
		if (part < THIGH_L || part > SHIN_R) {
			// Tipping forward takes what is above the hip toward -Z.
			turn(m, hip, -p_pose.n[P_LEAN]);
		}
		m.y += p_pose.n[P_RAISED] * hip[0];
	}
}

void FigurePictures::_draw(const Job &p_job, Slot &r_slot, Table &r_table) const {
	const Figure &p_figure = figures[p_job.figure];
	auto &[turned, looks, depth, face, cut] = r_table;
	Pose pose;
	for (int i = 0; i < POSE_NUMBERS; ++i) {
		pose.n[i] = p_job.pose.n[i] * kAngleStep;
	}
	Move moves[PARTS];
	_moves(p_figure, pose, moves);
	const float a = float(p_job.side) / float(sides) * kTau;
	const float e = float(p_job.lift) * float(lift_step) / 360.0f * kTau;
	const Corner back = { std::sin(a) * std::cos(e), std::sin(e), std::cos(a) * std::cos(e) };
	const Corner right = { std::cos(a), 0.0f, -std::sin(a) };
	const Corner up = { back.y * right.z, back.z * right.x - back.x * right.z, -back.y * right.x };
	const float pixel = float(grain) * float(1 << (p_job.size + p_figure.coarse));
	const float fine = float(kFine) / pixel;

	turned.resize(p_figure.points.size());
	float low_x = 1e9f, low_y = 1e9f, high_x = -1e9f, high_y = -1e9f;
	for (size_t i = 0; i < p_figure.points.size(); ++i) {
		const Move &m = moves[p_figure.parts[i]];
		Corner p = p_figure.points[i];
		const float y = m.yy * p.y + m.yz * p.z + m.y;
		p.z = m.zy * p.y + m.zz * p.z + m.z;
		p.y = y;
		Corner &t = turned[i];
		t.x = (p.x * right.x + p.z * right.z) * fine;
		t.y = (p.x * up.x + p.y * up.y + p.z * up.z) * fine;
		t.z = p.x * back.x + p.y * back.y + p.z * back.z;
		low_x = std::min(low_x, t.x);
		high_x = std::max(high_x, t.x);
		low_y = std::min(low_y, t.y);
		high_y = std::max(high_y, t.y);
	}
	const int first_x = int(std::floor(low_x / kFine)) - 1;
	const int first_y = int(std::floor(low_y / kFine)) - 1;
	const int wide = int(std::floor(high_x / kFine)) + 2 - first_x;
	const int high = int(std::floor(high_y / kFine)) + 2 - first_y;
	const int columns = wide * kFine;
	const int rows = high * kFine;
	depth.assign(size_t(columns) * rows, -1e9f);
	face.assign(size_t(columns) * rows, -1);

	const int faces = int(p_figure.inks.size());
	looks.resize(faces);
	const float shift_x = float(first_x * kFine);
	const float shift_y = float(first_y * kFine);
	for (int f = 0; f < faces; ++f) {
		Corner p0 = turned[p_figure.corners[f * 3]], p1 = turned[p_figure.corners[f * 3 + 1]], p2 = turned[p_figure.corners[f * 3 + 2]];
		const float area = (p1.x - p0.x) * (p2.y - p0.y) - (p2.x - p0.x) * (p1.y - p0.y);
		// Which way it looks, in the card's own axes (metres, not samples), toward the eye.
		const float ax = (p1.x - p0.x) / fine, ay = (p1.y - p0.y) / fine, az = p1.z - p0.z;
		const float bx = (p2.x - p0.x) / fine, by = (p2.y - p0.y) / fine, bz = p2.z - p0.z;
		Corner n = { ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx };
		const float length = std::max(std::sqrt(n.x * n.x + n.y * n.y + n.z * n.z), 1e-12f) * (n.z < 0.0f ? -1.0f : 1.0f);
		looks[f] = { n.x / length, n.y / length, n.z / length };
		if (area > -1e-7f) {  // Edge on, or its back: Godot winds what faces us clockwise.
			continue;
		}
		p0.x -= shift_x;
		p1.x -= shift_x;
		p2.x -= shift_x;
		p0.y -= shift_y;
		p1.y -= shift_y;
		p2.y -= shift_y;
		// Rows whose middle it covers. Everything is over zero here, so whole numbers cut down.
		const int y0 = up_to(std::min(p0.y, std::min(p1.y, p2.y)) - 0.5f), y1 = int(std::max(p0.y, std::max(p1.y, p2.y)) + 0.5f);
		const float least = std::min(p0.x, std::min(p1.x, p2.x)) - 0.5f, most = std::max(p0.x, std::max(p1.x, p2.x)) - 0.5f;
		if (y0 >= y1 || least > most) {
			continue;
		}
		const float whole = 1.0f / area;
		// Where a sample is between the corners (u toward p1, v toward p2), for each step across and up.
		const float ux = (p2.y - p0.y) * whole, uy = -(p2.x - p0.x) * whole;
		const float vx = -(p1.y - p0.y) * whole, vy = (p1.x - p0.x) * whole;
		const float wx = -ux - vx;
		const float zu = p1.z - p0.z, zv = p2.z - p0.z;
		const float zx = ux * zu + vx * zv;
		// A row starts and stops where one of the three runs out.
		const float edges[3] = { ux, vx, wx };
		float runs[3];
		for (int i = 0; i < 3; ++i) {
			runs[i] = std::fabs(edges[i]) < 1e-9f ? 0.0f : -1.0f / edges[i];
		}
		const float sx = 0.5f - p0.x;
		for (int y = y0; y < y1; ++y) {
			const float sy = float(y) + 0.5f - p0.y;
			const float u0 = sx * ux + sy * uy;
			const float v0 = sx * vx + sy * vy;
			const float at[3] = { u0, v0, 1.0f - u0 - v0 };
			float from = least, to = most;
			for (int i = 0; i < 3; ++i) {
				if (runs[i] < 0.0f) {
					from = std::max(from, at[i] * runs[i]);
				} else if (runs[i] > 0.0f) {
					to = std::min(to, at[i] * runs[i]);
				} else if (at[i] < 0.0f) {
					to = -1.0f;
				}
			}
			if (from > to || to < 0.0f) {
				continue;
			}
			const int first = up_to(from), last = int(to);
			float z = p0.z + (u0 + float(first) * ux) * zu + (v0 + float(first) * vx) * zv;
			float *deep = depth.data() + size_t(y) * columns;
			int *whose = face.data() + size_t(y) * columns;
			for (int x = first; x <= last; ++x, z += zx) {
				if (z > deep[x]) {
					deep[x] = z;
					whose[x] = f;
				}
			}
		}
	}

	// One pixel out of nine points: the ink most of them agree on, the middle one when it's a draw.
	cut.assign(size_t(wide) * high * 4, 0);
	int min_x = wide, min_y = high, max_x = -1, max_y = -1;
	static const int kOrder[kNine] = { 4, 5, 6, 7, 8, 0, 1, 2, 3 };
	for (int y = 0; y < high; ++y) {
		for (int x = 0; x < wide; ++x) {
			int whose[kNine];
			uint8_t ink[kNine];
			int covered = 0, shining = 0;
			bool alike = true;
			for (int row = 0; row < kFine; ++row) {
				const int *from = face.data() + size_t(y * kFine + row) * columns + x * kFine;
				for (int k = 0; k < kFine; ++k) {
					const int i = row * kFine + k;
					whose[i] = from[k];
					ink[i] = whose[i] < 0 ? 0 : p_figure.inks[whose[i]];
					covered += whose[i] >= 0;
					shining += lit[ink[i]];
					alike &= ink[i] == ink[0];
				}
			}
			if (covered < kCovered && shining < kLitEnough) {
				continue;
			}
			int best = kNine / 2;
			if (!alike || covered < kNine) {
				float most = 0.0f;
				for (const int i : kOrder) {
					if (whose[i] < 0) {
						continue;
					}
					float votes = kLitCounts * lit[ink[i]];
					for (int k = 0; k < kNine; ++k) {
						votes += ink[k] == ink[i];
					}
					if (votes > most) {
						most = votes;
						best = i;
					}
				}
			}
			const Corner &n = looks[whose[best]];
			const float z = depth[size_t(y * kFine + best / kFine) * columns + x * kFine + best % kFine];
			uint8_t *out = cut.data() + (size_t(y) * wide + x) * 4;
			out[0] = ink[best];
			out[1] = uint8_t(std::clamp(int(std::lround(128.0f + 127.0f * n.x)), 0, 255));
			out[2] = uint8_t(std::clamp(int(std::lround(128.0f + 127.0f * n.y)), 0, 255));
			out[3] = uint8_t(std::clamp(int(std::lround(128.0f + z / float(grain))), 1, 255));
			min_x = std::min(min_x, x);
			max_x = std::max(max_x, x);
			min_y = std::min(min_y, y);
			max_y = std::max(max_y, y);
		}
	}
	if (max_x < 0) {
		min_x = max_x = min_y = max_y = 0;
	}
	r_slot.size = uint8_t(p_job.size + p_figure.coarse);
	r_slot.w = uint16_t(max_x - min_x + 1);
	r_slot.h = uint16_t(max_y - min_y + 1);
	r_slot.ox = int16_t(std::clamp(first_x + min_x, -128, 127));
	r_slot.oy = int16_t(std::clamp(first_y + min_y, -128, 127));
	for (int y = 0; y < r_slot.h; ++y) {
		std::memmove(cut.data() + size_t(y) * r_slot.w * 4, cut.data() + (size_t(y + min_y) * wide + min_x) * 4, size_t(r_slot.w) * 4);
	}
}

// --- the graphics card's copy ------------------------------------------------

void FigurePictures::flush() {
	if (inks_dirty) {
		inks_dirty = false;
		Ref<Image> image = Image::create_empty(256, 1, false, Image::FORMAT_RGBA8);
		for (size_t i = 0; i < inks.size(); ++i) {
			image->set_pixel(int(i), 0, inks[i]);
		}
		ink_texture->update(image);
	}
	for (size_t i = 0; i < layers.size(); ++i) {
		if (layers[i].dirty) {
			layers[i].dirty = false;
			texture->update_layer(layer_image(int(i)), int(i));
		}
	}
}

Ref<Image> FigurePictures::layer_image(int p_layer) const {
	ERR_FAIL_INDEX_V(p_layer, int(layers.size()), Ref<Image>());
	return Image::create_from_data(LAYER_SIDE, LAYER_SIDE, false, Image::FORMAT_RGBA8, layers[p_layer].texels);
}

Dictionary FigurePictures::counts() const {
	int used = 0;
	int64_t taken = 0;
	for (const Layer &layer : layers) {
		used += !layer.keys.empty();
	}
	for (const auto &[key, slot] : known) {
		taken += int64_t(slot.w) * slot.h;
	}
	Dictionary out;
	out["pictures"] = int64_t(known.size());
	out["drawn"] = int64_t(drawn);
	out["refused"] = int64_t(refused);
	out["layers"] = used;
	out["filled"] = double(taken) / double(std::max(used, 1) * LAYER_SIDE * LAYER_SIDE);
	out["draw_ms"] = double(draw_usec.load()) / 1000.0;
	out["wait_ms"] = double(wait_usec) / 1000.0;
	return out;
}

void FigurePictures::_bind_methods() {
	ClassDB::bind_method(D_METHOD("set_room", "layers", "ms_a_frame"), &FigurePictures::set_room);
	ClassDB::bind_method(D_METHOD("set_grain", "metres"), &FigurePictures::set_grain);
	ClassDB::bind_method(D_METHOD("get_grain"), &FigurePictures::get_grain);
	ClassDB::bind_method(D_METHOD("set_sides", "sides"), &FigurePictures::set_sides);
	ClassDB::bind_method(D_METHOD("get_sides"), &FigurePictures::get_sides);
	ClassDB::bind_method(D_METHOD("set_lift_step", "degrees"), &FigurePictures::set_lift_step);
	ClassDB::bind_method(D_METHOD("get_lift_step"), &FigurePictures::get_lift_step);
	ClassDB::bind_method(D_METHOD("add_ink", "color", "kind", "lit"), &FigurePictures::add_ink);
	ClassDB::bind_method(D_METHOD("next_side"), &FigurePictures::next_side);
	ClassDB::bind_method(D_METHOD("add_figure", "name", "corners", "inks", "parts", "joints", "coarse"), &FigurePictures::add_figure);
	ClassDB::bind_method(D_METHOD("find_figure", "name"), &FigurePictures::find_figure);
	ClassDB::bind_method(D_METHOD("figure_count"), &FigurePictures::figure_count);
	ClassDB::bind_method(D_METHOD("get_height", "figure"), &FigurePictures::get_height);
	ClassDB::bind_method(D_METHOD("set_frames", "figure", "doing", "poses"), &FigurePictures::set_frames);
	ClassDB::bind_method(D_METHOD("count_frames", "figure", "doing"), &FigurePictures::count_frames);
	ClassDB::bind_method(D_METHOD("look", "eye", "pixels"), &FigurePictures::look);
	ClassDB::bind_method(D_METHOD("set_sight", "ahead", "cosine"), &FigurePictures::set_sight);
	ClassDB::bind_method(D_METHOD("in_sight", "at"), &FigurePictures::in_sight);
	ClassDB::bind_method(D_METHOD("flush"), &FigurePictures::flush);
	ClassDB::bind_method(D_METHOD("view", "figure", "at", "yaw", "scale", "before"), &FigurePictures::view);
	ClassDB::bind_method(D_METHOD("place", "figure", "pose", "side", "lift", "size"), &FigurePictures::place);
	ClassDB::bind_method(D_METHOD("get_texture"), &FigurePictures::get_texture);
	ClassDB::bind_method(D_METHOD("get_inks"), &FigurePictures::get_inks);
	ClassDB::bind_method(D_METHOD("layer_image", "layer"), &FigurePictures::layer_image);
	ClassDB::bind_method(D_METHOD("counts"), &FigurePictures::counts);
	ClassDB::bind_method(D_METHOD("forget"), &FigurePictures::forget);
	ClassDB::bind_method(D_METHOD("set_card", "mesh", "material"), &FigurePictures::set_card);
	ClassDB::bind_method(D_METHOD("get_card_mesh"), &FigurePictures::get_card_mesh);
	ClassDB::bind_method(D_METHOD("get_card_material"), &FigurePictures::get_card_material);
	BIND_ENUM_CONSTANT(DOING_WALK);
	BIND_ENUM_CONSTANT(DOING_STAND);
	BIND_ENUM_CONSTANT(DOING_STRIKE);
	BIND_ENUM_CONSTANT(DOING_THROWN);
	BIND_ENUM_CONSTANT(DOING_CROUCH);
	BIND_ENUM_CONSTANT(DOING_LEAP);
	BIND_ENUM_CONSTANT(DOING_OPEN);
	BIND_ENUM_CONSTANT(DOING_READY);
	BIND_ENUM_CONSTANT(DOING_RUSH);
	BIND_CONSTANT(LAYER_SIDE);
	BIND_CONSTANT(SIZES);
	BIND_CONSTANT(POSE_NUMBERS);
}
