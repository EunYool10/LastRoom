class_name Relic
extends Build
## 유품 · 생활 쓰레기 모델. 크기 · 기준점 · 조사 지점(anchors)은 inspect.gd와 배치에 맞춰 둔다

static func make(model: String, p: Dictionary) -> Dictionary:
	match model:
		"can": return _can(p)
		"cup": return _cup(p)
		"lunchbox": return _lunchbox()
		"bottle": return _bottle(p)
		"bag": return _bag(p)
		"paperBall": return _paper_ball(p)
		"parcel": return _parcel(p)
		"books": return _books()
		"suit": return _suit()
		"pill": return _pill(p)
		"pillTrio": return _pill_trio()
		"phone": return _phone(p)
		"flip": return _flip()
		"envelope": return _envelope(p)
		"paper": return flat(null, p.get("w", 0.21), p.get("d", 0.297), 0.0015, p.tex, "paper_back", 0xece6d8, 0.006)
		"postit": return flat(null, 0.076, 0.076, 0.001, p.get("tex", "postit") + "_f", p.get("tex", "postit") + "_b", 0xf2dc6e, 0.004)
		"photo": return flat(null, 0.15, 0.1, 0.0015, "photo_office", "photo_office_back", 0xf4f1ea, 0.002)
		"frame": return _frame(p)
		"calendar": return _calendar(p.get("tex", "calendar_e1"))
		"jbox": return _jbox()
		"bankbook": return _bankbook()
		"letter": return flat(null, 0.15, 0.105, 0.003, p.tex + "_f", p.tex + "_b", 0xefe8d8, 0.003)
		"swatch": return _swatch()
		"wwatch": return _wwatch()
		"diary": return _diary()
		"thermo": return _thermo()
		"scarf": return _scarf()
		"glasses": return _glasses()
		"camera": return _camera()
		"teddy": return _teddy()
		"mkbox": return _mkbox()
		"shake": return _shake(p)
		"salad": return _salad()
		"hotpack": return _hotpack(p)
		"hotwrap": return _torn_bag(0.1, 0.13, "hotwrap", 0xd9d6cf, p)
		"sidedish": return _sidedish(p)
		"ramen": return _ramen(p)
		"newspaper": return _newspaper()
		"yogurt": return _yogurt()
		"candle": return _candle()
		"pouch": return _torn_bag(0.09, 0.12, "pouch", 0xf1efe8, {"jag": 0.0012, "lift": 0.007, "seal": false, "rough": 0.9, "wrinkle": 0.35})
		"cotton": return _cotton()
		"tub": return _tub(p)
		"ticket": return flat(null, 0.15, 0.065, 0.001, "ticket_f", "paper_back", 0xf2f0e6, 0.002)
		"logbook": return _bound(0.15, 0.21, 0.012, p.get("tex", "log") + "_cover", p.get("tex", "log") + "_back", 0xf0ece0)
		"sketchbook": return _sketchbook()
		"alarmBox": return _standing_box(0.12, 0.16, 0.05, "alarm_box", 0xf4f4f0)
		"socksBox": return _standing_box(0.13, 0.18, 0.04, "socks_box", 0xeaf2f6)
		"laptop": return _laptop()
		"giftbox": return _giftbox()
		"dress": return _dress()
		"figure": return _figure()
		"uniform": return _uniform()
		"pipingKit": return _piping_kit()
		"onigiri": return _onigiri()
		"breadbag": return _pack(0.2, 0.26, 0.04, "breadbag", 0xefe3c8)
		"snack": return _pack(0.16, 0.22, 0.03, "snack", 0xf2a33a)
	push_warning("unknown item " + model)
	return {"g": node(null)}


static func _noanchor(r: Dictionary) -> Dictionary:
	r.erase("anchors")
	return r


# ───────────────────────────── 종이 · 포장
## 얇은 판 (앞/뒤 텍스처) — 앞면 +Y, 원점은 바닥 중앙. 종이는 귀가 살짝 들린다
static func flat(_parent: Node, w: float, d: float, t: float, front: String, back: String, side := 0xe8e2d4, curl := 0.0) -> Dictionary:
	var g := node(null)
	var fm := tmat(front, 0.85)
	if curl > 0.0 and detail > 0:
		var bend := func(x: float, z: float) -> float:
			var u := (x / (w / 2.0))
			var v := (z / (d / 2.0))
			return curl * (0.4 * u * u + 0.6 * pow((u + 1.0) * 0.5 * (v + 1.0) * 0.5, 4.0))
		var top := PlaneMesh.new()
		top.size = Vector2(w, d)
		top.subdivide_width = 10
		top.subdivide_depth = 12
		mi(g, deformed(top, func(v): return Vector3(v.x, t + 0.0003 + bend.call(v.x, v.z), v.z)), fm, Vector3.ZERO)
		if back != "":
			var bot := PlaneMesh.new()
			bot.size = Vector2(w, d)
			bot.subdivide_width = 10
			bot.subdivide_depth = 12
			var flipm := deformed(bot, func(v): return Vector3(v.x, -v.y + 0.0 - 0.0001 + bend.call(v.x, -v.z), -v.z))
			mi(g, flipm, tmat(back, 0.85), Vector3.ZERO)
	else:
		box(g, Vector3(w, t, d), pbr("paper", side, 0.9), Vector3(0, t / 2.0, 0))
		plane_up(g, w, d, fm, Vector3(0, t + 0.0004, 0))
		if back != "":
			plane_down(g, w, d, tmat(back, 0.85), Vector3(0, -0.0004, 0))
	var r: float = minf(w, d) * 0.4
	return {"g": g, "view": Vector3(90, 0, 0), "anchors": {
		"front": {"p": Vector3(0, t, 0), "n": Vector3.UP, "r": r},
		"back": {"p": Vector3.ZERO, "n": Vector3.DOWN, "r": r}}}


## 봉투: 뒤 덮개 삼각형이 도드라진다
static func _envelope(p: Dictionary) -> Dictionary:
	var r := flat(null, 0.22, 0.11, 0.004, "env_%s_f" % p.tex, "env_%s_b" % p.tex, 0xe4dbc6, 0.003)
	var g: Node3D = r.g
	var pm := pbr("paper", 0xdcd2ba, 0.9)
	box(g, Vector3(0.216, 0.0035, 0.106), pm, Vector3(0, 0.002, 0))
	return r


## 묶인 책자: 표지 · 페이지 덩어리 · 책등
static func _bound(w: float, d: float, t: float, cover: String, back: String, side: int) -> Dictionary:
	var g := node(null)
	var pages := pbr("paper", 0xf1ecde, 1.0)
	box(g, Vector3(w - 0.004, t - 0.002, d - 0.004), pages, Vector3(0.0005, t / 2.0, 0))
	box(g, Vector3(0.006, t, d), pbr("paper", side, 0.8), Vector3(-w / 2.0 + 0.003, t / 2.0, 0))
	plate(g, w, d, 0.0008, 0.002, pbr("paper", side, 0.8), Vector3(0, t - 0.0004, 0))
	plate(g, w, d, 0.0008, 0.002, pbr("paper", side, 0.8), Vector3(0, 0.0004, 0))
	plane_up(g, w, d, tmat(cover, 0.78), Vector3(0, t + 0.0004, 0))
	if back != "":
		plane_down(g, w, d, tmat(back, 0.78), Vector3(0, -0.0004, 0))
	var r: float = minf(w, d) * 0.4
	return {"g": g, "view": Vector3(90, 0, 0), "anchors": {
		"front": {"p": Vector3(0, t, 0), "n": Vector3.UP, "r": r},
		"back": {"p": Vector3.ZERO, "n": Vector3.DOWN, "r": r}}}


## 통장: 12년 동안 만져 모서리가 둥글게 닳았다. 뒷면 메모 칸에 볼펜 글씨
static func _bankbook() -> Dictionary:
	var g := node(null)
	var w := 0.09
	var d := 0.14
	var t := 0.006
	var rc := 0.0095
	plate(g, w - 0.0022, d - 0.0022, t - 0.0016, rc - 0.001, pbr("paper", 0xf1ecde, 1.0), Vector3(0, t / 2.0, 0))
	for i in 3:
		# 펼쳐 본 자국이 난 속지 층
		plate(g, w - 0.0012, d - 0.0014, 0.0002, rc, pbr("paper", 0xd8d0ba, 1.0), Vector3(0.0003 * i, 0.0018 + i * 0.0012, 0)).set_meta("ghost", true)
	plate(g, w, d, 0.0008, rc, tmat("bank_cover", 0.7), Vector3(0, t - 0.0004, 0))
	var bk := plate(g, w, d, 0.0008, rc, tmat("bank_back", 0.7), Vector3(0, 0.0004, 0))
	bk.rotation.x = PI
	return {"g": g, "view": Vector3(90, 0, 0), "anchors": {
		"front": {"p": Vector3(0, t, 0), "n": Vector3.UP, "r": 0.036},
		"back": {"p": Vector3.ZERO, "n": Vector3.DOWN, "r": 0.036}}}


static func _sketchbook() -> Dictionary:
	var res := _bound(0.21, 0.28, 0.015, "sketch_cover", "", 0xe8e2d4)
	var g: Node3D = res.g
	var wire := chrome(0x9a9a9a, 0.32)
	for i in 26:
		var z := -0.13 + i * 0.0104
		ring(g, 0.0088, 0.0011, wire, Vector3(-0.1035, 0.0075, z), 14, 4).set_meta("ghost", true)
	return res


## 비닐 · 은박 포장: 가운데가 부풀고 위아래를 톱니로 눌러 붙였다
static func _pack(w: float, d: float, t: float, texname: String, side: int) -> Dictionary:
	var g := node(null)
	var hw := w / 2.0
	var hd := d / 2.0 - 0.012
	var bulge := func(x: float, z: float, sign_y: float) -> float:
		var u := absf(x) / hw
		var v := absf(z) / hd
		var f := pow(maxf(0.0, 1.0 - pow(u, 4.0)), 0.75) * pow(maxf(0.0, 1.0 - pow(v, 5.0)), 0.75)
		var wr := (hash3(Vector3(x * 20.0, sign_y, z * 20.0)) - 0.5) * 0.25 + sin(x * 70.0 + z * 40.0) * 0.1
		return t * f * (1.0 + wr * f)
	var pl := PlaneMesh.new()
	pl.size = Vector2(w, d - 0.024)
	pl.subdivide_width = 14
	pl.subdivide_depth = 18
	var foil := {"metallic_specular": 0.85}
	mi(g, deformed(pl, func(v): return Vector3(v.x, bulge.call(v.x, v.z, 1.0), v.z)), tmat(texname, 0.32, foil), Vector3(0, 0.0004, 0))
	var pl2 := PlaneMesh.new()
	pl2.size = Vector2(w, d - 0.024)
	pl2.subdivide_width = 10
	pl2.subdivide_depth = 12
	mi(g, deformed(pl2, func(v): return Vector3(v.x, -0.0002, -v.z)), mat(side, 0.35, 0.05), Vector3.ZERO).set_meta("ghost", true)
	# 눌러 붙인 끝단 (세로 주름 톱니)
	var crimp := mat(shade(side, -0.08), 0.32, 0.08)
	for sz in [-1.0, 1.0]:
		box(g, Vector3(w, 0.0012, 0.024), crimp, Vector3(0, 0.001, float(sz) * (d / 2.0 - 0.012)))
		if detail > 0:
			var n := int(w / 0.006)
			for i in n:
				box(g, Vector3(0.0016, 0.0014, 0.02), mat(shade(side, 0.16), 0.3, 0.1), Vector3(-w / 2.0 + (i + 0.5) * w / n, 0.0018, float(sz) * (d / 2.0 - 0.012))).set_meta("ghost", true)
	return {"g": g}


## 세운 상자: 앞면 인쇄 · 뚜껑 덮개 틈 · 옆면 접합선
static func _standing_box(w: float, h: float, d: float, texname: String, side: int) -> Dictionary:
	var g := node(null)
	rbox(g, Vector3(w, h, d), 0.0012, pbr("card", side, 0.6), Vector3(0, h / 2.0, 0))
	quad(g, w - 0.002, h - 0.002, tmat(texname, 0.55), Vector3(0, h / 2.0, d / 2.0 + 0.0005))
	box(g, Vector3(w + 0.0008, 0.0006, d + 0.0008), mat(shade(side, 0.25), 0.8), Vector3(0, h - 0.018, 0)).set_meta("ghost", true)
	box(g, Vector3(0.0006, h, 0.0012), mat(shade(side, 0.25), 0.8), Vector3(w / 2.0, h / 2.0, d / 2.0 - 0.0005)).set_meta("ghost", true)
	return {"g": g, "view": Vector3.ZERO, "anchors": {
		"front": {"p": Vector3(0, h / 2.0, d / 2.0 + 0.001), "n": Vector3.BACK, "r": minf(w, h) * 0.4},
		"back": {"p": Vector3(0, h / 2.0, -d / 2.0 - 0.001), "n": Vector3.FORWARD, "r": minf(w, h) * 0.4}}}


static func _parcel(p: Dictionary) -> Dictionary:
	var g := node(null)
	var w: float = p.get("w", 0.34)
	var h: float = p.get("h", 0.2)
	var d: float = p.get("d", 0.26)
	var t: StandardMaterial3D = tmat(p.get("tex", "parcel_plain"), 0.9).duplicate()
	t.uv1_triplanar = true
	t.uv1_scale = Vector3(2.6, 2.6, 2.6)
	rbox(g, Vector3(w, h, d), 0.003, t, Vector3(0, h / 2.0, 0))
	# 덮개 맞닿은 선 · 투명 테이프 · 송장
	box(g, Vector3(w * 0.998, 0.0006, 0.0018), mat(0x4a3a24, 0.9), Vector3(0, h + 0.0003, 0)).set_meta("ghost", true)
	var tape := mat(0xcbb78e, 0.25, 0.0, {"alpha": 0.82})
	box(g, Vector3(w + 0.002, 0.0008, 0.048), tape, Vector3(0, h + 0.0006, 0)).set_meta("ghost", true)
	for sx in [-1.0, 1.0]:
		box(g, Vector3(0.0008, h * 0.45, 0.048), tape, Vector3(float(sx) * (w / 2.0 + 0.0005), h * 0.77, 0)).set_meta("ghost", true)
	var slip := node(g, Vector3(w * 0.14, h + 0.0012, d * 0.22))
	slip.rotation.y = 0.05
	box(slip, Vector3(0.11, 0.0006, 0.06), mat(0xf6f4ee, 0.85), Vector3.ZERO).set_meta("ghost", true)
	for i in 14:
		box(slip, Vector3(0.0018 + fmod(i * 0.37, 1.0) * 0.002, 0.0002, 0.018), mat(0x101010, 0.8), Vector3(-0.045 + i * 0.0048, 0.0005, -0.016)).set_meta("ghost", true)
	for i in 3:
		box(slip, Vector3(0.078 - i * 0.015, 0.0002, 0.0028), mat(0x444444, 0.8), Vector3(-0.012, 0.0005, 0.006 + i * 0.0075)).set_meta("ghost", true)
	return {"g": g}


# ───────────────────────────── 캔 · 컵 · 병
static func _can(p: Dictionary) -> Dictionary:
	var g := node(null)
	var r := 0.029
	var h := 0.135
	var alu := pbr("brushed", 0xc4c4c6, 0.32, 0.6, {}, 12.0)
	lathe(g, [Vector2(0.0, 0.006), Vector2(r * 0.72, 0.002), Vector2(r * 0.84, 0.0), Vector2(r * 0.96, 0.006), Vector2(r, 0.018), Vector2(r, h - 0.016), Vector2(r * 0.93, h - 0.006), Vector2(r * 0.86, h - 0.0005), Vector2(r * 0.86, h + 0.0015), Vector2(r * 0.8, h + 0.0015), Vector2(r * 0.79, h - 0.005), Vector2(0.0, h - 0.005)], alu, Vector3.ZERO, 30, 50.0)
	band(g, r + 0.00025, h * 0.8, tmat(p.get("tex", "can_volt"), 0.35, {"metallic": 0.5}), h / 2.0)
	# 따개: 구멍과 고리
	var top := h - 0.005
	cyl(g, 0.0035, 0.0035, 0.001, mat(0x505050, 0.5, 0.6), Vector3(0.0, top + 0.0003, 0.012), 8)
	plate(g, 0.0125, 0.019, 0.0016, 0.004, alu, Vector3(0, top + 0.0012, 0.004))
	cyl(g, 0.0028, 0.0028, 0.0016, mat(0x303030, 0.5, 0.6), Vector3(0, top + 0.0016, 0.0085), 8)
	if p.get("crushed", false):
		g.scale = Vector3(1.12, 0.62, 0.9)
	return {"g": g, "lie": r}


static func _cup(p: Dictionary) -> Dictionary:
	var g := node(null)
	var paper := pbr("paper", 0xf4efe6, 0.7)
	lathe(g, [Vector2(0.0, 0.0), Vector2(0.04, 0.0), Vector2(0.052, 0.08), Vector2(0.0535, 0.08), Vector2(0.0535, 0.084), Vector2(0.05, 0.084), Vector2(0.049, 0.08), Vector2(0.0425, 0.05), Vector2(0.0, 0.05)], paper, Vector3.ZERO, 34, 70.0)
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0525
	cm.bottom_radius = 0.0405
	cm.height = 0.079
	cm.cap_top = false
	cm.cap_bottom = false
	cm.radial_segments = 32
	mi(g, cm, tmat(p.get("tex", "cup_red"), 0.65), Vector3(0, 0.04, 0)).rotation.y = -PI / 2.0
	# 말라붙은 국물과 면발
	cyl(g, 0.0468, 0.0468, 0.002, mat(0x3a2a1a, 0.42), Vector3(0, 0.0675, 0), 28).set_meta("ghost", true)
	var noodle := mat(0xd8bf85, 0.8)
	for i in 7:
		var a := i * 0.9
		tube(g, [Vector3(cos(a) * 0.02, 0.0688, sin(a) * 0.02), Vector3(cos(a + 1.0) * 0.032, 0.0694, sin(a + 1.0) * 0.032), Vector3(cos(a + 2.2) * 0.018, 0.069, sin(a + 2.2) * 0.018), Vector3(cos(a + 3.2) * 0.03, 0.0694, sin(a + 3.2) * 0.03)], 0.0012, noodle, 4)
	# 반쯤 뜯어 젖힌 은박 뚜껑
	var ld := PlaneMesh.new()
	ld.size = Vector2(0.104, 0.104)
	ld.subdivide_width = 12
	ld.subdivide_depth = 12
	var r0 := 0.052
	var mesh := deformed(ld, func(v):
		var ux: float = v.x / r0
		var uz: float = v.z / r0
		var dx: float = ux * sqrt(maxf(0.0, 1.0 - uz * uz * 0.5)) * r0
		var dz: float = uz * sqrt(maxf(0.0, 1.0 - ux * ux * 0.5)) * r0
		# 뜯은 앞쪽 반을 뒤로 접어 넘겼다
		if dz <= 0.0:
			return Vector3(dx, 0.0, dz)
		var lift: float = deg_to_rad(20.0 + 22.0 * dz / r0)
		return Vector3(dx, sin(lift) * dz, -cos(lift) * dz))
	mi(g, mesh, mat(0xe0dccf, 0.4, 0.5, {"cull_off": true}), Vector3(0, 0.0848, 0)).set_meta("ghost", true)
	return {"g": g, "lie": 0.046}


static func _bottle(p: Dictionary) -> Dictionary:
	var g := node(null)
	var alpha: float = p.get("alpha", 0.45)
	var m := mat(int(p.get("color", 0xcfe6f2)), 0.08, 0.0, {"alpha": alpha, "metallic_specular": 0.7})
	var r := 0.032
	var prof := [Vector2(0.0, 0.0), Vector2(r * 0.72, 0.0), Vector2(r * 0.95, 0.008), Vector2(r, 0.018), Vector2(r, 0.05), Vector2(r * 0.93, 0.056), Vector2(r, 0.062), Vector2(r, 0.13), Vector2(r * 0.93, 0.136), Vector2(r, 0.142), Vector2(r, 0.158), Vector2(r * 0.8, 0.178), Vector2(0.018, 0.192), Vector2(0.0125, 0.202), Vector2(0.0125, 0.207)]
	lathe(g, prof, m, Vector3.ZERO, 26, 55.0)
	# 입구 고리와 뚜껑: 세로 톱니와 봉인 띠
	var cap_m := plastic(int(p.get("cap", 0x2a6fd6)), 0.45)
	lathe(g, [Vector2(0.0145, 0.206), Vector2(0.0145, 0.21), Vector2(0.0125, 0.21)], cap_m, Vector3.ZERO, 18)
	lathe(g, [Vector2(0.0, 0.212), Vector2(0.0148, 0.212), Vector2(0.015, 0.2265), Vector2(0.014, 0.2285), Vector2(0.0, 0.2285)], cap_m, Vector3.ZERO, 20, 55.0)
	if detail > 0:
		for i in 22:
			var a := i * TAU / 22.0
			box(g, Vector3(0.001, 0.012, 0.0011), cap_m, Vector3(sin(a) * 0.0152, 0.2195, cos(a) * 0.0152)).rotation.y = a
	cyl(g, r + 0.0006, r + 0.0006, 0.06, plastic(int(p.get("label", 0x2d8ad6)), 0.5), Vector3(0, 0.095, 0), 26).set_meta("ghost", true)
	return {"g": g, "lie": 0.032}


# ───────────────────────────── 쓰레기봉투 · 종이 뭉치
static func _bag(p: Dictionary) -> Dictionary:
	var g := node(null)
	var col := int(p.get("color", 0x121315))
	# 얇은 비닐: 반들거림은 줄이고 결을 살린다
	var m := mat(col, 0.42, 0.0, {"metallic_specular": 0.55})
	# half: 반쯤 찬 종량제 봉투. 아래만 불룩하고 남은 비닐이 위로 길게 모여 묶였다
	var half: bool = p.get("half", false)
	if half:
		col = 0xd2d6cc
		m = tmat("trashbag", 0.42, {"metallic_specular": 0.5})
	var knot_y := 0.335 if half else 0.405
	var s := SphereMesh.new()
	s.radius = 0.24
	s.height = 0.48
	s.radial_segments = 40
	s.rings = 26
	var bm := deformed(s, func(v):
		var a: float = atan2(v.x, v.z)
		var y01: float = (v.y + 0.24) / 0.48
		var fold: float = sin(a * 9.0 + y01 * 4.0) * 0.012 * y01 + (hash3(Vector3(snappedf(v.x, 0.05), snappedf(v.y, 0.05), snappedf(v.z, 0.05)) * 9.0) - 0.5) * 0.02
		var pinch: float = 1.0 - pow(y01, 3.2) * 0.72
		var lump: float = sin(a * 3.0 + y01 * 4.0 + 0.7) * 0.085 + sin(a * 5.0 - y01 * 7.0) * 0.05 + sin(y01 * 11.0 + a) * 0.03
		var crease: float = -pow(absf(sin(a * 7.0 + y01 * 3.0)), 18.0) * 0.055 * (1.0 - y01 * 0.4)
		# 묶은 목 쪽으로 모이는 잔주름
		var gather: float = -pow(absf(sin(a * 14.0)), 6.0) * 0.03 * smoothstep(0.55, 0.85, y01)
		var k: float = 1.0 + fold * 2.0 + lump * (1.0 - y01 * 0.7) + crease + gather
		# 바닥은 눌려 평평하다
		var yy: float = (v.y + 0.0) * 0.82 + 0.2 + maxf(0.0, y01 - 0.82) * 0.04
		yy = maxf(yy, 0.012 + 0.01 * (1.0 - absf(cos(a * 3.0))))
		if half:
			yy = yy * 0.6 + smoothstep(0.62, 1.0, y01) * (knot_y - 0.405 * 0.6)
			pinch *= 1.0 - 0.34 * smoothstep(0.6, 0.9, y01)
		return Vector3(v.x * k * pinch, yy, v.z * k * pinch))
	mi(g, bm, m, Vector3.ZERO)
	# 묶은 매듭과 위로 벌어진 자락
	var knot := sph(g, 0.03 if not half else 0.024, m if not half else mat(col, 0.42, 0.0, {"metallic_specular": 0.5}), Vector3(0, knot_y, 0), 14)
	knot.scale = Vector3(1.15, 0.8, 1.0)
	var ear_m := mat(col, 0.42, 0.0, {"cull_off": true, "metallic_specular": 0.55})
	var ears := [[0.5, 1.0], [2.0, 0.72], [3.5, 0.94], [5.0, 0.66]]
	for q in ears:
		_bag_ear(g, float(q[0]), (0.125 if half else 0.1) * float(q[1]), Vector3(0, knot_y + 0.006, 0), ear_m)
	return {"g": g}


## 묶고 남은 비닐 자락: 매듭에서 좁게 나와 넓어지고, 제 무게로 휘어 처진다
static func _bag_ear(g: Node3D, a: float, l: float, o: Vector3, m: Material) -> void:
	var q := PlaneMesh.new()
	q.size = Vector2(2.0, 1.0)
	q.subdivide_width = 14 if detail > 0 else 6
	q.subdivide_depth = 12 if detail > 0 else 5
	var dir := Vector3(cos(a), 0, sin(a))
	var side := Vector3(-sin(a), 0, cos(a))
	var mesh := deformed(q, func(v):
		var t: float = v.z + 0.5
		var u: float = v.x
		var ang := 1.25 - t * 1.35
		var c: Vector3 = dir * (l * (0.12 * t + 0.62 * t * t)) + Vector3.UP * (l * sin(ang * t + 0.35 * t) * 0.8)
		var wd: float = l * (0.07 + 0.3 * smoothstep(0.0, 0.9, t)) * (1.0 + sin(t * 9.0 + a) * 0.06)
		# 매듭에서 퍼지는 주름. 끝단은 고르지 않다
		var fold: float = (sin(u * 7.0 + a * 3.0) * 0.11 + sin(u * 13.0 + a) * 0.045) * l * t
		var end: float = (sin(u * 5.0 + a * 2.0) * 0.05 + sin(u * 11.0) * 0.025) * l * smoothstep(0.7, 1.0, t)
		return c + side * (u * wd) + (dir * 0.75 + Vector3.UP * 0.5) * fold + dir * end)
	mi(g, mesh, m, o).set_meta("ghost", true)


static func _paper_ball(p: Dictionary) -> Dictionary:
	var g := node(null)
	var s := SphereMesh.new()
	s.radius = 0.036
	s.height = 0.072
	s.radial_segments = 18
	s.rings = 10
	var bm := deformed(s, func(v):
		var k := 0.68 + hash3(Vector3(snappedf(v.x, 0.012), snappedf(v.y, 0.012), snappedf(v.z, 0.012)) * 40.0) * 0.6
		return v * k + Vector3(0, 0.03, 0), true)
	mi(g, bm, pbr("paper", int(p.get("color", 0xeeeae0)), 0.95), Vector3.ZERO)
	return {"g": g}


static func _books() -> Dictionary:
	var g := node(null)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var y := 0.0
	for c in [0x2e4a7a, 0x7a2e2e, 0x3b6b4a, 0xc9a43a]:
		var h := 0.028 + rng.randf() * 0.02
		var w := 0.19 + rng.randf() * 0.04
		var d := 0.26 + rng.randf() * 0.03
		var b := node(g, Vector3((rng.randf() - 0.5) * 0.02, y + h / 2.0, (rng.randf() - 0.5) * 0.02))
		b.rotation.y = (rng.randf() - 0.5) * 0.3
		var cover := pbr("paper", c, 0.6)
		box(b, Vector3(w - 0.006, h * 0.84, d - 0.006), pbr("paper", 0xf2eee4, 1.0), Vector3(0.002, 0, 0))
		rbox(b, Vector3(w, 0.002, d), 0.0008, cover, Vector3(0, h / 2.0 - 0.001, 0))
		rbox(b, Vector3(w, 0.002, d), 0.0008, cover, Vector3(0, -h / 2.0 + 0.001, 0))
		rbox(b, Vector3(0.008, h, d), 0.003, cover, Vector3(-w / 2.0 + 0.003, 0, 0))
		box(b, Vector3(w * 0.7, 0.0004, 0.012), mat(shade(c, -0.5), 0.5), Vector3(0.0, h / 2.0 + 0.0002, d * 0.3)).set_meta("ghost", true)
		y += h
	return {"g": g}


static func _suit() -> Dictionary:
	var g := node(null)
	var navy := cloth_m(0x1f2638)
	var dk := cloth_m(0x161c2a)
	mi(g, _folded_body(0.42, 0.06, 0.55, 2.1), navy, Vector3.ZERO)
	# 깃 · 흰 셔츠 · 넥타이 · 단추 · 주머니
	box(g, Vector3(0.15, 0.01, 0.13), cloth_m(0xf2f2f2), Vector3(0, 0.062, -0.2))
	var knot := rbox(g, Vector3(0.03, 0.012, 0.024), 0.004, cloth_m(0x7a1d2a), Vector3(0, 0.071, -0.24))
	knot.rotation.y = 0.05
	box(g, Vector3(0.04, 0.008, 0.2), cloth_m(0x7a1d2a), Vector3(0, 0.069, -0.13))
	for sx in [-1.0, 1.0]:
		var lap := soft_box(g, Vector3(0.09, 0.014, 0.26), 0.005, dk, Vector3(float(sx) * 0.1, 0.068, -0.14), Vector3i(3, 1, 5))
		lap.rotation.y = -float(sx) * 0.28
		lap.set_meta("ghost", true)
	for i in 2:
		sph(g, 0.009, plastic(0x0e0e10, 0.4), Vector3(0.02, 0.07, 0.02 + i * 0.08), 10).scale = Vector3(1, 0.4, 1)
	box(g, Vector3(0.09, 0.0012, 0.03), dk, Vector3(-0.115, 0.0606, 0.08))
	# 세탁소 비닐과 옷걸이
	soft_box(g, Vector3(0.45, 0.085, 0.6), 0.03, mat(0xffffff, 0.12, 0.0, {"alpha": 0.08, "metallic_specular": 0.7}), Vector3(0, 0.043, 0), Vector3i(10, 3, 12))
	var wire := steel_fine(0x9a9a9a, 0.4)
	tube(g, [Vector3(-0.16, 0.082, -0.25), Vector3(0.0, 0.086, -0.3), Vector3(0.16, 0.082, -0.25)], 0.0018, wire, 4)
	tube(g, [Vector3(0, 0.086, -0.3), Vector3(0, 0.088, -0.34), Vector3(0.018, 0.088, -0.36), Vector3(0.03, 0.088, -0.34)], 0.0018, wire, 4)
	return {"g": g, "view": Vector3(70, 0, 0), "anchors": {"front": {"p": Vector3(0, 0.086, 0.1), "n": Vector3.UP, "r": 0.12}}}


# ───────────────────────────── 약 · 통
static func _pill_body(g: Node3D, texname: String, glass_c: int, cap: int, alpha: float) -> void:
	var r := 0.022
	var h := 0.075
	lathe(g, [Vector2(0.0, 0.0), Vector2(r - 0.003, 0.0), Vector2(r, 0.003), Vector2(r, h - 0.002), Vector2(r - 0.002, h), Vector2(0.0, h)], mat(glass_c, 0.15, 0.0, {"alpha": alpha, "metallic_specular": 0.7}), Vector3.ZERO, 22, 55.0)
	band(g, r + 0.0008, h * 0.64, tmat(texname, 0.65), h * 0.5)
	var cm := plastic(cap, 0.45)
	lathe(g, [Vector2(r + 0.0021, h), Vector2(r + 0.0021, h + 0.019), Vector2(r + 0.0008, h + 0.021), Vector2(0.0, h + 0.021)], cm, Vector3.ZERO, 26, 55.0)
	if detail > 0:
		for i in 30:
			var a := i * TAU / 30.0
			box(g, Vector3(0.0012, 0.016, 0.0013), cm, Vector3(sin(a) * (r + 0.0022), h + 0.0095, cos(a) * (r + 0.0022))).rotation.y = a


static func _pill(_p: Dictionary) -> Dictionary:
	var g := node(null)
	_pill_body(g, "pill_e1", 0xa8561c, 0xf4f4f4, 0.82)
	return {"g": g, "lie": 0.024, "view": Vector3.ZERO, "anchors": {
		"label": {"p": Vector3(0, 0.0375, 0.0235), "n": Vector3.BACK, "r": 0.015},
		"back": {"p": Vector3(0, 0.0375, -0.0235), "n": Vector3.FORWARD, "r": 0.015},
		"bottom": {"p": Vector3.ZERO, "n": Vector3.DOWN, "r": 0.016}}}


static func _pill_trio() -> Dictionary:
	var g := node(null)
	var caps := [0x2c6fd1, 0xd14b2c, 0x2ca86b]
	for i in range(3):
		var s := node(g, Vector3(-0.056 + i * 0.056, 0, 0))
		s.rotation.y = (i - 1) * 0.25
		_pill_body(s, "pill_t%d" % i, 0xf0f0f0, caps[i], 0.85)
	return {"g": g, "view": Vector3.ZERO, "anchors": {
		"label": {"p": Vector3(0, 0.0375, 0.0238), "n": Vector3.BACK, "r": 0.016},
		"back": {"p": Vector3(0, 0.0375, -0.0238), "n": Vector3.FORWARD, "r": 0.02}}}


static func _tub(p: Dictionary) -> Dictionary:
	var g := node(null)
	var r := 0.04
	var body := plastic(0xffffff, 0.34)
	lathe(g, [Vector2(0.0, 0.0), Vector2(r - 0.003, 0.0), Vector2(r, 0.004), Vector2(r, 0.086), Vector2(r - 0.005, 0.09), Vector2(0.0, 0.09)], body, Vector3.ZERO, 26, 55.0)
	var cm := plastic(int(p.get("cap", 0x7bc39a)), 0.4)
	lathe(g, [Vector2(0.042, 0.09), Vector2(0.042, 0.108), Vector2(0.04, 0.11), Vector2(0.0, 0.11)], cm, Vector3.ZERO, 28, 55.0)
	if detail > 0:
		for i in 36:
			var a := i * TAU / 36.0
			box(g, Vector3(0.0016, 0.015, 0.0012), cm, Vector3(sin(a) * 0.0425, 0.0985, cos(a) * 0.0425)).rotation.y = a
	band(g, 0.0405, 0.06, tmat(p.get("tex", "tub_slim"), 0.6), 0.045)
	return {"g": g, "lie": 0.042}


static func _shake(p: Dictionary) -> Dictionary:
	var g := node(null)
	var body := plastic(0xf6f4f0, 0.32)
	lathe(g, [Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.034, 0.005), Vector2(0.034, 0.158), Vector2(0.031, 0.16), Vector2(0.0, 0.16)], body, Vector3.ZERO, 26, 55.0)
	var cm := plastic(int(p.get("cap", 0xf08aa8)), 0.36)
	lathe(g, [Vector2(0.036, 0.16), Vector2(0.036, 0.186), Vector2(0.03, 0.19), Vector2(0.0, 0.19)], cm, Vector3.ZERO, 28, 55.0)
	# 여닫는 주둥이 뚜껑
	rbox(g, Vector3(0.024, 0.008, 0.03), 0.003, cm, Vector3(0, 0.194, 0.012))
	rod(g, Vector3(-0.009, 0.195, -0.006), Vector3(0.009, 0.195, -0.006), 0.0028, cm, 6).set_meta("ghost", true)
	band(g, 0.0345, 0.06, tmat("shake_label", 0.6), 0.08)
	return {"g": g, "lie": 0.035}


static func _yogurt() -> Dictionary:
	var g := node(null)
	var body := plastic(0xf2f0ea, 0.3)
	# 잘록한 요구르트병. 다 마셔서 속이 비었다
	lathe(g, [Vector2(0.0, 0.0), Vector2(0.016, 0.0), Vector2(0.0205, 0.004), Vector2(0.021, 0.018), Vector2(0.015, 0.042), Vector2(0.0145, 0.05), Vector2(0.0165, 0.06), Vector2(0.0158, 0.0628), Vector2(0.0142, 0.0628), Vector2(0.0132, 0.055), Vector2(0.0128, 0.03), Vector2(0.0, 0.028)], body, Vector3.ZERO, 24, 60.0)
	cyl(g, 0.0122, 0.0122, 0.0008, mat(0xe6cfa4, 0.25), Vector3(0, 0.0286, 0), 18).set_meta("ghost", true)
	var pk := mat(0xe86f8e, 0.5)
	var lb := CylinderMesh.new()
	lb.top_radius = 0.0165
	lb.bottom_radius = 0.0208
	lb.height = 0.026
	lb.cap_top = false
	lb.cap_bottom = false
	lb.radial_segments = 24
	mi(g, lb, pk, Vector3(0, 0.03, 0)).set_meta("ghost", true)
	# 뜯어 젖힌 은박 뚜껑: 한쪽만 붙은 채 말려 있다
	var lid := PlaneMesh.new()
	lid.size = Vector2(2.0, 2.0)
	lid.subdivide_width = 12
	lid.subdivide_depth = 12
	var curl := deformed(lid, func(v):
		# 네모 격자를 둥근 원판으로 옮긴다
		var q := Vector2(v.x * sqrt(1.0 - v.z * v.z * 0.5), v.z * sqrt(1.0 - v.x * v.x * 0.5)) * 0.0168
		var hinge := 0.009
		var d := hinge - q.x
		if d <= 0.0:
			return Vector3(q.x, 0.0, q.y)
		var R := 0.0105 + q.y * 0.08
		return Vector3(hinge - sin(d / R) * R, (1.0 - cos(d / R)) * R, q.y))
	mi(g, curl, mat(0xd94a6a, 0.3, 0.6, {"cull_off": true}), Vector3(0, 0.0634, 0)).set_meta("ghost", true)
	return {"g": g, "lie": 0.02}


static func _candle() -> Dictionary:
	var g := node(null)
	var foil := steel_fine(0xd0d0d0, 0.28)
	lathe(g, [Vector2(0.0, 0.0), Vector2(0.04, 0.0), Vector2(0.04, 0.0025), Vector2(0.021, 0.004), Vector2(0.0205, 0.018), Vector2(0.0, 0.018)], foil, Vector3.ZERO, 26, 60.0)
	# 타다 남은 몸통: 한쪽으로 녹아내려 높이가 고르지 않다
	var wax := mat(0xf1e8cf, 0.42, 0.0, {"metallic_specular": 0.6})
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0178
	cm.bottom_radius = 0.0195
	cm.height = 0.028
	cm.radial_segments = 28
	cm.rings = 6
	mi(g, deformed(cm, func(v):
		var a := atan2(v.x, v.z)
		var k := clampf((v.y + 0.014) / 0.028, 0.0, 1.0)
		var w := 1.0 + (sin(a * 3.0 + 0.6) * 0.035 + sin(a * 5.0 + 2.0) * 0.02) * k
		return Vector3(v.x * w, v.y - (0.5 + 0.5 * cos(a - 0.9)) * 0.008 * k * k, v.z * w)), wax, Vector3(0, 0.018, 0))
	# 심지 둘레에 굳은 웅덩이와 그을음
	var pool := sph(g, 0.0125, mat(0xe2d2a8, 0.2), Vector3(0.001, 0.0278, 0.001), 18)
	pool.scale = Vector3(1.0, 0.16, 1.0)
	var soot := sph(g, 0.004, mat(0x3a3128, 0.9), Vector3(0, 0.0292, 0), 10)
	soot.scale = Vector3(1.2, 0.2, 1.2)
	tube(g, [Vector3(0, 0.028, 0), Vector3(0.0008, 0.035, 0.0), Vector3(0.003, 0.0385, 0.0004)], 0.0009, mat(0x111111, 0.9), 4)
	# 옆으로 흘러내려 받침을 넘고, 상 위에 굳은 촛농
	var drips := [[0.9, 0.055, 1.0], [1.45, 0.047, 0.8], [0.35, 0.05, 0.9], [2.7, 0.036, 0.7], [-1.2, 0.049, 0.85], [-2.2, 0.034, 0.7]]
	for q in drips:
		var a: float = q[0]
		var far: float = q[1]
		var k: float = q[2]
		var dir := Vector3(sin(a), 0, cos(a))
		var top_y := 0.0295 - (0.5 + 0.5 * cos(a - 0.9)) * 0.008
		var over := far > 0.042
		tube(g, [dir * 0.0158 + Vector3(0, top_y, 0), dir * 0.0187 + Vector3(0, top_y - 0.004, 0), dir * 0.0204 + Vector3(0, 0.014, 0), dir * 0.0212 + Vector3(0, 0.0085, 0), dir * 0.0222 + Vector3(0, 0.0042, 0)], 0.002, wax, 8, true, 4, Vector3.ZERO, [0.0012 * k, 0.0021 * k, 0.0019 * k, 0.0024 * k, 0.0034 * k])
		# 받침 위를 흐른 줄기: 받침 턱(반지름 4cm)을 넘으면 상 위에 둥글게 고인다
		var pm := PlaneMesh.new()
		pm.size = Vector2(2.0, 1.0)
		pm.subdivide_width = 10
		pm.subdivide_depth = 26
		var sd := a * 5.0
		var r1 := far + 0.009 * k if over else far
		var run := deformed(pm, func(v):
			var t: float = v.z + 0.5
			var r: float = lerpf(0.0195, r1, t)
			var tip: float = sqrt(maxf(0.0, 1.0 - pow(maxf(0.0, (t - 0.72) / 0.28), 2.0)))
			var wd: float = (0.0046 + 0.0034 * smoothstep(0.45, 0.8, t) * (1.0 if over else 0.0) + sin(t * 8.0 + sd) * 0.0006) * k * tip
			var base: float = lerpf(0.0041, 0.0026, clampf((r - 0.021) / 0.019, 0.0, 1.0)) * (1.0 - smoothstep(0.039, 0.0425, r))
			var hump: float = 0.0019 * k * sqrt(maxf(0.0, 1.0 - v.x * v.x)) * (0.35 + 0.65 * tip)
			return dir * r + Vector3(cos(a), 0, -sin(a)) * (v.x * wd + sin(t * 5.0 + sd) * 0.0012 * t) + Vector3(0, base + hump + 0.0002, 0))
		mi(g, run, wax, Vector3.ZERO).set_meta("ghost", true)
	# 따로 떨어져 굳은 방울
	for q in [[0.055, 0.02, 0.0045], [0.028, 0.056, 0.0034], [-0.05, 0.028, 0.003]]:
		var dot := sph(g, float(q[2]), wax, Vector3(float(q[0]), 0.0004, float(q[1])), 12)
		dot.scale.y = 0.3
		dot.set_meta("ghost", true)
	return {"g": g}


static func _cotton() -> Dictionary:
	var g := node(null)
	var m := pbr("fleece", 0xffffff, 1.0)
	for i in range(6):
		var s := sph(g, 0.018, m, Vector3((i % 3 - 1) * 0.03, 0.006, (i / 3 - 0.5) * 0.03), 12)
		s.scale = Vector3(1.1, 0.35, 1)
	return {"g": g}


# ───────────────────────────── 음식 용기
static func _lunchbox() -> Dictionary:
	var g := node(null)
	var tray := plastic(0x161616, 0.4)
	rbox(g, Vector3(0.2, 0.012, 0.15), 0.005, tray, Vector3(0, 0.006, 0))
	for sz in [-1.0, 1.0]:
		rbox(g, Vector3(0.2, 0.026, 0.006), 0.002, tray, Vector3(0, 0.024, float(sz) * 0.072))
	for sx in [-1.0, 1.0]:
		rbox(g, Vector3(0.006, 0.026, 0.15), 0.002, tray, Vector3(float(sx) * 0.097, 0.024, 0))
	# 칸막이와 굳은 음식
	box(g, Vector3(0.004, 0.02, 0.14), tray, Vector3(-0.02, 0.022, 0))
	box(g, Vector3(0.076, 0.02, 0.004), tray, Vector3(0.056, 0.022, -0.012))
	var rice := pbr("fleece", 0xd4c9a8, 1.0)
	soft_box(g, Vector3(0.075, 0.018, 0.13), 0.008, rice, Vector3(-0.06, 0.018, 0), Vector3i(5, 2, 6))
	box(g, Vector3(0.07, 0.012, 0.052), mat(0x8a6a3a, 0.7), Vector3(0.058, 0.016, 0.03))
	for i in 5:
		sph(g, 0.009, mat(0x5e3a18, 0.5), Vector3(0.03 + i * 0.015, 0.023, -0.042 + ((i * 7) % 3 - 1) * 0.012), 8).scale = Vector3(1.2, 0.5, 1)
	# 투명 뚜껑
	var lid_m := glass(0xd8e4e8, 0.24, 0.08)
	rbox(g, Vector3(0.202, 0.006, 0.152), 0.005, lid_m, Vector3(0, 0.043, 0)).set_meta("ghost", true)
	return {"g": g}


static func _salad() -> Dictionary:
	var g := node(null)
	var bowl := glass(0xeaf2f0, 0.3, 0.08)
	lathe(g, [Vector2(0.0, 0.0), Vector2(0.066, 0.0), Vector2(0.08, 0.052), Vector2(0.082, 0.055), Vector2(0.0, 0.055)], bowl, Vector3.ZERO, 28, 55.0)
	# 잎: 오목하게 말리고 가장자리가 물결치는 얇은 잎 (양면)
	var leaf := pbr("leather", 0x7ab356, 0.8, 0.0, {"cull_off": true})
	var dark := pbr("leather", 0x4d8a36, 0.8, 0.0, {"cull_off": true})
	for i in range(18):
		var a := i * 2.4
		var r := 0.008 + i * 0.0034
		var q := QuadMesh.new()
		q.size = Vector2(0.05, 0.04)
		q.subdivide_width = 6
		q.subdivide_depth = 5
		var sd := i * 1.7
		var lf := deformed(q, func(v):
			var u: float = v.x / 0.025
			var w: float = v.y / 0.02
			var cup: float = (u * u + w * w * 0.6) * 0.008
			return Vector3(v.x * (1.0 - 0.25 * absf(w)), v.y, cup + sin(u * 7.0 + sd) * 0.0018 * absf(u)))
		var n := mi(g, lf, leaf if i % 2 == 0 else dark, Vector3(cos(a) * r, 0.022 + fmod(i * 0.37, 1.0) * 0.018, sin(a) * r))
		n.rotation = Vector3(-PI / 2.0 + (fmod(i * 0.7, 1.0) - 0.5) * 0.9, a, (fmod(i * 1.3, 1.0) - 0.5) * 0.6)
		n.set_meta("ghost", true)
	# 방울토마토 반쪽 · 채 썬 당근
	for v in [Vector3(0.03, 0.04, 0.02), Vector3(-0.024, 0.042, -0.018)]:
		var tm := sph(g, 0.012, mat(0xd8452e, 0.35), v, 12)
		tm.scale = Vector3(1, 0.75, 1)
		tm.set_meta("ghost", true)
		var cut := cyl(g, 0.0105, 0.0105, 0.001, mat(0xe86a50, 0.6), v + Vector3(0, 0.009, 0), 12)
		cut.set_meta("ghost", true)
	var carrot := mat(0xe8862a, 0.6)
	for i in 7:
		var a := i * 1.3
		var c := Vector3(cos(a) * 0.025, 0.045, sin(a) * 0.025)
		rod(g, c, c + Vector3(cos(a + 1.2) * 0.03, 0.003, sin(a + 1.2) * 0.03), 0.0016, carrot, 4).set_meta("ghost", true)
	return {"g": g}


static func _sidedish(p: Dictionary) -> Dictionary:
	var g := node(null)
	var tb := mat(0xf2f2ee, 0.12, 0.0, {"alpha": 0.42, "cull_off": true})
	var fish: bool = p.get("kind", "kimchi") == "anchovy"
	# 뚜껑을 열어 둔 통: 윗면이 뚫려 안이 들여다보인다
	mi(g, _open_tub(0.12, 0.045, 0.09, 0.012, 0.0022, 0.003), tb, Vector3.ZERO)
	var lv := 0.014 if fish else 0.023
	plate(g, 0.1064, 0.0764, lv - 0.004, 0.0095, mat(0x3a2413 if fish else 0x6e1c0e, 0.7), Vector3(0, 0.0032 + (lv - 0.004) / 2.0, 0))
	var pm := PlaneMesh.new()
	pm.size = Vector2(0.109, 0.079)
	pm.subdivide_width = 22
	pm.subdivide_depth = 16
	var top := deformed(pm, func(v):
		var e: float = maxf(absf(v.x) / 0.0545, absf(v.z) / 0.0395)
		# 네 귀는 통 모서리를 따라 둥글게
		var qc := Vector2(clampf(v.x, -0.0445, 0.0445), clampf(v.z, -0.0295, 0.0295))
		var qp := qc + (Vector2(v.x, v.z) - qc).limit_length(0.01)
		var b := (hash3(Vector3(snappedf(v.x, 0.009), 0.3, snappedf(v.z, 0.009))) - 0.3) * (0.0022 if fish else 0.0045)
		return Vector3(qp.x, lv + (b + sin(v.x * 90.0) * 0.0008) * (1.0 - pow(e, 6.0)) - 0.0035 * pow(e, 8.0), qp.y))
	mi(g, top, tmat("food_anchovy" if fish else "food_kimchi", 0.55 if fish else 0.34), Vector3.ZERO).set_meta("ghost", true)
	if fish:
		# 말라서 휘어 선 멸치 몇 마리
		var cols := [0x9a6a36, 0xb58448, 0x7c5228]
		for i in 13:
			var h := hash3(Vector3(i, 4.0, 1.0))
			var h2 := hash3(Vector3(i, 9.0, 2.0))
			var c := Vector3((h - 0.5) * 0.084, lv + 0.0028, (h2 - 0.5) * 0.056)
			var d := Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * 0.011
			tube(g, [c - d + Vector3(0, 0.0006, 0), c + Vector3(0, 0.0012, 0), c + d + Vector3(0, 0.0024 + h * 0.003, 0), c + d * 1.3 + Vector3(0, 0.004 + h * 0.003, 0)], 0.0015, mat(cols[i % 3], 0.6), 5, true, 3, Vector3.ZERO, [0.0007, 0.0018, 0.0011, 0.0016])
	else:
		# 배춧잎 자락 · 흰 줄기
		for i in 9:
			var h := hash3(Vector3(i, 2.0, 5.0))
			var h2 := hash3(Vector3(i, 7.0, 3.0))
			var leaf := rbox(g, Vector3(0.026, 0.0026, 0.013), 0.0012, mat([0xa8301a, 0xbb4322, 0x8f2413][i % 3], 0.35), Vector3((h - 0.5) * 0.078, lv + 0.0022, (h2 - 0.5) * 0.05))
			leaf.rotation = Vector3((h - 0.5) * 0.7, i * 1.3, (h2 - 0.5) * 0.6)
			leaf.set_meta("ghost", true)
			var rib := rbox(g, Vector3(0.015, 0.0028, 0.0052), 0.0012, mat(0xe2b98c, 0.4), leaf.position + Vector3(0, 0.0004, 0))
			rib.rotation = leaf.rotation
			rib.set_meta("ghost", true)
		# 곰팡이: 흰 솜털 테두리와 푸르스름한 가운데
		for q in [[-0.0218, -0.0111, 0.0155], [0.0142, 0.0079, 0.0185], [0.0349, -0.0205, 0.01], [-0.0392, 0.0221, 0.009], [0.041, 0.0215, 0.0075]]:
			var r: float = q[2]
			var wf := sph(g, r, pbr("fleece", 0xe4e6da, 1.0, 0.0, {}, 5.0), Vector3(float(q[0]), lv + 0.0012, float(q[1])), 20)
			wf.scale = Vector3(1.0, 0.3, 0.92)
			wf.rotation.y = r * 300.0
			wf.set_meta("ghost", true)
			var gf := sph(g, r * 0.74, pbr("fleece", 0x75896a, 1.0, 0.0, {}, 6.0), Vector3(float(q[0]) + 0.0008, lv + 0.0028, float(q[1])), 18)
			gf.scale = Vector3(1.0, 0.34, 0.95)
			gf.set_meta("ghost", true)
	var lid := node(g, Vector3(0.02, 0.0, 0.1))
	lid.rotation.y = 0.16
	var lm := plastic(int(p.get("lid", 0xc7372f)), 0.42)
	rbox(lid, Vector3(0.125, 0.006, 0.095), 0.004, lm, Vector3(0, 0.004, 0))
	plate(lid, 0.112, 0.082, 0.001, 0.01, plastic(shade(int(p.get("lid", 0xc7372f)), 0.12), 0.42), Vector3(0, 0.0074, 0)).set_meta("ghost", true)
	for sz in [-1.0, 1.0]:
		rbox(lid, Vector3(0.03, 0.003, 0.012), 0.001, lm, Vector3(0, 0.002, float(sz) * 0.052))
	return {"g": g}


## 윗면이 뚫린 둥근 네모 통 (두께가 있는 벽 · 바닥). lip이면 입구가 그만큼 바깥으로 넓어진다
static func _open_tub(w: float, h: float, d: float, rc: float, t: float, lip := 0.0) -> ArrayMesh:
	var cs := 5 if detail > 0 else 2
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 바깥 아래 → 바깥 위 → (테두리) → 안쪽 위 → 안쪽 아래. 셋째 값은 다음 고리까지의 면이 보는 쪽
	var loops := [[_outline(w - 0.008, d - 0.008, rc, 0.0, cs), 0.0, "out"]]
	if lip > 0.0:
		loops.append([_outline(w, d, rc, 0.0, cs), h - 0.003, "down"])
		loops.append([_outline(w, d, rc, -lip, cs), h - 0.003, "out"])
		loops.append([_outline(w, d, rc, -lip, cs), h, "up"])
	else:
		loops.append([_outline(w, d, rc, 0.0, cs), h, "up"])
	loops.append([_outline(w, d, rc, t, cs), h, "in"])
	loops.append([_outline(w - 0.008, d - 0.008, rc, t, cs), t, ""])
	var last := loops.size() - 1
	var cnt: int = loops[0][0].size()
	for j in last:
		st.set_smooth_group(j)
		for i in cnt:
			var i2 := (i + 1) % cnt
			var a: Vector2 = loops[j][0][i]
			var b: Vector2 = loops[j][0][i2]
			var c: Vector2 = loops[j + 1][0][i2]
			var e: Vector2 = loops[j + 1][0][i]
			var y0: float = loops[j][1]
			var y1: float = loops[j + 1][1]
			var mid := Vector3(a.x + b.x, 0, a.y + b.y).normalized()
			var out: Vector3 = {"out": mid, "in": -mid, "up": Vector3.UP, "down": Vector3.DOWN}[loops[j][2]]
			_quad(st, Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(c.x, y1, c.y), Vector3(e.x, y1, e.y), out)
	for k in [[0, 0.0, Vector3.DOWN], [last, t, Vector3.UP]]:
		st.set_smooth_group(8 + int(k[0]))
		for i in cnt:
			var a: Vector2 = loops[k[0]][0][i]
			var b: Vector2 = loops[k[0]][0][(i + 1) % cnt]
			_tri(st, Vector3(0, float(k[1]), 0), Vector3(a.x, float(k[1]), a.y), Vector3(b.x, float(k[1]), b.y), k[2])
	return _st_mesh(st)


static func _onigiri() -> Dictionary:
	var g := node(null)
	# 편의점 삼각김밥: 둥근 삼각형 밥, 아래쪽은 김 띠, 겉은 투명 비닐과 가운데 빨간 뜯는 줄 · 상표 띠
	var tri := _round_tri(0.092, 0.084, 0.014)
	mi(g, _puff_poly(tri, 0.026, 0.004), pbr("fleece", 0xf3f1ea, 0.95, 0.0, {}, 2.5), Vector3.ZERO)
	var band := _clip_z(tri, 0.018)
	var nori := []
	var bc := Vector2.ZERO
	for p in band:
		bc += p
	bc /= band.size()
	for p in band:
		nori.append(bc + (p - bc) * 1.03)
	mi(g, _puff_poly(nori, 0.0272, 0.0035), pbr("paper", 0x1d211c, 0.75), Vector3(0, -0.0006, 0))
	var film := []
	for p in tri:
		film.append(p * 1.035)
	mi(g, _puff_poly(film, 0.03, 0.005), mat(0xf4f2ec, 0.28, 0.0, {"alpha": 0.1, "metallic_specular": 0.45}), Vector3(0, -0.002, 0)).set_meta("ghost", true)
	box(g, Vector3(0.007, 0.0008, 0.086), mat(0xd23a28, 0.45), Vector3(0, 0.0332, 0.0)).set_meta("ghost", true)
	var lab := plate(g, 0.05, 0.022, 0.0006, 0.003, mat(0xf2c63a, 0.6), Vector3(0, 0.0322, 0.004))
	lab.set_meta("ghost", true)
	box(g, Vector3(0.036, 0.0007, 0.006), mat(0x9a2a1a, 0.6), Vector3(0, 0.0328, 0.004)).set_meta("ghost", true)
	return {"g": g}


static func _newspaper() -> Dictionary:
	var g := node(null)
	var t := tmat("newspaper", 0.95)
	var edge := pbr("paper", 0xd2cec2, 1.0)
	for i in range(4):
		var s := node(g, Vector3((i % 2) * 0.01, 0.003 + i * 0.006, (i % 3) * 0.008))
		box(s, Vector3(0.3, 0.006, 0.42), edge, Vector3.ZERO)
		var pl := PlaneMesh.new()
		pl.size = Vector2(0.3, 0.42)
		pl.subdivide_width = 8
		pl.subdivide_depth = 8
		mi(s, deformed(pl, func(v): return Vector3(v.x, 0.0042 + sin(v.x * 11.0 + i) * 0.0007, v.z)), t, Vector3.ZERO)
		s.rotation.y = (i - 2) * 0.05
	# 창틈에 끼우려고 길게 접은 띠 둘: 양 끝에 누렇게 뜬 테이프가 아직 붙어 있다
	var tape := mat(0xd9c48a, 0.35, 0.0, {"alpha": 0.82, "metallic_specular": 0.7})
	for q in [[Vector3(-0.03, 0.0262, 0.07), 0.32, 0.4], [Vector3(0.045, 0.0262, -0.1), -0.22, 0.37]]:
		var s := node(g, q[0])
		s.rotation.y = q[1]
		var L: float = q[2]
		for k in 3:
			box(s, Vector3(L - k * 0.006, 0.0022, 0.036 - k * 0.002), edge, Vector3(k * 0.002, 0.0014 + k * 0.0027, (k - 1) * 0.0012))
		var strip := PlaneMesh.new()
		strip.size = Vector2(L - 0.013, 0.031)
		mi(s, strip, _strip_print(), Vector3(0.004, 0.0082, 0.0012)).set_meta("ghost", true)
		for sx in [-1.0, 1.0]:
			var tp := box(s, Vector3(0.034, 0.0004, 0.052), tape, Vector3(float(sx) * (L / 2.0 - 0.012), 0.0088, 0.003))
			tp.rotation.y = 0.12 * float(sx)
			tp.set_meta("ghost", true)
	return {"g": g}


## 접은 신문 띠의 인쇄: 같은 신문 그림에서 가늘고 긴 부분만 쓴다
static func _strip_print() -> StandardMaterial3D:
	var m: StandardMaterial3D = tmat("newspaper", 0.96, {"uv1_scale": Vector3(0.96, 0.075, 1.0), "uv1_offset": Vector3(0.02, 0.36, 0.0)})
	return m


## 다 뜯어 쓴 봉지: 아래는 눌러 붙인 채, 위쪽(-Z)은 찢겨 벌어져 안쪽 은박이 보인다.
## p: seed 구김, jag 찢긴 톱니, lift 벌어진 높이, seal 아래 눌림, wrinkle 구김 세기
static func _torn_bag(w: float, d: float, texname: String, inner: int, p := {}) -> Dictionary:
	var g := node(null)
	var sd := float(p.get("seed", 1))
	var jag: float = p.get("jag", 0.011)
	var lift: float = p.get("lift", 0.013)
	var wr: float = p.get("wrinkle", 1.0)
	var rough: float = p.get("rough", 0.34)
	var hw := w / 2.0
	var hd := d / 2.0
	var tear := func(x: float, z: float, k: float) -> float:
		# 찢긴 자리일수록 들쭉날쭉
		var u := smoothstep(0.55, 1.0, -z / hd)
		var n := hash3(Vector3(snappedf(x, w / 11.0) * 31.0, sd, k)) * 0.65 + (0.5 + 0.5 * sin(x * 60.0 / w * 0.1 + sd + k)) * 0.35
		return u * n * jag
	var front := func(x: float, z: float) -> float:
		var u := x / hw
		var t := clampf((hd - z) / d, 0.0, 1.0)
		var open := lift * pow(t, 1.7) * maxf(0.0, 1.0 - pow(absf(u), 2.6))
		var crease := (sin(x * 95.0 + z * 38.0 + sd * 2.1) * 0.5 + sin(z * 120.0 - x * 33.0 + sd) * 0.35 + (hash3(Vector3(snappedf(x, 0.018), sd, snappedf(z, 0.018))) - 0.5) * 1.1) * 0.0021 * wr
		var edge := 1.0 - pow(maxf(absf(u), absf(z) / hd), 8.0)
		return 0.0016 + open + maxf(-0.0008, crease * edge + 0.0012 * edge * wr)
	var mk := func(top: bool, off: float) -> ArrayMesh:
		var pl := PlaneMesh.new()
		pl.size = Vector2(w, d)
		pl.subdivide_width = 18 if detail > 0 else 8
		pl.subdivide_depth = 22 if detail > 0 else 10
		return deformed(pl, func(v):
			var zz: float = v.z + tear.call(v.x, v.z, 1.0 if top else 5.0)
			return Vector3(v.x, (front.call(v.x, v.z) + off) if top else 0.0006 + off, zz))
	mi(g, mk.call(true, 0.0), tmat(texname, rough, {"metallic_specular": 0.75 if rough < 0.6 else 0.4}), Vector3.ZERO)
	var silver := mat(inner, 0.4 if rough < 0.6 else 0.9, 0.35 if rough < 0.6 else 0.0, {"cull_off": true})
	mi(g, mk.call(true, -0.0005), silver, Vector3.ZERO).set_meta("ghost", true)
	mi(g, mk.call(false, 0.0), silver, Vector3.ZERO).set_meta("ghost", true)
	if p.get("seal", true):
		var crimp := mat(shade(inner, 0.1), 0.34, 0.1)
		box(g, Vector3(w, 0.001, 0.009), crimp, Vector3(0, 0.0026, hd - 0.0045)).set_meta("ghost", true)
		if detail > 0:
			var n := int(w / 0.006)
			for i in n:
				box(g, Vector3(0.0016, 0.0008, 0.008), mat(shade(inner, 0.28), 0.36, 0.1), Vector3(-hw + (i + 0.5) * w / n, 0.0032, hd - 0.0045)).set_meta("ghost", true)
	return {"g": g}


## 라면 봉지: 뜯긴 입구. soup이면 반만 쓰고 접어 둔 스프 봉지가 걸쳐 있다
static func _ramen(p: Dictionary) -> Dictionary:
	var res := _torn_bag(0.14, 0.18, p.get("tex", "ramen_a"), 0xd2d0c8, {"seed": p.get("seed", 1), "lift": 0.017, "jag": 0.013})
	if p.get("soup", false):
		var g: Node3D = res.g
		var s := node(g, Vector3(0.022, 0.0, -0.112))
		s.rotation.y = 0.5
		# 아래 절반은 가루가 남아 도톰하고, 위는 뜯어서 한 번 접었다
		var sp := PlaneMesh.new()
		sp.size = Vector2(0.05, 0.058)
		sp.subdivide_width = 14
		sp.subdivide_depth = 16
		mi(s, deformed(sp, func(v):
			var u: float = 1.0 - pow(absf(v.x) / 0.0225, 4.0)
			var k: float = maxf(0.0, u) * smoothstep(-0.018, 0.006, v.z) * (1.0 - smoothstep(0.018, 0.0265, v.z))
			return Vector3(v.x, 0.0036 + k * (0.0036 + sin(v.x * 210.0 + v.z * 120.0) * 0.0006), v.z)), tmat("ramen_soup", 0.36, {"metallic_specular": 0.7}), Vector3.ZERO)
		box(s, Vector3(0.05, 0.0012, 0.058), mat(0xd9d6ce, 0.4, 0.2), Vector3(0, 0.0029, 0))
		var fold := box(s, Vector3(0.05, 0.0009, 0.013), mat(0xcfccc4, 0.4, 0.2), Vector3(0, 0.0048, -0.0232))
		fold.rotation.x = 0.12
		fold.set_meta("ghost", true)
		# 흘린 가루
		var pw := mat(0x9a3a16, 0.95)
		for i in 16:
			var a := hash3(Vector3(i, 1, 6)) * TAU
			var r := 0.006 + hash3(Vector3(i, 5, 2)) * 0.02
			var c := cyl(s, 0.0012 + (i % 3) * 0.0007, 0.0016 + (i % 3) * 0.0007, 0.0007, pw, Vector3(cos(a) * r + 0.004, 0.0005, sin(a) * r * 0.6 - 0.045), 7)
			c.set_meta("ghost", true)
	return res


## 다 쓴 핫팩: 속가루가 덩어리져 굳은 부직포 주머니
static func _hotpack(p: Dictionary) -> Dictionary:
	var g := node(null)
	var sd := float(p.get("seed", 1))
	var w := 0.1
	var d := 0.13
	var pm := PlaneMesh.new()
	pm.size = Vector2(w, d)
	pm.subdivide_width = 20
	pm.subdivide_depth = 24
	var lump := func(x: float, z: float) -> float:
		var u := absf(x) / (w / 2.0 - 0.007)
		var v := absf(z) / (d / 2.0 - 0.007)
		if u >= 1.0 or v >= 1.0:
			return 0.0
		var rim := pow(1.0 - pow(u, 4.0), 0.5) * pow(1.0 - pow(v, 4.0), 0.5)
		var n := 0.55 + 0.45 * sin(x * 88.0 + sd * 2.3 + sin(z * 60.0 + sd)) * sin(z * 74.0 + sd * 1.7)
		return rim * (0.0045 + 0.0075 * maxf(0.0, n))
	var tint := {"albedo_color": Color(0.8, 0.77, 0.72)}
	mi(g, deformed(pm, func(v): return Vector3(v.x, 0.0012 + lump.call(v.x, v.z), v.z)), tmat("hotpack", 0.95, tint), Vector3.ZERO)
	box(g, Vector3(w, 0.001, d), pbr("fabric", 0xc9c4b8, 1.0), Vector3(0, 0.0006, 0)).set_meta("ghost", true)
	return {"g": g}


# ───────────────────────────── 휴대폰 · 시계
static func _phone(p: Dictionary) -> Dictionary:
	var g := node(null)
	var k: String = p.get("tex", "e1")
	var w := 0.072
	var d := 0.152
	var t := 0.009
	var cs := plastic(int(p.get("case", 0x22252b)), 0.36)
	plate(g, w, d, t, 0.0075, cs, Vector3(0, t / 2.0, 0), 0.001)
	var sm := tmat("phone_%s_%s" % [k, "dead" if p.get("dead", false) else "screen"], 0.2, {"emit_tex": true, "emission_energy_multiplier": 0.25})
	plane_up(g, w * 0.96, d * 0.97, sm, Vector3(0, t + 0.0004, 0))
	plane_down(g, w * 0.99, d * 0.99, tmat("phone_%s_back" % k, 0.4), Vector3(0, -0.0004, 0))
	# 측면 버튼 · 스피커 · 충전 단자 · 전면 카메라
	var side := steel_fine(0x7a7f85, 0.26)
	for z in [-0.038, -0.02]:
		rbox(g, Vector3(0.0014, 0.0038, 0.015), 0.0006, side, Vector3(-w / 2.0 - 0.0004, t * 0.55, float(z)))
	rbox(g, Vector3(0.0014, 0.0038, 0.022), 0.0006, side, Vector3(w / 2.0 + 0.0004, t * 0.55, -0.028))
	box(g, Vector3(0.008, 0.0028, 0.0011), mat(0x0c0c0e, 0.7), Vector3(0, t * 0.45, d / 2.0 + 0.0002))
	for sx in [-1.0, 1.0]:
		for i in 4:
			cylz(g, 0.0006, 0.0011, mat(0x0c0c0e, 0.7), Vector3(float(sx) * (0.012 + i * 0.003), t * 0.45, d / 2.0 + 0.0002), 6)
	box(g, Vector3(0.014, 0.0003, 0.0014), mat(0x0a0a0c, 0.5), Vector3(0, t + 0.0007, -d * 0.47))
	cyl(g, 0.0014, 0.0014, 0.0003, mat(0x050507, 0.15), Vector3(0.012, t + 0.0007, -d * 0.47), 10)
	# 뒤 카메라 뭉치와 렌즈
	var bump := node(g, Vector3(-0.015, 0.0, -0.05))
	plate(bump, 0.03, 0.036, 0.002, 0.007, plastic(shade(int(p.get("case", 0x22252b)), 0.25), 0.3), Vector3(0, -0.0008, 0))
	var lens := mat(0x050507, 0.08, 0.5)
	for v in [Vector3(-0.007, -0.002, -0.009), Vector3(-0.007, -0.002, 0.009), Vector3(0.008, -0.002, 0.0)]:
		cyl(bump, 0.0052, 0.0052, 0.0008, chrome(0x6a6a70, 0.25), v, 16)
		cyl(bump, 0.0036, 0.0036, 0.0006, lens, v - Vector3(0, 0.0005, 0), 14)
	cyl(bump, 0.0022, 0.0022, 0.0004, mat(0xf6f0d0, 0.3), Vector3(0.008, -0.002, -0.011), 10)
	var res := {"g": g, "view": Vector3(90, 0, 0), "screen_mat": sm, "lit_tex": "phone_%s_screen" % k, "anchors": {
		"screen": {"p": Vector3(0, t, 0), "n": Vector3.UP, "r": 0.03},
		"back": {"p": Vector3.ZERO, "n": Vector3.DOWN, "r": 0.03}}}
	if p.get("smudge", false):
		uv_decal(res, w * 0.94, d * 0.94, "phone_%s_uv" % k, Vector3(0, t + 0.0009, 0), false)
	return res


## 폴더폰 (펼친 모습): 아래는 숫자 건반 · 통화/종료 · 십자 버튼, 위는 화면 · 스피커. 단축번호 1번에 "아들" 스티커
static func _flip() -> Dictionary:
	var g := node(null)
	var body := steel_fine(0x8d9096, 0.3)
	var inner := plastic(0x2c2e32, 0.4)
	var t := 0.0105
	var w := 0.05
	# 아래 몸체
	plate(g, w, 0.096, t, 0.008, body, Vector3(0, t / 2.0, 0.052), 0.0012)
	plate(g, w - 0.003, 0.09, 0.0006, 0.006, inner, Vector3(0, t + 0.0002, 0.052)).set_meta("ghost", true)
	var key_m := plastic(0xc4c7cc, 0.34)
	var lbl := ink(0x18181c)
	var top := t + 0.0005
	# 메뉴 줄: 소프트키 둘 · 십자 · 통화 · 종료
	var sy := top + 0.0009
	for i in 2:
		rbox(g, Vector3(0.011, 0.0018, 0.006), 0.0008, key_m, Vector3(-0.0165 + i * 0.033, sy, 0.0145))
	rbox(g, Vector3(0.012, 0.0018, 0.006), 0.0008, plastic(0x2a9b4a, 0.36), Vector3(-0.0165, sy, 0.0225))
	rbox(g, Vector3(0.012, 0.0018, 0.006), 0.0008, plastic(0xc7372f, 0.36), Vector3(0.0165, sy, 0.0225))
	cyl(g, 0.0088, 0.0088, 0.0016, key_m, Vector3(0, sy, 0.0185), 20).set_meta("ghost", true)
	cyl(g, 0.0034, 0.0034, 0.002, plastic(0x6e7278, 0.3), Vector3(0, sy + 0.0002, 0.0185), 12).set_meta("ghost", true)
	for k in 4:
		var a2 := k * TAU / 4.0
		text(g, ["▲", "▶", "▼", "◀"][k], 0.0042, lbl, Vector3(sin(a2) * 0.0061, sy + 0.0009, 0.0185 - cos(a2) * 0.0061), "up")
	# 숫자 3 x 4
	var keys := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "*", "0", "#"]
	for i in keys.size():
		var kx := -0.0145 + (i % 3) * 0.0145
		var kz := 0.034 + int(i / 3) * 0.0138
		rbox(g, Vector3(0.0125, 0.0018, 0.0108), 0.001, key_m, Vector3(kx, sy, kz))
		text(g, keys[i], 0.0072, lbl, Vector3(kx, sy + 0.00095, kz - 0.0005), "up")
	box(g, Vector3(0.0118, 0.0004, 0.0048), mat(0xf0d24a, 0.85), Vector3(-0.0145, sy + 0.0011, 0.0376)).set_meta("ghost", true)
	text(g, "아들", 0.0046, ink(0x2a2a2a), Vector3(-0.0145, sy + 0.00135, 0.0376), "up")
	cyl(g, 0.0009, 0.0009, 0.0008, mat(0x0c0c0e, 0.7), Vector3(0, top + 0.0002, 0.0955), 8).set_meta("ghost", true)
	# 옆 버튼 · 바닥 단자
	for z in [0.03, 0.046]:
		rbox(g, Vector3(0.0012, 0.0036, 0.012), 0.0005, mat(0x565a60, 0.35), Vector3(-0.0255, 0.0052, float(z)))
	box(g, Vector3(0.016, 0.0034, 0.0009), mat(0x0c0c0e, 0.6), Vector3(0, 0.005, 0.1004))
	# 경첩
	var hg := cyl(g, 0.0052, 0.0052, 0.05, steel_fine(0x6e7276, 0.28), Vector3(0, t, 0.002), 14)
	hg.rotation.z = PI / 2.0
	for sx in [-1.0, 1.0]:
		var c := cyl(g, 0.0058, 0.0058, 0.003, chrome(0xb0b4b8, 0.24), Vector3(float(sx) * 0.0265, t, 0.002), 14)
		c.rotation.z = PI / 2.0
	# 위 몸체: 살짝 들려 있다. 화면 · 스피커 · 안테나
	var tilt := 0.3
	var up := node(g, Vector3(0, t, 0.0))
	up.rotation.x = tilt
	var ut := 0.0085
	plate(up, w, 0.09, ut, 0.008, body, Vector3(0, ut / 2.0 - 0.002, -0.048), 0.0012)
	plate(up, w - 0.003, 0.084, 0.0006, 0.006, inner, Vector3(0, ut - 0.0018, -0.048)).set_meta("ghost", true)
	plane_up(up, 0.04, 0.0286, tmat("flip_disp", 0.2, {"emit_tex": true, "emission_energy_multiplier": 0.5}), Vector3(0, ut - 0.0014, -0.05))
	box(up, Vector3(0.012, 0.0006, 0.0014), mat(0x0c0c0e, 0.7), Vector3(0, ut - 0.0015, -0.083)).set_meta("ghost", true)
	text(up, "ROOMI", 0.0048, ink(0x9a9ca0), Vector3(0, ut - 0.0014, -0.0265), "up")
	var ant := cyl(up, 0.003, 0.0034, 0.012, plastic(0x2a2a2e, 0.45), Vector3(0.019, 0.0025, -0.098), 10)
	ant.rotation.x = PI / 2.0
	var ca := cos(tilt)
	var sa := sin(tilt)
	var p := Vector3(0, ut - 0.0014, -0.05)
	var c_scr := Vector3(0, t + p.y * ca - p.z * sa, p.y * sa + p.z * ca)
	return {"g": g, "view": Vector3(90, 0, 0), "anchors": {"front": {"p": c_scr, "n": Vector3(0, ca, sa), "r": 0.022}}}


## 스마트워치: 둥근 사각 몸통 · 크라운 · 옆 버튼 · 줄 구멍 · 버클
static func _swatch() -> Dictionary:
	var g := node(null)
	var band_m := pbr("leather", 0xf1b9c6, 0.65, 0.0, {}, 2.5)
	var body := plastic(0x1c1c1e, 0.24)
	for sz in [-1.0, 1.0]:
		plate(g, 0.022, 0.075, 0.0034, 0.004, band_m, Vector3(0, 0.002, float(sz) * 0.058))
	for i in 7:
		cyl(g, 0.0012, 0.0012, 0.0006, mat(0x7a5a60, 0.6), Vector3(0, 0.0038, 0.046 + i * 0.008), 8).set_meta("ghost", true)
	var buck := steel_fine(0xbfbfbf, 0.25)
	ring(g, 0.0095, 0.0011, buck, Vector3(0, 0.003, -0.098), 18, 5).rotation = Vector3.ZERO
	rod(g, Vector3(0, 0.003, -0.098), Vector3(0, 0.003, -0.087), 0.0008, buck, 4).set_meta("ghost", true)
	plate(g, 0.038, 0.045, 0.011, 0.0095, body, Vector3(0, 0.0055, 0), 0.0012)
	plane_up(g, 0.032, 0.038, tmat("swatch_screen", 0.12, {"emit_tex": true, "emission_energy_multiplier": 0.4}), Vector3(0, 0.0112, 0))
	var cr := lathe(g, [Vector2(0.0, 0.0), Vector2(0.0035, 0.0), Vector2(0.0038, 0.0012), Vector2(0.0038, 0.0034), Vector2(0.003, 0.004), Vector2(0.0, 0.004)], steel_fine(0xa8acb0, 0.24), Vector3(0.019, 0.0055, -0.007), 16)
	cr.rotation.z = -PI / 2.0
	rbox(g, Vector3(0.0015, 0.0034, 0.011), 0.0006, plastic(0x34343a, 0.36), Vector3(0.0194, 0.0055, 0.008))
	return {"g": g, "view": Vector3(90, 0, 0), "anchors": {
		"face": {"p": Vector3(0, 0.0113, 0), "n": Vector3.UP, "r": 0.018},
		"back": {"p": Vector3.ZERO, "n": Vector3.DOWN, "r": 0.018}}}


## 손목시계: 러그 · 크라운 · 가죽끈과 바늘 버클
static func _wwatch() -> Dictionary:
	var g := node(null)
	var strap := pbr("leather", 0x4a2e1c, 0.55, 0.0, {}, 2.5)
	var cs := steel_fine(0xc0c0c0, 0.22)
	for sz in [-1.0, 1.0]:
		var st := plate(g, 0.018, 0.08, 0.0026, 0.003, strap, Vector3(0, 0.0014, float(sz) * 0.06))
		st.set_meta("ghost", true)
	for i in 6:
		cyl(g, 0.001, 0.001, 0.0004, mat(0x201008, 0.6), Vector3(0, 0.0028, 0.048 + i * 0.007), 6).set_meta("ghost", true)
	for i in 2:
		box(g, Vector3(0.019, 0.003, 0.004), strap, Vector3(0, 0.003, 0.026 + i * 0.008))
	ring(g, 0.0088, 0.0011, cs, Vector3(0, 0.002, -0.0985), 18, 5).rotation = Vector3.ZERO
	rod(g, Vector3(0, 0.003, -0.1), Vector3(0, 0.0032, -0.09), 0.0009, cs, 4).set_meta("ghost", true)
	lathe(g, [Vector2(0.0, 0.0), Vector2(0.017, 0.0), Vector2(0.0192, 0.0025), Vector2(0.0192, 0.0062), Vector2(0.0176, 0.0092), Vector2(0.0, 0.0092)], cs, Vector3.ZERO, 34, 55.0)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var lug := box(g, Vector3(0.003, 0.0035, 0.01), cs, Vector3(float(sx) * 0.0095, 0.0042, float(sz) * 0.0205))
			lug.rotation.x = float(sz) * 0.14
	var crn := lathe(g, [Vector2(0.0, 0.0), Vector2(0.0028, 0.0), Vector2(0.0034, 0.0008), Vector2(0.0034, 0.0032), Vector2(0.0, 0.0036)], cs, Vector3(0.019, 0.0048, 0), 12)
	crn.rotation.z = -PI / 2.0
	plane_up(g, 0.034, 0.034, tmat("wwatch_face", 0.14, {"alpha_tex": true}), Vector3(0, 0.0092, 0))
	lathe(g, [Vector2(0.0, 0.0097), Vector2(0.015, 0.0097), Vector2(0.0171, 0.0093)], glass(0xeaf0f4, 0.12, 0.04), Vector3.ZERO, 26, 80.0).set_meta("ghost", true)
	return {"g": g, "view": Vector3(90, 0, 0), "anchors": {
		"face": {"p": Vector3(0, 0.0093, 0), "n": Vector3.UP, "r": 0.017},
		"back": {"p": Vector3.ZERO, "n": Vector3.DOWN, "r": 0.017}}}


# ───────────────────────────── 액자 · 달력 · 나전함
static func _frame(p: Dictionary) -> Dictionary:
	var g := node(null)
	var W := 0.18
	var H := 0.23
	var T := 0.022
	var fm := wood(int(p.get("fcolor", 0x6b4a2e)), 0.42)
	var fa := wood(int(p.get("fcolor", 0x6b4a2e)), 0.42, true)
	rbox(g, Vector3(W, 0.02, T), 0.0035, fa, Vector3(0, 0.01, 0))
	rbox(g, Vector3(W, 0.02, T), 0.0035, fa, Vector3(0, H - 0.01, 0))
	rbox(g, Vector3(0.02, H, T), 0.0035, fm, Vector3(-W / 2.0 + 0.01, H / 2.0, 0))
	rbox(g, Vector3(0.02, H, T), 0.0035, fm, Vector3(W / 2.0 - 0.01, H / 2.0, 0))
	# 사진은 액자와 같은 세로 방향으로 구워 둔다 (가로 사진을 눕혀 끼우면 옆으로 누워 보인다)
	quad(g, W - 0.04, H - 0.04, tmat(p.photo, 0.3), Vector3(0, H / 2.0, 0.002))
	quad(g, W - 0.04, H - 0.04, _glass_sheen(), Vector3(0, H / 2.0, 0.0028))
	box(g, Vector3(W - 0.02, H - 0.02, 0.006), mat(0x3a3028, 0.85), Vector3(0, H / 2.0, -T / 2.0 + 0.003))
	var bq := quad(g, W - 0.025, H - 0.025, tmat(p.back, 0.9), Vector3(0, H / 2.0, -T / 2.0 - 0.0002))
	bq.rotation.y = PI
	var cover := mat(0x9b8461, 0.85)
	var leg := rbox(g, Vector3(0.03, 0.14, 0.004), 0.001, cover, Vector3(0, 0.07, -T / 2.0 - 0.03))
	leg.rotation.x = -0.35
	# 뒤판 고정쇠 넷
	var clip := chrome(0x9a9a9a, 0.3)
	for v in [Vector3(-0.055, H / 2.0, 0), Vector3(0.055, H / 2.0, 0), Vector3(0, H - 0.03, 0), Vector3(0, 0.03, 0)]:
		box(g, Vector3(0.006 if absf(v.x) > 0.01 else 0.012, 0.012 if absf(v.x) > 0.01 else 0.006, 0.0014), clip, v + Vector3(0, 0, -T / 2.0 - 0.0014)).set_meta("ghost", true)
	return {"g": g, "view": Vector3.ZERO, "anchors": {
		"front": {"p": Vector3(0, H / 2.0, 0.004), "n": Vector3.BACK, "r": 0.05},
		"back": {"p": Vector3(0, H * 0.6, -T / 2.0 - 0.001), "n": Vector3.FORWARD, "r": 0.05}}}


static func _glass_sheen() -> StandardMaterial3D:
	return Furn._glass_sheen()


static func _calendar(texname: String) -> Dictionary:
	var g := node(null)
	var W := 0.3
	var H := 0.44
	var T := 0.004
	box(g, Vector3(W, H, T), pbr("paper", 0xeeeeee, 0.85), Vector3(0, H / 2.0, 0))
	quad(g, W, H, tmat(texname, 0.82), Vector3(0, H / 2.0, T / 2.0 + 0.0004))
	# 쌓인 장 · 스프링 철 · 벽걸이 고리
	box(g, Vector3(W - 0.002, 0.012, 0.002), pbr("paper", 0xf4f2ea, 0.9), Vector3(0, H - 0.01, T / 2.0 + 0.001))
	var wire := chrome(0x9a9a9c, 0.3)
	for i in 34:
		if i == 16 or i == 17:
			continue
		var x := -W / 2.0 + 0.012 + i * ((W - 0.024) / 33.0)
		var rr := ring(g, 0.0042, 0.0007, wire, Vector3(x, H - 0.002, 0.0), 12, 4)
		rr.rotation = Vector3(PI / 2.0, PI / 2.0, 0.0)
		rr.set_meta("ghost", true)
	tube(g, [Vector3(-0.018, H, 0), Vector3(-0.012, H + 0.012, 0), Vector3(0, H + 0.022, 0), Vector3(0.012, H + 0.012, 0), Vector3(0.018, H, 0)], 0.0012, wire, 4)
	return {"g": g, "view": Vector3.ZERO, "anchors": {"front": {"p": Vector3(0, H * 0.45, T / 2.0 + 0.001), "n": Vector3.BACK, "r": 0.08}}}


## 나전함: 옻칠 몸통 · 뚜껑 · 놋쇠 경첩과 4자리 다이얼
static func _jbox() -> Dictionary:
	var g := node(null)
	var W := 0.22
	var H := 0.09
	var D := 0.15
	var outer := tmat("najeon_box", 0.4, {"metallic_specular": 0.45})
	var inner := cloth_m(0x6e1420)
	var lac := mat(0x150e0c, 0.34, 0.05)
	var bm := brass(0xc9a14a, 0.28)
	rbox(g, Vector3(W, H * 0.7, D), 0.003, lac, Vector3(0, H * 0.35, 0))
	quad(g, W - 0.008, H * 0.7 - 0.008, outer, Vector3(0, H * 0.35, D / 2.0 + 0.0004))
	plane_up(g, W - 0.01, D - 0.01, inner, Vector3(0, H * 0.7 + 0.0004, 0))
	box(g, Vector3(W - 0.012, 0.004, D - 0.012), mat(0x3a0a12, 0.9), Vector3(0, H * 0.7 - 0.001, 0))
	for sx in [-1.0, 1.0]:
		var c := cyl(g, 0.004, 0.004, 0.024, bm, Vector3(float(sx) * 0.055, H * 0.7, -D / 2.0 - 0.001), 10)
		c.rotation.z = PI / 2.0
		box(g, Vector3(0.028, 0.012, 0.0016), bm, Vector3(float(sx) * 0.055, H * 0.62, -D / 2.0 - 0.0008))
	var lid := pivot(g, "lid", Vector3(0, H * 0.7, -D / 2.0))
	rbox(lid, Vector3(W, H * 0.3, D), 0.004, lac, Vector3(0, H * 0.15, D / 2.0))
	plane_up(lid, W - 0.008, D - 0.008, outer, Vector3(0, H * 0.3 + 0.0004, D / 2.0))
	plane_down(lid, W - 0.01, D - 0.01, inner, Vector3(0, -0.0004, D / 2.0))
	box(g, Vector3(0.09, 0.03, 0.006), mat(0x2a1a10, 0.5), Vector3(0, H * 0.38, D / 2.0 + 0.003))
	# 다이얼: 바퀴 넷, 숫자, 돌리는 홈
	var lbl := ink(0x2a1a10)
	for i in range(4):
		var cx := -0.027 + i * 0.018
		var c := cyl(g, 0.0095, 0.0095, 0.013, bm, Vector3(cx, H * 0.38, D / 2.0 + 0.0065), 18)
		c.rotation.z = PI / 2.0
		if detail > 0:
			for k in 16:
				var a := k * TAU / 16.0
				var d := Vector3(0, sin(a), cos(a))
				var gv := box(g, Vector3(0.012, 0.0006, 0.0012), mat(0x7a6030, 0.45, 0.7), Vector3(cx, H * 0.38, D / 2.0 + 0.0065) + d * 0.0096)
				gv.rotation.x = -a
		text(g, str((i * 3 + 1) % 10), 0.0105, lbl, Vector3(cx, H * 0.38, D / 2.0 + 0.0167))
	var res := {"g": g, "view": Vector3(12, 0, 0), "lid": lid, "anchors": {
		"dial": {"p": Vector3(0, H * 0.38, D / 2.0 + 0.016), "n": Vector3.BACK, "r": 0.03},
		"bottom": {"p": Vector3.ZERO, "n": Vector3.DOWN, "r": 0.055}}}
	plane_down(g, W * 0.9, D * 0.9, tmat("jbox_rub", 0.95, {"alpha_tex": true}), Vector3(0, -0.0005, 0))
	uv_decal(res, W * 0.9, D * 0.9, "jbox_uv", Vector3(0, -0.0009, 0), true)
	return res


static func _diary() -> Dictionary:
	var res := _bound(0.15, 0.21, 0.022, "diary_cover", "diary_back", 0xf8f3ea)
	var g: Node3D = res.g
	# 고무줄 밴드와 책갈피 끈
	box(g, Vector3(0.008, 0.0232, 0.2098), mat(0x7a2a3a, 0.9), Vector3(0.05, 0.011, 0)).set_meta("ghost", true)
	tube(g, [Vector3(-0.02, 0.0, 0.105), Vector3(-0.022, -0.001, 0.13), Vector3(-0.017, -0.001, 0.15)], 0.0012, mat(0x9b3a4a, 0.9), 4)
	uv_decal(res, 0.14, 0.2, "diary_uv", Vector3(0, -0.0009, 0), true)
	return res


static func _thermo() -> Dictionary:
	var g := node(null)
	var W := 0.06
	var H := 0.22
	var T := 0.012
	rbox(g, Vector3(W + 0.005, H + 0.005, T), 0.004, wood(0xc9a878, 0.5), Vector3(0, H / 2.0, 0))
	quad(g, W, H, tmat("thermo", 0.72), Vector3(0, H / 2.0, T / 2.0 + 0.0004))
	# 눈금 그림(thermo.png)과 같은 식으로 높이를 잰다: 실내 2도, 최저 바늘 영하 1도
	var ty := func(t: float) -> float: return (100.0 + (t + 20.0) / 70.0 * 544.0) / 704.0 * H
	var cx := (0.42 - 0.5) * W
	var zf := T / 2.0 + 0.0026
	var bulb_y := 0.021
	var top_y: float = ty.call(50.0) + 0.004
	var gl := mat(0xf4f8fa, 0.06, 0.0, {"alpha": 0.3, "metallic_specular": 0.8})
	cyl(g, 0.0026, 0.0026, top_y - bulb_y, gl, Vector3(cx, (top_y + bulb_y) / 2.0, zf), 12).set_meta("ghost", true)
	sph(g, 0.0026, gl, Vector3(cx, top_y, zf), 10).set_meta("ghost", true)
	var red := mat(0xd0201f, 0.3)
	var now: float = ty.call(2.0)
	cyl(g, 0.0014, 0.0014, now - bulb_y, red, Vector3(cx, (now + bulb_y) / 2.0, zf), 10).set_meta("ghost", true)
	sph(g, 0.005, red, Vector3(cx, bulb_y, zf), 14).set_meta("ghost", true)
	# 최저 바늘: 관에 끼운 파란 표시가 내려간 자리에 남아 있다
	var blue := mat(0x2a59c4, 0.35)
	var lo: float = ty.call(-1.0)
	box(g, Vector3(0.0105, 0.0013, 0.0016), blue, Vector3(cx - 0.0045, lo, zf + 0.0018)).set_meta("ghost", true)
	rbox(g, Vector3(0.007, 0.0034, 0.0016), 0.0006, blue, Vector3(cx, lo, zf + 0.0022)).set_meta("ghost", true)
	# 관을 잡아 주는 놋쇠 띠 둘과 못
	var bm := brass(0xb89a56, 0.3)
	for t in [-14.0, 46.0]:
		box(g, Vector3(0.011, 0.0022, 0.0012), bm, Vector3(cx, ty.call(t), zf + 0.0024)).set_meta("ghost", true)
	cylz(g, 0.0035, 0.002, bm, Vector3(0, H - 0.008, T / 2.0 + 0.0008), 10)
	return {"g": g, "view": Vector3.ZERO, "anchors": {"face": {"p": Vector3(0, H * 0.5, T / 2.0 + 0.001), "n": Vector3.BACK, "r": 0.028}}}


# ───────────────────────────── 천 · 안경 · 카메라
static func _scarf() -> Dictionary:
	var g := node(null)
	var wave := func(x: float, z: float) -> Vector2:
		return Vector2(sin(z * 9.0) * 0.006, sin(z * 18.0) * 0.0045 + sin(x * 30.0 + z * 7.0) * 0.0012)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.15, 0.011, 0.48)
	bm.subdivide_width = 10
	bm.subdivide_depth = 40
	mi(g, deformed(bm, func(v):
		var q: Vector2 = wave.call(v.x, v.z)
		return Vector3(v.x + q.x, v.y + q.y, v.z)), knit_m(0x9c2a2e), Vector3(0, 0.0098, 0))
	# 무늬와 수놓은 이름: 천과 같은 굴곡으로 덮어야 묻히지 않는다
	var pm := PlaneMesh.new()
	pm.size = Vector2(0.15, 0.48)
	pm.subdivide_width = 10
	pm.subdivide_depth = 40
	mi(g, deformed(pm, func(v):
		var q: Vector2 = wave.call(v.x, v.z)
		return Vector3(v.x + q.x, 0.0161 + q.y, v.z)), tmat("scarf", 1.0), Vector3.ZERO).set_meta("ghost", true)
	var yarn := knit_m(0x9c2a2e)
	var yarn_hi := mat(0xb03a3c, 0.95)
	sph(g, 0.04, yarn, Vector3(0.12, 0.04, -0.18), 18)
	for i in 8:
		var a := i * 0.8
		var r := ring(g, 0.04, 0.0025, yarn, Vector3(0.12, 0.04, -0.18), 24, 5)
		r.rotation = Vector3(a, a * 0.6, a * 1.3)
		r.set_meta("ghost", true)
	# 뜨다 멈춘 끝 (z = -0.24): 바늘 하나가 코에 꿰어 있고, 나머지 절반은 코가 빠져 풀려 있다
	var wood_n := wood(0xc89a62, 0.42)
	var ez := -0.24
	var e0: Vector2 = wave.call(0.0, ez)
	var ny := 0.0125 + e0.y
	var nz := ez - 0.0052
	rod(g, Vector3(-0.185, ny + 0.002, nz), Vector3(0.1, ny, nz), 0.0024, wood_n, 8)
	var tip := cyl(g, 0.0024, 0.0004, 0.012, wood_n, Vector3(0.106, ny, nz), 8)
	tip.rotation.z = PI / 2.0
	sph(g, 0.0056, wood_n, Vector3(-0.188, ny + 0.002, nz), 10).set_meta("ghost", true)
	for i in 11:
		# 꿰인 코: 마지막 줄이라 크기가 고르지 않다
		var h := hash3(Vector3(i, 3.0, 8.0))
		var x := -0.068 + i * 0.0068 + e0.x
		var lp := ring(g, 0.0043 + h * 0.0022, 0.0013, yarn_hi, Vector3(x, ny - 0.0008 - h * 0.0012, nz + 0.0004), 14, 5)
		lp.rotation = Vector3(0.0, (h - 0.5) * 0.5, PI / 2.0 + (h - 0.5) * 0.35)
		lp.set_meta("ghost", true)
	for i in 10:
		# 빠진 코: 벌어진 고리가 바깥으로 풀려 나왔다
		var h := hash3(Vector3(i, 6.0, 2.0))
		var x := 0.0105 + i * 0.0068 + e0.x
		var L := 0.009 + h * 0.013
		var yb := 0.0125 + e0.y
		tube(g, [Vector3(x - 0.0024, yb, ez + 0.004), Vector3(x - 0.0036, yb - 0.001, ez - L * 0.6), Vector3(x + (h - 0.5) * 0.006, yb - 0.0046, ez - L), Vector3(x + 0.0036, yb - 0.001, ez - L * 0.55), Vector3(x + 0.0024, yb, ez + 0.004)], 0.0013, yarn_hi, 5, true, 4)
	# 다른 바늘은 첫 코에 꽂힌 채 천 위에 비스듬히 걸쳐 있다
	rod(g, Vector3(-0.07, ny + 0.001, nz - 0.02), Vector3(0.058, 0.0245, -0.02), 0.0024, wood_n, 8)
	sph(g, 0.0056, wood_n, Vector3(0.0594, 0.0247, -0.0176), 10).set_meta("ghost", true)
	# 실은 바늘에서 털실 뭉치로 이어진다
	tube(g, [Vector3(-0.07, ny, nz), Vector3(-0.05, 0.004, nz - 0.03), Vector3(0.04, 0.003, nz - 0.036), Vector3(0.1, 0.004, -0.236), Vector3(0.12, 0.012, -0.2)], 0.0016, yarn, 5)
	return {"g": g, "view": Vector3(90, 0, 0), "anchors": {
		"end": {"p": Vector3(0, 0.018, 0.185), "n": Vector3.UP, "r": 0.045},
		"needle": {"p": Vector3(0, 0.02, -0.225), "n": Vector3.UP, "r": 0.05}}}


static func _glasses() -> Dictionary:
	var g := node(null)
	var m := mat(0x7a5a2a, 0.32, 0.6)
	var lens := glass(0xdfe8ee, 0.2, 0.05)
	var y := 0.024
	for sx in [-1.0, 1.0]:
		var k := float(sx)
		ring(g, 0.0222, 0.0015, m, Vector3(k * 0.027, y, 0), 36, 6)
		cylz(g, 0.0212, 0.0008, lens, Vector3(k * 0.027, y, 0), 28)
		# 경첩 · 다리 · 귀걸이 곡선. 부러졌던 오른쪽 다리는 감은 자리에서 살짝 꺾여 있다
		box(g, Vector3(0.006, 0.0036, 0.004), m, Vector3(k * 0.051, y + 0.004, -0.002))
		var b := 0.0028 if k > 0.0 else 0.0
		tube(g, [Vector3(k * 0.052, y + 0.004, -0.004), Vector3(k * 0.0545, y + 0.004 - b * 0.3, -0.03), Vector3(k * (0.054 + b * 0.7), y + 0.004 - b * 0.7, -0.06), Vector3(k * (0.054 + b), y + 0.003 - b, -0.11), Vector3(k * (0.052 + b), y - 0.012 - b, -0.135)], 0.0013, m, 5)
		tube(g, [Vector3(k * (0.054 + b * 0.9), y + 0.0034 - b * 0.9, -0.1), Vector3(k * (0.054 + b), y + 0.003 - b, -0.11), Vector3(k * (0.052 + b), y - 0.012 - b, -0.135)], 0.0021, mat(0x4a3018, 0.4), 6)
		# 코받침
		var nose := sph(g, 0.0034, mat(0xe8e4dc, 0.3, 0.0, {"alpha": 0.7}), Vector3(k * 0.0085, y - 0.008, 0.002), 8)
		nose.scale = Vector3(0.5, 1.2, 1.0)
		nose.set_meta("ghost", true)
	tube(g, [Vector3(-0.0065, y + 0.008, 0), Vector3(0, y + 0.012, 0.0008), Vector3(0.0065, y + 0.008, 0)], 0.0012, m, 5)
	_temple_tape(g, y)
	return {"g": g, "view": Vector3(13, -27, 0)}


## 부러진 다리를 감은 반창고: 경첩부터 다리 쪽으로 겹겹이 감고, 끝은 들떠 때가 탔다
static func _temple_tape(g: Node3D, y: float) -> void:
	var tp := pbr("fabric", 0xe9e0c8, 0.95, 0.0, {}, 6.0)
	var old := pbr("fabric", 0xcdbd98, 0.95, 0.0, {}, 6.0)
	# 경첩 모서리를 덮은 부분
	var cap := rbox(g, Vector3(0.0098, 0.0086, 0.0092), 0.0026, tp, Vector3(0.0512, y + 0.0039, -0.0022))
	cap.rotation = Vector3(0.0, 0.12, 0.08)
	cap.set_meta("ghost", true)
	# 다리를 따라 조금씩 겹쳐 감은 바퀴들
	var a := Vector3(0.0522, y + 0.004, -0.006)
	var b := Vector3(0.0545, y + 0.0032, -0.035)
	var n := 6
	for i in n:
		var h := hash3(Vector3(i, 2.0, 4.0))
		var t0 := float(i) / n
		var p0 := a.lerp(b, t0)
		var p1 := a.lerp(b, minf(1.0, t0 + 0.27))
		var r := 0.0042 - t0 * 0.0009 + (h - 0.5) * 0.0007
		var wrap := tube(g, [p0, p0.lerp(p1, 0.5) + Vector3(0, (h - 0.5) * 0.0006, 0), p1], r, old if i % 3 == 2 else tp, 10, true, 3, Vector3.ZERO, [r * 0.93, r * 1.04, r * 0.95])
		wrap.set_meta("ghost", true)
	# 들뜬 테이프 끝
	var flap := PlaneMesh.new()
	flap.size = Vector2(0.015, 0.0085)
	flap.subdivide_width = 8
	var fl := mi(g, deformed(flap, func(v): return Vector3(v.x, pow((v.x + 0.0075) / 0.015, 2.0) * 0.0065, v.z + sin(v.x * 700.0) * 0.0002)), pbr("fabric", 0xddd0b0, 0.95, 0.0, {"cull_off": true}, 6.0), Vector3(0.0585, y + 0.0056, -0.028))
	fl.rotation = Vector3(0.1, 0.25, -0.5)
	fl.set_meta("ghost", true)


## 소형 디지털카메라: 렌즈 단 · 플래시 · 셔터 · 전원 · 모드 다이얼 · 뒷면 화면과 십자 · 줄 고리
static func _camera() -> Dictionary:
	var g := node(null)
	var body := pbr("brushed", 0xbfc3c7, 0.3, 0.6, {}, 7.0)
	rbox(g, Vector3(0.1, 0.06, 0.028), 0.007, body, Vector3(0, 0.03, 0))
	var grip := leather(0x2a2a2c, 0.65)
	box(g, Vector3(0.012, 0.05, 0.002), grip, Vector3(-0.04, 0.03, 0.0145))
	# 렌즈: 단이 있는 경통 · 유리
	var lz := 0.014
	var lens_n := node(g, Vector3(0.015, 0.03, lz))
	lens_n.rotation.x = PI / 2.0
	var bar := pbr("brushed", 0x1e1e20, 0.3, 0.5, {}, 7.0)
	lathe(lens_n, [Vector2(0.0, 0.0), Vector2(0.024, 0.0), Vector2(0.024, 0.006), Vector2(0.021, 0.008), Vector2(0.02, 0.016), Vector2(0.017, 0.018), Vector2(0.0, 0.018)], bar, Vector3.ZERO, 30, 55.0)
	if detail > 0:
		for k in 36:
			var a := k * TAU / 36.0
			box(lens_n, Vector3(0.0009, 0.0052, 0.0009), mat(0x3e3e42, 0.4, 0.5), Vector3(sin(a) * 0.0242, 0.0032, cos(a) * 0.0242)).rotation.y = a
	ring(g, 0.0206, 0.0006, chrome(0xc4c8cc, 0.22), Vector3(0.015, 0.03, lz + 0.0092), 34, 4)
	var gl := cyl(g, 0.0125, 0.0125, 0.0014, mat(0x1a2a4a, 0.05, 0.5), Vector3(0.015, 0.03, lz + 0.0185), 24)
	gl.rotation.x = PI / 2.0
	ring(g, 0.0135, 0.0009, chrome(0xb0b4b8, 0.2), Vector3(0.015, 0.03, lz + 0.0186), 26, 4)
	text(g, "ROOMI", 0.0058, ink(0x303034), Vector3(-0.026, 0.05, 0.0145))
	# 플래시 · AF 보조등
	box(g, Vector3(0.014, 0.008, 0.0012), mat(0xf4f2e4, 0.2), Vector3(-0.032, 0.05, 0.0143)).position.x = 0.04
	sph(g, 0.0022, mat(0xc0301a, 0.3), Vector3(0.034, 0.043, 0.0142), 8)
	# 위: 셔터 · 줌 레버 · 전원 · 모드 다이얼
	var top := 0.06
	var sh := lathe(g, [Vector2(0.0, 0.0), Vector2(0.0075, 0.0), Vector2(0.0075, 0.002), Vector2(0.0062, 0.0035), Vector2(0.0, 0.0035)], chrome(0xc8ccd0, 0.22), Vector3(0.035, top, 0), 18)
	sh.set_meta("ghost", true)
	ring(g, 0.0088, 0.0011, bar, Vector3(0.035, top + 0.001, 0), 20, 4).rotation = Vector3.ZERO
	rbox(g, Vector3(0.008, 0.002, 0.003), 0.0006, plastic(0x2c2c30, 0.4), Vector3(0.0, top + 0.001, 0.003))
	lathe(g, [Vector2(0.0, 0.0), Vector2(0.01, 0.0), Vector2(0.0102, 0.004), Vector2(0.0092, 0.0055), Vector2(0.0, 0.0055)], bar, Vector3(-0.022, top, 0.0), 24)
	if detail > 0:
		for k in 24:
			var a := k * TAU / 24.0
			box(g, Vector3(0.001, 0.0034, 0.0006), mat(0x444448, 0.35, 0.5), Vector3(-0.022 + sin(a) * 0.01, top + 0.0024, cos(a) * 0.01)).rotation.y = a
	text(g, "M", 0.0065, ink(0xeaeaea), Vector3(-0.022, top + 0.0058, 0), "up")
	# 뒤: 화면 · 십자 버튼 · 메뉴 버튼들 (앞이 +Z이므로 뒤는 -Z)
	var bk := node(g, Vector3(0, 0.0, -0.0145))
	bk.rotation.y = PI
	box(bk, Vector3(0.06, 0.04, 0.0016), mat(0x111111, 0.15), Vector3(0.008, 0.032, 0.0008))
	var btn := plastic(0x2a2a2e, 0.4)
	cylz(bk, 0.0095, 0.0014, btn, Vector3(-0.035, 0.026, 0.0008), 22)
	for i in 4:
		var a := i * TAU / 4.0
		rbox(bk, Vector3(0.0048, 0.0048, 0.0012), 0.0008, plastic(0x46464c, 0.35), Vector3(-0.035 + cos(a) * 0.0064, 0.026 + sin(a) * 0.0064, 0.0016))
	cylz(bk, 0.0026, 0.0014, plastic(0x56565c, 0.35), Vector3(-0.035, 0.026, 0.0019), 12)
	for i in 3:
		rbox(bk, Vector3(0.008, 0.005, 0.001), 0.0008, btn, Vector3(-0.0356 + i * 0.012 - 0.0, 0.05, 0.0008))
	text(bk, "메뉴", 0.0036, ink(0xd0d0d0), Vector3(-0.0236, 0.05, 0.0014))
	var eyelet := steel_fine(0x8e9296, 0.3)
	ring(g, 0.0028, 0.0007, eyelet, Vector3(-0.05, 0.05, 0), 10, 4)
	return {"g": g, "view": Vector3.ZERO, "anchors": {"back": {"p": Vector3(-0.008, 0.032, -0.0165), "n": Vector3.FORWARD, "r": 0.025}}}


## 곰 인형: 부드러운 털, 박음선, 코 · 입 자수, 귀 안쪽, 발바닥, 낡아 덧댄 천
static func _teddy() -> Dictionary:
	var g := node(null)
	var m := pbr("fleece", 0xa87a52, 1.0)
	var inner := pbr("fleece", 0xd8b48e, 1.0)
	var dk := mat(0x1a1410, 0.35)
	var seam := mat(0x7a5635, 1.0)
	var b := sph(g, 0.07, m, Vector3(0, 0.07, 0), 22)
	b.scale = Vector3(1, 1.08, 0.9)
	sph(g, 0.052, m, Vector3(0, 0.17, 0), 22)
	for sx in [-1.0, 1.0]:
		var ear := sph(g, 0.022, m, Vector3(float(sx) * 0.038, 0.21, 0), 14)
		ear.scale = Vector3(1, 1, 0.65)
		var e2 := sph(g, 0.014, inner, Vector3(float(sx) * 0.038, 0.208, 0.009), 12)
		e2.scale = Vector3(1, 1, 0.5)
		e2.set_meta("ghost", true)
		sph(g, 0.006, dk, Vector3(float(sx) * 0.018, 0.182, 0.045), 12).set_meta("ghost", true)
		sph(g, 0.0018, mat(0xffffff, 0.2), Vector3(float(sx) * 0.018 + 0.002, 0.1845, 0.05), 6).set_meta("ghost", true)
	sph(g, 0.024, inner, Vector3(0, 0.16, 0.042), 16)
	var nose := sph(g, 0.0085, dk, Vector3(0, 0.168, 0.064), 12)
	nose.scale = Vector3(1.2, 0.8, 0.7)
	rod(g, Vector3(0, 0.161, 0.066), Vector3(0, 0.15, 0.064), 0.0012, dk, 4).set_meta("ghost", true)
	for sx in [-1.0, 1.0]:
		tube(g, [Vector3(0, 0.15, 0.064), Vector3(float(sx) * 0.007, 0.146, 0.063), Vector3(float(sx) * 0.014, 0.148, 0.061)], 0.0011, dk, 4)
	for v in [Vector3(-0.07, 0.09, 0.02), Vector3(0.07, 0.09, 0.02)]:
		var arm := sph(g, 0.026, m, v, 14)
		arm.scale = Vector3(0.9, 1.3, 0.9)
	for sx in [-1.0, 1.0]:
		var ft := sph(g, 0.03, m, Vector3(float(sx) * 0.04, 0.02, 0.05), 14)
		ft.scale = Vector3(1, 0.8, 1.15)
		var pad := sph(g, 0.018, inner, Vector3(float(sx) * 0.04, 0.02, 0.082), 12)
		pad.scale = Vector3(1, 1, 0.4)
		pad.set_meta("ghost", true)
	# 배 가운데 박음선, 덧댄 천 조각
	for i in 8:
		rod(g, Vector3(0, 0.02 + i * 0.012, 0.0628), Vector3(0, 0.026 + i * 0.012, 0.0628), 0.0009, seam, 3).set_meta("ghost", true)
	var ptch := soft_box(g, Vector3(0.03, 0.03, 0.004), 0.002, cloth_m(0x8a6f8a), Vector3(-0.022, 0.085, 0.061), Vector3i(2, 2, 1))
	ptch.rotation = Vector3(-0.1, -0.25, 0.1)
	ptch.set_meta("ghost", true)
	for k in 12:
		var a := k * TAU / 12.0
		var c := Vector3(cos(a) * 0.017, sin(a) * 0.017, 0) + Vector3(-0.022, 0.085, 0.0642)
		box(g, Vector3(0.002, 0.0006, 0.001), seam, c).rotation.z = a
	return {"g": g, "view": Vector3.ZERO}


## 화장품 함: 경첩 뚜껑선 · 잠금쇠 · 위 손잡이 · 비밀 바닥 (이름 fb)
static func _mkbox() -> Dictionary:
	var g := node(null)
	var W := 0.24
	var H := 0.13
	var D := 0.15
	var pink := painted(0xf2b8c8, 0.3)
	var dk := painted(0xd897aa, 0.36)
	var gold := brass(0xd8c08c, 0.26)
	rbox(g, Vector3(W, H, D), 0.012, pink, Vector3(0, H / 2.0 + 0.02, 0))
	rbox(g, Vector3(W, 0.02, D), 0.008, dk, Vector3(0, 0.01, 0))
	box(g, Vector3(W + 0.0006, 0.0014, D + 0.0006), mat(0xb97a8e, 0.6), Vector3(0, H * 0.72, 0)).set_meta("ghost", true)
	var drawer := pivot(g, "fb")
	box(drawer, Vector3(W * 0.9, 0.016, D * 0.92), mat(0xe8a5b8, 0.5), Vector3(0, 0.01, 0))
	var lt := plane_up(drawer, 0.1, 0.07, tmat("mkbox_letter", 0.9), Vector3(0, 0.0185, 0))
	lt.name = "fbLetter"
	lt.visible = false
	tube(g, [Vector3(-0.05, H + 0.02, 0), Vector3(-0.048, H + 0.052, 0), Vector3(0, H + 0.064, 0), Vector3(0.048, H + 0.052, 0), Vector3(0.05, H + 0.02, 0)], 0.0065, dk, 8, true, 6).set_meta("ghost", false)
	for sx in [-1.0, 1.0]:
		cyl(g, 0.011, 0.012, 0.004, gold, Vector3(float(sx) * 0.05, H + 0.022, 0), 12)
		box(g, Vector3(0.022, 0.016, 0.003), gold, Vector3(float(sx) * 0.07, H * 0.72, -D / 2.0 - 0.0016))
	box(g, Vector3(0.03, 0.02, 0.006), gold, Vector3(0, H * 0.8, D / 2.0 + 0.003))
	rbox(g, Vector3(0.016, 0.03, 0.005), 0.002, gold, Vector3(0, H * 0.64, D / 2.0 + 0.003))
	cylz(g, 0.0035, 0.002, mat(0x201810, 0.4), Vector3(0, H * 0.8, D / 2.0 + 0.0061), 10)
	return {"g": g, "view": Vector3(12, 0, 0), "drawer": drawer, "anchors": {
		"top": {"p": Vector3(0, H + 0.021, 0.03), "n": Vector3.UP, "r": 0.05},
		"bottom": {"p": Vector3.ZERO, "n": Vector3.DOWN, "r": 0.06},
		"front": {"p": Vector3(0, H * 0.6, D / 2.0 + 0.001), "n": Vector3.BACK, "r": 0.04}}}


## 노트북: 키 하나하나 · 터치패드 · 경첩 · 베젤과 카메라 · 측면 단자
static func _laptop() -> Dictionary:
	var g := node(null)
	var shell := pbr("brushed", 0x3a3c42, 0.3, 0.55, {}, 7.0)
	var deck := pbr("brushed", 0x2e3036, 0.34, 0.45, {}, 7.0)
	plate(g, 0.32, 0.22, 0.018, 0.009, shell, Vector3(0, 0.009, 0), 0.0015)
	box(g, Vector3(0.302, 0.0008, 0.128), mat(0x0c0d0f, 0.6), Vector3(0, 0.0184, -0.038))
	Furn.keyboard(g, Vector3(0, 0.0178, -0.038), 0.29, 0.116, plastic(0x18191c, 0.38), ink(0xd8d8dc, false), deck, true)
	# 터치패드와 팜레스트, 전원 버튼
	plate(g, 0.1, 0.062, 0.0008, 0.004, plastic(0x26282e, 0.26), Vector3(0, 0.0184, 0.067)).set_meta("ghost", true)
	box(g, Vector3(0.1, 0.0003, 0.0009), mat(0x0d0d10, 0.5), Vector3(0, 0.0192, 0.087)).set_meta("ghost", true)
	cyl(g, 0.0042, 0.0042, 0.0012, plastic(0x18191c, 0.4), Vector3(0.14, 0.0186, -0.09), 12)
	sph(g, 0.0013, mat(0x224422, 0.3, 0.0, {"emit": 0x3aaa55}), Vector3(0.127, 0.0186, -0.09), 6)
	# 옆면 단자
	for sx in [-1.0, 1.0]:
		for i in 2:
			box(g, Vector3(0.0012, 0.0056, 0.0135), mat(0x0a0a0c, 0.6), Vector3(float(sx) * 0.1597, 0.0095, -0.05 + i * 0.024))
	cylz(g, 0.0028, 0.0014, mat(0x0a0a0c, 0.6), Vector3(0.1597, 0.0095, 0.022), 10).rotation = Vector3(0, 0, PI / 2.0)
	# 받침 고무발 · 경첩
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			cyl(g, 0.006, 0.0065, 0.0012, rubber(), Vector3(float(sx) * 0.135, 0.0003, float(sz) * 0.09), 10).set_meta("ghost", true)
		var hg := cyl(g, 0.0052, 0.0052, 0.05, shell, Vector3(float(sx) * 0.08, 0.018, -0.11), 12)
		hg.rotation.z = PI / 2.0
	var lid := node(g, Vector3(0, 0.018, -0.11))
	lid.rotation.x = deg_to_rad(-105)
	plate(lid, 0.32, 0.22, 0.01, 0.009, shell, Vector3(0, 0.005, 0.11), 0.0012)
	box(lid, Vector3(0.312, 0.0008, 0.212), mat(0x08080a, 0.34), Vector3(0, -0.0004, 0.11))
	plane_down(lid, 0.3, 0.2, tmat("laptop_lock", 0.16, {"emit_tex": true, "emission_energy_multiplier": 0.35}), Vector3(0, -0.0009, 0.11))
	cyl(lid, 0.0018, 0.0018, 0.0006, mat(0x03040a, 0.08), Vector3(0, -0.0009, 0.206), 10)
	text(lid, "ROOMI", 0.012, ink(0xa0a2a8), Vector3(0, 0.0106, 0.11), "up").rotation.y = PI
	var n := Vector3(0, 0.2588, 0.9659)
	var c := Vector3(0, 0.124, -0.138)
	return {"g": g, "view": Vector3.ZERO, "anchors": {
		"screen": {"p": c, "n": n, "r": 0.08},
		"back": {"p": c - n * 0.011, "n": -n, "r": 0.08}}}


## 선물 상자: 포장지 접힌 선 · 리본과 고리 매듭 · 꼬리표 / 안에 든 액자
static func _giftbox() -> Dictionary:
	var g := node(null)
	var W := 0.32
	var H := 0.1
	var D := 0.24
	var wrap := node(g)
	var wm: StandardMaterial3D = tmat("gift_wrap", 0.55).duplicate()
	wm.uv1_triplanar = true
	wm.uv1_scale = Vector3(3, 3, 3)
	rbox(wrap, Vector3(W, H, D), 0.003, wm, Vector3(0, H / 2.0, 0))
	var rib := pbr("fabric", 0xb8323a, 0.5, 0.0, {}, 2.0)
	box(wrap, Vector3(0.03, H + 0.004, D + 0.004), rib, Vector3(0, H / 2.0, 0))
	box(wrap, Vector3(W + 0.004, H + 0.004, 0.03), rib, Vector3(0, H / 2.0, 0))
	for a in [0.5, 2.3, 3.7, 5.4]:
		var d := Vector3(cos(float(a)), 0.28, sin(float(a))).normalized()
		var ln := soft_box(wrap, Vector3(0.075, 0.018, 0.03), 0.008, rib, Vector3(0, H + 0.012, 0) + d * 0.038, Vector3i(6, 2, 3))
		ln.basis = Basis.looking_at(Vector3(-d.z, 0, d.x), Vector3.UP)
		ln.set_meta("ghost", true)
	sph(wrap, 0.016, rib, Vector3(0, H + 0.014, 0), 12).scale = Vector3(1.1, 0.75, 1.0)
	var tag := plane_up(wrap, 0.1, 0.055, tmat("gift_tag", 0.9), Vector3(0.09, H + 0.002, 0.06))
	tag.rotation.y = 0.3
	var inner := node(g)
	rbox(inner, Vector3(W, 0.02, D), 0.004, wood(0x6b4a2e, 0.42), Vector3(0, 0.01, 0))
	plane_up(inner, W - 0.03, D - 0.03, tmat("portrait_family", 0.35), Vector3(0, 0.0205, 0))
	inner.visible = false
	return {"g": g, "view": Vector3(35, 0, 0), "unwrap": {"hide": wrap, "show": inner}, "anchors": {
		"top": {"p": Vector3(0, H, 0), "n": Vector3.UP, "r": 0.07},
		"front": {"p": Vector3(0, H / 2.0, D / 2.0 + 0.001), "n": Vector3.BACK, "r": 0.04}}}


## 한 번도 입지 않은 원피스: 둥근 흰 깃, 진주 단추, 벨트와 버클, 치마 주름, 또렷한 접힌 자국, 끈 달린 가격표
static func _dress() -> Dictionary:
	var g := node(null)
	var W := 0.34
	var T := 0.03
	var D := 0.46
	var SD := 4.3
	var o := {"crease": [0.0026, 0.0024], "hz": 0.72, "wr": 0.0006, "pleats": [0.088, 7.0, 0.0042],
		"neck": [-0.236, 0.05, 0.046, 0.0035], "sub": Vector2i(64, 52) if detail > 0 else Vector2i(34, 30)}
	var H := func(x, z): return _fold_top(x, z, W, T, D, SD, o)
	var navy := cloth_m(0x2b3a5a)
	mi(g, _folded_body(W, T, D, SD, o), navy, Vector3.ZERO)
	# 둥근 깃 두 쪽: 목둘레(타원)를 따라 앞 가운데에서 어깨까지, 앞 끝은 둥글게
	var white := cloth_m(0xf3f0e8)
	var ni := 18 if detail > 0 else 9
	for sx in [-1.0, 1.0]:
		var P := []
		for i in ni:
			var th: float = lerpf(0.02, 1.45, float(i) / (ni - 1))
			var wd: float = 0.036 * sqrt(sin(clampf(th / 0.5, 0.0, 1.0) * PI / 2.0)) + 0.003
			var row := []
			for j in 5:
				var f: float = j / 4.0
				row.append(Vector2(float(sx) * (0.052 + wd * f) * sin(th), -0.236 + (0.048 + wd * f * 0.92) * cos(th)))
			P.append(row)
		_patch(g, P, func(_fi, fj): return 0.0007 + 0.0022 * (1.0 - pow(absf(fj * 2.0 - 1.0), 3.0)), H, 0.0006, white)
	# 안쪽 목 라벨
	ghost(_stick(g, _pm(0.024, 0.011, 4, 2), cloth_m(0xece6da), Vector2(0, -0.222), 0.0, 0.0008, H))
	if detail > 0:
		ghost(_stick(g, _bm(Vector3(0.014, 0.0003, 0.0016), 4, 1), mat(0x6a5a4a, 0.9), Vector2(0, -0.2215), 0.0, 0.0009, H))
	# 진주 단추 셋 (가운데가 오목)
	var pearl := plastic(0xf1ebde, 0.26)
	for i in 3:
		var bz: float = -0.152 + i * 0.056
		ghost(lathe(g, [Vector2(0.0, 0.0), Vector2(0.0052, 0.0), Vector2(0.0056, 0.0012), Vector2(0.0048, 0.0024), Vector2(0.0024, 0.0016), Vector2(0.0, 0.0012)], pearl, Vector3(0.0, float(H.call(0.0, bz)), bz), 16))
	# 허리 벨트와 금색 버클
	var belt_z := 0.072
	_stick(g, _bm(Vector3(W * 0.99, 0.0022, 0.02), 56 if detail > 0 else 28, 2), cloth_m(0x1e2a44), Vector2(0, belt_z), 0.0, 0.0003, H)
	var gold := steel_fine(0xc9a35a, 0.28)
	var bx := -0.05
	var top := -1.0
	for k in 9:
		top = maxf(top, float(H.call(bx - 0.016 + k * 0.004, belt_z - 0.011)))
		top = maxf(top, float(H.call(bx - 0.016 + k * 0.004, belt_z + 0.011)))
	var by := top + 0.0025 + 0.0013
	for sz in [-1.0, 1.0]:
		box(g, Vector3(0.03, 0.0026, 0.0028), gold, Vector3(bx, by, belt_z + float(sz) * 0.0118)).set_meta("ghost", true)
		box(g, Vector3(0.0028, 0.0026, 0.026), gold, Vector3(bx + float(sz) * 0.0136, by, belt_z)).set_meta("ghost", true)
	box(g, Vector3(0.016, 0.0014, 0.0016), gold, Vector3(bx - 0.006, by + 0.0004, belt_z)).set_meta("ghost", true)
	# 가격표: 빳빳한 종이라 주름 위 높은 곳에 걸쳐 눕는다. 구멍 고리에서 옆솔기까지 실이 이어진다
	var xf := _card_on(g, Vector2(0.05, 0.075), Vector2(0.084, 0.152), -0.45, tmat("price_tag", 0.9), H)
	var hole := xf * Vector3(0, 0.0004, -0.0305)
	if detail > 0:
		var ey := ring(g, 0.0027, 0.0007, steel_fine(0xb5b2aa, 0.3), Vector3.ZERO, 16, 6)
		ey.transform = xf * Transform3D(ey.transform.basis, Vector3(0, 0.0005, -0.0305))
		ghost(ey)
	var pin := Vector2(0.152, 0.03)
	var thread := []
	thread.append(hole)
	for k in range(1, 6):
		var f: float = k / 6.0
		var p2 := Vector2(hole.x, hole.z).lerp(pin, f)
		thread.append(Vector3(p2.x, float(H.call(p2.x, p2.y)) + 0.0011 + 0.0016 * sin(f * PI), p2.y))
	thread.append(Vector3(pin.x, float(H.call(pin.x, pin.y)) - 0.001, pin.y))
	ghost(tube(g, thread, 0.0006, mat(0xe6e0d2, 0.9), 4))
	return {"g": g, "view": Vector3(90, 0, 0), "anchors": {
		"tag": {"p": xf.origin + Vector3(0, 0.001, 0), "n": Vector3.UP, "r": 0.04},
		"front": {"p": Vector3(-0.06, float(H.call(-0.06, -0.05)), -0.05), "n": Vector3.UP, "r": 0.06}}}


## 그림쟁이의 피규어: 받침 · 다리 · 치마 · 팔 · 머리와 앞머리
static func _figure() -> Dictionary:
	var g := node(null)
	cyl(g, 0.035, 0.035, 0.008, plastic(0x222222, 0.3), Vector3(0, 0.004, 0), 22)
	var skin := plastic(0xf0d4bc, 0.45)
	var cloth := plastic(0x5a6fa8, 0.42)
	var hair := plastic(0x2a2030, 0.34)
	for sx in [-1.0, 1.0]:
		rod(g, Vector3(float(sx) * 0.008, 0.008, 0), Vector3(float(sx) * 0.0085, 0.05, 0), 0.0045, skin, 8)
		lathe(g, [Vector2(0.0, 0.0), Vector2(0.006, 0.0), Vector2(0.0065, 0.005), Vector2(0.005, 0.016), Vector2(0.0, 0.016)], cloth, Vector3(float(sx) * 0.008, 0.008, 0.001), 10)
	lathe(g, [Vector2(0.0, 0.042), Vector2(0.022, 0.042), Vector2(0.024, 0.044), Vector2(0.014, 0.066), Vector2(0.0, 0.066)], cloth, Vector3.ZERO, 16, 60.0)
	lathe(g, [Vector2(0.0, 0.066), Vector2(0.013, 0.066), Vector2(0.012, 0.09), Vector2(0.0066, 0.094), Vector2(0.0, 0.094)], plastic(0xf6f4f0, 0.42), Vector3.ZERO, 14, 60.0)
	for sx in [-1.0, 1.0]:
		rod(g, Vector3(float(sx) * 0.012, 0.089, 0), Vector3(float(sx) * 0.022, 0.067, 0.008), 0.0034, plastic(0xf6f4f0, 0.42), 6).set_meta("ghost", true)
		sph(g, 0.0034, skin, Vector3(float(sx) * 0.022, 0.065, 0.009), 6).set_meta("ghost", true)
	sph(g, 0.02, skin, Vector3(0, 0.112, 0), 16)
	var hb := sph(g, 0.022, hair, Vector3(0, 0.115, -0.003), 16)
	hb.scale = Vector3(1.06, 1.0, 1.05)
	for sx in [-1.0, 0.0, 1.0]:
		var f := sph(g, 0.009, hair, Vector3(float(sx) * 0.011, 0.122, 0.017), 8)
		f.scale = Vector3(1.0, 1.4, 0.6)
		f.set_meta("ghost", true)
	for sx in [-1.0, 1.0]:
		tube(g, [Vector3(float(sx) * 0.018, 0.112, -0.01), Vector3(float(sx) * 0.026, 0.085, -0.012), Vector3(float(sx) * 0.023, 0.06, -0.01)], 0.0052, hair, 6)
		var e := sph(g, 0.0034, mat(0x2a3a7a, 0.2), Vector3(float(sx) * 0.0078, 0.111, 0.0183), 8)
		e.scale = Vector3(0.8, 1.2, 0.3)
		e.set_meta("ghost", true)
	return {"g": g, "view": Vector3.ZERO, "anchors": {"bottom": {"p": Vector3.ZERO, "n": Vector3.DOWN, "r": 0.03}}}


## 반듯하게 갠 위생복: 셔츠 깃, 단추 앞섶, 앞으로 접어 내린 두 소매와 고무 소맷단(한쪽에 밀가루),
## 가슴의 이름표, 위에 얹은 부직포 위생모
static func _uniform() -> Dictionary:
	var g := node(null)
	var W := 0.36
	var T := 0.05
	var D := 0.42
	var SD := 6.2
	var o := {"crease": [0.0022, 0.002], "ep": 10.0, "placket": [0.034, 0.028, 0.0016],
		"neck": [-0.222, 0.05, 0.042, 0.003], "sub": Vector2i(60, 52) if detail > 0 else Vector2i(32, 28)}
	var H := func(x, z): return _fold_top(x, z, W, T, D, SD, o)
	var w := cloth_m(0xf4f4f0)
	mi(g, _folded_body(W, T, D, SD, o), w, Vector3.ZERO)
	# 셔츠 깃 두 장: 목둘레에서 어깨 쪽으로 펼쳐지고 끝이 뾰족하다. 목 쪽이 접혀 두툼하다
	for sx in [-1.0, 1.0]:
		var c0 := Vector2(float(sx) * 0.006, -0.196)
		var c1 := Vector2(float(sx) * 0.05, -0.226)
		var c2 := Vector2(float(sx) * 0.046, -0.14)
		var c3 := Vector2(float(sx) * 0.09, -0.205)
		var P := []
		for i in 9:
			var u: float = i / 8.0
			var row := []
			for j in 6:
				var v: float = j / 5.0
				row.append(c0 * (1.0 - u) * (1.0 - v) + c1 * u * (1.0 - v) + c2 * (1.0 - u) * v + c3 * u * v)
			P.append(row)
		_patch(g, P, func(_fi, fj): return 0.0012 + 0.0034 * pow(1.0 - fj, 1.4), H, 0.0006, w)
	ghost(_stick(g, _pm(0.022, 0.01, 4, 2), cloth_m(0xdfe6ee), Vector2(0, -0.212), 0.0, 0.0008, H))
	# 앞섶 단추
	var btn := plastic(0x2a2a2e, 0.4)
	for i in 3:
		var bz: float = -0.128 + i * 0.07
		ghost(lathe(g, [Vector2(0.0, 0.0), Vector2(0.0056, 0.0), Vector2(0.006, 0.0012), Vector2(0.0055, 0.0024), Vector2(0.0034, 0.0013), Vector2(0.0, 0.0011)], btn, Vector3(0.034, float(H.call(0.034, bz)), bz), 16))
	# 가슴 이름표: 꿰매 붙인 천이라 옷감 결을 따라 휜다
	ghost(_stick(g, _pm(0.08, 0.032, 12, 5), tmat("uniform_tag", 0.8), Vector2(-0.052, -0.098), 0.0, 0.0012, H))
	# 소매: 어깨에서 아래로 접어 내린 납작한 통 + 고무 뜨개 소맷단
	var tops := []
	for sx in [-1.0, 1.0]:
		var p0 := Vector2(float(sx) * 0.13, -0.178)
		var p1 := Vector2(float(sx) * 0.134, 0.112)
		var dir := (p1 - p0).normalized()
		tops.append(_sleeve(g, w, p0, p1, 0.034, 0.029, 0.011, H, true))
		tops.append(_sleeve(g, knit_m(0xf0f0ec), p1 - dir * 0.004, p1 + dir * 0.036, 0.027, 0.026, 0.0128, H, false, 6))
	# 한쪽 소매와 소맷단에 밀가루
	var Hf := func(x, z):
		var h: float = H.call(x, z)
		for f in tops:
			h = maxf(h, float(f.call(x, z)))
		return h
	var dust := _dust_m()
	for d in [[0.134, 0.082, 0.05, 0.045, 0.3], [0.137, 0.13, 0.042, 0.034, -0.5], [0.094, 0.152, 0.034, 0.03, 1.1], [0.128, 0.03, 0.028, 0.024, 2.0]]:
		ghost(_stick(g, _pm(float(d[2]), float(d[3]), 7, 7), dust, Vector2(float(d[0]), float(d[1])), float(d[4]), 0.0008, Hf))
	# 위생모
	_cap(g, cloth_m(0xf6f6f3), Vector2(-0.005, 0.118), 0.07, H)
	var tag_y: float = H.call(-0.052, -0.098)
	return {"g": g, "view": Vector3(75, 0, 0), "anchors": {"front": {"p": Vector3(-0.052, tag_y + 0.0015, -0.098), "n": Vector3.UP, "r": 0.05}}}


static func _piping_kit() -> Dictionary:
	var g := node(null)
	var cone := node(g, Vector3(0, 0.045, 0))
	cone.rotation.z = PI / 2.0
	lathe(cone, [Vector2(0.0045, -0.09), Vector2(0.045, 0.09), Vector2(0.0, 0.09)], mat(0xe8e8e2, 0.34, 0.0, {"alpha": 0.85}), Vector3.ZERO, 22, 80.0)
	var ck := steel_fine(0xc4c4c4, 0.26)
	# 깍지: 끝이 별 모양인 금속 꼭지 넷
	for i in range(4):
		var c := Vector3(-0.06 + i * 0.03, 0.0, 0.07)
		lathe(g, [Vector2(0.0, 0.0), Vector2(0.0095, 0.0), Vector2(0.0092, 0.003), Vector2(0.0045, 0.022), Vector2(0.0, 0.022)], ck, c, 16, 60.0)
		if detail > 0:
			for k in 6:
				var a := k * TAU / 6.0
				box(g, Vector3(0.0014, 0.012, 0.001), ck, c + Vector3(cos(a) * 0.0055, 0.016, sin(a) * 0.0055)).rotation.y = -a
	return {"g": g, "view": Vector3(60, 0, 0), "anchors": {"top": {"p": Vector3(0, 0.09, 0), "n": Vector3.UP, "r": 0.05}}}


## 둥근 다각형을 두께 t로 세운 덩이: 윗면 · 아랫면은 가운데가 puff만큼 부풀고 옆면은 둥글게 감긴다 (원점은 바닥)
static func _puff_poly(outline: Array, t: float, puff: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := outline.size()
	var c := Vector2.ZERO
	for p in outline:
		c += p
	c /= n
	var rings := 6
	var lay := []
	# 옆을 감는 고리들: 바닥 가장자리 → 옆 → 윗면 가장자리. 안쪽으로 조금씩 들어가며 둥글게
	for k in rings + 1:
		var a: float = float(k) / rings * PI
		var inset: float = (1.0 - sin(a)) * t * 0.35
		var y: float = t * 0.5 - cos(a) * t * 0.5
		var ring := []
		for p in outline:
			var d: Vector2 = (c - p).normalized()
			var q: Vector2 = p + d * inset
			ring.append(Vector3(q.x, y, q.y))
		lay.append(ring)
	for k in rings:
		for i in n:
			var a0: Vector3 = lay[k][i]
			var a1: Vector3 = lay[k][(i + 1) % n]
			var b0: Vector3 = lay[k + 1][i]
			var b1: Vector3 = lay[k + 1][(i + 1) % n]
			st.add_vertex(a0)
			st.add_vertex(a1)
			st.add_vertex(b1)
			st.add_vertex(a0)
			st.add_vertex(b1)
			st.add_vertex(b0)
	# 윗면 · 아랫면: 가운데로 갈수록 부푼 부채꼴 (두 겹 고리)
	for side in [1, -1]:
		var edge: Array = lay[rings] if side == 1 else lay[0]
		var yc: float = (t + puff) if side == 1 else (-puff * 0.3)
		var mid := []
		for e in edge:
			var m: Vector3 = (e + Vector3(c.x, yc, c.y)) / 2.0
			m.y = (e.y + yc) / 2.0 + (puff * 0.35 if side == 1 else -puff * 0.08)
			mid.append(m)
		var cv := Vector3(c.x, yc, c.y)
		for i in n:
			var e0: Vector3 = edge[i]
			var e1: Vector3 = edge[(i + 1) % n]
			var m0: Vector3 = mid[i]
			var m1: Vector3 = mid[(i + 1) % n]
			if side == 1:
				st.add_vertex(e0); st.add_vertex(m1); st.add_vertex(e1)
				st.add_vertex(e0); st.add_vertex(m0); st.add_vertex(m1)
				st.add_vertex(m0); st.add_vertex(cv); st.add_vertex(m1)
			else:
				st.add_vertex(e0); st.add_vertex(e1); st.add_vertex(m1)
				st.add_vertex(e0); st.add_vertex(m1); st.add_vertex(m0)
				st.add_vertex(m0); st.add_vertex(m1); st.add_vertex(cv)
	st.generate_normals()
	var arr := st.commit_to_arrays()
	var res := ArrayMesh.new()
	res.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	res.set_meta("a", arr)
	return res


## 모서리가 둥근 삼각형 (꼭짓점이 −z, 밑변이 +z). size: 밑변 폭 · 높이
static func _round_tri(bw: float, h: float, r: float, seg := 6) -> Array:
	var P := [Vector2(0, -h / 2.0), Vector2(bw / 2.0, h / 2.0), Vector2(-bw / 2.0, h / 2.0)]
	var out := []
	for i in 3:
		var p: Vector2 = P[i]
		var a: Vector2 = (P[(i + 2) % 3] - p).normalized()
		var b: Vector2 = (P[(i + 1) % 3] - p).normalized()
		var half: float = a.angle_to(b) / 2.0
		var dist: float = r / sin(absf(half))
		var cc: Vector2 = p + (a + b).normalized() * dist
		var t0: Vector2 = p + a * (r / tan(absf(half)))
		var t1: Vector2 = p + b * (r / tan(absf(half)))
		var a0: float = (t0 - cc).angle()
		var a1: float = (t1 - cc).angle()
		var da: float = wrapf(a1 - a0, -PI, PI)
		for k in seg + 1:
			out.append(cc + Vector2.from_angle(a0 + da * k / seg) * r)
	# 한 방향(시계 반대)으로
	var area := 0.0
	for i in out.size():
		area += out[i].cross(out[(i + 1) % out.size()])
	if area < 0.0:
		out.reverse()
	return out


## 반평면 z >= z0 쪽만 남기기
static func _clip_z(poly: Array, z0: float) -> Array:
	var out := []
	for i in poly.size():
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		var ia := a.y >= z0
		var ib := b.y >= z0
		if ia:
			out.append(a)
		if ia != ib:
			var k: float = (z0 - a.y) / (b.y - a.y)
			out.append(a.lerp(b, k))
	return out


## 개어 놓은 옷의 몸판: 둥근 테두리, 소매를 접은 세로 자국 둘, 밑단을 접은 가로 자국, 어깨는 비스듬히 (원점은 바닥)
## o: 옷마다 다른 결 (_fold_h), "sub" 가로 · 세로 나눔 수. o가 비어 있으면 1.5.0 모양 그대로
static func _folded_body(w: float, t: float, d: float, sd: float, o := {}) -> ArrayMesh:
	var bm := BoxMesh.new()
	bm.size = Vector3(w, t, d)
	var sub: Vector2i = o.get("sub", Vector2i(20, 24))
	bm.subdivide_width = sub.x
	bm.subdivide_height = 3
	bm.subdivide_depth = sub.y
	var hw := w / 2.0
	var hd := d / 2.0
	return deformed(bm, func(v):
		var top: float = (v.y + t / 2.0) / t
		var x: float = _fold_warp(v.x, v.z, hw, hd)
		if top < 0.0001:
			return Vector3(x, 0.0, v.z)
		return Vector3(x, top * _fold_h(v.x, v.z, w, t, d, sd, o), v.z))


## 어깨: 목 쪽 끝 귀퉁이를 비스듬히 좁힌다
static func _fold_warp(x: float, z: float, hw: float, hd: float) -> float:
	return x * (1.0 - 0.1 * smoothstep(0.75, 1.0, -z / hd) * smoothstep(0.4, 1.0, absf(x) / hw))


## 몸판 윗면 높이 (휘기 전 좌표). 몸판과 그 위에 붙는 것들이 같은 식을 써서 서로 파고들지 않는다
## o.crease [세로, 가로] 다림질한 듯한 접힌 선 깊이 · o.vx, o.hz 접힌 선 자리 · o.ep 가장자리 둥글기 · o.wr 잔구김
## o.pleats [z 시작, 개수, 높이] 그 아래로 치마 주름 · o.placket [x, 폭, 높이] 앞섶 단 · o.neck [z, 가로 반지름, 세로 반지름, 깊이] 목둘레 안쪽
static func _fold_h(x: float, z: float, w: float, t: float, d: float, sd: float, o: Dictionary) -> float:
	var hw := w / 2.0
	var hd := d / 2.0
	var ux: float = minf(absf(x) / hw, 1.0)
	var uz: float = clampf(z / hd, -1.0, 1.0)
	var ep: float = o.get("ep", 6.0)
	var edge: float = maxf(0.25, (1.0 - pow(ux, ep)) * (1.0 - pow(absf(uz), ep)))
	var y: float = t * (0.5 + 0.5 * edge)
	var vx: float = o.get("vx", 0.6)
	var hz: float = o.get("hz", 0.42)
	var cr: Array = o.get("crease", [])
	if cr.is_empty():
		# 소매를 뒤로 접은 자국 (세로) · 밑단 접은 자국 (가로)
		y -= exp(-pow((ux - vx) / 0.05, 2.0)) * 0.004 + exp(-pow((uz - hz) / 0.05, 2.0)) * 0.003
	else:
		# 좁은 골과 바로 옆의 작은 등: 다려서 생긴 날
		var dv: float = (ux - vx) / 0.03
		var dh: float = (uz - hz) / 0.032
		y -= float(cr[0]) * (exp(-dv * dv) - 0.35 * exp(-pow(dv - 1.7, 2.0)))
		y -= float(cr[1]) * (exp(-dh * dh) - 0.35 * exp(-pow(dh - 1.7, 2.0)))
	# 밑단 접힌 쪽이 조금 두툼하고, 자잘한 구김
	y += smoothstep(hz, hz + 0.18, uz) * 0.003 + sin(x * 60.0 + sd) * sin(z * 45.0) * float(o.get("wr", 0.0012))
	var pl: Array = o.get("pleats", [])
	if not pl.is_empty() and z > float(pl[0]):
		# 한쪽으로 누운 주름: 천천히 올라가다 날에서 뚝 떨어진다
		var f: float = fposmod((x / w + 0.5) * float(pl[1]), 1.0)
		var s: float = f / 0.78 if f < 0.78 else (1.0 - f) / 0.22
		var fade: float = smoothstep(float(pl[0]), float(pl[0]) + 0.025, z) * (1.0 - smoothstep(0.8, 0.97, ux))
		y += float(pl[2]) * (s - 0.5) * fade
	var pk: Array = o.get("placket", [])
	if not pk.is_empty():
		var dx: float = absf(x - float(pk[0])) - float(pk[1]) / 2.0
		y += float(pk[2]) * (1.0 - smoothstep(0.0, 0.0035, dx)) * (1.0 - smoothstep(0.85, 1.0, absf(uz)))
	var nk: Array = o.get("neck", [])
	if not nk.is_empty():
		var ex: float = x / float(nk[1])
		var ez: float = (z - float(nk[0])) / float(nk[2])
		y -= float(nk[3]) * (1.0 - smoothstep(0.8, 1.0, sqrt(ex * ex + ez * ez)))
	return y


## 휜 뒤의 좌표 (x, z)에서 몸판 윗면 높이
static func _fold_top(xf: float, z: float, w: float, t: float, d: float, sd: float, o: Dictionary) -> float:
	var hw := w / 2.0
	var hd := d / 2.0
	var x := xf
	for k in 2:
		x = xf / (1.0 - 0.1 * smoothstep(0.75, 1.0, -z / hd) * smoothstep(0.4, 1.0, absf(x) / hw))
	return _fold_h(x, z, w, t, d, sd, o)


static func _pm(w: float, d: float, nx: int, nz: int) -> PlaneMesh:
	var pm := PlaneMesh.new()
	pm.size = Vector2(w, d)
	pm.subdivide_width = nx
	pm.subdivide_depth = nz
	return pm


static func _bm(size: Vector3, nx: int, nz: int) -> BoxMesh:
	var bm := BoxMesh.new()
	bm.size = size
	bm.subdivide_width = nx
	bm.subdivide_depth = nz
	return bm


## 아래 면 높이 H(x, z)를 따라 휘어 붙는 얇은 조각. prim의 xz를 at에 ry만큼 돌려 놓는다 (판은 그 높이에, 상자는 바닥이 닿게)
static func _stick(g: Node3D, prim: PrimitiveMesh, m: Material, at: Vector2, ry: float, lift: float, H: Callable) -> MeshInstance3D:
	var c := cos(ry)
	var s := sin(ry)
	var off: float = (prim as BoxMesh).size.y / 2.0 if prim is BoxMesh else 0.0
	return mi(g, deformed(prim, func(v):
		var x: float = at.x + v.x * c + v.z * s
		var z: float = at.y - v.x * s + v.z * c
		return Vector3(x, float(H.call(x, z)) + lift + off + v.y, z)), m)


## 빳빳한 종이: 아래 결에 맞춰 기울이되 휘지 않고 가장 높은 곳에 닿는다. 놓인 자리(위가 +Y)를 돌려준다
static func _card_on(g: Node3D, size: Vector2, at: Vector2, ry: float, m: Material, H: Callable, gap := 0.0007) -> Transform3D:
	var c := cos(ry)
	var s := sin(ry)
	var pts := []
	var mean := Vector3.ZERO
	for i in 9:
		for j in 9:
			var lx: float = (i / 8.0 - 0.5) * size.x
			var lz: float = (j / 8.0 - 0.5) * size.y
			var x: float = at.x + lx * c + lz * s
			var z: float = at.y - lx * s + lz * c
			var p := Vector3(x, float(H.call(x, z)), z)
			pts.append(p)
			mean += p
	mean /= pts.size()
	# 최소제곱 평면 y = a x + b z + k
	var sxx := 0.0
	var sxz := 0.0
	var szz := 0.0
	var sxy := 0.0
	var szy := 0.0
	for p in pts:
		var q: Vector3 = p - mean
		sxx += q.x * q.x
		sxz += q.x * q.z
		szz += q.z * q.z
		sxy += q.x * q.y
		szy += q.z * q.y
	var det := sxx * szz - sxz * sxz
	var a := (sxy * szz - szy * sxz) / det if absf(det) > 1e-12 else 0.0
	var b := (szy * sxx - sxy * sxz) / det if absf(det) > 1e-12 else 0.0
	var k := mean.y - a * mean.x - b * mean.z
	var over := -1.0
	for p in pts:
		over = maxf(over, p.y - (a * p.x + b * p.z + k))
	k += over + gap
	var n := Vector3(-a, 1.0, -b).normalized()
	var X0 := Vector3(c, 0.0, -s)
	var X := (X0 - n * X0.dot(n)).normalized()
	var xf := Transform3D(Basis(X, n, X.cross(n)), Vector3(at.x, a * at.x + b * at.y + k, at.y))
	var card := box(g, Vector3(size.x, 0.0004, size.y), pbr("paper", 0xf4f2ec, 0.9))
	card.transform = xf * Transform3D(Basis.IDENTITY, Vector3(0, -0.0002, 0))
	card.set_meta("ghost", true)
	plane_up(g, size.x, size.y, m).transform = xf * Transform3D(Basis.IDENTITY, Vector3(0, 0.00003, 0))
	return xf


## 몸판 위에 얹히는 천 조각: P[i][j] (xz) 격자의 윗면을 H + lift + prof(i 비율, j 비율)로 세우고 둘레는 몸판까지 내린다
static func _patch(g: Node3D, P: Array, prof: Callable, H: Callable, lift: float, m: Material) -> MeshInstance3D:
	var ni := P.size()
	var nj: int = P[0].size()
	var top := []
	var bot := []
	for i in ni:
		var rt := []
		var rb := []
		for j in nj:
			var p: Vector2 = P[i][j]
			var h: float = float(H.call(p.x, p.y)) + lift
			rt.append(Vector3(p.x, h + float(prof.call(float(i) / (ni - 1), float(j) / (nj - 1))), p.y))
			rb.append(Vector3(p.x, h - lift * 0.9, p.y))
		top.append(rt)
		bot.append(rb)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in ni - 1:
		for j in nj - 1:
			_quad(st, top[i][j], top[i][j + 1], top[i + 1][j + 1], top[i + 1][j], Vector3.UP)
	# 둘레 네 변: 바깥쪽은 안쪽 이웃에서 가장자리로 향하는 쪽
	for i in ni - 1:
		for e in [[0, 1], [nj - 1, nj - 2]]:
			var j: int = e[0]
			var out: Vector3 = top[i][j] - top[i][e[1]]
			_quad(st, top[i][j], top[i + 1][j], bot[i + 1][j], bot[i][j], Vector3(out.x, 0.0, out.z))
	for j in nj - 1:
		for e in [[0, 1], [ni - 1, ni - 2]]:
			var i: int = e[0]
			var out: Vector3 = top[i][j] - top[e[1]][j]
			_quad(st, top[i][j], top[i][j + 1], bot[i][j + 1], bot[i][j], Vector3(out.x, 0.0, out.z))
	return mi(g, _st_mesh(st), m)


## 앞면이 out 쪽을 보게 감아서 넣는다 (Godot는 시계 방향이 앞면)
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void:
	if (b - a).cross(c - a).dot(out) > 0.0:
		st.add_vertex(a)
		st.add_vertex(c)
		st.add_vertex(b)
	else:
		st.add_vertex(a)
		st.add_vertex(b)
		st.add_vertex(c)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3) -> void:
	_tri(st, a, b, c, out)
	_tri(st, a, c, d, out)


static func _st_mesh(st: SurfaceTool) -> ArrayMesh:
	st.index()
	st.generate_normals()
	var arr := st.commit_to_arrays()
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	am.set_meta("a", arr)
	return am


## 몸판 위에 길게 눕힌 납작한 통 (소매 · 소맷단): p0 → p1, 반폭 a0 → a1, 두께 th.
## 바닥은 몸판의 접힌 골을 건너고 솟은 곳은 따라간다. 윗면 높이 함수를 돌려준다 (밖이면 -1)
static func _sleeve(g: Node3D, m: Material, p0: Vector2, p1: Vector2, a0: float, a1: float, th: float, H: Callable, taper := true, ni := 16) -> Callable:
	var L := p0.distance_to(p1)
	var dir := (p1 - p0) / L
	var side := Vector2(-dir.y, dir.x)
	var base := func(x, z):
		var q := Vector2(x, z) - p0
		var t: float = clampf(q.dot(dir) / L, 0.0, 1.0)
		var a: float = lerpf(a0, a1, t)
		var c: Vector2 = p0 + dir * (L * t)
		var u: float = clampf(q.dot(side) / a, -1.0, 1.0)
		var l: float = H.call((c - side * a).x, (c - side * a).y)
		var r: float = H.call((c + side * a).x, (c + side * a).y)
		return maxf(float(H.call(x, z)), lerpf(l, r, (u + 1.0) / 2.0))
	var prof := func(t, u):
		var k: float = smoothstep(0.0, 0.12, t) if taper else 1.0
		# 팔꿈치 쪽에 접힌 등과 골, 비스듬한 잔주름
		var wr: float = 0.16 * exp(-pow((t - 0.55) / 0.05, 2.0)) - 0.1 * exp(-pow((t - 0.62) / 0.04, 2.0)) + 0.05 * sin(t * 31.0 + u * 2.0) if taper else 0.03 * sin(u * 9.0)
		return th * sqrt(maxf(0.0, 1.0 - pow(u, 4.0))) * k * (1.0 + wr)
	var nj := 10 if detail > 0 else 6
	if detail == 0:
		ni = maxi(4, ni / 2)
	var P := []
	for i in ni:
		var t: float = float(i) / (ni - 1)
		var a: float = lerpf(a0, a1, t)
		var row := []
		for j in nj:
			var u: float = -1.0 + 2.0 * j / (nj - 1)
			row.append(p0 + dir * (L * t) + side * (u * a))
		P.append(row)
	_patch(g, P, func(fi, fj): return prof.call(fi, fj * 2.0 - 1.0), base, 0.0006, m)
	return func(x, z):
		var q := Vector2(x, z) - p0
		var t: float = q.dot(dir) / L
		if t < 0.0 or t > 1.0:
			return -1.0
		var u: float = q.dot(side) / lerpf(a0, a1, t)
		if absf(u) > 1.0:
			return -1.0
		return float(base.call(x, z)) + 0.0006 + float(prof.call(t, u))


## 개어 둔 옷 위에 납작하게 놓인 부직포 위생모: 가운데가 조금 부풀고, 고무줄 테두리로 주름이 모인다
static func _cap(g: Node3D, m: Material, at: Vector2, R: float, H: Callable, lift := 0.0008) -> MeshInstance3D:
	var K := 10 if detail > 0 else 6
	var A := 56 if detail > 0 else 28
	var pts := []
	for k in K + 1:
		var rr: float = float(k) / K
		var row := []
		for a in A:
			var ang: float = TAU * a / A
			var rad: float = R * rr * (1.0 + 0.035 * sin(ang * 26.0) * smoothstep(0.82, 1.0, rr))
			var x: float = at.x + cos(ang) * rad
			var z: float = at.y + sin(ang) * rad
			var h: float = 0.024 * pow(maxf(0.0, 1.0 - rr * rr), 0.6)
			h += 0.0034 * sin(ang * 12.0 + rr * 3.0) * smoothstep(0.3, 0.85, rr) * (1.0 - smoothstep(0.9, 1.0, rr))
			h += 0.0032 * exp(-pow((rr - 0.9) / 0.045, 2.0))
			row.append(Vector3(x, float(H.call(x, z)) + lift + h, z))
		pts.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in K:
		for a in A:
			var a1 := (a + 1) % A
			if k == 0:
				_tri(st, pts[0][0], pts[1][a], pts[1][a1], Vector3.UP)
			else:
				_quad(st, pts[k][a], pts[k][a1], pts[k + 1][a1], pts[k + 1][a], Vector3.UP)
	for a in A:
		var a1 := (a + 1) % A
		var p: Vector3 = pts[K][a]
		var q: Vector3 = pts[K][a1]
		_quad(st, p, q, q - Vector3(0, lift + 0.001, 0), p - Vector3(0, lift + 0.001, 0), Vector3(p.x - at.x, 0.0, p.z - at.y))
	return mi(g, _st_mesh(st), m)


## 밀가루 가루: 알갱이 섞인 얼룩 (한 번 만들어 둔다)
static func _dust_m() -> StandardMaterial3D:
	if _mats.has("flour"):
		return _mats["flour"]
	var nz := FastNoiseLite.new()
	nz.seed = 7
	nz.frequency = 0.07
	nz.fractal_octaves = 4
	var S := 96
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	for yy in S:
		for xx in S:
			var dx: float = (xx - S / 2.0) / (S / 2.0)
			var dy: float = (yy - S / 2.0) / (S / 2.0)
			var r: float = sqrt(dx * dx + dy * dy)
			var v: float = nz.get_noise_2d(xx, yy) * 0.5 + 0.5
			var a: float = clampf((v - 0.26) * 2.8, 0.0, 1.0) * clampf((1.0 - r) * 1.7, 0.0, 1.0)
			a *= 0.7 + 0.3 * (nz.get_noise_2d(xx * 7.0 + 300.0, yy * 7.0) * 0.5 + 0.5)
			img.set_pixel(xx, yy, Color(1, 1, 1, clampf(a, 0.0, 0.92)))
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.albedo_color = col(0xd6c49c)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_mats["flour"] = m
	return m
