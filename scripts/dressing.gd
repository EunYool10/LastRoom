class_name Dressing
extends RefCounted
## 방 꾸미기 (1.6.0): 벽지 · 장판 · 천장 재질, 걸레받이 · 몰딩, 사람이 살던 흔적(데칼), 창으로 드는 빛.
## 가구 · 유품 · 얼룩의 자리와 크기는 건드리지 않는다. 데칼은 벽 · 바닥 · 가구에만 맺히고 유품과 얼룩에는 맺히지 않는다

const SHADER := preload("res://assets/shaders/surface.gdshader")
## 유품 · 얼룩을 그리는 층 (데칼이 맺히지 않는다). 손전등은 1 | ITEM_LAYER 를 비춘다
const ITEM_LAYER := 4
const DECAL_MASK := 1

## 방마다 표면. tile: 그림 한 장 크기 (m), strip: 벽지 · 장판 한 폭 (m)
const SURF := {
	"goshiwon": {
		"wall": {"tex": "wp_goshiwon", "tile": [0.465, 0.465], "strip": 0.93, "strip_var": 0.035, "seam_dark": 0.22, "grime_low": 0.32, "grime_h": 0.42, "age_top": 0.3, "blotch": 0.16, "corner_dark": 0.2, "tint": 0xf4efe6, "normal": 0.9},
		"floor": {"tex": "fl_goshiwon", "tile": [0.9, 0.9], "strip": 1.83, "strip_axis": 0.0, "seam_dark": 0.35, "seam_open": 0.4, "edge_dust": 0.7, "wear": 0.55, "spec": 0.45, "dust_col": 0x8a8276, "normal": 0.8},
		"ceil": {"tex": "cl_tex", "tile": [0.6, 0.6], "age_top": 0.35, "blotch": 0.12, "corner_dark": 0.12, "normal": 1.0, "spec": 0.3},
		"base": [0x4a3a2c, 0.065, "pvc"],
		"crown": "bead",
	},
	"banjiha": {
		"wall": {"tex": "wp_banjiha", "tile": [0.465, 0.465], "strip": 0.93, "strip_var": 0.06, "seam_dark": 0.3, "seam_open": 0.7, "grime_low": 0.55, "grime_h": 0.6, "age_top": 0.45, "blotch": 0.3, "mold": 0.7, "mold_h": 0.5, "corner_dark": 0.26, "tint": 0xf0e8d8, "normal": 0.9},
		"floor": {"tex": "fl_banjiha", "tile": [0.6, 0.6], "strip": 1.83, "strip_axis": 0.0, "seam_dark": 0.4, "seam_open": 0.8, "edge_dust": 0.5, "wear": 0.6, "spec": 0.45, "dust_col": 0x6e685a, "normal": 0.7, "blotch": 0.2},
		"ceil": {"tex": "cl_paper", "tile": [0.465, 0.465], "strip": 0.93, "strip_axis": 0.0, "seam_dark": 0.2, "seam_open": 0.5, "age_top": 0.5, "blotch": 0.35, "corner_dark": 0.2, "normal": 0.8, "spec": 0.3},
		"base": [0x3e3328, 0.06, "pvc"],
		"crown": "",
	},
	"officetel": {
		"wall": {"tex": "wp_officetel", "tile": [0.53, 0.53], "strip": 1.06, "strip_var": 0.006, "seam_dark": 0.08, "grime_low": 0.06, "grime_h": 0.25, "blotch": 0.03, "corner_dark": 0.1, "tint": 0xffffff, "normal": 0.28, "spec": 0.5},
		"floor": {"tex": "fl_officetel", "tile": [1.2, 1.2], "edge_dust": 0.25, "wear": 0.2, "spec": 0.5, "dust_col": 0xb4ab9c, "normal": 1.0},
		"ceil": {"tex": "cl_silk", "tile": [0.53, 0.53], "strip": 1.06, "seam_dark": 0.05, "corner_dark": 0.08, "normal": 0.3, "spec": 0.4},
		"base": [0xf4f2ee, 0.08, "flat"],
		"crown": "cove",
	},
	"oneroom": {
		"wall": {"tex": "wp_oneroom", "tile": [0.465, 0.465], "strip": 0.93, "strip_var": 0.03, "seam_dark": 0.2, "seam_open": 0.2, "grime_low": 0.3, "grime_h": 0.4, "age_top": 0.22, "blotch": 0.14, "mold": 0.28, "mold_h": 0.3, "corner_dark": 0.2, "tint": 0xf6f3ee, "normal": 0.45},
		"floor": {"tex": "fl_oneroom", "tile": [0.9, 0.9], "edge_dust": 0.5, "wear": 0.45, "spec": 0.45, "dust_col": 0x8e8676, "normal": 0.8},
		"ceil": {"tex": "cl_paper", "tile": [0.465, 0.465], "strip": 0.93, "seam_dark": 0.15, "seam_open": 0.2, "age_top": 0.22, "blotch": 0.1, "corner_dark": 0.14, "normal": 0.8, "spec": 0.3},
		"base": [0x6b5a48, 0.06, "pvc"],
		"crown": "flat",
	},
	"bedroom": {
		"wall": {"tex": "wp_bedroom", "tile": [0.53, 0.53], "strip": 1.06, "strip_var": 0.012, "seam_dark": 0.12, "grime_low": 0.12, "grime_h": 0.3, "blotch": 0.05, "corner_dark": 0.18, "tint": 0xf2f2f4, "normal": 0.5, "spec": 0.5},
		"floor": {"tex": "fl_bedroom", "tile": [1.2, 1.2], "edge_dust": 0.75, "wear": 0.3, "spec": 0.5, "dust_col": 0x9a9286, "normal": 1.0},
		"ceil": {"tex": "cl_silk", "tile": [0.53, 0.53], "strip": 1.06, "seam_dark": 0.05, "corner_dark": 0.1, "normal": 0.3, "spec": 0.4},
		"base": [0xe8e2d8, 0.08, "flat"],
		"crown": "cove",
	},
}

## 창으로 드는 바깥 빛 [색, 세기, 퍼짐 각도]. 5장은 은박지로 막혀 빛이 들지 않는다
const WINDOW_LIGHT := {
	"win_e1": [0x9ba7c2, 0.9, 38.0],
	"win_e2": [0xffb066, 2.2, 32.0],
	"win_e3": [0xaab9de, 1.3, 46.0],
	"win_e4": [0xf3d7b0, 1.1, 58.0],
}

static var _shell_mats := {}


static func surface(style: String, part: String, room_half: Vector3, uv_off := Vector2.ZERO) -> ShaderMaterial:
	var cfg: Dictionary = SURF.get(style, SURF.goshiwon)[part]
	var m := ShaderMaterial.new()
	m.shader = SHADER
	var tex: String = "surf/" + String(cfg.tex)
	m.set_shader_parameter("albedo_tex", Build.tex(tex + "_a"))
	m.set_shader_parameter("normal_tex", Build.tex(tex + "_n"))
	m.set_shader_parameter("rough_tex", Build.tex(tex + "_r"))
	m.set_shader_parameter("noise_tex", Build.tex("surf/noise"))
	m.set_shader_parameter("tile_m", Vector2(cfg.tile[0], cfg.tile[1]))
	m.set_shader_parameter("uv_off", uv_off)
	m.set_shader_parameter("room_half", room_half)
	m.set_shader_parameter("tint", Build.col(int(cfg.get("tint", 0xffffff))))
	m.set_shader_parameter("normal_depth", float(cfg.get("normal", 1.0)) * (1.0 if Build.detail > 0 else 0.0))
	m.set_shader_parameter("spec", float(cfg.get("spec", 0.35)))
	m.set_shader_parameter("dust_col", Build.col(int(cfg.get("dust_col", 0x8c867a))))
	for k in ["strip", "strip_axis", "strip_var", "seam_dark", "seam_open", "grime_low", "grime_h", "age_top", "blotch", "mold", "mold_h", "corner_dark", "edge_dust", "wear"]:
		if cfg.has(k):
			m.set_shader_parameter("strip_w" if k == "strip" else k, float(cfg[k]))
	if not cfg.has("corner_dark"):
		m.set_shader_parameter("corner_dark", 0.0)
	return m


# ───────────────────────────── 걸레받이 · 천장 몰딩
## 걸레받이 단면 (앞 +Z, 위 +Y). pvc: 위가 둥글게 말린 비닐 걸레받이, flat: 각진 판에 얇은 턱
static func _base_profile(kind: String, h: float) -> Array:
	if kind == "pvc":
		return [Vector2(0.0, 0.0), Vector2(0.012, 0.0), Vector2(0.012, h - 0.012), Vector2(0.0105, h - 0.006), Vector2(0.0065, h - 0.0015), Vector2(0.0, h)]
	return [Vector2(0.0, 0.0), Vector2(0.013, 0.0), Vector2(0.013, h - 0.006), Vector2(0.011, h - 0.002), Vector2(0.007, h), Vector2(0.0, h)]


## 천장 몰딩 단면: 벽에서 앞으로, 천장에서 아래로. bead 작은 반원 쫄대, cove 오목한 반자돌림, flat 납작한 띠
static func _crown_profile(kind: String) -> Array:
	match kind:
		"bead":
			return [Vector2(0.0, -0.022), Vector2(0.004, -0.021), Vector2(0.009, -0.017), Vector2(0.012, -0.011), Vector2(0.0135, -0.004), Vector2(0.014, 0.0), Vector2(0.0, 0.0)]
		"cove":
			var p := [Vector2(0.0, -0.06), Vector2(0.008, -0.06), Vector2(0.008, -0.052)]
			for i in range(1, 7):
				var a := PI / 2.0 * float(i) / 6.0
				p.append(Vector2(0.008 + 0.04 * (1.0 - cos(a)), -0.052 + 0.04 * sin(a)))
			p.append_array([Vector2(0.048, -0.008), Vector2(0.056, -0.008), Vector2(0.056, 0.0), Vector2(0.0, 0.0)])
			return p
		"flat":
			return [Vector2(0.0, -0.035), Vector2(0.01, -0.035), Vector2(0.012, -0.031), Vector2(0.012, 0.0), Vector2(0.0, 0.0)]
	return []


## 벽 i를 따라 단면을 붙인다. spans: 벽 가운데를 0으로 한 [시작, 끝] 구간들, y: 단면 원점 높이
static func run_trim(room: Node3D, i: int, spans: Array, prof: Array, m: Material, y: float) -> void:
	var W: float = room.W
	var D: float = room.D
	var walls := [[Vector3(0, 0, -D / 2.0), 0.0], [Vector3(0, 0, D / 2.0), PI], [Vector3(-W / 2.0, 0, 0), PI / 2.0], [Vector3(W / 2.0, 0, 0), -PI / 2.0]]
	var c0: Vector3 = walls[i][0]
	var ry: float = walls[i][1]
	var along := Vector3(cos(ry), 0, -sin(ry))
	for sp in spans:
		var l0: float = sp[0]
		var l1: float = sp[1]
		if l1 - l0 < 0.02:
			continue
		var n := Build.extrude(room, prof, l1 - l0, m, c0 + along * (l0 + l1) / 2.0 + Vector3(0, y, 0))
		n.rotation.y = ry
		n.set_meta("trim", true)


static func trims(room: Node3D, style: String, door_hole: Rect2) -> void:
	var cfg: Dictionary = SURF.get(style, SURF.goshiwon)
	var W: float = room.W
	var D: float = room.D
	var H: float = room.H
	var b: Array = cfg.base
	var bm := Build.pbr("plastic", int(b[0]), 0.55) if b[2] == "pvc" else Build.painted(int(b[0]), 0.42)
	var bprof := _base_profile(String(b[2]), float(b[1]))
	for i in 4:
		var hw: float = (W if i < 2 else D) / 2.0
		var spans := [[-hw, hw]]
		if i == 1:
			spans = [[-hw, door_hole.position.x - 0.065], [door_hole.end.x + 0.065, hw]]
		run_trim(room, i, spans, bprof, bm, 0.0)
	var ck: String = cfg.crown
	if ck == "":
		return
	var cm := Build.painted(0xf2f0ea if style != "goshiwon" else 0xe6e0d2, 0.5)
	var cprof := _crown_profile(ck)
	for i in 4:
		var hw: float = (W if i < 2 else D) / 2.0
		run_trim(room, i, [[-hw, hw]], cprof, cm, H)


# ───────────────────────────── 데칼
## 면에 붙는 그림 한 장. normal: 면이 바라보는 방향, up: 그림 위쪽, w × h (m), depth: 앞뒤로 맺히는 두께
static func decal(parent: Node3D, tex: String, pos: Vector3, normal: Vector3, up: Vector3, w: float, h: float, alpha := 1.0, tint := 0xffffff, depth := 0.1) -> Decal:
	var d := Decal.new()
	d.texture_albedo = Build.tex("surf/" + tex)
	d.size = Vector3(w, depth, h)
	var y := normal.normalized()
	var z := -(up - y * up.dot(y)).normalized()
	var x := y.cross(z)
	d.transform = Transform3D(Basis(x, y, z), pos)
	var c := Build.col(tint)
	d.modulate = Color(c.r, c.g, c.b, alpha)
	d.albedo_mix = 1.0
	d.normal_fade = 0.45
	d.upper_fade = 0.15
	d.lower_fade = 0.15
	d.cull_mask = DECAL_MASK
	d.set_meta("grime", tex)
	parent.add_child(d)
	return d


## 벽 i 위의 한 점: [자리, 방 안쪽 법선]. along은 벽 가운데에서 벽을 따라 (n/s는 +x가 오른쪽, w/e는 +z)
static func wall_point(room: Node3D, wall: String, along: float, y: float) -> Array:
	var W: float = room.W
	var D: float = room.D
	match wall:
		"n": return [Vector3(along, y, -D / 2.0), Vector3(0, 0, 1)]
		"s": return [Vector3(along, y, D / 2.0), Vector3(0, 0, -1)]
		"w": return [Vector3(-W / 2.0, y, along), Vector3(1, 0, 0)]
	return [Vector3(W / 2.0, y, along), Vector3(-1, 0, 0)]


static func wall_decal(g: Node3D, room: Node3D, tex: String, wall: String, along: float, y: float, w: float, h: float, alpha := 1.0, tint := 0xffffff, rot := 0.0) -> Decal:
	var wp := wall_point(room, wall, along, y)
	var up := Vector3.UP.rotated(wp[1], rot)
	return decal(g, tex, wp[0], wp[1], up, w, h, alpha, tint)


static func floor_decal(g: Node3D, tex: String, x: float, z: float, w: float, d: float, alpha := 1.0, tint := 0xffffff, ry := 0.0) -> Decal:
	return decal(g, tex, Vector3(x, 0.0, z), Vector3.UP, Vector3(0, 0, -1).rotated(Vector3.UP, ry), w, d, alpha, tint, 0.16)


## 가구 윗면(책상 · 매트리스)에 얕게: 아래 바닥까지 번지지 않도록 두께 4 cm
static func top_decal(g: Node3D, tex: String, x: float, y: float, z: float, w: float, d: float, alpha := 1.0, tint := 0xffffff, ry := 0.0) -> Decal:
	return decal(g, tex, Vector3(x, y, z), Vector3.UP, Vector3(0, 0, -1).rotated(Vector3.UP, ry), w, d, alpha, tint, 0.04)


static func ceil_decal(g: Node3D, room: Node3D, tex: String, x: float, z: float, w: float, d: float, alpha := 1.0, tint := 0xffffff, ry := 0.0) -> Decal:
	return decal(g, tex, Vector3(x, room.H, z), Vector3.DOWN, Vector3(0, 0, -1).rotated(Vector3.UP, ry), w, d, alpha, tint, 0.1)


## 바닥에 닿은 가구 밑 그늘과 먼지 테 (가구 자기 방향대로)
const NO_CONTACT := ["mat", "blankets", "plug", "window", "fluoro", "bulb", "rail", "ledSign", "wallShelf", "doorlock", "aircon", "boiler", "bigMirror", "ringLight", "fan"]


static func contacts(g: Node3D, room: Node3D) -> void:
	for c in room.get_children():
		if not (c is Node3D) or not c.has_meta("furn"):
			continue
		var t: String = c.get_meta("furn")
		if t in NO_CONTACT:
			continue
		var a: AABB = room._local_aabb(c)
		if a.size.x <= 0.0 or (c as Node3D).position.y > 0.02 or a.position.y > 0.05:
			continue
		var ctr: Vector3 = (c as Node3D).transform * a.get_center()
		var ry: float = (c as Node3D).rotation.y
		var k := 0.55 if t in ["chair", "gamingChair", "fan", "ringLight", "pinkChair", "lowTable"] else 0.7
		decal(g, "d_contact", Vector3(ctr.x, 0.0, ctr.z), Vector3.UP, Vector3(0, 0, -1).rotated(Vector3.UP, ry), a.size.x + 0.1, a.size.z + 0.1, k, 0xffffff, 0.12)


## 방 하나의 흔적 전부: 가구 그늘 + 장마다 사람이 살던 자리 (store: 노드 이름 "grime")
static func dress(room: Node3D, sw: float) -> void:
	var g := Node3D.new()
	g.name = "grime"
	room.add_child(g)
	contacts(g, room)
	var R: Dictionary = room.R
	var no := int(room.ep.no)
	var W: float = room.W
	var D: float = room.D
	var H: float = room.H
	var dx := float(R.door.x)
	var few := Build.detail == 0
	# 스위치 둘레 손때 · 문손잡이 둘레 손때 · 문 앞 신발 자국
	wall_decal(g, room, "d_hand", "s", sw, 1.2, 0.22, 0.26, 0.55)
	decal(g, "d_hand", Vector3(dx + 0.26, 1.02, D / 2.0), Vector3(0, 0, -1), Vector3.UP, 0.2, 0.24, 0.45)
	floor_decal(g, "d_wear", dx, D / 2.0 - 0.45, 0.75, 0.75, 0.9)
	# 구석 먼지
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			floor_decal(g, "d_dust", cx * (W / 2.0 - 0.1), cz * (D / 2.0 - 0.1), 0.34, 0.34, 0.55, 0xffffff, cx * 1.3 + cz * 0.7)
	# 방마다 붙박이 생활 흔적 (모양이 있는 것: 배관 등). 충돌 없음
	props(room, no)
	if few:
		return
	match no:
		1: _ep1(g, room)
		2: _ep2(g, room)
		3: _ep3(g, room)
		4: _ep4(g, room)
		5: _ep5(g, room)


## 1장 고시원: 침대에 기대 앉던 벽, 책상 위 선반 아래 창 물때, 떼어 낸 안내문 자리, 형광등 둘레 그을음
static func _ep1(g: Node3D, room: Node3D) -> void:
	wall_decal(g, room, "d_grease", "w", 0.3, 1.02, 0.62, 0.5, 0.55)
	wall_decal(g, room, "d_grease", "w", -0.1, 0.62, 0.36, 0.22, 0.4)
	wall_decal(g, room, "d_streak", "n", -0.45, 1.38, 0.5, 0.16, 0.5)
	wall_decal(g, room, "d_tape", "n", 0.72, 1.62, 0.07, 0.035, 0.8)
	wall_decal(g, room, "d_tape", "n", 0.94, 1.6, 0.07, 0.035, 0.7, 0xffffff, 0.2)
	wall_decal(g, room, "d_ghost", "n", 0.83, 1.5, 0.24, 0.3, 0.45)
	wall_decal(g, room, "d_nail", "e", 0.55, 1.62, 0.02, 0.02, 0.9)
	wall_decal(g, room, "d_nail", "s", -0.62, 1.48, 0.02, 0.02, 0.9)
	wall_decal(g, room, "d_scuff", "s", 0.05, 0.12, 0.4, 0.14, 0.7)
	wall_decal(g, room, "d_scuff", "e", 1.2, 0.16, 0.4, 0.12, 0.5)
	floor_decal(g, "d_wear", 0.42, 0.6, 0.6, 1.6, 0.8)
	floor_decal(g, "d_wear", 0.0, -0.75, 0.7, 0.6, 0.6)
	floor_decal(g, "d_dust", -0.6, 0.69, 0.95, 1.95, 0.5)
	ceil_decal(g, room, "d_dust", 0.0, -0.3, 0.95, 0.4, 0.45, 0x6a6258)
	# 책상: 팔이 닿는 앞쪽이 닳아 번들거리고, 컵을 놓던 자리에 고리 자국
	top_decal(g, "d_wear", -0.5, 0.74, -1.2, 0.8, 0.14, 0.9)
	top_decal(g, "d_ring", -0.3, 0.74, -1.5, 0.085, 0.085, 0.75, 0xffffff, 0.6)
	top_decal(g, "d_ring", -0.72, 0.74, -1.24, 0.08, 0.08, 0.5, 0xffffff, 2.1)
	top_decal(g, "d_ring", 0.0, 0.74, -1.36, 0.075, 0.075, 0.4, 0xffffff, 4.0)
	# 매트리스 시트: 베개 아래쪽 누렇게 밴 자리
	top_decal(g, "d_tide", -0.7, 0.43, 0.27, 0.34, 0.22, 0.35, 0xd8c080)


## 붙박이 소품: 데칼이 아닌 모양. 한 덩어리로 합쳐 그리고 충돌은 두지 않는다 (사람 키보다 높거나 벽에 붙음)
static func props(room: Node3D, no: int) -> void:
	var pg := Node3D.new()
	match no:
		2: _props2(pg, room)
		_: return
	var res := Build.finish({"g": pg})
	var root: Node3D = res.g
	root.name = "props"
	root.remove_meta("solids")
	room.add_child(root)


## 2장: 천장과 동쪽 벽 모서리를 지나는 윗집 하수관 (회색 PVC 100 mm). 이음매 둘, 천장에 매단 고정 밴드 셋.
## 싱크대 위 이음매에서 물이 새 벽을 타고 흘렀다
static func _props2(pg: Node3D, room: Node3D) -> void:
	var W2: float = room.W / 2.0
	var D2: float = room.D / 2.0
	var H: float = room.H
	var r := 0.055
	var x := W2 - 0.068
	var y := H - 0.078
	var pvc := Build.plastic(0x8e9393, 0.5)
	var socket := Build.plastic(0x868b8b, 0.45)
	var p := Build.cyl(pg, r, r, D2 * 2.0, pvc, Vector3(x, y, 0), 22)
	p.rotation.x = PI / 2.0
	for z in [-0.55, 0.45]:
		var s := Build.cyl(pg, r + 0.006, r + 0.006, 0.1, socket, Vector3(x, y, float(z)), 22)
		s.rotation.x = PI / 2.0
		for e in [-1.0, 1.0]:
			var lip := Build.cyl(pg, r + 0.0075, r + 0.0075, 0.008, socket, Vector3(x, y, float(z) + float(e) * 0.046), 22)
			lip.rotation.x = PI / 2.0
	var band := Build.steel(0x9a9c98, 0.5)
	var rusty := Build.pbr("rust", 0x7a5a40, 0.85)
	for z in [-1.2, 0.0, 1.15]:
		var rg := Build.ring(pg, r + 0.004, 0.003, band, Vector3(x, y, float(z)), 28, 6)
		rg.rotation.x = PI / 2.0
		# 밴드 위 귀 · 천장까지 나사 막대 · 천장 고정판
		Build.box(pg, Vector3(0.016, 0.014, 0.012), band, Vector3(x, y + r + 0.008, float(z)))
		Build.rod(pg, Vector3(x, y + r + 0.014, float(z)), Vector3(x, H, float(z)), 0.0035, rusty, 6)
		Build.cyl(pg, 0.018, 0.018, 0.004, band, Vector3(x, H - 0.002, float(z)), 12)
	# 관이 벽을 뚫고 나가는 자리: 거칠게 메운 시멘트 테
	var mortar := Build.pbr("paint", 0x9c968a, 0.95)
	for e in [-1.0, 1.0]:
		var c := Build.cyl(pg, r + 0.028, r + 0.034, 0.012, mortar, Vector3(x, y, float(e) * (D2 - 0.006)), 18)
		c.rotation.x = PI / 2.0


## 2장 반지하: 천장 누수 자국, 창 밑 결로 물때, 구석 곰팡이, 연탄난로 앞 그을린 장판
static func _ep2(g: Node3D, room: Node3D) -> void:
	# 하수관 이음매(싱크대 위)에서 샌 물: 천장 번짐 · 벽을 타고 내린 줄 · 싱크대 문 아랫단이 물 먹어 부풂
	ceil_decal(g, room, "d_tide", 1.5, 0.45, 0.5, 0.42, 0.8)
	wall_decal(g, room, "d_streak", "e", 0.45, 1.62, 0.22, 0.7, 0.65, 0x8a6a40)
	decal(g, "d_swell", Vector3(1.296, 0.15, 0.05), Vector3(-1, 0, 0), Vector3.UP, 0.96, 0.16, 0.75, 0xffffff, 0.05)
	ceil_decal(g, room, "d_tide", 0.9, -0.55, 0.85, 0.75, 0.85)
	ceil_decal(g, room, "d_tide", -0.75, 1.0, 0.6, 0.55, 0.75, 0xffffff, 1.2)
	ceil_decal(g, room, "d_mold", -1.6, -1.4, 0.5, 0.45, 0.6)
	wall_decal(g, room, "d_tide", "n", 0.25, 1.92, 0.55, 0.38, 0.65)
	wall_decal(g, room, "d_streak", "n", 0.25, 1.45, 0.3, 0.75, 0.55)
	wall_decal(g, room, "d_streak", "n", -1.0, 1.36, 0.7, 0.45, 0.6)
	wall_decal(g, room, "d_mold", "n", -0.56, 2.0, 0.18, 0.16, 0.7)
	wall_decal(g, room, "d_mold", "n", 0.6, 2.08, 0.9, 0.12, 0.5)
	wall_decal(g, room, "d_mold", "w", 1.42, 0.2, 0.5, 0.42, 0.75)
	wall_decal(g, room, "d_mold", "e", 0.55, 0.14, 0.4, 0.26, 0.6)
	wall_decal(g, room, "d_mold", "s", -1.6, 0.25, 0.32, 0.5, 0.65)
	floor_decal(g, "d_burn", 1.36, -0.86, 0.22, 0.18, 0.75)
	floor_decal(g, "d_burn", 1.52, -0.9, 0.08, 0.07, 0.8)
	floor_decal(g, "d_contact", 1.45, -0.98, 0.5, 0.28, 0.35, 0x8a5a2a)
	floor_decal(g, "d_wear", 0.75, 0.6, 0.9, 1.3, 0.85, 0xffffff, 0.5)
	wall_decal(g, room, "d_ghost", "s", -0.45, 1.5, 0.34, 0.46, 0.7)
	wall_decal(g, room, "d_nail", "s", -0.45, 1.75, 0.02, 0.02, 0.9)
	wall_decal(g, room, "d_hand", "e", 0.0, 1.1, 0.3, 0.34, 0.4)


## 3장 오피스텔: 거의 깨끗하다. 현관 쪽 신발 자국, 조리대 뒤 기름 막, 링 라이트 다리 눌린 자리
static func _ep3(g: Node3D, room: Node3D) -> void:
	wall_decal(g, room, "d_scuff", "s", -0.85, 0.12, 0.45, 0.14, 0.45)
	wall_decal(g, room, "d_grease", "s", 0.75, 1.15, 0.7, 0.35, 0.25)
	floor_decal(g, "d_wear", -0.6, 0.4, 0.9, 1.6, 0.5, 0xffffff, -0.5)
	floor_decal(g, "d_contact", -1.0, -0.15, 0.6, 0.6, 0.25)


## 4장 공단 원룸: 창 둘레 결로 곰팡이와 물때, 침대 머리맡 기름때, 떼어 낸 포스터 테이프, 의자 다리 긁힌 바닥
static func _ep4(g: Node3D, room: Node3D) -> void:
	wall_decal(g, room, "d_mold", "n", 0.76, 1.03, 0.2, 0.18, 0.75)
	wall_decal(g, room, "d_mold", "n", 0.75, 1.97, 0.22, 0.16, 0.7)
	wall_decal(g, room, "d_mold", "n", 1.35, 2.25, 0.4, 0.2, 0.6)
	wall_decal(g, room, "d_streak", "n", 0.25, 0.82, 0.85, 0.36, 0.55)
	wall_decal(g, room, "d_grease", "n", 0.97, 0.98, 0.6, 0.34, 0.45)
	wall_decal(g, room, "d_grease", "e", -1.0, 0.82, 0.8, 0.3, 0.3)
	wall_decal(g, room, "d_tape", "e", -0.3, 1.52, 0.07, 0.035, 0.8, 0xffffff, 0.1)
	wall_decal(g, room, "d_tape", "e", 0.18, 1.48, 0.07, 0.035, 0.75, 0xffffff, -0.15)
	wall_decal(g, room, "d_tape", "e", -0.28, 1.06, 0.07, 0.035, 0.7)
	wall_decal(g, room, "d_ghost", "w", -0.95, 1.45, 0.3, 0.4, 0.6)
	wall_decal(g, room, "d_nail", "w", -0.95, 1.67, 0.02, 0.02, 0.9)
	wall_decal(g, room, "d_grease", "s", 0.85, 1.2, 0.75, 0.3, 0.3)
	floor_decal(g, "d_wear", -0.72, -0.6, 0.75, 0.75, 0.9)
	floor_decal(g, "d_wear", -0.55, 0.5, 0.7, 1.4, 0.75, 0xffffff, 0.3)
	ceil_decal(g, room, "d_dust", 0.4, 0.2, 1.3, 0.4, 0.4, 0x6a6258)


## 5장 아파트: 오래 닫혀 있던 방. 바닥 먼지, 게임 의자 바퀴 자국, 떼어 낸 그림 테이프 자국, 에어컨 물 자국
static func _ep5(g: Node3D, room: Node3D) -> void:
	floor_decal(g, "d_wear", 0.1, -0.35, 1.1, 1.1, 0.9)
	floor_decal(g, "d_dust", -0.6, 0.2, 1.2, 1.2, 0.4)
	floor_decal(g, "d_dust", 1.2, 0.8, 0.8, 0.9, 0.45)
	wall_decal(g, room, "d_streak", "w", -0.45, 1.62, 0.22, 0.6, 0.4)
	wall_decal(g, room, "d_grease", "e", -0.6, 0.85, 0.9, 0.35, 0.3)
	for t in [["n", 0.6, 1.95, 0.1], ["s", -0.9, 1.75, -0.15], ["e", 0.6, 1.9, 0.05], ["w", 1.35, 1.95, -0.08]]:
		wall_decal(g, room, "d_tape", t[0], t[1], t[2], 0.06, 0.03, 0.6, 0xffffff, t[3])


# ───────────────────────────── 창으로 드는 빛
## 창 바깥에 둔 스포트라이트: 창틀 · 방범창 그림자가 방 안에 진다
static func window_lights(room: Node3D, quality: String) -> Array:
	var out := []
	for f in room.R.furniture:
		if f.t != "window":
			continue
		var p: Dictionary = f.get("p", {})
		var cfg = WINDOW_LIGHT.get(String(p.get("tex", "")), null)
		if cfg == null:
			continue
		var s := SpotLight3D.new()
		s.light_color = Build.col(int(cfg[0]))
		s.light_energy = float(cfg[1])
		s.spot_angle = float(cfg[2])
		s.spot_angle_attenuation = 1.6
		s.spot_range = 6.0
		s.spot_attenuation = 0.8
		s.light_cull_mask = 1 | ITEM_LAYER
		s.light_volumetric_fog_energy = 0.0
		s.shadow_enabled = quality == "high"
		s.shadow_blur = 2.0
		s.shadow_bias = 0.04
		room.add_child(s)
		# 창 바깥 위쪽에서 방 안 바닥 가운데 쪽으로
		var wpos := Vector3(float(f.x), float(f.y), float(f.z))
		var steep := 1.4 if String(p.get("tex", "")) == "win_e2" else 0.75
		s.position = wpos + Vector3(0.25, steep, -0.9)
		var tgt := Vector3(float(f.x) * 0.5, 0.25, float(f.z) + 1.6)
		s.look_at_from_position(s.position, tgt, Vector3.UP)
		s.set_meta("window", true)
		out.append(s)
	return out
