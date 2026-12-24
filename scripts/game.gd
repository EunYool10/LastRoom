extends Node
## 게임 흐름 · 화면 · 공용 UI

const RoomScript := preload("res://scripts/room.gd")
const InspectScript := preload("res://scripts/inspect.gd")
const BoardScript := preload("res://scripts/board.gd")
const SAVE_PATH := "user://save.json"
const VERSION := "1.6.0"
const CONTACT := "eunyool100208@gmail.com"

var EPISODES: Array = []
var FINAL_TEXT: Array = []
var UPDATES: Array = []
var TERMS: Dictionary = {}
var ep: Dictionary = {}
var S: Dictionary = {}
var save := {}
const DEFAULT_SETTINGS := {"sens": 1.0, "volume": 0.8, "sfx": 1.0, "amb": 1.0, "fullscreen": false, "bright": 1.0, "fov": 62.0, "view_v": 2.0, "quality": "high", "bob": true, "calm": false, "breath": true, "invert": false, "pad": 1.0, "crouch_hold": true, "bg_mute": false, "autoupdate": true, "text": 1.0, "sub_t": 1.0, "sub_bg": false, "auto_pause": true, "pad_sens": 1.0}
## 기록 파일 · 백업 코드에서 읽은 값이 이 범위 · 보기를 벗어나면 기본값을 쓴다
const SETTING_RANGE := {"sens": [0.3, 2.5], "volume": [0.0, 1.0], "sfx": [0.0, 1.0], "amb": [0.0, 1.0], "bright": [0.6, 1.6], "fov": [50.0, 90.0], "pad": [0.85, 1.2], "text": [1.0, 1.3], "sub_t": [1.0, 2.0], "pad_sens": [0.4, 2.0]}
## 바꿀 수 있는 키: [동작, 이름, 기본 키]. 웹은 Ctrl+W가 탭을 닫으므로 숙이기를 C로
const KEY_ACTIONS := [
	["fwd", "앞으로", KEY_W], ["back", "뒤로", KEY_S], ["left", "왼쪽으로", KEY_A], ["right", "오른쪽으로", KEY_D],
	["hand", "손", KEY_1], ["spray", "소독 분무기", KEY_2], ["scrub", "스크러버", KEY_3],
	["use", "집어 보기 · 조사 · 보관", KEY_E], ["trash", "폐기", KEY_Q], ["drop", "내려놓기", KEY_X],
	["flash", "손전등", KEY_F], ["inv", "보관함", KEY_I], ["crouch", "숙이기", KEY_CTRL],
	["uv", "UV 라이트", KEY_U], ["hint", "단서 위치", KEY_H], ["front", "정면으로 보기", KEY_R]]
## 늘 같이 쓰이는 두 번째 키 (다른 동작에 그 키를 붙이면 그 동작이 먼저다)
const KEY_ALT := {"fwd": KEY_UP, "back": KEY_DOWN, "left": KEY_LEFT, "right": KEY_RIGHT, "inv": KEY_TAB, "drop": KEY_BACKSPACE, "crouch": KEY_C}
## 붙일 수 없는 키: 멈춤 · 전체 화면 · 창 전환
const KEY_RESERVED := [KEY_ESCAPE, KEY_F11, KEY_META, KEY_ALT, KEY_PRINT]
var keys := {}
## 마지막으로 쓴 입력이 게임패드인지 (화면 안내를 패드 버튼 이름으로 바꾼다)
var pad_mode := false
var pad: Node = null
## 창이 앞에 있는지: 뒤로 가 있는 동안에는 작업 시간을 세지 않는다
var focused := true
const SETTING_CHOICES := {"quality": ["low", "mid", "high"]}
var settings: Dictionary = DEFAULT_SETTINGS.duplicate()
var save_path := SAVE_PATH
var testing := false
var stage := ""
var world: Node = null
## 시작 화면 배경: 지금 방 번호, 만들고 있는 다음 방, 바꿀 때 어두워지는 막
const TITLE_FADE_OUT := 0.9
const TITLE_FADE_IN := 1.6
var title_i := 0
var title_next: Node = null
var title_fade: ColorRect
var title_swapping := false
## 처음 화면에서 마지막으로 마우스 · 키 · 터치를 쓴 때. 그 직후에는 뒤 배경 작업을 미뤄 메뉴가 바로 반응하게 한다
const TITLE_INPUT_QUIET_MS := 450
var title_input_ms := -100000
var board: Control = null
var paused := false
var modal_open := false
var first_entry := false
var touch := false

var ui: CanvasLayer
var screen: Control
var say_label: Label
var say_panel: PanelContainer
var note_panel: PanelContainer
var note_t: Label
var note_d: Label
var toast_box: VBoxContainer
var modal_root: Control
var modal_center: CenterContainer
var modal_close_cb: Callable = Callable()
var modal_key_cb: Callable = Callable()
var modal_locked := false
var fade_rect: ColorRect
var pause_root: Control

var say_q: Array = []
var say_t := 0.0
var note_timer := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# 점검용 실행 인자는 개발 중에만 받는다. 내보낸 게임은 무시한다
	var args := OS.get_cmdline_user_args() if OS.is_debug_build() else PackedStringArray()
	var test := ""
	for a in args:
		if a.begins_with("--autotest="):
			test = a.substr(11)
	testing = test != ""
	if testing:
		save_path = "user://save_test.json"
	touch = OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios") 		or (OS.has_feature("web_macos") and DisplayServer.is_touchscreen_available()) or args.has("--touch")
	Ui.init()
	_set_window_icon()
	_load_data()
	_load_save()
	_build_layers()
	pad = load("res://scripts/pad.gd").new()
	add_child(pad)
	if test == "":
		_apply_settings()
		_clean_update_dir()
	else:
		Sfx.set_master(0.0)
	if test == "" or args.has("--introtest"):
		play_intro()
	else:
		show_title()
	if test != "":
		var at: Node = load("res://scripts/autotest.gd").new()
		add_child(at)
		var ei := 0
		for a in args:
			if a.begins_with("--ep="):
				ei = int(a.substr(5))
		if args.has("--termstest"):
			at.terms_test(test)
		elif args.has("--invtest"):
			at.inv_test(test)
		elif args.has("--introtest"):
			at.intro_test(test)
		elif args.has("--looktest"):
			at.look_test(test)
		elif args.has("--updatetest"):
			at.update_test(test)
		elif args.has("--reachtest"):
			at.reach_test(ei)
		elif args.has("--clicktest"):
			at.click_test(test)
		elif args.has("--hiddentest"):
			at.hidden_test(test)
		elif args.has("--glyphs"):
			at.glyph_atlas()
		elif args.has("--toolshots"):
			at.tool_shots(test)
		elif args.has("--buildtime"):
			at.build_time()
		elif args.has("--inspectshots"):
			at.inspect_shots(test, ei if args.has("--one") else -1)
		elif args.has("--restcheck"):
			at.rest_check()
		elif args.has("--fpswatch"):
			at.fps_watch(ei)
		elif args.has("--vmsheet"):
			at.vm_sheet(test)
		elif args.has("--siteshots"):
			at.site_shots()
		elif args.has("--titlebg"):
			at.title_bg_test(test)
		elif args.has("--overlapcheck"):
			at.overlap_check()
		elif args.has("--openshots"):
			at.opening_shots(test)
		elif args.has("--titleprobe"):
			at.title_build_probe()
		elif args.has("--looks"):
			at.looks(test, ei)
		elif args.has("--roomshots"):
			at.room_shots(test, ei if args.has("--one") else -1)
		elif args.has("--modelsheet"):
			var msk := "furniture"
			var msf := ""
			for a in args:
				if a.begins_with("--kind="):
					msk = a.split("=")[1]
				if a.begins_with("--only="):
					msf = a.split("=")[1]
			at.model_sheet(test, msk, msf)
		elif args.has("--propsheet"):
			var pf := ""
			for a in args:
				if a.begins_with("--only="):
					pf = a.split("=")[1]
			at.prop_sheet(test, ei, pf)
		elif args.has("--furntest"):
			at.furn_test(test)
		elif args.has("--titletest"):
			at.title_test(test)
		elif args.has("--cleantest"):
			at.clean_test(test, ei)
		elif args.has("--settingstest"):
			at.settings_test(test)
		elif args.has("--uvwait"):
			at.uv_wait_test(ei)
		elif args.has("--uvtouchtest"):
			at.uv_touch_test(test, ei)
		elif args.has("--featuretest"):
			at.feature_test(test)
		elif args.has("--touchtest"):
			at.touch_test(test, ei)
		elif args.has("--pausetest"):
			at.pause_test(test, ei)
		elif args.has("--inputtest"):
			at.input_test(test, ei)
		elif args.has("--resumetest"):
			at.resume_test(test, ei)
		elif args.has("--keytest"):
			at.key_test(test)
		elif args.has("--padtest"):
			at.pad_test(test, ei)
		elif args.has("--archivetest"):
			at.archive_test(test)
		elif args.has("--rest2"):
			at.rest2()
		elif args.has("--overlap2"):
			at.overlap2()
		elif args.has("--focustest"):
			at.focus_test(test, ei)
		else:
			at.run(test, ei, not args.has("--quick"))


func _load_data() -> void:
	var f := FileAccess.open("res://data/episodes.json", FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text())
	EPISODES = d.EPISODES
	FINAL_TEXT = d.FINAL_TEXT
	var uf := FileAccess.open("res://data/updates.json", FileAccess.READ)
	if uf:
		var u = JSON.parse_string(uf.get_as_text())
		if u is Array:
			UPDATES = u
	var tf := FileAccess.open("res://data/terms.json", FileAccess.READ)
	if tf:
		var t = JSON.parse_string(tf.get_as_text())
		if t is Dictionary:
			TERMS = t


func _load_save() -> void:
	save = {"done": {}}
	var tmp := save_path + ".tmp"
	if not FileAccess.file_exists(save_path) and FileAccess.file_exists(tmp):
		DirAccess.rename_absolute(tmp, save_path)
	var d = _read_json(save_path)
	if d == null and FileAccess.file_exists(save_path):
		# 망가진 기록은 지우지 않고 따로 남기고, 바로 전에 저장한 기록으로 되살린다
		DirAccess.copy_absolute(save_path, save_path.get_basename() + ".broken.json")
		d = _read_json(_bak_path())
	if d is Dictionary:
		save = d
	save.done = _clean_done(save.get("done", {}))
	settings = _clean_settings(save.get("settings", {}))
	keys = _clean_keys(save.get("keys", {}))
	var run := _clean_run(save.get("run"))
	if run.is_empty():
		save.erase("run")
	else:
		save.run = run
	for k in ["seen_notes", "terms_ok"]:
		if save.has(k) and not (save[k] is String):
			save.erase(k)


# ───────────────────────────── 키
func _default_keys() -> Dictionary:
	var d := {}
	for a in KEY_ACTIONS:
		d[a[0]] = a[2]
	if OS.has_feature("web"):
		d.crouch = KEY_C
	return d


## 기록의 키: 아는 동작만, 붙일 수 있는 키만. 두 동작이 같은 키면 기본값으로
func _clean_keys(k) -> Dictionary:
	var out := _default_keys()
	if not (k is Dictionary):
		return out
	for a in out:
		var v = k.get(a)
		if (v is int or v is float) and int(v) > 0 and int(v) < 0x2000000 and not int(v) in KEY_RESERVED:
			out[a] = int(v)
	var used := {}
	for a in out:
		if used.has(out[a]):
			return _default_keys()
		used[out[a]] = true
	return out


func _key_taken(c: int) -> bool:
	for a in keys:
		if int(keys[a]) == c:
			return true
	return false


## 이 키 입력이 그 동작인지 (두 번째 키는 다른 동작에 붙어 있지 않을 때만)
func key_is(event: InputEventKey, a: String) -> bool:
	var c := int(event.physical_keycode)
	if c == 0:
		c = int(event.keycode)
	if c == int(keys.get(a, -1)):
		return true
	return int(KEY_ALT.get(a, -1)) == c and not _key_taken(c)


func key_held(a: String) -> bool:
	if Input.is_physical_key_pressed(int(keys.get(a, 0))):
		return true
	var alt := int(KEY_ALT.get(a, -1))
	return alt > 0 and not _key_taken(alt) and Input.is_physical_key_pressed(alt)


static func code_name(c: int) -> String:
	match c:
		KEY_CTRL: return "Ctrl"
		KEY_SHIFT: return "Shift"
		KEY_SPACE: return "Space"
		KEY_TAB: return "Tab"
		KEY_ENTER: return "Enter"
		KEY_BACKSPACE: return "Backspace"
		KEY_CAPSLOCK: return "CapsLock"
		KEY_UP: return "↑"
		KEY_DOWN: return "↓"
		KEY_LEFT: return "←"
		KEY_RIGHT: return "→"
	var s := OS.get_keycode_string(c)
	return s if s != "" else "?"


func key_name(a: String) -> String:
	return code_name(int(keys.get(a, 0)))


## 게임패드 버튼 이름 (Xbox 배치 기준)
const PAD_NAMES := {"use": "A", "trash": "X", "drop": "B", "flash": "Y", "inv": "보기 버튼", "crouch": "L3", "hand": "LB · RB", "spray": "LB · RB", "scrub": "LB · RB", "uv": "Y", "hint": "X", "front": "R3", "tool": "RT"}


## 화면에 적는 버튼 이름: 게임패드를 쓰는 중이면 패드 버튼으로
func btn(a: String) -> String:
	if pad_mode:
		return str(PAD_NAMES.get(a, key_name(a)))
	return key_name(a)


## 이동 키 네 개를 한 줄로 (W A S D)
func move_keys() -> String:
	if pad_mode:
		return "왼쪽 스틱"
	return "%s %s %s %s" % [key_name("fwd"), key_name("left"), key_name("back"), key_name("right")]


## 글자 크기 설정을 따른 글자 크기
func ts(n: float) -> int:
	return roundi(n * float(settings.get("text", 1.0)))


func _bak_path() -> String:
	return save_path.get_basename() + ".bak.json"


static func _read_json(path: String):
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_length() > 1048576:
		return null
	var d = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else null


func write_save() -> void:
	save.settings = settings
	save.keys = keys
	# 새 파일에 다 쓴 다음 바꿔 끼운다: 쓰는 도중에 꺼져도 앞 기록이 남는다
	var tmp := save_path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(save))
	f.close()
	if FileAccess.file_exists(save_path):
		DirAccess.copy_absolute(save_path, _bak_path())
	DirAccess.rename_absolute(tmp, save_path)


static func _num(v, def: float) -> float:
	return float(v) if (v is float or v is int) else def


# ───────────────────────────── 하던 작업 (이어 하기)
## 의뢰 하나를 하는 동안의 기록 save.run = {ep, stage, S, room | board}.
## 단계가 바뀔 때, 멈출 때, 창을 벗어날 때, 나갈 때, 현장에서는 무언가 바뀌면 잠깐씩 저장한다
const RUN_EVERY := 12.0
var run_dirty := false
var run_t := 0.0


func run_info() -> Dictionary:
	var r = save.get("run")
	return r if r is Dictionary and not r.is_empty() else {}


func _ep_by_id(id: String) -> Dictionary:
	for E in EPISODES:
		if E.id == id:
			return E
	return {}


## 이어 할 작업의 위치를 한 줄로: "1단계 현장 정리"
static func stage_name(s: String) -> String:
	return {"room": "1단계 현장 정리", "inspect": "2단계 유품 조사", "board": "3단계 사건 재구성"}.get(s, "")


func mark_run() -> void:
	run_dirty = true


func save_run() -> void:
	if S.is_empty() or ep.is_empty():
		return
	var st := stage
	if not st in ["room", "inspect", "board"]:
		return
	var r := {"v": 1, "ep": ep.id, "stage": st, "S": _run_state(S), "at": int(Time.get_unix_time_from_system())}
	if st == "room" and world and world.has_method("snapshot"):
		if world.exiting:
			# 현관을 나서는 중: 다음은 유품 조사부터
			r.stage = "inspect"
		else:
			r.room = world.snapshot()
	elif st == "board" and board and board.has_method("snapshot"):
		r.board = board.snapshot()
	save.run = r
	write_save()
	run_dirty = false
	run_t = 0.0


func drop_run() -> void:
	if save.has("run"):
		save.erase("run")
		write_save()


## 저장할 진행 상황: 휴대폰 충전 중이었으면 다 켜진 것으로
static func _run_state(s: Dictionary) -> Dictionary:
	var out: Dictionary = s.duplicate(true)
	var op: Dictionary = out.get("opened", {})
	for k in op:
		if op[k] is String:
			op[k] = true
	return out


## 기록 파일의 하던 작업: 있는 장 · 물건 · 단서 이름만, 알맞은 형식만 남긴다. 틀리면 빈 사전
func _clean_run(r) -> Dictionary:
	if not (r is Dictionary) or not (r.get("ep") is String) or not (r.get("S") is Dictionary):
		return {}
	var E := _ep_by_id(r.ep)
	var st := str(r.get("stage", ""))
	if E.is_empty() or not st in ["room", "inspect", "board"]:
		return {}
	var s: Dictionary = r.S
	var o := _new_state()
	var item_ids := {}
	for d in E.items:
		item_ids[str(d.id)] = true
	var stain_ids := {}
	for d in E.room.stains:
		stain_ids[str(d.id)] = true
	if s.get("sorted") is Dictionary:
		for k in s.sorted:
			if item_ids.has(str(k)) and str(s.sorted[k]) in ["keep", "trash"]:
				o.sorted[str(k)] = str(s.sorted[k])
	for key in ["kept", "clues"]:
		if s.get(key) is Array:
			for x in s[key]:
				var ok: bool = item_ids.has(str(x)) if key == "kept" else E.clues.has(str(x))
				if ok and not o[key].has(str(x)):
					o[key].append(str(x))
	if s.get("err") is Dictionary:
		for k in ["kept_trash", "lost_keep"]:
			o.err[k] = int(clamp(_num(s.err.get(k), 0.0), 0.0, 999.0))
	if s.get("stains") is Dictionary:
		for k in s.stains:
			if stain_ids.has(str(k)):
				o.stains[str(k)] = 1
	if s.get("spots") is Dictionary:
		for k in s.spots:
			if str(k).length() < 96:
				o.spots[str(k)] = true
	if s.get("opened") is Dictionary:
		for k in s.opened:
			if item_ids.has(str(k)):
				o.opened[str(k)] = true
	o.phone_unlocked = s.get("phone_unlocked", false) == true
	if s.get("answers") is Array:
		for i in min(s.answers.size(), E.questions.size()):
			var a = s.answers[i]
			if not (a is Dictionary):
				break
			var na := {"wrong": int(clamp(_num(a.get("wrong"), 0.0), 0.0, 9.0)), "ev": int(clamp(_num(a.get("ev"), 0.0), 0.0, 2.0)), "done": a.get("done", false) == true}
			for k in 4:
				if a.get("x%d" % k, false) == true:
					na["x%d" % k] = true
			o.answers.append(na)
	o.choice = str(s.get("choice", "")) if str(s.get("choice", "")) in ["deliver", "burn"] else ""
	o.clean_pct = clamp(_num(s.get("clean_pct"), 0.0), 0.0, 1.0)
	for k in ["t1", "t2", "t3"]:
		o[k] = clamp(_num(s.get(k), 0.0), 0.0, 360000.0)
	if s.get("replay", false) == true:
		o.replay = true
	# 유품 조사 · 사건 재구성은 보관한 유품이 있어야 한다
	if st != "room" and o.kept.is_empty():
		return {}
	var out := {"v": 1, "ep": str(r.ep), "stage": st, "S": o, "at": int(_num(r.get("at"), 0.0))}
	if st == "room" and r.get("room") is Dictionary:
		out.room = r.room
	if st == "board" and r.get("board") is Dictionary:
		out.board = {"phase": str(r.board.get("phase", "q")) if str(r.board.get("phase", "q")) in ["q", "recon", "letter"] else "q"}
	return out


## 기록 파일 · 백업 코드의 설정: 아는 항목만, 알맞은 형식 · 범위로
static func _clean_settings(s) -> Dictionary:
	var out: Dictionary = DEFAULT_SETTINGS.duplicate()
	if not (s is Dictionary):
		return out
	# 예전 기본 시야(72)로 저장된 기록은 새 기본값을 따른다
	var old_view: bool = float(s.get("view_v", 0.0)) < 2.0 and float(s.get("fov", 72.0)) == 72.0
	for k in DEFAULT_SETTINGS:
		if not s.has(k):
			continue
		if k == "fov" and old_view:
			continue
		var v = s[k]
		match typeof(DEFAULT_SETTINGS[k]):
			TYPE_BOOL:
				if v is bool:
					out[k] = v
			TYPE_FLOAT, TYPE_INT:
				if v is float or v is int:
					var lim: Array = SETTING_RANGE.get(k, [-1000000.0, 1000000.0])
					out[k] = clamp(float(v), lim[0], lim[1])
			TYPE_STRING:
				if v is String and v in SETTING_CHOICES.get(k, []):
					out[k] = v
	return out


## 끝낸 장 기록: 있는 장 이름 · 등급 · 점수만 남긴다
func _clean_done(d) -> Dictionary:
	var out := {}
	if not (d is Dictionary):
		return out
	for E in EPISODES:
		var r = d.get(E.id)
		if not (r is Dictionary):
			continue
		var g := str(r.get("grade", "C"))
		var score := int(clamp(_num(r.get("score"), 0.0), 0.0, 100.0))
		var choice := "burn" if str(r.get("choice", "")) == "burn" else "deliver"
		var o := {"grade": g if g in ["S", "A", "B", "C"] else "C", "score": score, "choice": choice, "best": int(clamp(_num(r.get("best"), score), 0.0, 100.0))}
		# 본 결말 (예전 기록은 마지막 선택만), 모은 단서 · 보관한 유품 (사건 재구성만 다시 할 때 쓴다)
		var seen := [choice]
		if r.get("seen") is Array:
			for c in r.seen:
				if str(c) in ["deliver", "burn"] and not seen.has(str(c)):
					seen.append(str(c))
		o.seen = seen
		for key in ["clues", "kept"]:
			if r.get(key) is Array:
				var ids := []
				for x in r[key]:
					var ok: bool = E.clues.has(str(x)) if key == "clues" else E.items.any(func(d): return str(d.id) == str(x))
					if ok and not ids.has(str(x)):
						ids.append(str(x))
				o[key] = ids
		out[E.id] = o
	return out


func _apply_settings() -> void:
	Sfx.set_master(float(settings.volume))
	Sfx.set_bus("Effects", float(settings.sfx))
	Sfx.set_bus("Ambience", float(settings.amb))
	_apply_scale()
	if not touch:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if settings.fullscreen else DisplayServer.WINDOW_MODE_MAXIMIZED)


## 화질: 3D 화면을 그리는 해상도
func _apply_scale() -> void:
	get_viewport().scaling_3d_scale = {"low": 0.7, "mid": 0.85}.get(settings.get("quality", "high"), 1.0)


# ───────────────────────────── 레이어
func _build_layers() -> void:
	ui = CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	var fx := CanvasLayer.new()
	fx.layer = 20
	add_child(fx)
	var fxr := Control.new()
	Ui.full(fxr)
	fxr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fxr.theme = Ui.theme
	fx.add_child(fxr)
	say_panel = Ui.panel(Ui.dark_box(0.55, 16, 0.0))
	say_label = Ui.label("", 20, Ui.TEXT, Ui.serif, true)
	say_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	say_label.custom_minimum_size = Vector2(0, 0)
	say_panel.add_child(say_label)
	Ui.pin(say_panel, 0.5, 1, 0, -96, 0, -1)
	say_panel.modulate.a = 0.0
	say_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fxr.add_child(say_panel)
	note_panel = Ui.panel(Ui.paper_box(false, 24))
	note_panel.custom_minimum_size = Vector2(560, 0)
	var nv := Ui.vbox(6)
	note_t = Ui.label("", 14, Ui.RED, Ui.sans_b)
	note_d = Ui.label("", 19, Ui.INK, Ui.serif, true)
	note_d.custom_minimum_size = Vector2(510, 0)
	nv.add_child(note_t)
	nv.add_child(note_d)
	note_panel.add_child(nv)
	Ui.pin(note_panel, 0.5, 1, 0, -150, 0, -1)
	note_panel.modulate.a = 0.0
	note_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fxr.add_child(note_panel)
	toast_box = Ui.vbox(6)
	Ui.pin(toast_box, 0.5, 0, 0, 28, 0, 1)
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fxr.add_child(toast_box)
	var ml := CanvasLayer.new()
	ml.layer = 30
	add_child(ml)
	modal_root = Control.new()
	Ui.full(modal_root)
	modal_root.theme = Ui.theme
	modal_root.visible = false
	ml.add_child(modal_root)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.03, 0.78)
	Ui.full(dim)
	modal_root.add_child(dim)
	modal_center = CenterContainer.new()
	Ui.full(modal_center)
	modal_root.add_child(modal_center)
	pause_root = Control.new()
	Ui.full(pause_root)
	pause_root.theme = Ui.theme
	pause_root.visible = false
	var pl := CanvasLayer.new()
	pl.layer = 25
	add_child(pl)
	pl.add_child(pause_root)
	var fl := CanvasLayer.new()
	fl.layer = 40
	add_child(fl)
	fade_rect = ColorRect.new()
	fade_rect.color = Color(0, 0, 0, 0)
	Ui.full(fade_rect)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fl.add_child(fade_rect)
	var gl := CanvasLayer.new()
	gl.layer = 45
	add_child(gl)
	var grain := ColorRect.new()
	Ui.full(grain)
	grain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nuniform float amount = 0.022;\nfloat rnd(vec2 p){ return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }\nvoid fragment(){ vec2 p = floor(FRAGCOORD.xy / 2.0); float n = rnd(p + fract(TIME * 7.13) * 91.7); COLOR = vec4(vec3(n), amount); }"
	var smat := ShaderMaterial.new()
	smat.shader = sh
	grain.material = smat
	gl.add_child(grain)


func _new_screen() -> Control:
	if screen:
		screen.queue_free()
	screen = Control.new()
	Ui.full(screen)
	screen.theme = Ui.theme
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(screen)
	return screen


func _set_world(n: Node) -> void:
	if world:
		world.queue_free()
	world = n
	if n:
		add_child(n)


func fade(cb: Callable) -> void:
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", 1.0, 0.4)
	tw.tween_callback(cb)
	tw.tween_interval(0.1)
	tw.tween_property(fade_rect, "color:a", 0.0, 0.5)


# ───────────────────────────── 시작 인트로
var _intro_tw: Tween


## 켤 때 한 번: YOOL 제작 → 마지막 방 표지와 글 → 타이틀. 누르거나 키를 치면 바로 넘어간다
func play_intro() -> void:
	stage = "intro"
	_set_world(null)
	var root := _new_screen()
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color("0b0a09")
	Ui.full(bg)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)
	var center := func(l: Label) -> Label:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		return l
	# 1) 만든 사람
	var studio := Ui.vbox(16)
	Ui.full(studio)
	studio.alignment = BoxContainer.ALIGNMENT_CENTER
	studio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wm := FontVariation.new()
	wm.base_font = Ui.serif_b
	wm.spacing_glyph = 24
	studio.add_child(center.call(Ui.label("YOOL", 72, Color("efe9df"), wm)))
	var bar := ColorRect.new()
	bar.color = Color(1, 1, 1, 0.25)
	bar.custom_minimum_size = Vector2(56, 1)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	studio.add_child(bar)
	studio.add_child(center.call(Ui.label("제작", 17, Color("a39b8e"), Ui.spaced)))
	studio.modulate.a = 0.0
	root.add_child(studio)
	# 2) 게임 표지
	var cover := Ui.vbox(8)
	Ui.full(cover)
	cover.alignment = BoxContainer.ALIGNMENT_CENTER
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mark := Ui.DoorMark.new()
	mark.custom_minimum_size = Vector2(150, 196)
	mark.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mark.glow = 0.0
	mark.modulate.a = 0.0
	cover.add_child(mark)
	cover.add_child(Ui.gap(22))
	var t1: Label = center.call(Ui.label("마지막 방", 80, Color("efe9df"), Ui.serif_b))
	var t2: Label = center.call(Ui.label("특수청소부의 기록", 20, Color("a39b8e"), Ui.serif))
	var t3: Label = center.call(Ui.label("누군가 마지막으로 머문 방을 치운다.\n남겨진 물건이 그 사람의 이야기를 대신 들려준다.", 17, Color(1, 1, 1, 0.55), Ui.serif))
	t3.add_theme_constant_override("line_spacing", 6)
	for l in [t1, t2, t3]:
		l.modulate.a = 0.0
	cover.add_child(t1)
	cover.add_child(t2)
	cover.add_child(Ui.gap(30))
	cover.add_child(t3)
	root.add_child(cover)
	var skip := Ui.label("화면을 누르면 넘어간다" if touch else "아무 키나 누르면 넘어간다", 13, Color(1, 1, 1, 0.28), Ui.sans)
	Ui.pin(skip, 1, 1, -30, -26, -1, -1)
	root.add_child(skip)
	root.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			_intro_end())
	var tw := create_tween()
	_intro_tw = tw
	tw.tween_interval(0.5)
	tw.tween_property(studio, "modulate:a", 1.0, 0.9)
	tw.tween_interval(1.3)
	tw.tween_property(studio, "modulate:a", 0.0, 0.7)
	tw.tween_interval(0.4)
	tw.tween_property(mark, "modulate:a", 1.0, 0.9)
	tw.tween_callback(func(): Sfx.play("flick", 0.45))
	tw.tween_property(mark, "glow", 1.0, 0.5)
	tw.tween_property(t1, "modulate:a", 1.0, 0.9)
	tw.parallel().tween_property(t2, "modulate:a", 1.0, 1.3)
	tw.tween_interval(0.4)
	tw.tween_property(t3, "modulate:a", 1.0, 1.0)
	tw.tween_interval(2.4)
	tw.tween_callback(_intro_end)


func _intro_end() -> void:
	if stage != "intro":
		return
	stage = "intro_end"
	if _intro_tw and _intro_tw.is_valid():
		_intro_tw.kill()
	fade(show_title)


## 작업 표시줄 · 창 아이콘: 게임 안에 들어 있는 그림으로 직접 정한다
func _set_window_icon() -> void:
	if OS.has_feature("web") or OS.has_feature("mobile"):
		return
	var tex = load("res://assets/tex/icon.png")
	if not (tex is Texture2D):
		return
	var img: Image = tex.get_image()
	if img == null:
		return
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	img.resize(64, 64, Image.INTERPOLATE_LANCZOS)
	DisplayServer.set_icon(img)


# ───────────────────────────── 타이틀
func _unlocked(i: int) -> bool:
	if OS.is_debug_build() and OS.get_cmdline_user_args().has("--all"):
		return true
	# 앞 장을 마쳤거나, 이 장을 한 번이라도 끝냈으면 열린다
	return i == 0 or save.done.has(EPISODES[i - 1].id) or save.done.has(EPISODES[i].id)


## 시작 화면 배경: 카메라가 방을 왼쪽에서 오른쪽으로 훑고 나면 어두워졌다가 다음 장의 방으로 넘어간다
func title_input_recent() -> bool:
	return stage == "title" and Time.get_ticks_msec() - title_input_ms < TITLE_INPUT_QUIET_MS


func _title_bg_stop() -> void:
	if is_instance_valid(title_next):
		title_next.cancel_background()
	title_next = null
	title_swapping = false


func _title_bg_tick() -> void:
	if stage != "title":
		if title_next != null or title_swapping:
			_title_bg_stop()
		return
	if world == null or not world.has_method("shot_left") or title_swapping or not is_instance_valid(title_fade):
		return
	if title_next == null:
		if world.t > 0.05:
			title_next = RoomScript.new()
			add_child(title_next)
			title_next.build_background(EPISODES[(title_i + 1) % EPISODES.size()], _new_state())
		return
	if title_next.bg_done and world.shot_left() <= TITLE_FADE_OUT and not title_input_recent():
		title_swapping = true
		var tw := title_fade.create_tween()
		tw.tween_property(title_fade, "color:a", 1.0, TITLE_FADE_OUT)
		tw.tween_callback(_title_bg_swap)
		tw.tween_interval(0.12)
		tw.tween_property(title_fade, "color:a", 0.0, TITLE_FADE_IN)
		tw.tween_callback(func(): title_swapping = false)


func _title_bg_swap() -> void:
	if stage != "title" or not is_instance_valid(title_next):
		return
	world.queue_free()
	world = title_next
	title_next = null
	title_i = (title_i + 1) % EPISODES.size()
	world.show_background()
	apply_view()


func show_title() -> void:
	stage = "title"
	_unpause()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if board:
		board.queue_free()
		board = null
	_title_bg_stop()
	var pv := RoomScript.new()
	_set_world(pv)
	pv.setup(EPISODES[title_i], _new_state(), true)
	var root := _new_screen()
	title_fade = ColorRect.new()
	title_fade.color = Color(0, 0, 0, 0)
	Ui.full(title_fade)
	title_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(title_fade)
	var shade := TextureRect.new()
	var gt := GradientTexture2D.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.42, 1.0])
	g.colors = PackedColorArray([Color(0, 0, 0, 0.92), Color(0, 0, 0, 0.66), Color(0, 0, 0, 0.18)])
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(1, 0)
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	Ui.full(shade)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	# 왼쪽: 제목 · 의뢰 서류철 · 메뉴
	var col := Ui.vbox(0)
	Ui.pin(col, 0, 0, 96, 84)
	col.add_child(Ui.label("특수청소부의 기록", 18, Color("a39b8e"), Ui.serif))
	# 큰 제목 글자는 줄 높이보다 위로 올라오므로 간격을 둔다
	col.add_child(Ui.gap(14))
	col.add_child(Ui.shadow(Ui.label("마지막 방", 84, Color("efe9df"), Ui.serif_b)))
	col.add_child(Ui.gap(28))
	if title_sel < 0 or title_sel >= EPISODES.size():
		title_sel = _title_default_sel()
	# 의뢰 서류철: 한 장짜리 작업 일지. 머리에 끝낸 의뢰 수, 아래로 의뢰가 한 줄씩
	var ps := Ui.paper_box(false, 0)
	ps.content_margin_top = 18
	ps.content_margin_bottom = 6
	var sheet := Ui.panel(ps)
	var sv := Ui.vbox(0)
	var head := Ui.hbox(0)
	var hm := MarginContainer.new()
	for k in [["margin_left", 22], ["margin_right", 24], ["margin_bottom", 10]]:
		hm.add_theme_constant_override(k[0], k[1])
	head.add_child(Ui.expand(Ui.label("의뢰 서류철", 13, Ui.INK_DIM, Ui.spaced)))
	var nd := 0
	for E in EPISODES:
		if save.done.has(E.id):
			nd += 1
	head.add_child(Ui.label("끝낸 의뢰  %d / %d" % [nd, EPISODES.size()], 13, Ui.INK_DIM, Ui.sans))
	hm.add_child(head)
	sv.add_child(hm)
	sv.add_child(Ui.rule(0.45, 2))
	T_ = {"tabs": []}
	for i in EPISODES.size():
		var t := _case_tab(i)
		sv.add_child(t)
		T_.tabs.append(t)
	sheet.add_child(sv)
	col.add_child(sheet)
	col.add_child(Ui.gap(30))
	root.add_child(col)
	# 오른쪽 위: 그림이 붙은 메뉴 한 줄 (끝내기는 가는 줄로 떼어 둔다. 기록 지우기는 설정 → 기록에)
	var nav := Ui.hbox(22)
	Ui.pin(nav, 1, 0, -56, 30, -1, 1)
	for m in [["설정", "settings", open_settings], ["조작법", "help", open_help], ["기록 보관소", "archive", func(): open_archive(-1)], ["업데이트 노트", "notes", open_updates], ["다른 앱", "apps", open_apps], ["만든 사람들", "credits", func(): fade(show_credits)]]:
		var nb := Ui.NavButton.new(m[0], m[1])
		var cb: Callable = m[2]
		nb.pressed.connect(func():
			Sfx.play("ui", 0.5)
			cb.call())
		nb.dot = m[1] == "notes" and save.get("seen_notes", "") != VERSION
		nav.add_child(nb)
	if not OS.has_feature("web"):
		var sep := ColorRect.new()
		sep.color = Color(1, 1, 1, 0.22)
		sep.custom_minimum_size = Vector2(1, 22)
		sep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nav.add_child(sep)
		var qb := Ui.NavButton.new("끝내기", "quit")
		qb.pressed.connect(func(): get_tree().quit())
		nav.add_child(qb)
	root.add_child(nav)
	# 오른쪽: 고른 의뢰서를 펼쳐 둔다
	var holder := Ui.vbox(0)
	Ui.pin(holder, 1, 0.5, -110, -10, -1, 0)
	T_.case = holder
	root.add_child(holder)
	_title_refresh()
	var cw := Ui.label("죽음, 고독사, 약물 오남용 같은 무거운 이야기를 다룹니다. 힘들 때는 언제든 쉬어 가세요.", 14, Color(1, 1, 1, 0.38), Ui.sans)
	Ui.pin(cw, 0, 1, 96, -34, 1, -1)
	root.add_child(cw)
	var ver := Ui.label(("v%s" % VERSION) if touch else ("v%s      F11  전체 화면" % VERSION), 13, Color(1, 1, 1, 0.3), Ui.sans)
	Ui.pin(ver, 1, 1, -30, -34, -1, -1)
	root.add_child(ver)
	if _needs_terms():
		open_terms(func(): show_title())
		return
	if not update_checked and not testing and settings.get("autoupdate", true):
		update_checked = true
		check_update(false)


# ───────────────────────────── 타이틀: 의뢰 서류철
var title_sel := -1
var T_ := {}


## 처음 고를 의뢰: 아직 끝내지 않은 열린 장 (다 끝냈으면 1장)
func _title_default_sel() -> int:
	for i in EPISODES.size():
		if _unlocked(i) and not save.done.has(EPISODES[i].id):
			return i
	return 0


## 작업 일지의 한 줄: 손글씨 번호 | 빨간 여백선 | 제목 · 장소 | 끝낸 의뢰는 등급 도장,
## 아직 안 맡은 의뢰는 빨간 펜 '새 의뢰', 잠긴 의뢰는 봉인. 줄 전체가 눌린다
func _case_tab(i: int) -> Button:
	var E: Dictionary = EPISODES[i]
	var open := _unlocked(i)
	var done = save.done.get(E.id)
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(500, 72)
	b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	var mk := Ui.Marker.new()
	mk.last = i == EPISODES.size() - 1
	Ui.full(mk)
	b.add_child(mk)
	var h := Ui.hbox(0)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Ui.full(h)
	h.offset_left = 18
	h.offset_right = -22
	var no := Ui.label("%02d" % int(E.no), 28, Ui.BLUE_INK if open else Color(Ui.INK, 0.32), Ui.hand)
	no.custom_minimum_size = Vector2(46, 0)
	no.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	no.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(no)
	var ml := ColorRect.new()
	ml.color = Color(Ui.RED, 0.42)
	ml.custom_minimum_size = Vector2(2, 0)
	ml.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(ml)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(18, 0)
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(sp)
	var tv := Ui.vbox(2)
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tv.add_child(Ui.label(E.title if open else "봉인된 의뢰", 21, Ui.INK if open else Color(Ui.INK, 0.42), Ui.serif_b))
	tv.add_child(Ui.label(E.place if open else "앞 장을 마치면 열린다", 13, Ui.INK_DIM if open else Color(Ui.INK, 0.36), Ui.sans))
	h.add_child(Ui.expand(tv))
	var st: Control
	if run_info().get("ep", "") == E.id:
		st = Ui.label("작업 중", 22, Ui.BLUE_INK, Ui.hand)
	elif done != null:
		st = Ui.RoundStamp.new(str(done.grade), 42.0)
	elif open:
		st = Ui.label("새 의뢰", 22, Color(Ui.RED, 0.85), Ui.hand)
	else:
		st = Ui.stamp("봉인", 13)
		st.modulate = Color(1, 1, 1, 0.7)
	st.rotation = deg_to_rad(-8)
	st.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(st)
	b.add_child(h)
	mk.num_cx = 18.0 + 23.0
	mk.x_from = 18.0 + 46.0 + 8.0
	b.pressed.connect(func(): _title_pick(i))
	b.mouse_entered.connect(func():
		if i != title_sel:
			mk.set_level(1))
	b.mouse_exited.connect(func(): mk.set_level(2 if i == title_sel else 0))
	b.set_meta("mk", mk)
	return b


func _title_pick(i: int) -> void:
	if stage != "title" or not T_.has("tabs") or i < 0 or i >= EPISODES.size():
		return
	if i != title_sel:
		Sfx.play("paper", 0.3)
	title_sel = i
	_title_refresh()


## 고른 의뢰에 동그라미와 형광펜을 긋고, 오른쪽에 의뢰서를 펼친다
func _title_refresh() -> void:
	for k in T_.tabs.size():
		var b: Button = T_.tabs[k]
		(b.get_meta("mk") as Ui.Marker).set_level(2 if k == title_sel else 0)
	var holder: VBoxContainer = T_.case
	Ui.clear(holder)
	var E: Dictionary = EPISODES[title_sel]
	var open := _unlocked(title_sel)
	var done = save.done.get(E.id)
	# 서류철 꼬리표
	var tab := Ui.panel(_folder_tab_style())
	tab.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tab.add_child(Ui.label("의뢰 %02d" % int(E.no), 13, Color("3a3128"), Ui.spaced))
	holder.add_child(tab)
	var sheet := Ui.panel(Ui.paper_box(false, 40))
	sheet.custom_minimum_size = Vector2(620, 0)
	var v := Ui.vbox(8)
	if open:
		var head := Ui.hbox(0)
		head.add_child(Ui.expand(Ui.label("작업 의뢰서", 14, Ui.INK_DIM, Ui.spaced)))
		head.add_child(Ui.label(str(E.get("date", "")), 14, Ui.INK_DIM, Ui.sans))
		v.add_child(head)
		v.add_child(Ui.label("%d장 · %s" % [int(E.no), E.title], 38, Ui.INK, Ui.serif_b))
		v.add_child(Ui.label(E.place, 19, Ui.INK_DIM, Ui.serif))
		v.add_child(Ui.rule(0.5, 2))
		var tg := Ui.label(str(E.get("tagline", "")), 30, Ui.BLUE_INK, Ui.hand, true)
		tg.custom_minimum_size = Vector2(540, 0)
		v.add_child(tg)
		v.add_child(Ui.gap(4))
		var B: Dictionary = E.get("brief", {})
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 22)
		grid.add_theme_constant_override("v_separation", 6)
		for kv in [["고인", B.get("deceased", "")], ["의뢰인", B.get("client", "")]]:
			grid.add_child(Ui.label(kv[0], 14, Ui.INK_DIM, Ui.sans))
			var val := Ui.label(kv[1], 17, Ui.INK, Ui.serif, true)
			val.custom_minimum_size = Vector2(440, 0)
			grid.add_child(val)
		v.add_child(grid)
		v.add_child(Ui.gap(8))
		v.add_child(Ui.rule(0.15))
		var foot := Ui.hbox(18)
		var run := run_info()
		var mine: bool = run.get("ep", "") == E.id
		var go: Button
		if mine:
			# 하던 작업: 어느 단계인지와 저장한 때를 적고 '이어 하기'를 먼저 둔다
			var dv := Ui.vbox(2)
			dv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			dv.add_child(Ui.label("하던 작업 · %s" % stage_name(run.stage), 17, Ui.INK, Ui.serif_b))
			dv.add_child(Ui.label(_run_when(run), 15, Ui.INK_DIM, Ui.sans))
			foot.add_child(Ui.expand(dv))
			go = Ui.form_button("이어 하기  ▸", 18, resume_run)
		elif done != null:
			var st := Ui.RoundStamp.new(str(done.grade), 76.0)
			st.rotation = deg_to_rad(-10)
			foot.add_child(st)
			var dv := Ui.vbox(2)
			dv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			dv.add_child(Ui.label("작업 완료 · 편지를 %s" % ("태웠다" if done.choice == "burn" else "전했다"), 17, Ui.INK, Ui.serif_b))
			dv.add_child(Ui.label("최고 %d점" % int(done.get("best", done.get("score", 0))), 15, Ui.INK_DIM, Ui.sans))
			foot.add_child(Ui.expand(dv))
			go = Ui.form_button("다시 맡기  ▸", 18, func(): _guard_run(E, func(): show_brief(E)))
		else:
			var nl := Ui.label("아직 맡지 않은 의뢰다.", 16, Ui.INK_DIM, Ui.serif)
			nl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			foot.add_child(Ui.expand(nl))
			go = Ui.form_button("이 의뢰 맡기  ▸", 18, func(): _guard_run(E, func(): show_brief(E)))
		go.custom_minimum_size = Vector2(170, 50)
		go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		foot.add_child(go)
		v.add_child(foot)
		# 아래 작은 줄: 처음부터 다시 · 사건 재구성만 · 기록 보관소
		var more := Ui.hbox(26)
		more.alignment = BoxContainer.ALIGNMENT_END
		if mine:
			more.add_child(Ui.button("처음부터 다시 맡기", 15, func(): _guard_run(E, func(): show_brief(E), true), Ui.sans, Ui.INK_DIM, Ui.RED))
		if done != null:
			more.add_child(Ui.button("사건 재구성만 다시 하기", 15, func(): _guard_run(E, func(): start_replay(E)), Ui.sans, Ui.INK_DIM, Ui.RED))
			more.add_child(Ui.button("기록 보관소에서 읽기", 15, func(): open_archive(title_sel), Ui.sans, Ui.INK_DIM, Ui.RED))
		if more.get_child_count() > 0:
			v.add_child(more)
	else:
		v.add_child(Ui.label("봉인된 의뢰", 14, Ui.INK_DIM, Ui.spaced))
		v.add_child(Ui.label("%d장 · ……" % int(E.no), 38, Ui.INK_DIM, Ui.serif_b))
		v.add_child(Ui.rule(0.5, 2))
		var lk := Ui.hbox(18)
		var lt := Ui.label("앞 장의 의뢰를 마치면 서류가 열린다.", 18, Ui.INK, Ui.serif, true)
		lt.custom_minimum_size = Vector2(380, 0)
		lt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		lk.add_child(Ui.expand(lt))
		var seal := Ui.stamp("봉인", 30)
		seal.rotation = deg_to_rad(-12)
		lk.add_child(seal)
		v.add_child(Ui.gap(10))
		v.add_child(lk)
		v.add_child(Ui.gap(10))
	sheet.add_child(v)
	holder.add_child(sheet)


func _folder_tab_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color("bfae8b")
	s.corner_radius_top_left = 6
	s.corner_radius_top_right = 6
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 6
	s.content_margin_bottom = 4
	return s


func _reset_save() -> void:
	confirm("기록을 모두 지울까?", "끝낸 장과 등급이 모두 사라진다. 지우기 전에 설정 → 기록에서 백업 코드를 만들어 두면 나중에 되살릴 수 있다.", ["지우지 않는다", "지금 기록을 그대로 둔다"], ["기록을 지운다", "끝낸 장과 등급이 사라지고 처음 상태가 된다"], true, func():
		# 끝낸 장 · 등급만 지우고 설정 · 이용 안내 동의 · 본 업데이트 노트는 남긴다
		var keep := {"done": {}}
		for k in ["terms_ok", "seen_notes"]:
			if save.has(k):
				keep[k] = save[k]
		save = keep
		write_save()
		title_sel = -1
		show_title())


# ───────────────────────────── 의뢰서
func show_brief(E: Dictionary) -> void:
	ep = E
	stage = "brief"
	var root := _new_screen()
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	Ui.full(dim)
	root.add_child(dim)
	var cc := CenterContainer.new()
	Ui.full(cc)
	root.add_child(cc)
	var paper := Ui.panel(Ui.paper_box(false, 46))
	paper.custom_minimum_size = Vector2(680, 0)
	var v := Ui.vbox(8)
	var head := Ui.hbox(0)
	head.add_child(Ui.expand(Ui.label("작업 의뢰서", 14, Ui.INK_DIM, Ui.spaced)))
	head.add_child(Ui.label(E.date, 14, Ui.INK_DIM, Ui.sans))
	v.add_child(head)
	var line := ColorRect.new()
	line.color = Color(Ui.INK, 0.22)
	line.custom_minimum_size = Vector2(0, 1)
	v.add_child(line)
	v.add_child(Ui.gap(6))
	var th := Ui.hbox(0)
	var tv := Ui.vbox(2)
	tv.add_child(Ui.label("%d장 · %s" % [int(E.no), E.title], 36, Ui.INK, Ui.serif_b))
	tv.add_child(Ui.label(E.place, 18, Ui.INK_DIM, Ui.serif))
	th.add_child(Ui.expand(tv))
	var st := Ui.stamp("접수", 26)
	st.rotation = deg_to_rad(-11)
	th.add_child(st)
	v.add_child(th)
	v.add_child(Ui.gap(10))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 9)
	var B: Dictionary = E.brief
	for kv in [["고인", B.deceased], ["직업", B.job], ["주소", B.address], ["발견 경위", B.found], ["경찰 소견", B.police], ["의뢰인", B.client]]:
		grid.add_child(Ui.label(kv[0], 14, Ui.INK_DIM, Ui.sans))
		var val := Ui.label(kv[1], 17, Ui.INK, Ui.serif, true)
		val.custom_minimum_size = Vector2(470, 0)
		grid.add_child(val)
	v.add_child(grid)
	v.add_child(Ui.gap(12))
	var q := Ui.label(B.note, 18, Color("5a4f40"), Ui.serif, true)
	q.custom_minimum_size = Vector2(580, 0)
	v.add_child(q)
	v.add_child(Ui.gap(14))
	v.add_child(Ui.label("① 현장 정리     ② 유품 조사     ③ 사건 재구성", 14, Ui.INK_DIM, Ui.sans))
	v.add_child(Ui.gap(16))
	var row := Ui.hbox(30)
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_child(Ui.ink_button("돌아가기", 19, show_title))
	row.add_child(Ui.ink_button("현장으로 간다  ▸", 22, enter_room))
	v.add_child(row)
	paper.add_child(v)
	cc.add_child(paper)


func _new_state() -> Dictionary:
	return {"sorted": {}, "kept": [], "err": {"kept_trash": 0, "lost_keep": 0}, "clues": [], "stains": {}, "spots": {}, "opened": {}, "phone_unlocked": false, "answers": [], "choice": "", "clean_pct": 0.0, "t1": 0.0, "t2": 0.0, "t3": 0.0}


## 저장된 작업이 있는데 다른 의뢰(또는 같은 의뢰를 처음부터)를 맡으면, 저장된 작업이 지워진다고 먼저 묻는다
func _guard_run(E: Dictionary, cb: Callable, fresh := false) -> void:
	var run := run_info()
	if run.is_empty() or (run.ep == E.id and not fresh):
		cb.call()
		return
	var R := _ep_by_id(run.ep)
	var what := "%d장 「%s」 %s" % [int(R.get("no", 0)), R.get("title", ""), stage_name(run.stage)]
	confirm("저장된 작업이 지워진다", "%s까지 해 둔 작업이 저장되어 있다. 새로 맡으면 그 작업은 사라진다." % what, ["그대로 둔다", "저장된 작업을 남겨 두고 돌아간다"], ["지우고 새로 맡는다", "저장된 작업을 지우고 이 의뢰를 시작한다"], true, func():
		drop_run()
		cb.call())


## 저장한 때: "오늘 14:05 저장" / "11월 28일 저장"
func _run_when(run: Dictionary) -> String:
	var at := int(run.get("at", 0))
	if at <= 0:
		return "저장된 곳부터 이어서 한다"
	var tz := int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var d := Time.get_datetime_dict_from_unix_time(at + tz)
	var now := Time.get_datetime_dict_from_unix_time(int(Time.get_unix_time_from_system()) + tz)
	if d.year == now.year and d.month == now.month and d.day == now.day:
		return "오늘 %02d:%02d에 저장했다" % [d.hour, d.minute]
	return "%d월 %d일 %02d:%02d에 저장했다" % [d.month, d.day, d.hour, d.minute]


# ───────────────────────────── 1단계
func enter_room() -> void:
	S = _new_state()
	fade(func():
		_new_screen()
		var r := RoomScript.new()
		_set_world(r)
		r.setup(ep, S, false)
		stage = "room"
		first_entry = true
		save_run()
		show_pause(true))


## 저장해 둔 작업을 그 단계부터 다시 연다
func resume_run() -> void:
	var run := run_info()
	var E := _ep_by_id(str(run.get("ep", "")))
	if run.is_empty() or E.is_empty():
		drop_run()
		show_title()
		return
	ep = E
	S = (run.S as Dictionary).duplicate(true)
	Sfx.play("paper", 0.4)
	fade(func():
		_clear_texts()
		match str(run.stage):
			"room":
				_new_screen()
				var r := RoomScript.new()
				_set_world(r)
				r.setup(ep, S, false)
				if run.get("room") is Dictionary:
					r.restore(run.room)
				stage = "room"
				first_entry = false
				show_pause(false, true)
			"inspect":
				_start_inspect()
			_:
				_start_board(run.get("board", {"phase": "q"}))
		)


## 끝낸 의뢰의 사건 재구성만 다시: 그때 모은 단서 · 유품으로 바로 3단계. 점수와 등급은 그대로 둔다
func start_replay(E: Dictionary) -> void:
	var d = save.done.get(E.id)
	if d == null:
		return
	ep = E
	S = _new_state()
	S.replay = true
	var clues: Array = d.get("clues", [])
	if clues.is_empty():
		clues = ep.clues.keys()
	S.clues = clues.duplicate()
	var kept: Array = d.get("kept", [])
	if kept.is_empty():
		for it in ep.items:
			if it.kind != "trash":
				kept.append(it.id)
	S.kept = kept.duplicate()
	Sfx.play("paper", 0.4)
	fade(func(): _start_board({}))


const BLUR_SHADER := "shader_type canvas_item;\nuniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;\nuniform float lod = 3.2;\nuniform float dim = 0.26;\nvoid fragment() {\n\tvec3 c = textureLod(screen_tex, SCREEN_UV, lod).rgb;\n\tfloat g = dot(c, vec3(0.299, 0.587, 0.114));\n\tc = mix(vec3(g), c, 0.5) * dim;\n\tCOLOR = vec4(c, 1.0);\n}"


## 멈춤 화면에서는 방 HUD · 자막 · 쪽지를 숨긴다
func _room_overlays(show: bool) -> void:
	if world and stage == "room" and world.get("hud"):
		world.hud.visible = show
	say_panel.visible = show
	note_panel.visible = show
	toast_box.visible = show


## 메뉴 한 줄: 작업 일지의 줄처럼 줄 전체가 눌린다. press면 누르는 순간, 아니면 뗄 때 동작한다 (확인 창)
func _pause_row(i: int, title: String, desc: String, cb: Callable, last: bool, press := true, ink := Ui.INK) -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS if press else BaseButton.ACTION_MODE_BUTTON_RELEASE
	b.set_meta("label", title)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(0, 68)
	var mk := Ui.Marker.new()
	mk.last = last
	Ui.full(mk)
	b.add_child(mk)
	var h := Ui.hbox(0)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Ui.full(h)
	h.offset_left = 18
	h.offset_right = -22
	var no := Ui.label("%02d" % (i + 1), 28, Ui.BLUE_INK, Ui.hand)
	no.custom_minimum_size = Vector2(46, 0)
	no.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	no.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(no)
	var ml := ColorRect.new()
	ml.color = Color(Ui.RED, 0.42)
	ml.custom_minimum_size = Vector2(2, 0)
	ml.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(ml)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(18, 0)
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(sp)
	var tv := Ui.vbox(2)
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tv.add_child(Ui.label(title, 22, ink, Ui.serif_b))
	if desc != "":
		tv.add_child(Ui.label(desc, 13, Ui.INK_DIM, Ui.sans))
	h.add_child(Ui.expand(tv))
	b.add_child(h)
	b.mouse_entered.connect(func(): mk.set_level(2))
	b.mouse_exited.connect(func(): mk.set_level(0))
	b.pressed.connect(func():
		Sfx.play("ui", 0.5)
		cb.call())
	return b


func _pause_stat(box: VBoxContainer, what: String, value: String) -> void:
	var r := Ui.hbox(0)
	r.custom_minimum_size = Vector2(0, 40)
	var w := Ui.label(what, 16, Ui.INK_DIM, Ui.sans)
	w.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(Ui.expand(w))
	var l := Ui.label(value, 26, Ui.BLUE_INK, Ui.hand)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(l)
	box.add_child(r)
	box.add_child(Ui.DotRule.new())


## 멈춤 화면: 클립보드에 끼운 작업 일지 한 장. 왼쪽은 진행 상황과 메뉴, 오른쪽은 조작 안내
func show_pause(first := false, resumed := false) -> void:
	paused = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sfx.stop_loops()
	if world and world.has_method("release"):
		world.release()
	_room_overlays(false)
	if not first and not resumed:
		save_run()
	Ui.clear(pause_root)
	var bg := ColorRect.new()
	Ui.full(bg)
	var sh := Shader.new()
	sh.code = BLUR_SHADER
	var sm := ShaderMaterial.new()
	sm.shader = sh
	bg.material = sm
	pause_root.add_child(bg)
	var paper := Ui.ClipPaper.new()
	var v := Ui.vbox(6)
	var head := Ui.hbox(0)
	var hv := Ui.vbox(9)
	hv.add_child(Ui.label("현장 작업 일지", 14, Ui.INK_DIM, Ui.spaced))
	hv.add_child(Ui.label("현장 진입" if first else ("이어서 작업" if resumed else "잠시 멈춤"), 38, Ui.INK, Ui.serif_b))
	head.add_child(Ui.expand(hv))
	var where := Ui.label("%d장 · %s" % [int(ep.no), ep.place], 26, Ui.BLUE_INK, Ui.hand)
	where.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(where)
	v.add_child(head)
	v.add_child(Ui.rule(0.6, 2))
	v.add_child(Ui.gap(8))
	var cols := Ui.hbox(30)
	# 왼쪽: 진행 상황과 메뉴
	var left := Ui.vbox(0)
	left.custom_minimum_size = Vector2(500, 0)
	if first:
		left.add_child(Ui.label("방독 마스크를 쓰고, 문을 연다.", 27, Ui.BLUE_INK, Ui.hand))
		left.add_child(Ui.gap(6))
		var goal := Ui.label("얼룩에 소독약을 뿌리고 문질러 닦아 낸다.\n물건마다 유족에게 남길지, 버릴지 정한다.\n다 끝나면 현관으로 나간다.", 16, Ui.INK_DIM, Ui.sans, true)
		goal.add_theme_constant_override("line_spacing", 6)
		left.add_child(goal)
	elif world and world.has_method("_counts"):
		var c: Dictionary = world._counts()
		_pause_stat(left, "오염 제거", "%d / %d" % [c.sdone, c.stotal])
		_pause_stat(left, "유품 분류", "%d / %d" % [c.sorted, c.total])
		_pause_stat(left, "찾은 단서", str(S.clues.size()))
	left.add_child(Ui.gap(14))
	var items := [["작업 시작" if first else "계속하기", "문을 열고 현장으로 들어간다" if first else ("저장해 둔 곳에서 이어 간다" if resumed else "하던 작업으로 돌아간다"), hide_pause]]
	if not first:
		items.append(["보관함", "넣은 물건과 버린 물건을 살펴본다", open_inventory])
		items.append(["설정", "화면 · 소리 · 조작을 바꾼다", open_settings])
	items.append(["의뢰 목록으로 나가기", "작업을 저장하고 처음 화면으로 나간다. 나중에 이어 할 수 있다", quit_to_title])
	for i in items.size():
		left.add_child(_pause_row(i, items[i][0], items[i][1], items[i][2], i == items.size() - 1))
	cols.add_child(left)
	cols.add_child(Ui.vrule(0.2))
	# 오른쪽: 조작 안내
	var right := Ui.vbox(0)
	right.custom_minimum_size = Vector2(450, 0)
	right.add_child(Ui.label("조작 안내", 14, Ui.INK_DIM, Ui.spaced))
	right.add_child(Ui.gap(4))
	var crouch_txt := "누르고 있는 동안 숙이기" if settings.get("crouch_hold", true) else "누를 때마다 숙이기 · 일어서기"
	var rows := [[[key_name("fwd"), key_name("left"), key_name("back"), key_name("right")], "이동"], [["마우스"], "둘러보기"], [[key_name("hand"), key_name("spray"), key_name("scrub")], "손 · 소독 분무기 · 스크러버"], [["왼쪽 클릭 유지"], "도구 사용 · 스크러버는 누른 채 문지르기"], [[key_name("use")], "집어 보기 · 조사 · 보관함에 넣기"], [[key_name("trash")], "폐기"], [[key_name("drop"), "오른쪽 클릭"], "내려놓기"], [[key_name("flash")], "손전등"], [[key_name("inv")], "보관함 열기"], [[key_name("crouch")], crouch_txt]]
	if pad_mode:
		rows = [[["왼쪽 스틱"], "이동"], [["오른쪽 스틱"], "둘러보기 · 문지르기"], [["LB", "RB"], "도구 바꾸기"], [["RT"], "도구 사용"], [["A"], "집어 보기 · 조사 · 보관함에 넣기"], [["X"], "폐기"], [["B"], "내려놓기"], [["Y"], "손전등"], [["보기 버튼"], "보관함 열기"], [["L3"], "숙이기 · 일어서기"]]
	if touch:
		rows = [[["왼쪽 화면 끌기"], "이동"], [["오른쪽 화면 끌기"], "둘러보기"], [["손", "분무기", "스크러버"], "도구 바꾸기"], [["집기 · 뿌리기"], "누르고 있으면 도구 사용"], [["보관", "폐기"], "들고 있는 물건 분류"], [["내려놓기"], "제자리에 두기"], [["손전등"], "손전등 켜고 끄기"], [["보관함"], "넣은 물건 보기 · 꺼내기"], [["숙이기"], "숙이기 · 일어서기"]]
	for row in rows:
		var names := PackedStringArray(row[0])
		var one_char := true
		for k in names:
			if k.length() != 1:
				one_char = false
		var r := Ui.hbox(12)
		r.custom_minimum_size = Vector2(0, 41)
		var keys := Ui.label(("  " if one_char else " · ").join(names), 15, Ui.INK, Ui.sans_b)
		keys.custom_minimum_size = Vector2(132, 0)
		keys.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(keys)
		var d := Ui.label(row[1], 15, Ui.INK_DIM, Ui.sans)
		d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(Ui.expand(d))
		right.add_child(r)
		right.add_child(Ui.DotRule.new())
	cols.add_child(right)
	v.add_child(cols)
	if not touch or pad_mode:
		v.add_child(Ui.gap(4))
		v.add_child(Ui.label(("메뉴 버튼   " if pad_mode else "Esc   ") + ("작업 시작" if first else "계속하기"), 14, Ui.INK_DIM, Ui.sans))
	paper.add_child(v)
	var board := Ui.panel(Ui.board_box())
	board.add_child(paper)
	var center := CenterContainer.new()
	Ui.full(center)
	center.add_child(board)
	pause_root.add_child(center)
	pause_root.visible = true


func hide_pause() -> void:
	pause_root.visible = false
	_room_overlays(true)
	_unpause()
	if stage == "room":
		capture_mouse()
		if first_entry:
			first_entry = false
			for l in ep.intro:
				say(l, 3.8)
			if int(ep.no) == 1 and touch:
				say("왼쪽 화면을 끌어 걷고, 오른쪽 화면을 끌어 둘러본다.", 4.6)
				say("분무기로 얼룩에 소독약을 뿌리고, 스크러버로 문질러 닦는다.", 5.2)
				say("물건은 집기 버튼으로 들고, 보관할지 버릴지 정한다.", 4.6)
			elif int(ep.no) == 1 and pad_mode:
				say("[LB · RB]로 소독 분무기를 들고 [RT]로 소독약을 뿌린 뒤, 스크러버로 바꿔 [RT]를 누른 채 오른쪽 스틱으로 문질러 닦는다.", 6.0)
				say("물건은 [A]로 집어 보관할지 버릴지 정한다. 손전등은 [Y].", 4.6)
			elif int(ep.no) == 1:
				say("[%s] 소독 분무기로 얼룩에 소독약을 뿌리고, [%s] 스크러버로 문질러 닦는다." % [key_name("spray"), key_name("scrub")], 5.2)
				say("물건은 [%s]로 집어 보관할지 버릴지 정한다. 손전등은 [%s]." % [key_name("use"), key_name("flash")], 4.6)


func capture_mouse() -> void:
	if not touch:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _notification(what: int) -> void:
	# 안드로이드 뒤로 가기 = Esc
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_ESCAPE
		ev.keycode = KEY_ESCAPE
		ev.pressed = true
		Input.parse_input_event(ev)
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		focused = false
		if settings.get("bg_mute", false) and not touch:
			AudioServer.set_bus_mute(0, true)
		_left_window()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_RESUMED:
		focused = true
		AudioServer.set_bus_mute(0, Sfx.volume <= 0.001)
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_run()


## 다른 창 · 다른 앱으로 갔다: 하던 작업을 저장하고, 현장이면 멈춤 화면을 띄운다
func _left_window() -> void:
	if testing and not OS.get_cmdline_user_args().has("--focustest"):
		return
	save_run()
	if settings.get("auto_pause", true) and stage == "room" and not paused and not modal_open and world and not world.exiting:
		show_pause(false)


func _unpause() -> void:
	paused = false
	get_tree().paused = false


func finish_room() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	fade(func():
		_clear_texts()
		_start_inspect())


func _start_inspect() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_new_screen()
	var ins := InspectScript.new()
	_set_world(ins)
	stage = "inspect"
	ins.setup(ep, S)
	save_run()
	note("작업실", "보관함에 넣은 물건을 하나씩 돌려 보며 단서를 찾는다. 수상한 곳을 누르면 조사한다. 눈에 안 보이는 흔적은 UV 라이트로 비춰 본다.")


func _start_board(resume: Dictionary) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_clear_texts()
	_set_world(null)
	_new_screen()
	stage = "board"
	if board:
		board.queue_free()
	board = BoardScript.new()
	ui.add_child(board)
	board.setup(ep, S, resume)
	save_run()


# ───────────────────────────── 2·3단계
func go_board() -> void:
	if stage != "inspect":
		return
	if not world.has_letter():
		note("아직이다", "고인이 마지막으로 남긴 물건을 아직 찾지 못했다. 잠긴 것, 숨겨진 것을 더 살펴보자.")
		Sfx.play("error", 0.6)
		return
	var go := func():
		fade(func(): _start_board({}))
	var m: int = world.missing()
	if m > 0:
		confirm("아직 찾지 못한 단서가 %d개 있다." % m, "이대로 사건을 재구성할까?", ["더 조사한다", "작업실에서 유품을 더 살펴본다"], ["재구성한다", "지금까지 찾은 단서로 사건을 맞춰 본다"], false, go)
	else:
		go.call()


func quit_to_title() -> void:
	confirm("의뢰 목록으로 나갈까?", "지금까지 한 작업은 저장된다. 처음 화면에서 이 의뢰를 고르고 '이어 하기'를 누르면 여기서부터 다시 한다.", ["현장에 남는다" if stage == "room" else "계속한다", "나가지 않고 하던 작업을 그대로 이어 간다"], ["의뢰 목록으로 나간다", "작업을 저장하고 처음 화면으로 나간다"], false, func():
		save_run()
		pause_root.visible = false
		fade(func():
			_clear_texts()
			show_title()))


func _score() -> Dictionary:
	var clean: float = 25.0 * min(1.0, float(S.clean_pct))
	var sort: float = max(0.0, 25.0 - S.err.kept_trash * 2.0 - S.err.lost_keep * 5.0)
	var all := 0
	var found := 0
	for k in ep.clues:
		if not ep.clues[k].get("hint", false):
			all += 1
			if S.clues.has(k):
				found += 1
	var clues: float = 25.0 * found / max(1, all)
	var ded := 0.0
	var wrong := 0
	var ev := 0
	for a in S.answers:
		ded += max(0.0, 7.5 - 2.5 * a.wrong) + 2.5 * min(2, a.ev)
		wrong += int(a.wrong)
		ev += int(a.ev)
	var total := int(round(clean + sort + clues + ded))
	var grade := "S" if total >= 90 else ("A" if total >= 75 else ("B" if total >= 60 else "C"))
	return {"clean": clean, "sort": sort, "clues": clues, "ded": ded, "total": total, "grade": grade, "found": found, "all": all, "wrong": wrong, "ev": ev, "time": S.t1 + S.t2 + S.t3}


func finish_episode() -> void:
	var r := _score()
	var prev = save.done.get(ep.id)
	var seen := [S.choice]
	if prev != null:
		for c in prev.get("seen", [prev.get("choice", "")]):
			if str(c) in ["deliver", "burn"] and not seen.has(str(c)):
				seen.append(str(c))
	if S.get("replay", false) and prev != null:
		# 사건 재구성만 다시 했다: 등급 · 점수는 그대로, 고른 결말만 남긴다
		prev.choice = S.choice
		prev.seen = seen
	else:
		var best: int = r.total
		if prev != null:
			best = max(best, int(prev.get("best", prev.get("score", 0))))
		save.done[ep.id] = {"grade": r.grade, "score": r.total, "choice": S.choice, "best": best, "seen": seen, "clues": S.clues.duplicate(), "kept": S.kept.duplicate()}
	save.erase("run")
	write_save()
	fade(func():
		if board:
			board.queue_free()
			board = null
		stage = "result"
		_show_result(r))


func _show_result(r: Dictionary) -> void:
	var root := _new_screen()
	var bg := ColorRect.new()
	bg.color = Color("0b0b0c")
	Ui.full(bg)
	root.add_child(bg)
	var cc := CenterContainer.new()
	Ui.full(cc)
	root.add_child(cc)
	var paper := Ui.panel(Ui.paper_box(false, 48))
	paper.custom_minimum_size = Vector2(640, 0)
	var v := Ui.vbox(10)
	var head := Ui.hbox(0)
	var hv := Ui.vbox(2)
	hv.add_child(Ui.label("퇴근 기록", 14, Ui.INK_DIM, Ui.spaced))
	hv.add_child(Ui.label("%d장 · %s" % [int(ep.no), ep.title], 30, Ui.INK, Ui.serif_b))
	hv.add_child(Ui.label(ep.place, 17, Ui.INK_DIM, Ui.serif))
	head.add_child(Ui.expand(hv))
	var st := Ui.stamp(str(save.done.get(ep.id, {}).get("grade", r.grade)) if S.get("replay", false) else r.grade, 46)
	st.rotation = deg_to_rad(-9)
	head.add_child(st)
	v.add_child(head)
	v.add_child(Ui.gap(10))
	var mm := int(r.time) / 60
	var ss := int(r.time) % 60
	var errs: int = S.err.kept_trash + S.err.lost_keep
	var rows := [
		["현장 정리", "오염 %d%% 제거" % int(S.clean_pct * 100.0)],
		["유품 분류", ("실수 %d건" % errs + (" (유품 폐기 %d)" % S.err.lost_keep if S.err.lost_keep > 0 else "")) if errs > 0 else "실수 없음"],
		["유품 조사", "단서 %d / %d" % [r.found, r.all]],
		["사건 재구성", ("오답 %d번" % r.wrong if r.wrong > 0 else "오답 없음") + "  ·  결정적 근거 %d개" % r.ev],
		["작업 시간", "%d분 %02d초" % [mm, ss]],
		["점수", "%d점" % r.total]]
	if S.get("replay", false):
		var prev = save.done.get(ep.id, {})
		rows = [
			["사건 재구성", ("오답 %d번" % r.wrong if r.wrong > 0 else "오답 없음") + "  ·  결정적 근거 %d개" % r.ev],
			["등급 · 점수", "처음 기록 그대로 (%s등급 · 최고 %d점)" % [prev.get("grade", "C"), int(prev.get("best", 0))]]]
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 8)
	for kv in rows:
		grid.add_child(Ui.label(kv[0], 16, Ui.INK_DIM, Ui.sans))
		grid.add_child(Ui.label(kv[1], 18, Ui.INK, Ui.serif_b))
	v.add_child(grid)
	v.add_child(Ui.gap(14))
	v.add_child(Ui.label("고인의 편지 — %s에게 %s" % [ep.letter.to, "전하지 않고 태웠다." if S.choice == "burn" else "전했다."], 17, Ui.INK, Ui.serif, true))
	v.add_child(Ui.gap(4))
	var o := Ui.label(ep.outro, 18, Color("5a4f40"), Ui.serif, true)
	o.custom_minimum_size = Vector2(540, 0)
	v.add_child(o)
	v.add_child(Ui.gap(18))
	var row := Ui.hbox(0)
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_child(Ui.ink_button("퇴근한다  ▸", 22, _after_result))
	v.add_child(row)
	paper.add_child(v)
	cc.add_child(paper)
	Sfx.play("done", 0.6)


func _after_result() -> void:
	var all_done := true
	for E in EPISODES:
		if not save.done.has(E.id):
			all_done = false
	if all_done and not save.get("seen_final5", false):
		save.seen_final5 = true
		write_save()
		fade(_show_final)
		return
	fade(show_title)


func _show_final() -> void:
	stage = "final"
	_set_world(null)
	var root := _new_screen()
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	Ui.full(bg)
	root.add_child(bg)
	var cc := CenterContainer.new()
	Ui.full(cc)
	root.add_child(cc)
	var v := Ui.vbox(26)
	v.custom_minimum_size = Vector2(700, 0)
	var labels := []
	for line in FINAL_TEXT:
		var l := Ui.label(line, 24, Color("e6e1d8"), Ui.serif, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.modulate.a = 0.0
		v.add_child(l)
		labels.append(l)
	v.add_child(Ui.gap(20))
	for E in EPISODES:
		var d = save.done.get(E.id)
		var s := "%d장 · %s   —   %s" % [int(E.no), E.title, ("%s등급 · 편지를 %s" % [d.grade, "태웠다" if d.choice == "burn" else "전했다"]) if d != null else "-"]
		var l := Ui.label(s, 16, Color("9b9387"), Ui.sans)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.modulate.a = 0.0
		v.add_child(l)
		labels.append(l)
	var b := Ui.button("만든 사람들  ▸", 22, func(): fade(show_credits), Ui.serif_b)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.modulate.a = 0.0
	v.add_child(b)
	labels.append(b)
	cc.add_child(v)
	var tw := create_tween()
	for l in labels:
		tw.tween_property(l, "modulate:a", 1.0, 1.1)
		tw.tween_interval(0.5)


# ───────────────────────────── 공용 알림
func say(text: String, dur := 0.0) -> void:
	while say_q.size() > 2:
		say_q.pop_front()
	say_q.append([text, (dur if dur > 0.0 else max(2.4, text.length() * 0.085)) * float(settings.get("sub_t", 1.0))])


func note(title: String, text: String) -> void:
	note_t.text = title
	note_d.text = text
	note_t.add_theme_font_size_override("font_size", ts(14))
	note_d.add_theme_font_size_override("font_size", ts(19))
	note_d.custom_minimum_size = Vector2(510.0 * min(1.2, float(settings.get("text", 1.0))), 0)
	note_panel.custom_minimum_size = Vector2(560.0 * min(1.2, float(settings.get("text", 1.0))), 0)
	note_panel.reset_size()
	Ui.pin(note_panel, 0.5, 1, 0, -150, 0, -1)
	note_timer = (3.4 + text.length() / 20.0) * float(settings.get("sub_t", 1.0))
	create_tween().tween_property(note_panel, "modulate:a", 1.0, 0.2)


## 자막 바탕: 진하게 고르면 글자 뒤를 더 어둡게
func _sub_box() -> StyleBoxFlat:
	return Ui.dark_box(0.86 if settings.get("sub_bg", false) else 0.55, 16, 0.0)


func toast(text: String, clue := false) -> void:
	var p := Ui.panel(Ui.dark_box(0.9, 14, 0.12))
	var l := Ui.label(text, ts(16), Color("f1d6a8") if clue else Ui.TEXT, Ui.sans_b)
	p.add_child(l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_box.add_child(p)
	var tw := create_tween()
	tw.tween_interval(2.6 * float(settings.get("sub_t", 1.0)))
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)


func _clear_texts() -> void:
	say_q.clear()
	say_t = 0.0
	say_panel.modulate.a = 0.0
	note_timer = 0.0
	note_panel.modulate.a = 0.0
	say_panel.visible = true
	note_panel.visible = true
	toast_box.visible = true


func add_clue(id: String) -> void:
	if S.is_empty() or not ep.clues.has(id) or S.clues.has(id):
		return
	S.clues.append(id)
	var c: Dictionary = ep.clues[id]
	if stage != "inspect":
		toast(("메모 · " if c.get("hint", false) else "사건 노트에 적었다 · ") + c.t, true)
	Sfx.play("clue", 0.6)
	if world and world.has_method("refresh"):
		world.refresh()


func _process(dt: float) -> void:
	_title_bg_tick()
	# 하던 작업: 무언가 바뀌었으면 잠깐씩 저장한다
	if run_dirty and stage in ["room", "inspect", "board"]:
		run_t += dt
		if run_t >= RUN_EVERY:
			save_run()
	if say_t > 0.0:
		say_t -= dt
		if say_t <= 0.0:
			create_tween().tween_property(say_panel, "modulate:a", 0.0, 0.3)
	elif say_q.size() > 0 and not paused and (stage == "room" or stage == "inspect"):
		var s: Array = say_q.pop_front()
		say_label.text = s[0]
		var fs := ts(20)
		say_label.add_theme_font_size_override("font_size", fs)
		say_panel.add_theme_stylebox_override("panel", _sub_box())
		var tw: float = Ui.serif.get_string_size(s[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		say_label.custom_minimum_size = Vector2(min(tw + 8.0, 860.0 * fs / 20.0), 0)
		say_panel.reset_size()
		Ui.pin(say_panel, 0.5, 1, 0, -96, 0, -1)
		say_t = s[1]
		create_tween().tween_property(say_panel, "modulate:a", 1.0, 0.25)
	if note_timer > 0.0:
		note_timer -= dt
		if note_timer <= 0.0:
			create_tween().tween_property(note_panel, "modulate:a", 0.0, 0.3)


func _input(event: InputEvent) -> void:
	if stage == "title" and (event is InputEventMouse or event is InputEventKey or event is InputEventScreenTouch or event is InputEventScreenDrag):
		title_input_ms = Time.get_ticks_msec()
	if event is InputEventKey and event.pressed and not event.echo:
		if key_capture != "" and modal_open:
			_key_captured(event)
			get_viewport().set_input_as_handled()
			return
		if stage == "intro" and event.physical_keycode != KEY_F11:
			_intro_end()
			get_viewport().set_input_as_handled()
			return
		if event.physical_keycode == KEY_F11:
			settings.fullscreen = not settings.fullscreen
			_apply_settings()
			write_save()
			get_viewport().set_input_as_handled()
			return
		if modal_open:
			# 글자 칸에 쓰는 중이면 키는 그 칸으로 보낸다 (Esc만 빼고)
			if get_viewport().gui_get_focus_owner() is LineEdit and event.physical_keycode != KEY_ESCAPE:
				return
			if event.physical_keycode == KEY_ESCAPE:
				if not modal_locked:
					close_modal()
			elif modal_key_cb.is_valid():
				modal_key_cb.call(event)
			get_viewport().set_input_as_handled()
			return
		if event.physical_keycode == KEY_ESCAPE:
			if stage == "room":
				if pause_root.visible:
					hide_pause()
				elif not world.exiting:
					show_pause(false)
				get_viewport().set_input_as_handled()
			elif stage == "inspect" or stage == "board":
				quit_to_title()
				get_viewport().set_input_as_handled()
			elif stage == "credits":
				fade(show_title)
				get_viewport().set_input_as_handled()
		elif stage == "title" and T_.has("tabs"):
			# 의뢰 서류철: ↑ ↓ 로 고르고 Enter로 맡는다
			match event.physical_keycode:
				KEY_UP, KEY_W:
					_title_pick(wrapi(title_sel - 1, 0, EPISODES.size()))
					get_viewport().set_input_as_handled()
				KEY_DOWN, KEY_S:
					_title_pick(wrapi(title_sel + 1, 0, EPISODES.size()))
					get_viewport().set_input_as_handled()
				KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
					if _unlocked(title_sel):
						var E: Dictionary = EPISODES[title_sel]
						if run_info().get("ep", "") == E.id:
							resume_run()
						else:
							_guard_run(E, func(): show_brief(E))
					get_viewport().set_input_as_handled()


# ───────────────────────────── 만든 사람들
func show_credits() -> void:
	stage = "credits"
	_set_world(null)
	var root := _new_screen()
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	Ui.full(bg)
	root.add_child(bg)
	var v := Ui.vbox(10)
	v.custom_minimum_size = Vector2(760, 0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var add_line := func(text: String, size: int, color: Color, font: Font, gap_before: int):
		if gap_before > 0:
			v.add_child(Ui.gap(gap_before))
		var l := Ui.label(text, size, color, font, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size = Vector2(760, 0)
		v.add_child(l)
	var head := Color("c9a463")
	var body := Color("e6e1d8")
	var dim := Color("8f897f")
	add_line.call("마지막 방", 64, Color("efe9df"), Ui.serif_b, 0)
	add_line.call("특수청소부의 기록", 20, dim, Ui.serif, 0)
	v.add_child(Ui.gap(90))
	for role in ["제작", "기획", "시나리오", "디자인", "프로그래밍", "사운드", "QA"]:
		var r := Ui.hbox(36)
		r.alignment = BoxContainer.ALIGNMENT_CENTER
		var rl := Ui.label(role, 18, head, Ui.spaced)
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		rl.custom_minimum_size = Vector2(240, 0)
		rl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(rl)
		var nl := Ui.label("은율", 28, body, Ui.serif_b)
		nl.custom_minimum_size = Vector2(240, 0)
		r.add_child(nl)
		v.add_child(r)
	add_line.call("이야기", 16, head, Ui.spaced, 70)
	for E in EPISODES:
		add_line.call("%d장  %s — %s" % [int(E.no), E.title, E.place], 20, body, Ui.serif, 0)
	add_line.call("글꼴", 16, head, Ui.spaced, 70)
	add_line.call("나눔고딕 · 나눔명조 · 나눔손글씨 펜", 20, body, Ui.serif, 0)
	add_line.call("NAVER · SIL Open Font License 1.1", 15, dim, Ui.sans, 0)
	add_line.call("엔진", 16, head, Ui.spaced, 60)
	add_line.call("Godot Engine · MIT License", 20, body, Ui.serif, 0)
	add_line.call("이 게임에 나오는 인물과 사건은 모두 지어낸 이야기이며, 실제 인물이나 단체와 관계가 없습니다.", 16, dim, Ui.sans, 90)
	add_line.call("마음이 힘들 때는 혼자 견디지 마세요.", 16, dim, Ui.sans, 30)
	add_line.call("자살예방상담 109  ·  청소년상담 1388  ·  정신건강상담 1577-0199", 16, dim, Ui.sans, 0)
	add_line.call("플레이해 주셔서 고맙습니다.", 26, body, Ui.serif_b, 120)
	root.add_child(v)
	var vh := get_viewport().get_visible_rect().size
	v.position = Vector2((vh.x - 760.0) / 2.0, vh.y + 20.0)
	await get_tree().process_frame
	var total: float = v.size.y + vh.y + 40.0
	var tw := create_tween()
	tw.tween_property(v, "position:y", vh.y / 2.0 - v.size.y + 40.0, total / 55.0)
	tw.tween_interval(2.5)
	tw.tween_callback(func():
		if stage == "credits":
			fade(show_title))
	var skip := Ui.button("건너뛰기  Esc", 16, func(): fade(show_title), Ui.sans, Color(1, 1, 1, 0.45))
	Ui.pin(skip, 1, 1, -30, -26, -1, -1)
	root.add_child(skip)


# ───────────────────────────── 보관함
var inv_sel := ""


## 유품 보관함: 꼬리표를 고르면 오른쪽에 자세히 적히고, 꺼내면 처음 자리로 돌아간다
func open_inventory(quiet := false) -> void:
	if stage != "room" or world == null or not world.has_method("kept_items") or world.exiting:
		return
	if not quiet:
		Sfx.play("paper", 0.5)
	var kept: Array = world.kept_items()
	var bag: Array = world.trashed_items()
	var c: Dictionary = world._counts()
	var all := kept + bag
	if not all.any(func(x): return x.def.id == inv_sel):
		inv_sel = all[0].def.id if all.size() > 0 else ""
	var p := Ui.panel(Ui.paper_box(false, 40))
	var v := Ui.vbox(10)
	# 머리: 상자 이름표와 숫자 세 칸
	var head := Ui.hbox(22)
	var hv := Ui.vbox(0)
	hv.add_child(Ui.label("유품 보관함", 14, Ui.INK_DIM, Ui.spaced))
	hv.add_child(Ui.label("%d장 · %s" % [int(ep.no), ep.place], 28, Ui.INK, Ui.serif_b))
	head.add_child(Ui.expand(hv))
	for s in [["보관", kept.size()], ["폐기 봉투", bag.size()], ["남은 물건", c.total - c.sorted]]:
		var sv := Ui.vbox(0)
		sv.custom_minimum_size = Vector2(88, 0)
		sv.size_flags_vertical = Control.SIZE_SHRINK_END
		var nl := Ui.label(str(s[1]), 34, Ui.INK, Ui.serif_b)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sv.add_child(nl)
		var ll := Ui.label(s[0], 13, Ui.INK_DIM, Ui.spaced)
		ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sv.add_child(ll)
		head.add_child(sv)
	v.add_child(head)
	v.add_child(Ui.rule(0.6, 2))
	var body := Ui.hbox(26)
	# 왼쪽: 꼬리표 (보관함 · 폐기 봉투)
	var left := Ui.vbox(10)
	var tags := {}
	var detail := Ui.vbox(10)
	detail.custom_minimum_size = Vector2(300, 0)
	var pick := func(it) -> void:
		inv_sel = it.def.id
		for k in tags:
			tags[k].set_on(k == inv_sel)
		_inv_detail(detail, it)
	for sec in [["보관함 — 유족에게 전할 물건", kept, false], ["폐기 봉투 — 버린 물건", bag, true]]:
		left.add_child(Ui.label(sec[0], 16, Ui.INK, Ui.sans_b))
		var list: Array = sec[1]
		if list.is_empty():
			var e := Ui.Dashed.new()
			e.custom_minimum_size = Vector2(612, 0)
			var msg := "버린 물건이 없다."
			if not sec[2]:
				msg = "아직 넣은 물건이 없다. 물건을 집어 들고 [보관]을 고르면 여기 담긴다." if touch else "아직 넣은 물건이 없다. 물건을 E로 집어 들고 보관함에 넣으면 여기 담긴다."
			var el := Ui.label(msg, 15, Ui.INK_DIM, Ui.serif, true)
			el.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			e.add_child(el)
			left.add_child(e)
		else:
			var grid := GridContainer.new()
			grid.columns = 3
			grid.add_theme_constant_override("h_separation", 12)
			grid.add_theme_constant_override("v_separation", 12)
			for it in list:
				var tb := Ui.TagButton.new(it.def.name, sec[2])
				tb.set_on(it.def.id == inv_sel)
				var item = it
				tb.pressed.connect(func():
					Sfx.play("paper", 0.25)
					pick.call(item))
				tags[it.def.id] = tb
				grid.add_child(tb)
			left.add_child(grid)
		left.add_child(Ui.gap(6))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(630, min(get_viewport().get_visible_rect().size.y * 0.55, 470.0))
	sc.add_child(left)
	body.add_child(sc)
	body.add_child(Ui.vrule(0.2))
	body.add_child(detail)
	v.add_child(body)
	var sel = null
	for it in all:
		if it.def.id == inv_sel:
			sel = it
	_inv_detail(detail, sel)
	v.add_child(Ui.rule(0.15))
	var foot := Ui.hbox(24)
	var fl := Ui.label("꺼낸 물건은 처음 있던 자리로 돌아간다. 다시 집어서 분류하면 된다.", 14, Ui.INK_DIM, Ui.sans)
	var place: String = world.hidden_place()
	if world.hidden_left() > 0 and place != "":
		# 아직 열어 보지 않은 서랍 · 장롱 · 가방이 있으면 알려 준다 (열지 않고 나가면 안의 물건은 챙겨 간다)
		fl.text = "%s%s 아직 열어 보지 않았다. 안에 무언가 있을지도 모른다." % [place, world._obj_particle(place)]
		fl.add_theme_color_override("font_color", Ui.RED)
	fl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(Ui.expand(fl))
	if not touch:
		var kh := Ui.label("I · Tab  닫기", 13, Ui.INK_DIM, Ui.sans)
		kh.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		foot.add_child(kh)
	foot.add_child(Ui.ink_button("닫기", 21, func(): close_modal()))
	v.add_child(foot)
	p.add_child(v)
	open_modal(p)
	modal_key_cb = func(ev: InputEventKey):
		if ev.physical_keycode == KEY_I or ev.physical_keycode == KEY_TAB:
			close_modal()


## 고른 꼬리표의 자세한 내용과 꺼내기
func _inv_detail(box: VBoxContainer, it) -> void:
	Ui.clear(box)
	box.add_child(Ui.label("고른 물건", 14, Ui.INK_DIM, Ui.spaced))
	if it == null:
		var e := Ui.label("꼬리표를 고르면 여기에 적힌다.", 16, Ui.INK_DIM, Ui.serif, true)
		e.custom_minimum_size = Vector2(300, 0)
		box.add_child(e)
		return
	var nl := Ui.label(it.def.name, 26, Ui.INK, Ui.serif_b, true)
	nl.custom_minimum_size = Vector2(300, 0)
	box.add_child(nl)
	var dl := Ui.label(it.def.get("desc", ""), 17, Ui.INK, Ui.serif, true)
	dl.custom_minimum_size = Vector2(300, 0)
	box.add_child(dl)
	box.add_child(Ui.rule(0.15))
	box.add_child(Ui.label("지금 폐기 봉투에 있다" if S.sorted.get(it.def.id, "") == "trash" else "지금 보관함에 있다", 14, Ui.INK_DIM, Ui.sans))
	var b := Ui.form_button("꺼내서 제자리에 두기", 16, func():
		world.take_out(it)
		Sfx.play("pick", 0.6)
		toast("%s — 원래 자리에 돌려놓았다" % it.def.name)
		open_inventory(true))
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(b)


# ───────────────────────────── 업데이트 노트
func open_updates(back: Callable = Callable()) -> void:
	var first_view: bool = save.get("seen_notes", "") != VERSION
	save.seen_notes = VERSION
	write_save()
	Sfx.play("paper", 0.5)
	var p := Ui.panel(Ui.paper_box(false, 44))
	var v := Ui.vbox(10)
	v.add_child(Ui.label("업데이트 노트", 14, Ui.INK_DIM, Ui.spaced))
	v.add_child(Ui.label("마지막 방  v%s" % VERSION, 28, Ui.INK, Ui.serif_b))
	var line := ColorRect.new()
	line.color = Color(Ui.INK, 0.35)
	line.custom_minimum_size = Vector2(0, 2)
	v.add_child(line)
	var list := Ui.vbox(4)
	for i in UPDATES.size():
		var u: Dictionary = UPDATES[i]
		var h := Ui.hbox(14)
		h.add_child(Ui.label(u.v, 24, Ui.INK, Ui.serif_b))
		var dt := Ui.label(u.get("date", ""), 15, Ui.INK_DIM, Ui.sans)
		dt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(dt)
		if i == 0:
			var now := Ui.label("새로 나옴" if first_view else "지금 버전", 14, Ui.RED, Ui.sans_b)
			now.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(now)
		list.add_child(h)
		if u.has("title"):
			list.add_child(Ui.label(u.title, 18, Ui.INK, Ui.serif))
		for item in u.get("items", []):
			var r := Ui.hbox(10)
			var dot := Ui.label("·", 17, Ui.INK_DIM, Ui.sans_b)
			dot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			r.add_child(dot)
			var t := Ui.label(item, 16, Ui.INK, Ui.sans, true)
			t.custom_minimum_size = Vector2(580, 0)
			r.add_child(t)
			list.add_child(r)
		list.add_child(Ui.gap(18))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(640, min(get_viewport().get_visible_rect().size.y * 0.58, 520.0))
	sc.add_child(list)
	v.add_child(sc)
	v.add_child(_buttons_row([["닫기", func():
		if stage == "title":
			show_title()
		close_modal()]]))
	p.add_child(v)
	open_modal(p, back)


# ───────────────────────────── 이용 안내 · 약관
## 설치 프로그램이 없는 Android · Mac · 웹은 처음 켤 때(약관이 바뀌면 다시) 동의를 받는다
func _needs_terms() -> bool:
	if testing or TERMS.is_empty():
		return false
	if not (OS.has_feature("web") or OS.has_feature("android") or OS.has_feature("macos")):
		return false
	return str(save.get("terms_ok", "")) != str(TERMS.get("version", ""))


func open_terms(agree_cb: Callable = Callable(), back: Callable = Callable()) -> void:
	if TERMS.is_empty():
		return
	var p := Ui.panel(Ui.paper_box(false, 40))
	var v := Ui.vbox(8)
	v.add_child(Ui.label(TERMS.get("subtitle", "이용 안내"), 14, Ui.INK_DIM, Ui.spaced))
	v.add_child(Ui.label(TERMS.get("title", ""), 24, Ui.INK, Ui.serif_b))
	var line := ColorRect.new()
	line.color = Color(Ui.INK, 0.35)
	line.custom_minimum_size = Vector2(0, 2)
	v.add_child(line)
	var body := Ui.vbox(4)
	for o in TERMS.get("owner", []):
		body.add_child(Ui.label(o, 15, Ui.INK, Ui.sans_b))
	body.add_child(Ui.gap(4))
	var intro := Ui.label(TERMS.get("intro", "").replace("[동의함]", "[동의하고 시작]") if agree_cb.is_valid() else TERMS.get("intro", ""), 15, Ui.INK, Ui.sans, true)
	intro.custom_minimum_size = Vector2(600, 0)
	body.add_child(intro)
	var secs: Array = TERMS.get("sections", [])
	for i in secs.size():
		body.add_child(Ui.gap(8))
		body.add_child(Ui.label("%d. %s" % [i + 1, secs[i].h], 17, Ui.INK, Ui.serif_b))
		for it in secs[i].get("items", []):
			var r := Ui.hbox(8)
			var dot := Ui.label("·", 15, Ui.INK_DIM, Ui.sans_b)
			dot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			r.add_child(dot)
			var t := Ui.label(it, 14, Ui.INK, Ui.sans, true)
			t.custom_minimum_size = Vector2(580, 0)
			r.add_child(t)
			body.add_child(r)
	body.add_child(Ui.gap(8))
	body.add_child(Ui.label("적용일: %s" % TERMS.get("version", ""), 13, Ui.INK_DIM, Ui.sans))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(630, min(get_viewport().get_visible_rect().size.y * 0.6, 540.0))
	sc.add_child(body)
	v.add_child(sc)
	if agree_cb.is_valid():
		v.add_child(_buttons_row([["동의하지 않음", func():
			if OS.has_feature("web"):
				toast("동의해야 게임을 할 수 있습니다.")
			else:
				get_tree().quit()], ["동의하고 시작", func():
			save.terms_ok = str(TERMS.get("version", ""))
			write_save()
			close_modal()
			agree_cb.call(), 22]]))
	else:
		v.add_child(_buttons_row([["닫기", func(): close_modal()]]))
	p.add_child(v)
	open_modal(p, back)
	# 처음 켤 때의 동의 화면은 Esc · 뒤로 가기로 닫히지 않는다
	modal_locked = agree_cb.is_valid()


# ───────────────────────────── 모달
func open_modal(content: Control, on_close: Callable = Callable()) -> void:
	for c in modal_center.get_children():
		c.queue_free()
	modal_center.add_child(content)
	modal_root.visible = true
	modal_open = true
	modal_close_cb = on_close
	modal_key_cb = Callable()
	modal_locked = false
	if stage == "room":
		paused = true
		get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close_modal(silent := false) -> void:
	modal_root.visible = false
	modal_open = false
	modal_key_cb = Callable()
	for c in modal_center.get_children():
		c.queue_free()
	var cb := modal_close_cb
	modal_close_cb = Callable()
	if stage == "room" and not pause_root.visible:
		_unpause()
		capture_mouse()
	if cb.is_valid() and not silent:
		cb.call()


func _buttons_row(items: Array, on_paper := true) -> HBoxContainer:
	var row := Ui.hbox(30)
	row.alignment = BoxContainer.ALIGNMENT_END
	for it in items:
		row.add_child(Ui.ink_button(it[0], it[2] if it.size() > 2 else 19, it[1]) if on_paper else Ui.button(it[0], it[2] if it.size() > 2 else 19, it[1], Ui.serif_b))
	return row


## 확인 창: 고를 수 있는 두 가지를 줄마다 적고, 고르면 어떻게 되는지 한 줄씩 붙인다.
## stay = [이름, 설명] 지금 하던 일을 그대로 두는 쪽 (Esc와 같다), go = [이름, 설명] 실제로 하는 쪽.
## danger면 하는 쪽을 빨간 글씨로. 창이 뜨자마자 한 번 더 누른 것(두 번 누르기)은 받지 않는다
func confirm(title: String, text: String, stay: Array, go: Array, danger: bool, cb: Callable) -> void:
	var p := Ui.panel(Ui.paper_box(false, 38))
	p.custom_minimum_size = Vector2(560, 0)
	var v := Ui.vbox(8)
	v.add_child(Ui.label(Ui.keep_words(title), 26, Ui.INK, Ui.serif_b, true))
	v.add_child(Ui.label(Ui.keep_words(text), 17, Ui.INK_DIM, Ui.serif, true))
	v.add_child(Ui.gap(4))
	v.add_child(Ui.rule(0.6, 2))
	var armed := Time.get_ticks_msec() + 350
	var on_stay := func():
		if Time.get_ticks_msec() >= armed:
			close_modal()
	var on_go := func():
		if Time.get_ticks_msec() >= armed:
			close_modal(true)
			cb.call()
	v.add_child(_pause_row(0, stay[0], stay[1], on_stay, false, false))
	v.add_child(_pause_row(1, go[0], go[1], on_go, true, false, Ui.RED if danger else Ui.INK))
	if not touch:
		v.add_child(Ui.gap(2))
		v.add_child(Ui.label("Esc   " + str(stay[0]), 14, Ui.INK_DIM, Ui.sans))
	p.add_child(v)
	open_modal(p)


func open_help(back: Callable = Callable()) -> void:
	var p := Ui.panel(Ui.paper_box(false, 40))
	var v := Ui.vbox(10)
	v.add_child(Ui.label("작업 안내서", 14, Ui.INK_DIM, Ui.spaced))
	v.add_child(Ui.label("조작법", 30, Ui.INK, Ui.serif_b))
	v.add_child(Ui.rule(0.6, 2))
	var crouch_txt := "누르고 있는 동안 숙이기 (낮은 곳 얼룩 · 물건)" if settings.get("crouch_hold", true) else "누를 때마다 숙이기 · 일어서기 (낮은 곳 얼룩 · 물건)"
	var kb := [["1단계 · 현장 정리", ""], [move_keys() + " / 마우스", "이동 / 둘러보기"], ["%s · %s · %s, 휠" % [key_name("hand"), key_name("spray"), key_name("scrub")], "손 · 소독 분무기 · 스크러버"], ["왼쪽 버튼 누르고 있기", "도구 사용. 소독약을 먼저 뿌려야 잘 닦인다"], ["%s / %s / %s" % [key_name("use"), key_name("trash"), key_name("drop")], "집어 보기 · 보관 / 폐기 / 내려놓기"], ["%s (서랍 · 문)" % key_name("use"), "열기 · 닫기"], [key_name("flash"), "손전등"], [key_name("inv"), "보관함 열기 · 넣거나 버린 물건 다시 꺼내기"], [key_name("crouch"), crouch_txt], ["", ""], ["2단계 · 유품 조사", ""], ["끌기 / 휠", "돌려 보기 / 확대"], ["클릭", "수상한 곳 조사 · 뚜껑 열고 닫기"], ["%s / %s / %s" % [key_name("uv"), key_name("hint"), key_name("front")], "UV 라이트 / 단서 위치 / 정면"], ["", ""], ["3단계 · 사건 재구성", ""], ["쪽지 · 보기 선택", "답과 근거 단서(최대 2장)를 고른다"], ["", ""], ["Esc / F11", "멈춤 / 전체 화면"]]
	if touch:
		kb = [["1단계 · 현장 정리", ""], ["왼쪽 / 오른쪽 화면 끌기", "이동 / 둘러보기"], ["손 · 분무기 · 스크러버", "도구 바꾸기"], ["집기 · 뿌리기 · 문지르기", "누르고 있으면 도구 사용. 소독약을 먼저 뿌려야 잘 닦인다"], ["보관 / 폐기 / 내려놓기", "들고 있는 물건 분류"], ["집기 (서랍 · 문)", "열기 · 닫기"], ["손전등 · 멈춤", "오른쪽 · 왼쪽 위 버튼"], ["보관함", "넣거나 버린 물건 보기 · 다시 꺼내기 (왼쪽 위)"], ["숙이기", "눌러서 숙이기 · 일어서기 (왼쪽)"], ["", ""], ["2단계 · 유품 조사", ""], ["끌기 / 두 손가락", "돌려 보기 / 확대"], ["누르기", "수상한 곳 조사 · 뚜껑 열고 닫기"], ["UV · 단서 위치 · 정면", "화면 아래 버튼"], ["", ""], ["3단계 · 사건 재구성", ""], ["쪽지 · 보기 선택", "답과 근거 단서(최대 2장)를 고른다"]]
	var gp := [["게임패드 (Xbox 배치)", ""], ["왼쪽 스틱", "이동 · 메뉴에서는 화살표 움직이기"], ["오른쪽 스틱", "둘러보기 · 문지르기 · 유품 돌려 보기"], ["LB / RB", "도구 바꾸기"], ["RT 누르고 있기", "도구 사용"], ["A", "집어 보기 · 보관 · 열기 · 메뉴 누르기"], ["X / B", "폐기 / 내려놓기 · 뒤로"], ["Y", "손전등 · (유품 조사) UV 라이트"], ["보기 버튼", "보관함"], ["L3", "숙이기 · 일어서기"], ["LT / RT", "(유품 조사) 축소 / 확대"], ["X / R3", "(유품 조사) 단서 위치 / 정면"], ["메뉴 버튼", "멈춤"]]
	var cols := Ui.hbox(40)
	for list in ([kb, gp] if not touch else [kb]):
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 28)
		grid.add_theme_constant_override("v_separation", 7)
		grid.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		for kv in list:
			var head: bool = kv[1] == "" and kv[0] != ""
			grid.add_child(Ui.label(kv[0], 18 if head else 16, Ui.INK, Ui.serif_b if head else Ui.sans_b))
			grid.add_child(Ui.label(kv[1], 16, Ui.INK_DIM, Ui.sans))
		if cols.get_child_count() > 0:
			cols.add_child(Ui.vrule(0.2))
		cols.add_child(grid)
	v.add_child(cols)
	v.add_child(Ui.gap(4))
	var row := Ui.hbox(30)
	row.alignment = BoxContainer.ALIGNMENT_END
	if not touch:
		row.add_child(Ui.ink_button("키 바꾸기", 19, func(): open_keys(func(): open_help(back))))
	row.add_child(Ui.ink_button("닫기", 19, func(): close_modal()))
	v.add_child(row)
	p.add_child(v)
	open_modal(p, back)


# ───────────────────────────── 기록 보관소
## 끝낸 의뢰의 의뢰서 · 사건 재구성 · 고인의 편지 · 결말 · 모은 단서를 다시 읽는다
const ARCH_SECTIONS := [["brief", "의뢰서"], ["recon", "사건 재구성"], ["letter", "고인의 편지"], ["deliver", "편지를 전한 결말"], ["burn", "편지를 태운 결말"], ["clues", "모은 단서"]]
var arch_i := -1
var arch_sec := "recon"


func open_archive(i := -1) -> void:
	if i >= 0:
		arch_i = i
	if arch_i < 0 or not save.done.has(EPISODES[arch_i].id):
		arch_i = -1
		for k in EPISODES.size():
			if save.done.has(EPISODES[k].id):
				arch_i = k
				break
	Sfx.play("paper", 0.4)
	var p := Ui.panel(Ui.paper_box(false, 40))
	var v := Ui.vbox(10)
	var head := Ui.hbox(0)
	var hv := Ui.vbox(6)
	hv.add_child(Ui.label("특수청소부의 기록", 14, Ui.INK_DIM, Ui.spaced))
	hv.add_child(Ui.label("기록 보관소", 30, Ui.INK, Ui.serif_b))
	head.add_child(Ui.expand(hv))
	var nd := 0
	for E in EPISODES:
		if save.done.has(E.id):
			nd += 1
	var cnt := Ui.label("보관한 기록  %d / %d" % [nd, EPISODES.size()], 14, Ui.INK_DIM, Ui.sans)
	cnt.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(cnt)
	v.add_child(head)
	v.add_child(Ui.rule(0.6, 2))
	var cols := Ui.hbox(26)
	# 왼쪽: 의뢰 목록과 읽을 거리
	var left := Ui.vbox(0)
	left.custom_minimum_size = Vector2(300, 0)
	for k in EPISODES.size():
		var E: Dictionary = EPISODES[k]
		var d = save.done.get(E.id)
		var idx := k
		var row := _arch_row("%02d" % int(E.no), E.title if d != null else "아직 끝내지 않은 의뢰", (E.place if d != null else "끝내면 여기에 기록이 남는다"), k == arch_i, d != null, func():
			arch_i = idx
			open_archive())
		left.add_child(row)
	left.add_child(Ui.gap(16))
	if arch_i >= 0:
		var E: Dictionary = EPISODES[arch_i]
		var d: Dictionary = save.done[E.id]
		var seen: Array = d.get("seen", [d.get("choice", "deliver")])
		left.add_child(Ui.label("읽을 거리", 13, Ui.INK_DIM, Ui.spaced))
		left.add_child(Ui.gap(4))
		for sec in ARCH_SECTIONS:
			var locked: bool = sec[0] in ["deliver", "burn"] and not seen.has(sec[0])
			var b := Ui.InkChoice.new(sec[1] + ("  · 아직 못 본 결말" if locked else ""))
			b.set_on(arch_sec == sec[0])
			b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			b.custom_minimum_size.y = 40
			if locked:
				b.modulate = Color(1, 1, 1, 0.55)
			var key: String = sec[0]
			b.pressed.connect(func():
				if arch_sec != key:
					arch_sec = key
					open_archive())
			left.add_child(b)
	cols.add_child(left)
	cols.add_child(Ui.vrule(0.2))
	# 오른쪽: 읽는 칸
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(660, 560)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var body := Ui.vbox(14)
	body.custom_minimum_size = Vector2(630, 0)
	sc.add_child(body)
	cols.add_child(sc)
	v.add_child(cols)
	if arch_i < 0:
		var empty := Ui.label("아직 끝낸 의뢰가 없다. 의뢰를 하나 끝내면 그 이야기가 여기에 남는다.", ts(20), Ui.INK_DIM, Ui.serif, true)
		empty.custom_minimum_size = Vector2(620, 0)
		body.add_child(empty)
	else:
		_arch_body(body, EPISODES[arch_i])
	v.add_child(_buttons_row([["닫기", func(): close_modal(), 21]]))
	p.add_child(v)
	open_modal(p)


func _arch_row(no: String, title: String, sub: String, on: bool, open: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = not open
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if open else Control.CURSOR_ARROW
	b.custom_minimum_size = Vector2(300, 58)
	var mk := Ui.Marker.new()
	Ui.full(mk)
	mk.set_level(2 if on else 0)
	b.add_child(mk)
	var h := Ui.hbox(12)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Ui.full(h)
	h.offset_left = 8
	var n := Ui.label(no, 24, Ui.BLUE_INK if open else Color(Ui.INK, 0.3), Ui.hand)
	n.custom_minimum_size = Vector2(36, 0)
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(n)
	var tv := Ui.vbox(1)
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tv.add_child(Ui.label(title, 17, Ui.INK if open else Color(Ui.INK, 0.4), Ui.serif_b))
	tv.add_child(Ui.label(sub, 12, Ui.INK_DIM if open else Color(Ui.INK, 0.35), Ui.sans))
	h.add_child(Ui.expand(tv))
	b.add_child(h)
	mk.num_cx = 8.0 + 18.0
	mk.x_from = 8.0 + 36.0 + 8.0
	b.mouse_entered.connect(func():
		if open and not on:
			mk.set_level(1))
	b.mouse_exited.connect(func(): mk.set_level(2 if on else 0))
	b.pressed.connect(func():
		Sfx.play("paper", 0.3)
		cb.call())
	return b


func _arch_text(box: VBoxContainer, text: String, size := 20, font: Font = null, color := Ui.INK) -> void:
	var l := Ui.label(text, ts(size), color, font if font else Ui.serif, true)
	l.custom_minimum_size = Vector2(620, 0)
	box.add_child(l)


func _arch_body(box: VBoxContainer, E: Dictionary) -> void:
	var d: Dictionary = save.done[E.id]
	var title := ""
	for sec in ARCH_SECTIONS:
		if sec[0] == arch_sec:
			title = sec[1]
	box.add_child(Ui.label("%d장 · %s" % [int(E.no), E.title], 15, Ui.INK_DIM, Ui.sans))
	box.add_child(Ui.label(title, 28, Ui.INK, Ui.serif_b))
	match arch_sec:
		"brief":
			var B: Dictionary = E.brief
			var grid := GridContainer.new()
			grid.columns = 2
			grid.add_theme_constant_override("h_separation", 22)
			grid.add_theme_constant_override("v_separation", 9)
			for kv in [["고인", B.deceased], ["직업", B.job], ["주소", B.address], ["발견 경위", B.found], ["경찰 소견", B.police], ["의뢰인", B.client]]:
				grid.add_child(Ui.label(kv[0], 14, Ui.INK_DIM, Ui.sans))
				var val := Ui.label(kv[1], ts(17), Ui.INK, Ui.serif, true)
				val.custom_minimum_size = Vector2(500, 0)
				grid.add_child(val)
			box.add_child(grid)
			_arch_text(box, B.note, 18, Ui.serif, Color("5a4f40"))
		"recon":
			for l in E.recon:
				_arch_text(box, l)
		"letter":
			box.add_child(Ui.label("받는 사람 · %s" % E.letter.to, 15, Ui.INK_DIM, Ui.sans))
			var doc: Dictionary = E.docs[E.letter.doc]
			_arch_text(box, doc.body, 29, Ui.hand, Ui.BLUE_INK)
		"deliver", "burn":
			var seen: Array = d.get("seen", [d.get("choice", "deliver")])
			if not seen.has(arch_sec):
				_arch_text(box, "아직 보지 않은 결말이다. 이 의뢰의 사건 재구성을 다시 하면서 편지를 %s 이 결말을 읽을 수 있다." % ("전하면" if arch_sec == "deliver" else "태우면"), 18, Ui.serif, Ui.INK_DIM)
				var go := Ui.form_button("사건 재구성만 다시 하기  ▸", 16, func():
					close_modal(true)
					_guard_run(E, func(): start_replay(E)))
				go.custom_minimum_size = Vector2(240, 46)
				go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
				box.add_child(go)
			else:
				for l in E.endings[arch_sec]:
					_arch_text(box, l)
				box.add_child(Ui.rule(0.2))
				_arch_text(box, E.outro, 18, Ui.serif, Color("5a4f40"))
		"clues":
			var ids: Array = d.get("clues", [])
			var all := []
			for k in E.clues:
				if not E.clues[k].get("hint", false):
					all.append(k)
			if ids.is_empty():
				box.add_child(Ui.label("이 기록에는 모은 단서가 적혀 있지 않다. 다시 맡아서 끝내면 그때 모은 단서가 남는다.", 15, Ui.INK_DIM, Ui.sans, true))
				ids = all
			else:
				var got := ids.filter(func(x): return all.has(x)).size()
				box.add_child(Ui.label("찾은 단서  %d / %d" % [got, all.size()], 15, Ui.INK_DIM, Ui.sans))
			for id in ids:
				if not E.clues.has(id):
					continue
				var c: Dictionary = E.clues[id]
				box.add_child(Ui.label(c.t, ts(18), Ui.INK, Ui.serif_b, true))
				var dl := Ui.label(c.d, ts(16), Color("4a4238"), Ui.serif, true)
				dl.custom_minimum_size = Vector2(620, 0)
				box.add_child(dl)


# ───────────────────────────── 은율이의 다른 앱
## 누르면 브라우저(웹 버전은 새 탭)에서 열린다. icon: assets/tex/apps 의 그 앱 아이콘
const APPS := [
	{"id": "lastroom", "name": "마지막 방", "about": "고인이 남긴 방을 치우고, 남겨진 물건으로 마지막 이야기를 듣는 1인칭 추리 게임", "url": "https://eunyool10.github.io/LastRoom/", "here": true},
	{"id": "aihub", "name": "AI Hub", "about": "분야별로 정리한 AI 도구를 검색하고 비교하는 AI 도구 모음", "url": "https://eunyool10.github.io/AI-Hub-By-EunYool/"},
	{"id": "calendar", "name": "창의경영고 학사 달력", "about": "시험, 학교 일정, 휴일을 한눈에 보는 창의경영고등학교 학사 달력", "url": "https://eunyool10.github.io/changui-academic-calendar/"},
	{"id": "lostfound", "name": "창의경영고 분실물 센터", "about": "분실물 · 습득물을 사진과 함께 올리고, 주인과 주운 사람이 바로 채팅하는 앱", "url": "https://eunyool10.github.io/changui-lost-found/"},
	{"id": "ktai", "name": "AI 충격 감지 경보", "about": "넘어지면 괜찮은지 먼저 묻고, 대답이 없으면 보호자에게 있는 곳을 문자로 알려 주는 안드로이드 앱", "url": "https://eunyool10.github.io/KTAIContest-Submission/"},
	{"id": "fruitarcade", "name": "상큼 과일 아케이드 존", "about": "과일 메모리, 수박 게임, 과일 자르기… 오늘의 미션에 도전하는 과일 미니게임 모음", "url": "https://eunyool10.github.io/FruitArcade/"},
	{"id": "logicmaze", "name": "논리 미궁: 대우의 열쇠", "about": "원래 명제의 대우를 골라 다섯 개의 방을 탈출하는 논리 퀴즈 게임", "url": "https://eunyool10.github.io/LogicMaze/"},
	{"id": "diary", "name": "한 해 뒤의 나에게", "about": "오늘 적은 글을 1년 뒤 같은 날 다시 꺼내 읽는 일기", "url": "https://eunyool10.github.io/one-year-diary/"},
	{"id": "links", "name": "은율이의 링크 모아보기", "about": "인스타그램, 디스코드, 깃허브 주소를 한곳에 모아 둔 페이지", "url": "https://eunyool10.github.io/link-collection/"},
	{"id": "egggame", "name": "계란이의 모험", "about": "현대 · 고대 · 미래, 세 시대의 계란이가 엄마 품을 찾아 떠나는 선택형 텍스트 어드벤처", "url": "https://eunyool10.github.io/Egggame/", "ended": true}]


func open_apps() -> void:
	Sfx.play("paper", 0.4)
	var p := Ui.panel(Ui.paper_box(false, 36))
	var v := Ui.vbox(6)
	v.add_child(Ui.label("만든 사람의 다른 작품", 14, Ui.INK_DIM, Ui.spaced))
	v.add_child(Ui.label("은율이의 다른 앱", 30, Ui.INK, Ui.serif_b))
	v.add_child(Ui.label("누르면 %s에서 열린다." % ("새 탭" if OS.has_feature("web") else "인터넷 창"), 15, Ui.INK_DIM, Ui.sans))
	v.add_child(Ui.rule(0.6, 2))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(760, min(10 * 62.0, get_viewport().get_visible_rect().size.y - 250.0))
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list := Ui.vbox(0)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in APPS.size():
		var row := _app_row(APPS[i])
		(row.get_child(0) as Ui.Marker).last = i == APPS.size() - 1
		list.add_child(row)
	sc.add_child(list)
	v.add_child(sc)
	v.add_child(Ui.gap(4))
	v.add_child(_buttons_row([["닫기", func(): close_modal(), 21]]))
	p.add_child(v)
	open_modal(p)


func _app_row(a: Dictionary) -> Button:
	var here: bool = a.get("here", false)
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_ARROW if here else Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(740, 62)
	b.set_meta("app", a.id)
	var mk := Ui.Marker.new()
	Ui.full(mk)
	mk.num_cx = -100.0
	mk.x_from = 84.0
	b.add_child(mk)
	var h := Ui.hbox(16)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Ui.full(h)
	h.offset_left = 10
	h.offset_right = -12
	var icon := TextureRect.new()
	var tex = load("res://assets/tex/apps/%s.png" % a.id)
	icon.texture = tex
	icon.custom_minimum_size = Vector2(44, 44)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(icon)
	var tv := Ui.vbox(1)
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var nr := Ui.hbox(10)
	nr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nr.add_child(Ui.label(a.name, 19, Ui.INK, Ui.serif_b))
	if a.get("ended", false) or here:
		var tag := Ui.label("서비스 종료" if a.get("ended", false) else "지금 여기", 13, Ui.RED if here else Ui.INK_DIM, Ui.sans_b)
		tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		nr.add_child(tag)
	tv.add_child(nr)
	var ab := Ui.label(a.about, 14, Ui.INK_DIM, Ui.sans, true)
	ab.custom_minimum_size = Vector2(560, 0)
	tv.add_child(ab)
	h.add_child(Ui.expand(tv))
	if not here:
		var go := Ui.label("↗", 22, Ui.INK_DIM, Ui.sans_b)
		go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(go)
	b.add_child(h)
	if not here:
		b.mouse_entered.connect(func(): mk.set_level(1))
		b.mouse_exited.connect(func(): mk.set_level(0))
		var url: String = a.url
		b.pressed.connect(func():
			Sfx.play("ui", 0.5)
			OS.shell_open(url))
	return b


# ───────────────────────────── 키 바꾸기
## 키를 받는 중인 동작 (빈 글자면 받지 않는 중)
var key_capture := ""
var _keys_back: Callable = Callable()
var _keys_msg := ""


func open_keys(back: Callable = Callable()) -> void:
	_keys_back = back if back.is_valid() else func(): open_settings()
	var p := Ui.panel(Ui.paper_box(false, 40))
	var v := Ui.vbox(10)
	v.add_child(Ui.label("작업 안내서", 14, Ui.INK_DIM, Ui.spaced))
	v.add_child(Ui.label("키 바꾸기", 30, Ui.INK, Ui.serif_b))
	var sub := Ui.label("바꿀 동작의 키를 누른 다음, 새로 쓸 키를 누른다. 이미 다른 동작에 붙은 키를 고르면 두 동작의 키가 서로 바뀐다. Esc와 F11은 바꿀 수 없다.", 15, Ui.INK_DIM, Ui.sans, true)
	sub.custom_minimum_size = Vector2(860, 0)
	v.add_child(sub)
	v.add_child(Ui.rule(0.6, 2))
	var cols := Ui.hbox(40)
	var groups := [["1단계 · 현장 정리", KEY_ACTIONS.slice(0, 8)], ["", KEY_ACTIONS.slice(8, 13)], ["2단계 · 유품 조사", KEY_ACTIONS.slice(13)]]
	var left := Ui.vbox(0)
	var right := Ui.vbox(0)
	left.custom_minimum_size = Vector2(410, 0)
	right.custom_minimum_size = Vector2(410, 0)
	for gi in groups.size():
		var box: VBoxContainer = left if gi == 0 else right
		var g: Array = groups[gi]
		if g[0] != "":
			if box.get_child_count() > 0:
				box.add_child(Ui.gap(14))
			box.add_child(Ui.label(g[0], 17, Ui.INK, Ui.serif_b))
			box.add_child(Ui.gap(4))
		elif gi == 1:
			box.add_child(Ui.label("1단계 · 현장 정리 (이어서)", 17, Ui.INK, Ui.serif_b))
			box.add_child(Ui.gap(4))
		for a in g[1]:
			var r := Ui.hbox(12)
			r.custom_minimum_size = Vector2(0, 50)
			var nl := Ui.label(a[1], 17, Ui.INK, Ui.serif)
			nl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			r.add_child(Ui.expand(nl))
			var alt := int(KEY_ALT.get(a[0], -1))
			if alt > 0 and not _key_taken(alt):
				var al := Ui.label("또는 " + code_name(alt), 14, Ui.INK_DIM, Ui.sans)
				al.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				r.add_child(al)
			var act: String = a[0]
			var kb := Ui.form_button("누를 키 …" if key_capture == act else key_name(act), 16, func(): _key_start(act))
			kb.custom_minimum_size = Vector2(132, 42)
			kb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			if key_capture == act:
				kb.add_theme_color_override("font_color", Ui.RED)
			kb.set_meta("action", act)
			r.add_child(kb)
			box.add_child(r)
			box.add_child(Ui.DotRule.new())
	cols.add_child(left)
	cols.add_child(Ui.vrule(0.2))
	cols.add_child(right)
	v.add_child(cols)
	var msg := Ui.label(_keys_msg, 15, Ui.RED, Ui.sans, true)
	msg.custom_minimum_size = Vector2(860, 0)
	v.add_child(msg)
	var row := Ui.hbox(30)
	row.add_child(Ui.button("기본 키로 되돌리기", 16, func():
		keys = _default_keys()
		key_capture = ""
		_keys_msg = "모든 키를 처음 키로 되돌렸다."
		write_save()
		Sfx.play("paper", 0.4)
		open_keys(_keys_back), Ui.sans, Ui.INK_DIM, Ui.RED))
	row.add_child(Ui.expand(Control.new()))
	row.add_child(Ui.ink_button("닫기", 21, func():
		key_capture = ""
		_keys_msg = ""
		close_modal()))
	v.add_child(row)
	p.add_child(v)
	open_modal(p, func():
		key_capture = ""
		_keys_msg = ""
		if _keys_back.is_valid():
			_keys_back.call())


func _key_start(a: String) -> void:
	Sfx.play("ui", 0.5)
	key_capture = "" if key_capture == a else a
	_keys_msg = ("'%s'에 쓸 키를 누른다. 그만두려면 Esc." % _key_title(a)) if key_capture != "" else ""
	open_keys(_keys_back)


func _key_title(a: String) -> String:
	for k in KEY_ACTIONS:
		if k[0] == a:
			return k[1]
	return a


## 키를 받는 중에 누른 키: 붙이거나(다른 동작에 있던 키면 서로 바꾸기), Esc면 그만둔다
func _key_captured(ev: InputEventKey) -> void:
	var a := key_capture
	var c := int(ev.physical_keycode)
	if c == 0:
		c = int(ev.keycode)
	if c == KEY_ESCAPE:
		key_capture = ""
		_keys_msg = ""
		open_keys(_keys_back)
		return
	if c == 0 or c in KEY_RESERVED:
		_keys_msg = "%s 키는 쓸 수 없다. 다른 키를 누른다." % code_name(c)
		Sfx.play("error", 0.5)
		open_keys(_keys_back)
		return
	var old := int(keys[a])
	_keys_msg = "'%s' → %s" % [_key_title(a), code_name(c)]
	for b in keys:
		if b != a and int(keys[b]) == c:
			keys[b] = old
			_keys_msg += "   ·   '%s'는 %s(으)로 바뀌었다." % [_key_title(b), code_name(old)]
	keys[a] = c
	key_capture = ""
	write_save()
	Sfx.play("paper", 0.4)
	open_keys(_keys_back)


# ───────────────────────────── 설정 (현장 장비 점검표)
const SETTINGS_TABS := ["화면", "글자", "소리", "조작", "기록", "정보"]
## 쪽마다 아래 비고 칸에 손글씨로 적는 한마디
const SETTINGS_TIPS := [
	"화면이 끊기면 화질을 낮추고, 어지러우면 흔들림을 끄거나 시야를 넓힌다.",
	"자막이 빨리 지나가면 머무는 시간을 늘리고, 배경이 밝아 안 읽히면 바탕을 진하게.",
	"주변 소리를 줄이면 숨소리와 발소리가 또렷하게 들린다.",
	"키가 손에 안 맞으면 '키 바꾸기'에서 바꾼다. 게임패드는 꽂으면 바로 된다.",
	"하던 작업은 저절로 저장된다. 백업 코드는 메모장이나 메일에 붙여 둔다.",
	"문제가 생기면 메일로 알려 주세요. 버전과 기기를 같이 적어 주면 빨리 고칠 수 있다."]
const ONOFF := [["켬", true], ["끔", false]]
var settings_tab := 0
var _set_n := 0


## 클립보드에 끼운 점검표: 위에 쪽 색인, 가운데 번호 매긴 항목 표, 아래 손글씨 비고
func open_settings(tab := -1) -> void:
	if tab >= 0:
		settings_tab = tab
	_set_n = 0
	var paper := Ui.ClipPaper.new()
	var v := Ui.vbox(6)
	# 머리: 양식 이름 · 제목 | 양식 번호 · 점검일
	var head := Ui.hbox(0)
	var hv := Ui.vbox(9)
	hv.add_child(Ui.label("현장 장비 점검표", 14, Ui.INK_DIM, Ui.spaced))
	hv.add_child(Ui.label("설정", 34, Ui.INK, Ui.serif_b))
	head.add_child(Ui.expand(hv))
	var meta := Ui.vbox(0)
	meta.size_flags_vertical = Control.SIZE_SHRINK_END
	var form := Ui.label("양식 LR-%s" % VERSION, 13, Ui.INK_DIM, Ui.sans)
	form.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	meta.add_child(form)
	var dt := Time.get_date_dict_from_system()
	var dr := Ui.hbox(8)
	dr.alignment = BoxContainer.ALIGNMENT_END
	var dl := Ui.label("점검일", 13, Ui.INK_DIM, Ui.sans)
	dl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dr.add_child(dl)
	dr.add_child(Ui.label("%d. %d. %d." % [dt.year, dt.month, dt.day], 26, Ui.BLUE_INK, Ui.hand))
	meta.add_child(dr)
	head.add_child(meta)
	v.add_child(head)
	v.add_child(Ui.rule(0.6, 2))
	# 쪽 색인 (가로)
	var tabs := Ui.hbox(6)
	for i in SETTINGS_TABS.size():
		var tb := Ui.InkTab.new("%d  %s" % [i + 1, SETTINGS_TABS[i]])
		tb.custom_minimum_size = Vector2(112, 50)
		tb.set_on(i == settings_tab)
		var idx := i
		tb.pressed.connect(func(): _settings_go(idx))
		tabs.add_child(tb)
	v.add_child(tabs)
	# 표 머리
	var th := Ui.hbox(12)
	var th_no := Ui.label("번호", 12, Ui.INK_DIM, Ui.spaced)
	th_no.custom_minimum_size = Vector2(40, 0)
	th.add_child(th_no)
	th.add_child(Ui.expand(Ui.label("점검 항목", 12, Ui.INK_DIM, Ui.spaced)))
	th.add_child(Ui.label("상태", 12, Ui.INK_DIM, Ui.spaced))
	v.add_child(th)
	v.add_child(Ui.rule(0.5, 1))
	# 항목 (쪽마다 여섯 줄 자리를 잡아 두어 쪽을 넘겨도 종이 크기가 같다)
	var body := Ui.vbox(0)
	body.custom_minimum_size = Vector2(820, 6 * 61)
	match settings_tab:
		0: _settings_view(body)
		1: _settings_text(body)
		2: _settings_sound(body)
		3: _settings_control(body)
		4: _settings_record(body)
		_: _settings_info(body)
	# 남은 칸은 빈 줄로 (종이 양식처럼)
	for i in max(0, 6 - _set_n):
		var blank := Control.new()
		blank.custom_minimum_size = Vector2(0, 59)
		blank.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body.add_child(blank)
		body.add_child(Ui.DotRule.new())
	v.add_child(body)
	# 비고
	var tip := Ui.Lined.new()
	tip.custom_minimum_size = Vector2(820, 92)
	var tv := Ui.vbox(0)
	tv.add_child(Ui.label("비고", 12, Ui.INK_DIM, Ui.spaced))
	var text: String = SETTINGS_TIPS[settings_tab]
	if settings_tab == 3 and touch:
		text = "버튼이 손가락에 비해 작으면 버튼 크기를 '크게'로 바꾼다."
	var tt := Ui.label(text, 25, Ui.BLUE_INK, Ui.hand, true)
	tt.custom_minimum_size = Vector2(800, 0)
	tv.add_child(tt)
	tip.add_child(tv)
	v.add_child(tip)
	# 아래: 기본값 · 키 안내 · 닫기
	var foot := Ui.hbox(28)
	foot.add_child(Ui.button("기본값으로 되돌리기", 16, _settings_reset, Ui.sans, Ui.INK_DIM, Ui.RED))
	foot.add_child(Ui.expand(Control.new()))
	if not touch:
		var kh := Ui.label("1 ~ 6  쪽 넘기기     Esc  닫기", 13, Ui.INK_DIM, Ui.sans)
		kh.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		foot.add_child(kh)
	foot.add_child(Ui.ink_button("닫기", 22, func():
		write_save()
		close_modal()))
	v.add_child(foot)
	paper.add_child(v)
	var board := Ui.panel(Ui.board_box())
	board.add_child(paper)
	open_modal(board)
	modal_key_cb = func(ev: InputEventKey):
		var k: int = ev.physical_keycode
		if k >= KEY_1 and k <= KEY_6:
			_settings_go(k - KEY_1)
		elif k == KEY_TAB:
			_settings_go((settings_tab + 1) % SETTINGS_TABS.size())


func _settings_go(i: int) -> void:
	if i == settings_tab:
		return
	settings_tab = i
	Sfx.play("paper", 0.3)
	open_settings()


func _settings_view(body: VBoxContainer) -> void:
	var pct := func(x: float) -> String: return "%d%%" % roundi(x * 100.0)
	if not touch:
		_set_choice(body, "전체 화면", "F11로도 바꿀 수 있다", "fullscreen", ONOFF, func(_x): _apply_settings())
	_set_ruler(body, "밝기", "방이 너무 어두우면 올린다", "bright", 0.6, 1.6, 0.1, pct, func(_x): apply_view())
	_set_ruler(body, "시야", "한눈에 보이는 넓이. 기본 62°", "fov", 50.0, 90.0, 2.0, func(x: float) -> String: return "%d°" % roundi(x), func(_x): apply_view())
	_set_choice(body, "화질", "화면이 끊기면 낮춘다 (그림자 · 안개 · 해상도)", "quality", [["낮음", "low"], ["보통", "mid"], ["높음", "high"]], func(_x): apply_view())
	_set_choice(body, "걷기 흔들림", "걸을 때 화면이 위아래로 흔들린다", "bob", ONOFF)
	_set_choice(body, "깜빡임 줄이기", "깜빡이는 전등 · 손전등을 고르게 켠다", "calm", ONOFF)


func _settings_text(body: VBoxContainer) -> void:
	_set_choice(body, "글자 크기", "자막 · 쪽지 · 현장 안내 · 문서 · 편지 글자", "text", [["보통", 1.0], ["크게", 1.15], ["아주 크게", 1.3]], func(_x): _text_sample())
	_set_choice(body, "자막 머무는 시간", "혼잣말 · 쪽지 · 알림이 화면에 남아 있는 시간", "sub_t", [["보통", 1.0], ["길게", 1.5], ["아주 길게", 2.0]])
	_set_choice(body, "자막 바탕", "뒤가 밝아서 글자가 잘 안 보이면 진하게", "sub_bg", [["옅게", false], ["진하게", true]], func(_x): _text_sample())
	_set_action(body, "미리 보기", "지금 설정으로 자막을 한 줄 띄워 본다", "띄워 보기", _text_sample)


## 설정에서 고른 글자 크기 · 바탕으로 자막을 잠깐 띄운다 (설정 창 위)
func _text_sample() -> void:
	var p := Ui.panel(_sub_box())
	var l := Ui.label("(이 크기로 자막이 나온다.)", ts(20), Ui.TEXT, Ui.serif)
	p.add_child(l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal_root.add_child(p)
	p.reset_size()
	Ui.pin(p, 0.5, 1, 0, -40, 0, -1)
	var tw := create_tween()
	tw.tween_interval(1.6 * float(settings.get("sub_t", 1.0)))
	tw.tween_property(p, "modulate:a", 0.0, 0.3)
	tw.tween_callback(p.queue_free)


func _settings_sound(body: VBoxContainer) -> void:
	var pct := func(x: float) -> String: return "%d%%" % roundi(x * 100.0)
	_set_ruler(body, "전체 소리", "", "volume", 0.0, 1.0, 0.05, pct, func(x): Sfx.set_master(x))
	_set_ruler(body, "효과음", "발소리 · 분무기 · 종이 소리", "sfx", 0.0, 1.0, 0.05, pct, func(x): Sfx.set_bus("Effects", x))
	_set_ruler(body, "주변 소리", "방 안의 웅웅거림 · 파리 소리", "amb", 0.0, 1.0, 0.05, pct, func(x): Sfx.set_bus("Ambience", x))
	_set_choice(body, "숨소리", "방독 마스크 너머로 들리는 숨소리", "breath", ONOFF)
	if not touch and not OS.has_feature("web"):
		_set_choice(body, "다른 창을 볼 때", "게임 창에서 벗어나 있으면 소리를 끈다", "bg_mute", [["소리 끄기", true], ["그대로", false]])


func _settings_control(body: VBoxContainer) -> void:
	_set_ruler(body, "둘러보기 감도" if touch else "마우스 감도", "", "sens", 0.3, 2.5, 0.1, func(x: float) -> String: return "%.1f배" % x, func(x):
		if world and stage == "room":
			world.sens = 0.0022 * x)
	_set_choice(body, "상하 반전", "위아래로 둘러보는 방향을 뒤집는다", "invert", ONOFF)
	if touch:
		_set_choice(body, "버튼 크기", "현장 화면의 터치 버튼", "pad", [["작게", 0.85], ["보통", 1.0], ["크게", 1.2]])
	else:
		_set_choice(body, "숙이기 (%s)" % key_name("crouch"), "누르고 있는 동안만 숙이거나, 누를 때마다 바꾼다", "crouch_hold", [["누르고 있기", true], ["한 번씩", false]], func(_x):
			if world and stage == "room":
				world.crouch_toggle = false)
		_set_action(body, "키 바꾸기", "동작마다 쓸 키를 바꾼다. 게임패드는 꽂으면 바로 쓸 수 있다", "키 바꾸기", func(): open_keys())
	_set_choice(body, "앱에서 나가면" if touch else "다른 창을 볼 때", "현장에서 하던 작업을 멈추고 저장한다", "auto_pause", [["멈춤", true], ["그대로", false]])
	_set_action(body, "조작법", "키 · 게임패드 버튼을 한 장에 모아 본다", "조작법 보기", func(): open_help(func(): open_settings()))


func _settings_record(body: VBoxContainer) -> void:
	var n := 0
	for E in EPISODES:
		if save.done.has(E.id):
			n += 1
	_set_info(body, "끝낸 장", "기록은 %s에만 저장된다" % ("이 브라우저" if OS.has_feature("web") else "이 기기"), "%d / %d" % [n, EPISODES.size()])
	_set_action(body, "백업 코드 만들기", "끝낸 장 · 등급 · 설정 · 키를 코드로 옮겨 둔다", "코드 만들기", _backup_show)
	var b := _set_action(body, "백업 코드로 되살리기", "보관해 둔 코드를 붙여 넣어 기록을 되살린다" if stage == "title" else "타이틀 화면의 설정에서 할 수 있다", "코드 넣기", _backup_paste)
	b.disabled = stage != "title"
	if not (OS.has_feature("web") or OS.has_feature("android") or OS.has_feature("ios")):
		_set_action(body, "저장 폴더", "save.json을 복사해 두면 직접 백업할 수 있다", "폴더 열기", func(): OS.shell_open(OS.get_user_data_dir()))
	var wb := _set_action(body, "기록 지우기", "끝낸 장과 등급을 모두 지운다" if stage == "title" else "타이틀 화면의 설정에서 할 수 있다", "지우기", _reset_save)
	wb.disabled = stage != "title"
	wb.add_theme_color_override("font_color", Ui.RED)


func _settings_info(body: VBoxContainer) -> void:
	var r := _set_row(body, "지금 버전", "마지막 방 v%s" % VERSION)
	var ub := Ui.form_button("새 버전 확인", 16, func(): check_update(true))
	ub.custom_minimum_size.x = 132
	ub.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(ub)
	_set_choice(body, "새 버전 자동 확인", "게임을 켤 때 새 버전이 있는지 확인한다", "autoupdate", ONOFF)
	_set_action(body, "업데이트 노트", "버전마다 바뀐 점", "읽어 보기", func(): open_updates(func(): open_settings()))
	_set_action(body, "이용 안내 및 약관", "적용일 %s" % TERMS.get("version", ""), "읽어 보기", func(): open_terms(Callable(), func(): open_settings()))
	var rc := _set_row(body, "문의", CONTACT)
	var mb := Ui.form_button("메일 쓰기", 16, func(): OS.shell_open("mailto:" + CONTACT))
	mb.custom_minimum_size.x = 132
	mb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rc.add_child(mb)


func _settings_reset() -> void:
	var keep_fs: bool = settings.fullscreen
	settings = DEFAULT_SETTINGS.duplicate()
	settings.fullscreen = keep_fs
	_apply_settings()
	apply_view()
	if world and stage == "room":
		world.sens = 0.0022 * float(settings.sens)
		world.crouch_toggle = false
	write_save()
	open_settings()


## 표 한 줄: 번호 | 항목 이름 · 설명 | (오른쪽 끝에 맞춘) 고르는 칸
func _set_row(box: VBoxContainer, title: String, desc: String) -> HBoxContainer:
	_set_n += 1
	var r := Ui.hbox(12)
	r.custom_minimum_size = Vector2(0, 59)
	var no := Ui.label("%02d" % _set_n, 16, Ui.INK_DIM, Ui.serif)
	no.custom_minimum_size = Vector2(40, 0)
	no.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(no)
	var tv := Ui.vbox(1)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tv.add_child(Ui.label(title, 18, Ui.INK, Ui.serif_b))
	if desc != "":
		tv.add_child(Ui.label(desc, 13, Ui.INK_DIM, Ui.sans, true))
	r.add_child(tv)
	box.add_child(r)
	box.add_child(Ui.DotRule.new())
	return r


static func _same(a, b) -> bool:
	if (a is float or a is int) and (b is float or b is int):
		return is_equal_approx(float(a), float(b))
	return typeof(a) == typeof(b) and a == b


## 보기 중 하나에 동그라미
func _set_choice(box: VBoxContainer, title: String, desc: String, key: String, opts: Array, cb: Callable = Callable()) -> void:
	var r := _set_row(box, title, desc)
	var g := Ui.hbox(4)
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var btns := []
	for o in opts:
		var b := Ui.InkChoice.new(o[0])
		b.set_on(_same(settings.get(key), o[1]))
		btns.append(b)
		g.add_child(b)
	for i in opts.size():
		var idx := i
		var val = opts[i][1]
		btns[i].pressed.connect(func():
			if _same(settings.get(key), val):
				return
			Sfx.play("ui", 0.5)
			settings[key] = val
			for j in btns.size():
				btns[j].set_on(j == idx)
			if cb.is_valid():
				cb.call(val)
			write_save())
	r.add_child(g)


## 눈금자: 끌거나 −/+로 조절, 값은 펜으로 적는다
func _set_ruler(box: VBoxContainer, title: String, desc: String, key: String, lo: float, hi: float, step: float, fmt: Callable, cb: Callable = Callable()) -> void:
	var r := _set_row(box, title, desc)
	var ru := Ui.InkRuler.new(lo, hi, step, float(settings.get(key, DEFAULT_SETTINGS[key])))
	ru.custom_minimum_size = Vector2(200, 46)
	var val := Ui.label(fmt.call(ru.value), 28, Ui.BLUE_INK, Ui.hand)
	val.custom_minimum_size = Vector2(76, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ru.changed.connect(func(x: float):
		settings[key] = x
		val.text = fmt.call(x)
		if cb.is_valid():
			cb.call(x))
	ru.released.connect(func(): write_save())
	var minus := Ui.form_button("−", 18, func():
		ru.set_value(ru.value - step)
		write_save())
	minus.custom_minimum_size = Vector2(44, 44)
	var plus := Ui.form_button("+", 18, func():
		ru.set_value(ru.value + step)
		write_save())
	plus.custom_minimum_size = Vector2(44, 44)
	for c in [minus, ru, plus, val]:
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(c)


func _set_action(box: VBoxContainer, title: String, desc: String, label: String, cb: Callable) -> Button:
	var r := _set_row(box, title, desc)
	var b := Ui.form_button(label, 16, cb)
	b.custom_minimum_size.x = 132
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(b)
	return b


func _set_info(box: VBoxContainer, title: String, desc: String, value: String) -> void:
	var r := _set_row(box, title, desc)
	var l := Ui.label(value, 30, Ui.BLUE_INK, Ui.hand)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(l)


# ───────────────────────────── 기록 백업 코드
const BACKUP_TAG := "LASTROOM1"


func _backup_code() -> String:
	var body := Marshalls.utf8_to_base64(JSON.stringify({"v": 1, "done": save.get("done", {}), "settings": settings, "keys": keys}))
	return "%s:%s:%s" % [BACKUP_TAG, body, body.sha256_text().substr(0, 8)]


## 코드 → {"done", "settings"}. 틀린 코드면 빈 사전
func _backup_read(code: String) -> Dictionary:
	var c := code.strip_edges().replace("\n", "").replace("\r", "").replace(" ", "")
	if c.length() > 20000:
		return {}
	var parts := c.split(":")
	if parts.size() != 3 or parts[0] != BACKUP_TAG or parts[1].sha256_text().substr(0, 8) != parts[2]:
		return {}
	var d = JSON.parse_string(Marshalls.base64_to_utf8(parts[1]))
	if not (d is Dictionary) or not (d.get("done") is Dictionary):
		return {}
	return {"done": _clean_done(d.done), "settings": _clean_settings(d.get("settings", {})), "keys": _clean_keys(d.get("keys", {}))}


func _code_field(text: String, editable: bool) -> LineEdit:
	var le := LineEdit.new()
	le.text = text
	le.editable = editable
	le.select_all_on_focus = true
	le.max_length = 20000
	le.custom_minimum_size = Vector2(600, 46)
	le.add_theme_font_override("font", Ui.sans)
	le.add_theme_font_size_override("font_size", 15)
	for k in ["font_color", "font_uneditable_color", "caret_color"]:
		le.add_theme_color_override(k, Ui.INK)
	le.add_theme_color_override("font_placeholder_color", Color(Ui.INK, 0.4))
	le.add_theme_color_override("selection_color", Color(Ui.RED, 0.3))
	for st in ["normal", "focus", "read_only"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1, 0.35)
		sb.border_color = Color(Ui.INK, 0.6 if st == "focus" else 0.35)
		sb.set_border_width_all(1)
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		le.add_theme_stylebox_override(st, sb)
	return le


func _backup_sheet(title: String, text: String) -> Array:
	var p := Ui.panel(Ui.paper_box(false, 40))
	var v := Ui.vbox(10)
	v.add_child(Ui.label("기록 백업", 14, Ui.INK_DIM, Ui.spaced))
	v.add_child(Ui.label(title, 28, Ui.INK, Ui.serif_b))
	v.add_child(Ui.rule(0.6, 2))
	var t := Ui.label(text, 16, Ui.INK, Ui.serif, true)
	t.custom_minimum_size = Vector2(600, 0)
	v.add_child(t)
	p.add_child(v)
	return [p, v]


func _backup_show() -> void:
	var code := _backup_code()
	DisplayServer.clipboard_set(code)
	var pv := _backup_sheet("백업 코드", "코드를 복사했다. 메모장 · 메일 같은 곳에 붙여 넣어 보관해 두세요. 기기를 바꾸거나 기록이 지워졌을 때, 타이틀 화면의 설정 → 기록에서 되살릴 수 있다.")
	var v: VBoxContainer = pv[1]
	v.add_child(_code_field(code, false))
	var note := Ui.label("복사가 안 됐다면 칸을 눌러 전부 고른 뒤 복사한다. 코드에는 끝낸 장 · 등급 · 설정 · 키만 들어 있다. 하던 작업은 들어 있지 않다.", 14, Ui.INK_DIM, Ui.sans, true)
	note.custom_minimum_size = Vector2(600, 0)
	v.add_child(note)
	v.add_child(_buttons_row([["다시 복사", func():
		DisplayServer.clipboard_set(code)
		note.text = "다시 복사했다."], ["닫기", func(): close_modal(), 21]]))
	open_modal(pv[0], func(): open_settings())


func _backup_paste() -> void:
	var pv := _backup_sheet("백업 코드로 되살리기", "보관해 둔 코드를 아래 칸에 붙여 넣는다. 지금 기록(끝낸 장 · 등급 · 설정)은 코드의 기록으로 바뀐다.")
	var v: VBoxContainer = pv[1]
	var le := _code_field("", true)
	le.placeholder_text = BACKUP_TAG + ": 로 시작하는 코드"
	v.add_child(le)
	var msg := Ui.label("", 15, Ui.RED, Ui.sans, true)
	msg.custom_minimum_size = Vector2(600, 0)
	v.add_child(msg)
	v.add_child(_buttons_row([["붙여 넣기", func(): le.text = DisplayServer.clipboard_get().strip_edges().left(20000)], ["닫기", func(): close_modal()], ["되살리기", func():
		var d := _backup_read(le.text)
		if d.is_empty():
			msg.text = "코드가 맞지 않는다. 빠진 글자 없이 전부 붙여 넣었는지 확인해 주세요."
			Sfx.play("error", 0.5)
			return
		confirm("기록을 바꿀까?", "지금 기록이 코드의 기록(끝낸 장 %d개)으로 바뀐다." % d.done.size(), ["바꾸지 않는다", "지금 기록을 그대로 둔다"], ["코드의 기록으로 바꾼다", "지금 기록은 사라지고 코드의 기록이 남는다"], true, func(): _backup_apply(d)), 21]]))
	open_modal(pv[0], func(): open_settings())
	if not touch:
		le.grab_focus.call_deferred()


func _backup_apply(d: Dictionary) -> void:
	save.done = d.done
	settings = d.settings
	keys = d.get("keys", _default_keys())
	write_save()
	_apply_settings()
	apply_view()
	show_title()
	toast("기록을 되살렸다 — 끝낸 장 %d개" % d.done.size())


## 밝기 · 시야 · 화질을 지금 보이는 3D 화면에 적용
func apply_view() -> void:
	_apply_scale()
	if world == null:
		return
	var we = world.get("world_env")
	if we == null:
		we = world.get("env")
	if we is WorldEnvironment and we.environment:
		we.environment.adjustment_enabled = true
		we.environment.adjustment_brightness = float(settings.get("bright", 1.0))
		apply_quality_env(we.environment)
	var shadows: bool = settings.get("quality", "high") != "low"
	if stage == "room" and world.get("cam") is Camera3D:
		world.cam.fov = float(settings.get("fov", DEFAULT_SETTINGS.fov))
		world.flash.shadow_enabled = shadows
	elif stage == "inspect" and world.get("L") is Dictionary and world.L.has("key"):
		world.L.key.shadow_enabled = shadows


## 화질: 낮음은 그림자 · 빛 번짐 · 공기 안개를 끄고, 보통은 공기 안개 · 구석 그늘만 끈다
func apply_quality_env(e: Environment) -> void:
	var q: String = settings.get("quality", "high")
	e.ssao_enabled = q == "high"
	e.ssil_enabled = q == "high" and e.ssil_enabled
	e.glow_enabled = q != "low"
	if e.has_meta("vfog"):
		e.volumetric_fog_enabled = q == "high"


# ───────────────────────────── 새 버전 확인 · 자동 업데이트
const UPDATE_URL := "https://eunyool10.github.io/LastRoom/version.json"
const PAGE_URL := "https://eunyool10.github.io/LastRoom/"
## 새 버전 파일은 이 게임의 GitHub 릴리스에서만 받는다
const RELEASE_URL := "https://github.com/EunYool10/LastRoom/releases/download/"
var update_checked := false
var update_info := {}
var _upd_http: HTTPRequest
var _upd_dl: HTTPRequest


static func _ver_num(v: String) -> int:
	var p := v.split("-")[0].split(".")
	var n := 0
	for i in 3:
		n = n * 1000 + (int(p[i]) if i < p.size() else 0)
	return n


static func _ver_ok(v) -> bool:
	return v is String and RegEx.create_from_string("^\\d{1,3}\\.\\d{1,3}\\.\\d{1,3}$").search(v) != null


## 새 버전 정보에 적힌 주소가 이 게임의 릴리스 파일일 때만 그대로 쓴다
func _release_url(u) -> String:
	var s := str(u)
	var ok := s.begins_with(RELEASE_URL) or (testing and s.begins_with("http://127.0.0.1:"))
	if not ok or s.length() > 300 or s.contains("..") or s.contains("?") or s.contains("#") or s.contains(" "):
		return ""
	return s


## 게임 밖 페이지 열기 (점검 중에는 열지 않고 적기만 한다)
func _open_url(u: String) -> void:
	if testing:
		print("OPEN_URL ", u)
		return
	OS.shell_open(u)


## 지난번에 받은 설치 파일은 다음 실행 때 지운다
func _clean_update_dir() -> void:
	var dir := OS.get_user_data_dir().path_join("update")
	if not DirAccess.dir_exists_absolute(dir):
		return
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))


func check_update(manual := false) -> void:
	if _upd_http and is_instance_valid(_upd_http):
		return
	_upd_http = HTTPRequest.new()
	_upd_http.timeout = 12.0
	_upd_http.body_size_limit = 65536
	add_child(_upd_http)
	_upd_http.request_completed.connect(func(result: int, code: int, _h, body: PackedByteArray):
		_upd_http.queue_free()
		_upd_http = null
		if result != HTTPRequest.RESULT_SUCCESS or code != 200:
			if manual:
				toast("새 버전을 확인하지 못했다. 인터넷 연결을 확인해 주세요.")
			return
		var d = JSON.parse_string(body.get_string_from_utf8())
		if not (d is Dictionary) or not _ver_ok(d.get("version")):
			if manual:
				toast("새 버전 정보를 읽지 못했다.")
			return
		update_info = d
		if _ver_num(d.version) > _ver_num(VERSION):
			_show_update(d)
		elif manual:
			toast("지금이 최신 버전이다 (v%s)" % VERSION))
	var err := _upd_http.request(UPDATE_URL + "?t=%d" % Time.get_unix_time_from_system())
	if err != OK:
		_upd_http.queue_free()
		_upd_http = null
		if manual:
			toast("새 버전을 확인하지 못했다.")


func _platform_key() -> String:
	if OS.has_feature("web"):
		return "web"
	if OS.has_feature("android"):
		return "android"
	if OS.has_feature("macos"):
		return "mac"
	if OS.has_feature("windows"):
		return "windows"
	return "page"


func _show_update(d: Dictionary) -> void:
	var key := _platform_key()
	var p := Ui.panel(Ui.paper_box(false, 40))
	var v := Ui.vbox(10)
	v.add_child(Ui.label("새 버전", 14, Ui.INK_DIM, Ui.spaced))
	var h := Ui.hbox(14)
	h.add_child(Ui.label("마지막 방  v%s" % d.version, 28, Ui.INK, Ui.serif_b))
	var now := Ui.label("지금 v%s" % VERSION, 15, Ui.INK_DIM, Ui.sans)
	now.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(now)
	v.add_child(h)
	v.add_child(Ui.rule(0.3))
	var notes = d.get("notes", [])
	if not (notes is Array):
		notes = []
	for item in notes.slice(0, 8):
		var t := Ui.label("·  " + str(item).left(160), 16, Ui.INK, Ui.sans, true)
		t.custom_minimum_size = Vector2(560, 0)
		v.add_child(t)
	var how := {
		"windows": "새 설치 파일을 받아 원본과 같은지 확인한 다음, 지금 설치된 게임 위에 설치하고 다시 켠다. 기록은 그대로 남는다.",
		"android": "새 APK를 받는다. 받은 파일을 열어 [업데이트]를 누르면 지금 앱 위에 설치되고, 기록은 그대로 남는다.",
		"mac": "내려받기 페이지에서 새 앱을 받아 응용 프로그램 폴더의 앱과 바꾼다. 기록은 그대로 남는다.",
		"web": "새 버전으로 다시 불러온다. 기록은 그대로 남는다.",
		"page": "내려받기 페이지에서 새 버전을 받는다."}
	v.add_child(Ui.gap(4))
	var hl := Ui.label(how[key] + (" 업데이트하면 새 버전의 이용 안내에 동의한 것으로 봅니다(설정 → 정보 → 이용 안내)." if key == "windows" else ""), 15, Ui.INK_DIM, Ui.sans, true)
	hl.custom_minimum_size = Vector2(560, 0)
	v.add_child(hl)
	var label: String = {"windows": "지금 업데이트", "android": "새 APK 받기", "mac": "내려받기 페이지 열기", "web": "새로 불러오기", "page": "내려받기 페이지 열기"}[key]
	v.add_child(_buttons_row([["나중에", func(): close_modal()], [label, func(): _do_update(d, key), 22]]))
	p.add_child(v)
	open_modal(p)


func _do_update(d: Dictionary, key: String) -> void:
	match key:
		"windows":
			_download_installer(d)
		"android":
			var u := _release_url(d.get("android", ""))
			_open_url(u if u.ends_with(".apk") else PAGE_URL)
			close_modal()
		"web":
			JavaScriptBridge.eval("(async()=>{try{const rs=await navigator.serviceWorker.getRegistrations();await Promise.all(rs.map(r=>r.unregister()));const ks=await caches.keys();await Promise.all(ks.map(k=>caches.delete(k)));}catch(e){}location.reload();})()")
		_:
			_open_url(PAGE_URL)
			close_modal()


func _download_installer(d: Dictionary) -> void:
	var url := _release_url(d.get("windows", ""))
	var sums = d.get("sha256", {})
	var want := str(sums.get("windows", "")).to_lower() if sums is Dictionary else ""
	# 주소가 이 게임의 릴리스가 아니거나 확인값(SHA-256)이 없으면 받지 않고 내려받기 페이지를 연다
	if not url.ends_with(".exe") or RegEx.create_from_string("^[0-9a-f]{64}$").search(want) == null:
		_open_url(PAGE_URL)
		close_modal()
		return
	var dir := OS.get_user_data_dir().path_join("update")
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.path_join("LastRoom-Setup-%s.exe" % d.version)
	var p := Ui.panel(Ui.paper_box(false, 40))
	var v := Ui.vbox(12)
	v.add_child(Ui.label("새 버전 받는 중", 24, Ui.INK, Ui.serif_b))
	var st := Ui.label("연결하는 중…", 16, Ui.INK_DIM, Ui.sans, true)
	st.custom_minimum_size = Vector2(460, 0)
	v.add_child(st)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(460, 10)
	bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(Ui.INK, 0.15)
	var fg := StyleBoxFlat.new()
	fg.bg_color = Ui.INK
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)
	v.add_child(bar)
	v.add_child(_buttons_row([["그만두기", func(): close_modal()]]))
	p.add_child(v)
	# 닫으면(그만두기 · Esc) 받던 것도 멈춘다
	open_modal(p, func():
		if _upd_dl and is_instance_valid(_upd_dl):
			_upd_dl.cancel_request()
			_upd_dl.queue_free()
			_upd_dl = null)
	_upd_dl = HTTPRequest.new()
	_upd_dl.download_file = path
	_upd_dl.max_redirects = 10
	_upd_dl.use_threads = true
	_upd_dl.download_chunk_size = 1048576
	_upd_dl.body_size_limit = 400 * 1048576
	add_child(_upd_dl)
	var dl := _upd_dl
	var tick := Timer.new()
	tick.wait_time = 0.25
	tick.autostart = true
	dl.add_child(tick)
	tick.timeout.connect(func():
		var total := dl.get_body_size()
		var got := dl.get_downloaded_bytes()
		if total > 0:
			bar.value = 100.0 * got / total
			st.text = "%.1f / %.1f MB" % [got / 1048576.0, total / 1048576.0]
		elif got > 0:
			st.text = "%.1f MB" % (got / 1048576.0))
	dl.request_completed.connect(func(result: int, code: int, _h, _b):
		dl.queue_free()
		_upd_dl = null
		if result != HTTPRequest.RESULT_SUCCESS or code != 200 or not FileAccess.file_exists(path):
			st.text = "받지 못했다. 잠시 뒤 다시 해 보거나 내려받기 페이지에서 받아 주세요."
			return
		# 받은 파일이 원본과 같은지 확인값으로 확인한 다음에만 실행한다
		if FileAccess.get_sha256(path).to_lower() != want:
			DirAccess.remove_absolute(path)
			st.text = "받은 파일이 원본과 달라 실행하지 않고 지웠다. 내려받기 페이지에서 받아 주세요."
			Sfx.play("error", 0.6)
			if testing:
				print("UPDATE_BADHASH ", path)
			return
		st.text = "원본과 같은 파일인지 확인했다. 설치를 시작한다. 잠시 뒤 게임이 다시 켜진다."
		bar.value = 100.0
		write_save()
		await get_tree().create_timer(0.8).timeout
		if testing:
			print("UPDATE_RUN ", path, " size=", FileAccess.get_file_as_bytes(path).size())
			return
		OS.create_process(path, ["/S", "/RUN"])
		get_tree().quit())
	if dl.request(url) != OK:
		st.text = "받지 못했다. 내려받기 페이지에서 받아 주세요."


func open_doc(id: String) -> void:
	var d: Dictionary = ep.docs[id]
	Sfx.play("paper", 0.6)
	var style: String = d.get("style", "paper")
	var p := Ui.panel(Ui.paper_box(style == "bank" or style == "receipt", 44))
	var v := Ui.vbox(10)
	var w := 600.0
	if style == "receipt":
		w = 420.0
	if style != "letter":
		v.add_child(Ui.label(d.title, 25, Ui.INK, Ui.serif_b, true))
		var line := ColorRect.new()
		line.color = Color(Ui.INK, 0.25)
		line.custom_minimum_size = Vector2(0, 1)
		v.add_child(line)
	var body: Control
	if style == "letter" or style == "hand":
		body = Ui.rich(Ui.bb(d.body), ts(29), Ui.BLUE_INK, Ui.hand, Ui.hand)
	else:
		body = Ui.rich(Ui.bb(d.body), ts(18), Ui.INK, Ui.serif, Ui.serif_b)
	body.custom_minimum_size = Vector2(w, 0)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(w + 12, min(get_viewport().get_visible_rect().size.y * 0.62, 600.0))
	sc.add_child(body)
	v.add_child(sc)
	v.add_child(_buttons_row([["닫기", func(): close_modal()]]))
	p.add_child(v)
	open_modal(p)
	if d.has("clue"):
		get_tree().create_timer(0.45).timeout.connect(func(): add_clue(d.clue))


# ───────────────────────────── 휴대폰
func open_phone() -> void:
	var P: Dictionary = ep.phone
	if P.get("pin") != null and not S.phone_unlocked:
		open_combo(str(P.pin), func():
			S.phone_unlocked = true
			Sfx.play("unlock", 0.8)
			get_tree().create_timer(0.2).timeout.connect(func(): _show_phone(0)), "비밀번호 4자리", "잠금 화면에 네 자리 숫자를 넣는다.")
		return
	if P.get("pattern") != null and not S.phone_unlocked:
		open_pattern(P.pattern, func():
			S.phone_unlocked = true
			Sfx.play("unlock", 0.8)
			get_tree().create_timer(0.2).timeout.connect(func(): _show_phone(0)))
		return
	_show_phone(0)


func _phone_shell(P: Dictionary, ai: int) -> Array:
	var flip: bool = P.skin == "flip"
	var outer := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("101a14") if flip else Color("0d0f14")
	sb.border_color = Color("8d9096") if flip else Color("1d1f25")
	sb.set_border_width_all(10)
	var lap: bool = P.skin == "laptop"
	sb.set_corner_radius_all(18 if flip else (8 if lap else 34))
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 18
	sb.content_margin_bottom = 16
	outer.add_theme_stylebox_override("panel", sb)
	outer.custom_minimum_size = Vector2(620, min(460.0, get_viewport().get_visible_rect().size.y * 0.7)) if lap else Vector2(360, min(640.0, get_viewport().get_visible_rect().size.y * 0.8))
	var v := Ui.vbox(10)
	var tabs := Ui.hbox(6)
	for i in P.apps.size():
		var on: bool = i == ai
		var b := Ui.button(P.apps[i].name, 15, Callable(), Ui.sans_b, Color("111111") if on else Color("a7abb3"), Color("111111") if on else Color("e6e1d8"))
		b.flat = false
		var st := StyleBoxFlat.new()
		st.bg_color = (Color("7fd49a") if flip else Color("e8e4dc")) if on else Color(1, 1, 1, 0.06)
		st.set_corner_radius_all(14)
		st.content_margin_left = 12
		st.content_margin_right = 12
		st.content_margin_top = 5
		st.content_margin_bottom = 5
		for k in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(k, st)
		var idx: int = i
		b.pressed.connect(func():
			Sfx.play("click", 0.5)
			_show_phone(idx))
		tabs.add_child(b)
	v.add_child(tabs)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var body := Ui.vbox(6)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(body)
	v.add_child(sc)
	outer.add_child(v)
	var wrap := Ui.vbox(14)
	wrap.add_child(outer)
	var close := Ui.button("닫기", 19, func(): close_modal(), Ui.serif_b)
	close.alignment = HORIZONTAL_ALIGNMENT_CENTER
	wrap.add_child(close)
	return [wrap, body, sc]


func _entry_box(title: String, sub: String, strong := false) -> PanelContainer:
	var p := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(1, 1, 1, 0.05)
	st.set_corner_radius_all(12)
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 10
	st.content_margin_bottom = 10
	p.add_theme_stylebox_override("panel", st)
	var v := Ui.vbox(3)
	v.add_child(Ui.label(title, 16, Color("f1d6a8") if strong else Color("e6e1d8"), Ui.sans_b, true))
	if sub != "":
		v.add_child(Ui.label(sub, 13, Color("8b8f98"), Ui.sans))
	p.add_child(v)
	p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return p


func _show_phone(ai: int) -> void:
	var P: Dictionary = ep.phone
	var app: Dictionary = P.apps[ai]
	var parts := _phone_shell(P, ai)
	var body: VBoxContainer = parts[1]
	match String(app.type):
		"threads":
			for ti in app.threads.size():
				var th: Dictionary = app.threads[ti]
				var last := ""
				for m in th.msgs:
					if m.has("t"):
						last = m.t
				var e := _entry_box(th.name, last)
				var k: int = ti
				e.gui_input.connect(func(ev):
					if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
						_show_thread(ai, k))
				body.add_child(e)
		"list":
			for en in app.entries:
				var e := _entry_box(en.title, en.get("sub", ""), en.get("strong", false))
				if en.has("body"):
					var bl := Ui.label(en.body, 15, Color("d7d3cb"), Ui.sans, true)
					bl.custom_minimum_size = Vector2(280, 0)
					bl.visible = false
					e.get_child(0).add_child(bl)
					var entry: Dictionary = en
					e.gui_input.connect(func(ev):
						if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
							bl.visible = not bl.visible
							Sfx.play("click", 0.5)
							if entry.has("clue"):
								get_tree().create_timer(0.3).timeout.connect(func(): add_clue(entry.clue)))
				body.add_child(e)
			if app.has("clue"):
				get_tree().create_timer(0.5).timeout.connect(func(): add_clue(app.clue))
		_:
			for cap in app.entries:
				var row := Ui.hbox(12)
				var sw := ColorRect.new()
				sw.color = Color("2a2e36")
				sw.custom_minimum_size = Vector2(58, 58)
				row.add_child(sw)
				var l := Ui.label(cap, 14, Color("c9c5bd"), Ui.sans, true)
				l.custom_minimum_size = Vector2(230, 0)
				row.add_child(l)
				body.add_child(row)
	open_modal(parts[0])


func _show_thread(ai: int, ti: int) -> void:
	var P: Dictionary = ep.phone
	var th: Dictionary = P.apps[ai].threads[ti]
	var parts := _phone_shell(P, ai)
	var body: VBoxContainer = parts[1]
	var sc: ScrollContainer = parts[2]
	var head := Ui.hbox(10)
	head.add_child(Ui.button("‹  목록", 15, func(): _show_phone(ai), Ui.sans_b, Color("a7abb3")))
	head.add_child(Ui.label(th.name, 17, Color("e6e1d8"), Ui.sans_b))
	body.add_child(head)
	var flip: bool = P.skin == "flip"
	for m in th.msgs:
		if m.has("d"):
			var dl := Ui.label(m.d, 12, Color("6f747d"), Ui.sans)
			dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			body.add_child(dl)
			continue
		var me: bool = m.get("me", 0) == 1
		var row := Ui.hbox(0)
		row.alignment = BoxContainer.ALIGNMENT_END if me else BoxContainer.ALIGNMENT_BEGIN
		var bub := PanelContainer.new()
		var st := StyleBoxFlat.new()
		st.bg_color = (Color("7fd49a") if flip else Color("c9a466")) if me else Color("262a33")
		st.set_corner_radius_all(14)
		st.content_margin_left = 12
		st.content_margin_right = 12
		st.content_margin_top = 8
		st.content_margin_bottom = 8
		bub.add_theme_stylebox_override("panel", st)
		var l := Ui.label(m.t, 15, Color("1a140b") if me else Color("e6e1d8"), Ui.sans, true)
		var tw: float = Ui.sans.get_string_size(m.t, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		l.custom_minimum_size = Vector2(min(230.0, tw + 4.0), 0)
		bub.add_child(l)
		row.add_child(bub)
		body.add_child(row)
	open_modal(parts[0])
	Sfx.play("click", 0.5)
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(sc):
		sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value)
	if th.has("clue"):
		get_tree().create_timer(0.6).timeout.connect(func(): add_clue(th.clue))


# ───────────────────────────── 패턴 잠금
class PatternPad extends Control:
	var sol: Array = []
	var on_ok: Callable
	var msg: Label
	var path: Array = []
	var cur = null
	var drawing := false
	var state := ""
	var tries := 0

	func _init(s: Array, ok: Callable, m: Label) -> void:
		for x in s:
			sol.append(int(x))
		on_ok = ok
		msg = m
		custom_minimum_size = Vector2(300, 300)
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _pt(i: int) -> Vector2:
		return Vector2(50 + (i % 3) * 100, 50 + (i / 3) * 100)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.08, 0.1))
		var col := Color("e8e4dc")
		if state == "bad":
			col = Color("e0605a")
		elif state == "ok":
			col = Color("7fd49a")
		if path.size() > 0:
			var pts := PackedVector2Array()
			for i in path:
				pts.append(_pt(i))
			if drawing and cur != null:
				pts.append(cur)
			if pts.size() > 1:
				draw_polyline(pts, Color(col, 0.75), 6.0, true)
		for i in range(9):
			var on: bool = path.has(i)
			draw_circle(_pt(i), 12.0 if on else 8.0, col if on else Color(1, 1, 1, 0.4))

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				state = ""
				drawing = true
				path = []
				_try(e.position)
				cur = e.position
			else:
				drawing = false
				cur = null
				_check()
			queue_redraw()
		elif e is InputEventMouseMotion and drawing:
			cur = e.position
			_try(cur)
			queue_redraw()

	func _try(p: Vector2) -> void:
		for i in range(9):
			if path.has(i):
				continue
			if p.distance_to(_pt(i)) < 34.0:
				if path.size() > 0:
					var a: int = path[-1]
					var ra := a / 3
					var ca := a % 3
					var rb := i / 3
					var cb := i % 3
					if (ra + rb) % 2 == 0 and (ca + cb) % 2 == 0:
						var mid := (ra + rb) / 2 * 3 + (ca + cb) / 2
						if not path.has(mid):
							path.append(mid)
				path.append(i)
				Sfx.play("click", 0.4)

	func _check() -> void:
		if path.size() < 2:
			path = []
			return
		if path == sol:
			state = "ok"
			msg.text = "잠금 해제"
			queue_redraw()
			await get_tree().create_timer(0.35).timeout
			on_ok.call()
		else:
			tries += 1
			state = "bad"
			Sfx.play("error", 0.6)
			msg.text = "패턴이 맞지 않는다." + (" 어딘가에 힌트가 남아 있을지도 모른다." if tries >= 3 else "")
			queue_redraw()
			await get_tree().create_timer(0.65).timeout
			if state == "bad":
				path = []
				state = ""
				queue_redraw()


func open_pattern(sol: Array, ok: Callable) -> void:
	var p := Ui.panel(Ui.dark_box(0.98, 30, 0.1))
	var v := Ui.vbox(14)
	var t := Ui.label("패턴을 그려 잠금 해제", 17, Ui.ACCENT, Ui.sans_b)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var msg := Ui.label("점을 이어 그린다.", 15, Ui.DIM, Ui.sans, true)
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var pad := PatternPad.new(sol, func():
		close_modal(true)
		ok.call(), msg)
	v.add_child(pad)
	v.add_child(msg)
	var b := Ui.button("그만두기", 18, func(): close_modal(), Ui.serif_b)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(b)
	p.add_child(v)
	open_modal(p)


# ───────────────────────────── 숫자 자물쇠
func open_combo(code: String, ok: Callable, title := "숫자 자물쇠", hint := "네 자리 숫자. 키보드로도 넣을 수 있다.") -> void:
	if touch:
		hint = hint.replace(" 키보드로도 넣을 수 있다.", " ▲ ▼를 눌러 맞춘다.")
	var vals := [0, 0, 0, 0]
	var cursor := [0]
	var p := Ui.panel(Ui.dark_box(0.98, 34, 0.1))
	var v := Ui.vbox(14)
	var t := Ui.label(title, 17, Ui.ACCENT, Ui.sans_b)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var wheels := Ui.hbox(14)
	wheels.alignment = BoxContainer.ALIGNMENT_CENTER
	var digits := []
	var msg := Ui.label(hint, 15, Ui.DIM, Ui.sans, true)
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var show := func():
		for i in range(4):
			digits[i].text = str(vals[i])
			digits[i].add_theme_color_override("font_color", Color("f2d7a4") if i == cursor[0] else Color("b89a6a"))
	for i in range(4):
		var col := Ui.vbox(4)
		var up := Ui.button("▲", 18, Callable(), Ui.sans, Ui.DIM)
		up.alignment = HORIZONTAL_ALIGNMENT_CENTER
		var dg := PanelContainer.new()
		var st := StyleBoxFlat.new()
		st.bg_color = Color("3a2a1c")
		st.border_color = Color("6b5132")
		st.set_border_width_all(1)
		st.set_corner_radius_all(6)
		st.content_margin_left = 18
		st.content_margin_right = 18
		st.content_margin_top = 6
		st.content_margin_bottom = 6
		dg.add_theme_stylebox_override("panel", st)
		var dl := Ui.label("0", 40, Color("f2d7a4"), Ui.serif_b)
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dg.add_child(dl)
		digits.append(dl)
		var dn := Ui.button("▼", 18, Callable(), Ui.sans, Ui.DIM)
		dn.alignment = HORIZONTAL_ALIGNMENT_CENTER
		var k: int = i
		up.pressed.connect(func():
			vals[k] = (vals[k] + 1) % 10
			cursor[0] = k
			Sfx.play("click", 0.5)
			show.call())
		dn.pressed.connect(func():
			vals[k] = (vals[k] + 9) % 10
			cursor[0] = k
			Sfx.play("click", 0.5)
			show.call())
		col.add_child(up)
		col.add_child(dg)
		col.add_child(dn)
		wheels.add_child(col)
	v.add_child(wheels)
	v.add_child(msg)
	var try_open := func():
		var s := ""
		for x in vals:
			s += str(x)
		if s == code:
			msg.text = "딸깍 — 열렸다."
			get_tree().create_timer(0.3).timeout.connect(func():
				close_modal(true)
				ok.call())
		else:
			msg.text = "딸깍. 열리지 않는다."
			Sfx.play("error", 0.6)
			var tw := create_tween()
			for dx in [-8, 8, -6, 6, 0]:
				tw.tween_property(wheels, "position:x", wheels.position.x + dx, 0.05)
	var row := Ui.hbox(30)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(Ui.button("그만두기", 18, func(): close_modal(), Ui.serif, Ui.DIM))
	row.add_child(Ui.button("열어 본다", 20, try_open, Ui.serif_b))
	v.add_child(row)
	p.add_child(v)
	open_modal(p)
	show.call()
	modal_key_cb = func(e: InputEventKey):
		var kc: int = e.physical_keycode
		if kc >= KEY_0 and kc <= KEY_9:
			vals[cursor[0]] = kc - KEY_0
			cursor[0] = (cursor[0] + 1) % 4
			Sfx.play("click", 0.5)
		elif kc >= KEY_KP_0 and kc <= KEY_KP_9:
			vals[cursor[0]] = kc - KEY_KP_0
			cursor[0] = (cursor[0] + 1) % 4
			Sfx.play("click", 0.5)
		elif kc == KEY_LEFT:
			cursor[0] = (cursor[0] + 3) % 4
		elif kc == KEY_RIGHT:
			cursor[0] = (cursor[0] + 1) % 4
		elif kc == KEY_UP:
			vals[cursor[0]] = (vals[cursor[0]] + 1) % 10
		elif kc == KEY_DOWN:
			vals[cursor[0]] = (vals[cursor[0]] + 9) % 10
		elif kc == KEY_ENTER or kc == KEY_KP_ENTER:
			try_open.call()
		show.call()
