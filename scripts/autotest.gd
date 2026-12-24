extends Node
## 개발용 자동 점검: 실행 인자 --autotest 가 있을 때만 동작 (스크린샷 저장)

var out := ""
var n := 0


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(out.path_join("%02d_%s.png" % [n, name]))
	n += 1


func _press(root, contains: String) -> bool:
	if not is_instance_valid(root):
		return false
	for b in root.find_children("*", "Button", true, false):
		if b.visible and not b.disabled and contains in b.text:
			b.pressed.emit()
			return true
	return false


func run(o: String, ei: int, full: bool) -> void:
	out = o
	DirAccess.make_dir_recursive_absolute(out)
	await _wait(1.2)
	if ei == 0:
		await _shot("title")
	var E: Dictionary = Game.EPISODES[ei]
	Game.show_brief(E)
	await _wait(0.4)
	if ei == 0:
		await _shot("brief")
	Game.enter_room()
	await _wait(1.6)
	if ei == 0:
		await _shot("pause")
	for i in range(40):
		if Game.pause_root.visible:
			break
		await _wait(0.1)
	Game.hide_pause()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _wait(0.8)
	var room = Game.world
	print("AUTOTEST room preview=", room.preview, " stage=", Game.stage)
	var views := [[0.0, -0.5], [0.95, -0.38], [-0.95, -0.35], [PI, -0.3]]
	for i in views.size():
		room.yaw = views[i][0]
		room.pitch = views[i][1]
		await _wait(0.5)
		await _shot("view%d" % i)
	# 얼룩: 뿌리고 문지르기
	var st = room.stains[0]
	var sp := Vector3(st.def.pos[0], 0, st.def.pos[2])
	room.player.position = sp + Vector3(0, 0, 0.75)
	await _wait(0.3)
	var dz: float = room.player.position.z - sp.z
	room.yaw = 0.0
	room.pitch = -atan2(room.eye - float(st.def.pos[1]), max(0.2, dz))
	room.select_tool(2)
	room.using = true
	await _wait(2.2)
	await _shot("spray")
	room.using = false
	print("AUTOTEST player=", room.player.position, " yaw=", room.yaw, " pitch=", room.pitch)
	if room.aim:
		print("AUTOTEST aim=", room.aim.type, " pos=", room.aim.pos, " dist=", room.aim.dist)
	print("AUTOTEST spray progress=", st.progress)
	room.select_tool(3)
	room.using = true
	for k in range(260):
		room.scrub_motion += 18.0
		await get_tree().physics_frame
	room.using = false
	await _wait(0.4)
	print("AUTOTEST scrub: progress=", st.progress, " done=", st.done)
	await _shot("scrub")
	# 분류 카드
	for it in room.items:
		if it.state == "idle" and not it.hidden and it.def.kind == "trash":
			room.open_card(it)
			break
	await _wait(0.6)
	await _shot("card")
	room.card_action("trash")
	# 조사 지점 (숨은 물건 공개)
	for en in room.envs:
		if en.def.has("reveal"):
			room.use_env(en)
	await _wait(1.0)
	await _shot("env")
	for it in room.items:
		if it.state != "gone":
			room.sort_item(it, it.def.kind != "trash")
	for s2 in room.stains:
		s2.done = true
		s2.progress = 1.0
	room.complete = true
	room.try_exit()
	await _wait(2.4)
	await _shot("inspect")
	var ins = Game.world
	ins.toggle_uv()
	await _wait(0.4)
	await _shot("uv")
	ins.toggle_uv()
	if full:
		var first := true
		for id in E.docs:
			Game.open_doc(id)
			await _wait(0.5)
			if first or E.docs[id].style == "letter":
				await _shot("doc_" + id)
			first = false
			Game.close_modal()
		if E.phone.pattern != null:
			Game.open_phone()
			await _wait(0.4)
			await _shot("pattern")
			Game.close_modal()
		Game.S.phone_unlocked = true
		Game.open_phone()
		await _wait(0.4)
		await _shot("phone")
		Game.close_modal()
		if E.phone.apps[0].type == "threads":
			Game._show_thread(0, 0)
		await _wait(0.5)
		await _shot("chat")
		Game.close_modal()
	for d in E.items:
		if d.get("extra", false) and not Game.S.kept.has(d.id):
			Game.S.kept.append(d.id)
	ins.refresh()
	var shown := 0
	for d in E.items:
		if Game.S.kept.has(d.id) and d.kind == "clue" and shown < 4:
			ins.select(d.id)
			await _wait(0.5)
			await _shot("item_" + d.id)
			shown += 1
	# UV 무늬가 있는 물건: 무늬 쪽으로 돌리고 UV를 켜서 찍는다
	for d in E.items:
		if not Game.S.kept.has(d.id) or not ins.models.has(d.id):
			continue
		var uvs: Array = ins.models[d.id].res.get("uv", [])
		if uvs.is_empty():
			continue
		ins.select(d.id)
		await _wait(0.4)
		if uvs[0].position.y < 0.0:
			ins.pivot.rotate_x(PI)
		ins._set_uv(true)
		await _wait(0.4)
		await _shot("uvitem_" + d.id)
		ins._set_uv(false)
	if not full:
		get_tree().quit()
		return
	for k in E.clues:
		if not Game.S.clues.has(k):
			Game.S.clues.append(k)
	Game.go_board()
	await _wait(5.0)
	await _shot("board")
	var b = Game.board
	for qi in range(E.questions.size()):
		var Q: Dictionary = E.questions[qi]
		b._pick_opt(1 if int(Q.answer) == 0 else 0)
		b._submit()
		var c := 0
		for x in Q.evidence:
			if Game.S.clues.has(x) and c < 2:
				b._toggle_ev(x)
				c += 1
		b._pick_opt(int(Q.answer))
		b._submit()
		await _wait(0.4)
		if qi == 0:
			await _shot("answered")
		b._submit()
		await _wait(0.3)
	for i in range(8):
		if not _press(b, "▸"):
			break
		await _wait(0.25)
	await _wait(0.6)
	await _shot("letter")
	_press(b, "태워")
	await _wait(1.6)
	await _shot("burning")
	for i in range(60):
		await _wait(0.2)
		var found := false
		for bb in b.find_children("*", "Button", true, false):
			if "계속" in bb.text:
				found = true
		if found:
			break
	for i in range(6):
		print("AUTOTEST press ", _press(b, "▸"), " stage=", Game.stage)
		await _wait(0.4)
	await _wait(2.2)
	await _shot("result")
	print("AUTOTEST done stage=", Game.stage)
	get_tree().quit()


# ───────────── 실제 입력 흉내: 상호작용 반복 점검
func _key(k: int) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().physics_frame
	var r := InputEventKey.new()
	r.keycode = k
	r.physical_keycode = k
	r.pressed = false
	Input.parse_input_event(r)
	await get_tree().process_frame


func _face(room, target: Vector3, dist := 0.95) -> void:
	var c := Vector3(0, 0, 0)
	var dir := (Vector3(c.x, 0, c.z) - Vector3(target.x, 0, target.z))
	if dir.length() < 0.05:
		dir = Vector3(0, 0, 1)
	dir = dir.normalized()
	room.player.position = Vector3(target.x, 0, target.z) + dir * dist
	for i in range(3):
		await get_tree().physics_frame
	for k in range(3):
		var to: Vector3 = target - room.cam.global_position
		room.yaw = atan2(-to.x, -to.z)
		room.pitch = atan2(to.y, Vector2(to.x, to.z).length())
		await get_tree().physics_frame
		await get_tree().physics_frame


func input_test(o: String, ei: int) -> void:
	out = o
	DirAccess.make_dir_recursive_absolute(out)
	await _wait(1.0)
	Game.show_brief(Game.EPISODES[ei])
	await _wait(0.3)
	Game.enter_room()
	for i in range(60):
		if Game.pause_root.visible:
			break
		await _wait(0.1)
	Game.hide_pause()
	await _wait(0.5)
	var room = Game.world
	var tried := 0
	for it in room.items:
		if tried >= 6 or it.hidden or it.state != "idle":
			continue
		tried += 1
		var tp: Vector3 = it.root.global_position + Vector3(0, 0.03, 0)
		await _face(room, tp)
		var aim_s: String = ("%s:%s" % [room.aim.type, room.aim.obj.def.id if room.aim.type == "item" else ""]) if room.aim else "none"
		await _key(KEY_E)
		var opened: bool = room.card != null
		await _key(KEY_Q if it.def.kind == "trash" else KEY_E)
		await _wait(0.5)
		print("INPUT item=%s aim=%s card_opened=%s final_state=%s paused=%s" % [it.def.id, aim_s, opened, it.state, Game.paused])
	for en in room.envs:
		await _face(room, Vector3(en.def.pos[0], en.def.pos[1], en.def.pos[2]), 1.0)
		var a: String = room.aim.type if room.aim else "none"
		var before: bool = en.used
		await _key(KEY_E)
		await _wait(0.3)
		print("INPUT env=%s aim=%s used_before=%s used_after=%s" % [en.def.id, a, before, en.used])
	# 손 도구로 왼쪽 클릭
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await _wait(0.2)
	print("INPUT mouse_mode=", Input.mouse_mode)
	room.select_tool(1)
	var left := 0
	for it in room.items:
		if left >= 3 or it.hidden or it.state != "idle":
			continue
		left += 1
		await _face(room, it.root.global_position + Vector3(0, 0.03, 0))
		await _click(MOUSE_BUTTON_LEFT, Vector2(640, 360))
		var opened: bool = room.card != null
		await _click(MOUSE_BUTTON_LEFT, Vector2(640, 360))
		await _wait(0.4)
		print("INPUT lmb item=%s card_opened=%s after_second_click_card=%s state=%s" % [it.def.id, opened, room.card != null, it.state])
		if room.card != null:
			await _key(KEY_X)
			await _wait(0.4)
	# 조사 단계 클릭
	for it in room.items:
		if it.state != "gone":
			room.sort_item(it, it.def.kind != "trash")
	for s2 in room.stains:
		s2.done = true
	room.complete = true
	room.try_exit()
	await _wait(2.4)
	var ins = Game.world
	for d in Game.EPISODES[ei].items:
		if not Game.S.kept.has(d.id) or not d.has("spots"):
			continue
		ins.select(d.id)
		await _wait(0.5)
		for sp in ins.cur.m.spots:
			if sp.def.get("uv", false):
				continue
			var rot := 0
			var sp_pos: Vector3 = sp.body.global_position
			var nw: Vector3 = (sp.body.global_transform.basis * Vector3.UP).normalized()
			if nw.dot((ins.cam.global_position - sp_pos).normalized()) < 0.15:
				ins._rotate(Vector2(PI, 0))
				await _wait(0.3)
				rot = 1
				sp_pos = sp.body.global_position
			var vp: Vector2 = ins.cam.unproject_position(sp_pos)
			var sc: Vector2 = vp * (Vector2(get_window().size) / get_viewport().get_visible_rect().size)
			var before: int = Game.S.spots.size()
			await _click(MOUSE_BUTTON_LEFT, sc)
			await _wait(0.5)
			var m: bool = Game.modal_open
			if m:
				await _key(KEY_ESCAPE)
				await _wait(0.3)
			print("INPUT inspect item=%s spot=%s rotated=%s screen=%s spots %d->%d modal=%s" % [d.id, sp.name, rot, sc, before, Game.S.spots.size(), m])
			ins.reset_view()
			await _wait(0.3)
	await _shot("input_end")
	get_tree().quit()


func _click(btn: int, pos: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = btn
	e.position = pos
	e.global_position = pos
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().physics_frame
	var r := InputEventMouseButton.new()
	r.button_index = btn
	r.position = pos
	r.global_position = pos
	r.pressed = false
	Input.parse_input_event(r)
	await get_tree().process_frame


func pause_test(o: String, ei: int) -> void:
	out = o
	DirAccess.make_dir_recursive_absolute(out)
	await _wait(1.0)
	Game.show_brief(Game.EPISODES[ei])
	await _wait(0.3)
	Game.enter_room()
	for i in range(80):
		if Game.pause_root.visible:
			break
		await _wait(0.1)
	await _wait(0.8)
	await _shot("pause_first")
	Game.hide_pause()
	await _wait(1.5)
	Game.world.yaw = 0.9
	Game.world.pitch = -0.25
	await _wait(0.6)
	Game.show_pause(false)
	await _wait(0.8)
	var rows := Game.pause_root.find_children("*", "Button", true, false)
	if rows.size() > 3:
		rows[3].mouse_entered.emit()
	await _wait(0.2)
	await _shot("pause")
	Game.quit_to_title()
	await _wait(0.5)
	var cr := Game.modal_root.find_children("*", "Button", true, false)
	if cr.size() > 0:
		cr[0].mouse_entered.emit()
	await _wait(0.2)
	await _shot("quit_confirm")
	Game.close_modal()
	await _wait(0.3)
	print("PAUSE after stay pause_visible=", Game.pause_root.visible, " stage=", Game.stage)
	Game.hide_pause()
	await _wait(0.6)
	await _shot("after_resume")
	get_tree().quit()


# ───────────── 터치 조작 점검 (--touch --touchtest)
func _wp(p: Vector2) -> Vector2:
	var vr := get_viewport().get_visible_rect().size
	return p * Vector2(DisplayServer.window_get_size()) / vr


func _touch(idx: int, p: Vector2, on: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = idx
	e.position = _wp(p)
	e.pressed = on
	Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().physics_frame


func _tdrag(idx: int, a: Vector2, b: Vector2, steps: int) -> void:
	for i in steps:
		var e := InputEventScreenDrag.new()
		e.index = idx
		e.position = _wp(a.lerp(b, float(i + 1) / steps))
		e.relative = _wp(b - a) / steps
		Input.parse_input_event(e)
		await get_tree().physics_frame


func _btn(room, id: String) -> Vector2:
	room.touchpad._layout()
	for b in room.touchpad.btns:
		if b.id == id:
			return b.c
	return Vector2(-1, -1)


func _tap(room, id: String, hold := 0.0) -> void:
	var c := _btn(room, id)
	await _touch(3, c, true)
	if hold > 0.0:
		await _wait(hold)
	await _touch(3, c, false)


func touch_test(o: String, ei: int) -> void:
	out = o
	DirAccess.make_dir_recursive_absolute(out)
	await _wait(1.0)
	Game.show_brief(Game.EPISODES[ei])
	await _wait(0.3)
	Game.enter_room()
	for i in range(80):
		if Game.pause_root.visible:
			break
		await _wait(0.1)
	await _wait(0.6)
	await _shot("touch_pause_first")
	Game.hide_pause()
	await _wait(1.0)
	var room = Game.world
	var vr := get_viewport().get_visible_rect().size
	print("TOUCH touch=", Game.touch, " pad=", room.touchpad != null, " vr=", vr, " win=", DisplayServer.window_get_size())
	await _shot("touch_hud")
	var p0: Vector3 = room.player.position
	var sb := Vector2(170, vr.y - 175)
	await _touch(0, sb, true)
	await _tdrag(0, sb, sb + Vector2(0, -90), 10)
	await _wait(0.6)
	await _touch(0, sb + Vector2(0, -90), false)
	print("TOUCH move dist=%.2f tmove_after=%s" % [room.player.position.distance_to(p0), room.tmove])
	var y0: float = room.yaw
	var lp := Vector2(vr.x * 0.6, vr.y * 0.4)
	await _touch(1, lp, true)
	await _tdrag(1, lp, lp + Vector2(220, 0), 10)
	await _touch(1, lp + Vector2(220, 0), false)
	print("TOUCH look dyaw=%.2f" % (room.yaw - y0))
	await _tap(room, "t2")
	var t2: int = room.tool
	await _tap(room, "t1")
	print("TOUCH tool after t2=%d after t1=%d" % [t2, room.tool])
	var done := 0
	for it in room.items:
		if done >= 2 or it.hidden or it.state != "idle" or it.def.kind == "clue":
			continue
		done += 1
		await _face(room, it.root.global_position + Vector3(0, 0.03, 0))
		await _tap(room, "use")
		await _wait(0.3)
		var opened: bool = room.card != null
		if done == 1:
			await _shot("touch_card")
		await _tap(room, "keep" if it.def.kind != "trash" else "trash")
		await _wait(0.5)
		print("TOUCH item=%s card=%s state=%s" % [it.def.id, opened, it.state])
	var st = room.stains[0]
	var sp := Vector3(st.def.pos[0], 0, st.def.pos[2])
	await _face(room, sp + Vector3(0, 0.02, 0), 1.0)
	var pr0: float = st.progress
	await _tap(room, "t2")
	await _tap(room, "use", 1.6)
	await _tap(room, "t3")
	await _tap(room, "use", 3.0)
	print("TOUCH stain progress %.2f -> %.2f aim=%s" % [pr0, st.progress, room.aim.type if room.aim else "none"])
	await _tap(room, "pause")
	await _wait(0.6)
	print("TOUCH pause visible=", Game.pause_root.visible)
	await _shot("touch_pause")
	get_tree().quit()


# ───────────── 보관함 · 업데이트 노트 · 크레딧 점검 (--featuretest)
func feature_test(o: String) -> void:
	out = o
	DirAccess.make_dir_recursive_absolute(out)
	Game.save.erase("seen_notes")
	Game.show_title()
	await _wait(1.2)
	await _shot("title_new")
	Game.open_updates()
	await _wait(0.5)
	await _shot("updates")
	print("FEAT seen_notes=", Game.save.get("seen_notes", ""), " updates=", Game.UPDATES.size())
	Game.close_modal()
	Game.show_title()
	await _wait(0.6)
	await _shot("title_seen")
	Game.show_credits()
	await _wait(11.0)
	await _shot("credits")
	Game.show_brief(Game.EPISODES[0])
	await _wait(0.3)
	Game.enter_room()
	for i in range(80):
		if Game.pause_root.visible:
			break
		await _wait(0.1)
	Game.hide_pause()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _wait(0.6)
	var room = Game.world
	var tr = null
	var kp = null
	for it in room.items:
		if it.hidden:
			continue
		if tr == null and it.def.kind == "trash":
			tr = it
		elif kp == null and it.def.kind == "keep":
			kp = it
	room.sort_item(tr, true)
	room.sort_item(kp, true)
	await _wait(0.6)
	print("FEAT kept=", room.kept_items().size(), " err=", Game.S.err.kept_trash, " sorted=", Game.S.sorted.size())
	await _key(KEY_I)
	await _wait(0.4)
	print("FEAT inventory open=", Game.modal_open)
	await _shot("inventory")
	room.take_out(tr)
	Game.open_inventory()
	await _wait(0.3)
	await _shot("inventory_after")
	print("FEAT after take_out kept=", room.kept_items().size(), " err=", Game.S.err.kept_trash, " state=", tr.state, " visible=", tr.root.visible, " scale=", tr.root.scale, " shape_off=", tr.shape.disabled)
	await _key(KEY_I)
	await _wait(0.3)
	print("FEAT inventory closed=", not Game.modal_open, " paused=", Game.paused)
	room.yaw = 0.0
	await _wait(0.4)
	get_tree().quit()


# ───────────── 터치로 조사 단계 버튼 누르기 (--touch --uvtouchtest)
func uv_touch_test(o: String, ei: int) -> void:
	out = o
	DirAccess.make_dir_recursive_absolute(out)
	await _wait(1.0)
	Game.show_brief(Game.EPISODES[ei])
	await _wait(0.3)
	Game.enter_room()
	for i in range(80):
		if Game.pause_root.visible:
			break
		await _wait(0.1)
	Game.hide_pause()
	await _wait(0.5)
	var room = Game.world
	for it in room.items:
		if it.state != "gone":
			room.sort_item(it, it.def.kind != "trash")
	for s2 in room.stains:
		s2.done = true
		s2.progress = 1.0
	room.complete = true
	room.try_exit()
	await _wait(2.4)
	var ins = Game.world
	var c: Vector2 = ins.U.uvb.get_global_rect().get_center()
	print("UVT before=", ins.uv, " btn=", c)
	await _touch(0, c, true)
	await _wait(0.1)
	await _touch(0, c, false)
	await _wait(0.3)
	print("UVT after one tap=", ins.uv)
	await _shot("uv_tap")
	await _touch(0, c, true)
	await _wait(0.1)
	await _touch(0, c, false)
	await _wait(0.3)
	print("UVT after two taps=", ins.uv)
	get_tree().quit()


# ───────────── 웹에서 실제 브라우저 터치를 기다리며 UV 상태 기록 (--uvwait)
func uv_wait_test(ei: int) -> void:
	await _wait(1.0)
	Game.show_brief(Game.EPISODES[ei])
	await _wait(0.3)
	Game.enter_room()
	for i in range(80):
		if Game.pause_root.visible:
			break
		await _wait(0.1)
	Game.hide_pause()
	await _wait(0.5)
	var room = Game.world
	for it in room.items:
		if it.state != "gone":
			room.sort_item(it, it.def.kind != "trash")
	for s2 in room.stains:
		s2.done = true
		s2.progress = 1.0
	room.complete = true
	room.try_exit()
	await _wait(2.4)
	var ins = Game.world
	var vr := get_viewport().get_visible_rect().size
	var c: Vector2 = ins.U.uvb.get_global_rect().get_center() * Vector2(DisplayServer.window_get_size()) / vr
	print("UVW ready css=", c.x, ",", c.y, " touch=", Game.touch)
	var last: bool = ins.uv
	var flips := 0
	for i in range(600):
		await get_tree().process_frame
		if ins.uv != last:
			last = ins.uv
			flips += 1
			print("UVW flip ", flips, " uv=", last, " frame=", i)
	print("UVW done flips=", flips, " uv=", ins.uv)


# ───────────── 설정 화면 · 새 버전 알림 점검 (--settingstest)
func _btns(text: String) -> Array:
	var out_b := []
	for b in Game.modal_root.find_children("*", "Button", true, false):
		if b.visible and b.text == text:
			out_b.append(b)
	return out_b


func _choice(text: String) -> Button:
	for b in Game.modal_root.find_children("*", "Button", true, false):
		if b.visible and b.text == text:
			return b
	return null


## 설정 다섯 쪽 · 기록 백업 코드 · 기록 파일 검사 (--settingstest)
func settings_test(o: String) -> void:
	out = o
	DirAccess.make_dir_recursive_absolute(out)
	await _wait(1.0)
	for i in 5:
		Game.open_settings(i)
		await _wait(0.4)
		await _shot("settings_%d" % i)
	Game.open_settings(0)
	await _wait(0.2)
	_choice("낮음").pressed.emit()
	await _wait(0.2)
	print("SET quality=", Game.settings.quality, " scale=", get_viewport().scaling_3d_scale)
	await _shot("settings_quality_low")
	for r in Game.modal_root.find_children("*", "", true, false):
		if r is Ui.InkRuler and r.hi == 90.0:
			r.set_value(84.0)
	print("SET fov=", Game.settings.fov)
	Game._settings_reset()
	await _wait(0.2)
	print("SET after reset quality=", Game.settings.quality, " fov=", Game.settings.fov, " bright=", Game.settings.bright)
	# 백업 코드: 만들고 → 읽고 → 한 글자 바꾸면 거절
	Game.save.done = {"ep1": {"grade": "A", "score": 80, "choice": "deliver", "best": 80}, "ep4": {"grade": "S", "score": 95, "choice": "burn", "best": 95}}
	var code: String = Game._backup_code()
	var back: Dictionary = Game._backup_read(code)
	var bad: Dictionary = Game._backup_read(code.substr(0, 20) + ("A" if code[20] != "A" else "B") + code.substr(21))
	print("SET backup len=", code.length(), " ok=", back.get("done", {}).size() == 2, " tampered_rejected=", bad.is_empty())
	# 망가진 설정 값은 기본값으로
	var cs: Dictionary = Game._clean_settings({"sens": "fast", "volume": 7.0, "quality": "ultra", "bob": 1, "fov": 40})
	print("SET clean sens=", cs.sens, " volume=", cs.volume, " quality=", cs.quality, " bob=", cs.bob, " fov=", cs.fov)
	# 4장 열림: 3장 기록 없이 4장을 끝낸 기록
	Game.show_title()
	await _wait(0.3)
	print("SET unlocked ch3=", Game._unlocked(2), " ch4=", Game._unlocked(3), " ch5=", Game._unlocked(4))
	await _shot("title_unlock")
	Game.open_settings(3)
	await _wait(0.2)
	Game._backup_show()
	await _wait(0.3)
	await _shot("backup_code")
	Game.close_modal()
	await _wait(0.2)
	Game.open_help()
	await _wait(0.3)
	await _shot("help")
	Game.close_modal()
	var d := {"version": "9.9.9", "notes": ["시험용 알림"], "windows": "https://github.com/EunYool10/LastRoom/releases/download/v9.9.9/LastRoom-Setup-9.9.9.exe", "page": "https://eunyool10.github.io/LastRoom/"}
	Game._show_update(d)
	await _wait(0.4)
	await _shot("update_notice")
	get_tree().quit()


## 새 버전 받기: 확인값이 맞을 때만 실행 (--updatetest, 127.0.0.1:8767 에 시험 파일)
func update_test(o: String) -> void:
	out = o
	await _wait(0.8)
	var url := "http://127.0.0.1:8767/dummy.exe"
	var good := FileAccess.get_sha256(out.path_join("dummy.exe"))
	for case in [["good", good], ["bad", "0".repeat(64)]]:
		var d := {"version": "9.9.%d" % (1 if case[0] == "good" else 2), "windows": url, "sha256": {"windows": case[1]}}
		print("UPD case ", case[0])
		Game._download_installer(d)
		for i in range(80):
			await _wait(0.25)
			if not is_instance_valid(Game._upd_dl):
				break
		await _wait(1.2)
		Game.close_modal()
	print("UPD outside url:")
	Game._download_installer({"version": "9.9.3", "windows": "https://example.com/x.exe", "sha256": {"windows": good}})
	print("UPD no hash:")
	Game._download_installer({"version": "9.9.4", "windows": url})
	await _wait(0.3)
	get_tree().quit()


## 보관함 · 폐기 봉투 꺼내기 · 서랍 다시 닫기 (--invtest)
func inv_test(o: String) -> void:
	out = o
	DirAccess.make_dir_recursive_absolute(out)
	await _wait(0.8)
	Game.show_brief(Game.EPISODES[0])
	await _wait(0.3)
	Game.enter_room()
	for i in range(80):
		if Game.pause_root.visible:
			break
		await _wait(0.1)
	Game.hide_pause()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _wait(0.6)
	var room = Game.world
	var keeps := []
	var trashes := []
	for it in room.items:
		if it.hidden:
			continue
		if it.def.kind == "trash" and trashes.size() < 3:
			trashes.append(it)
		elif it.def.kind == "keep" and keeps.size() < 3:
			keeps.append(it)
	room.sort_item(keeps[0], true)
	room.sort_item(trashes[0], true)
	room.sort_item(keeps[1], false)
	room.sort_item(trashes[1], false)
	room.sort_item(trashes[2], false)
	await _wait(0.6)
	print("INV kept=", room.kept_items().size(), " bag=", room.trashed_items().size(), " err=", Game.S.err)
	Game.open_inventory()
	await _wait(0.4)
	await _shot("inventory")
	Game.inv_sel = keeps[1].def.id
	Game.open_inventory(true)
	await _wait(0.3)
	await _shot("inventory_bag_selected")
	room.take_out(keeps[1])
	print("INV after bag take_out err=", Game.S.err, " state=", keeps[1].state, " visible=", keeps[1].root.visible)
	Game.close_modal()
	await _wait(0.3)
	Game.open_inventory()
	await _wait(0.2)
	Game.close_modal()
	# 서랍: 열기 → 닫기 → 다시 열기
	var dr = null
	for en in room.envs:
		if en.def.id == "drawer":
			dr = en
	var node: Node3D = room.find_child("deskDrawer", true, false)
	var z0: float = node.position.z
	room.use_env(dr)
	await _wait(1.0)
	var z1: float = node.position.z
	var letter = null
	for it in room.items:
		if it.def.id == dr.def.reveal:
			letter = it
	var shown1: bool = letter.root.visible
	room.use_env(dr)
	await _wait(1.0)
	var z2: float = node.position.z
	var shown2: bool = letter.root.visible
	room.use_env(dr)
	await _wait(1.0)
	print("INV drawer z %.2f -> open %.2f -> closed %.2f -> open %.2f; letter shown %s / closed %s / reopen %s; shape_on=%s" % [z0, z1, z2, node.position.z, shown1, shown2, letter.root.visible, not dr.shape.disabled])
	await _face(room, Vector3(dr.def.pos[0], dr.def.pos[1], dr.def.pos[2]), 1.0)
	await _wait(0.3)
	await _shot("drawer_open")
	get_tree().quit()


## 인트로 (--introtest)
func intro_test(o: String) -> void:
	out = o
	DirAccess.make_dir_recursive_absolute(out)
	for i in 6:
		await _wait(0.8)
		await _shot("intro_%d" % i)
	await _wait(2.6)
	await _shot("intro_cover_text")
	await _key(KEY_SPACE)
	await _wait(1.4)
	print("INTRO stage=", Game.stage)
	await _shot("intro_after")
	get_tree().quit()


## 3장 다이어리 · 2장 난로 살펴보기 (--looktest)
func look_test(o: String) -> void:
	out = o
	DirAccess.make_dir_recursive_absolute(out)
	await _wait(0.8)
	# 2장 연탄난로
	Game.show_brief(Game.EPISODES[1])
	await _wait(0.3)
	Game.enter_room()
	for i in range(80):
		if Game.pause_root.visible:
			break
		await _wait(0.1)
	Game.hide_pause()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _wait(0.6)
	var room = Game.world
	await _face(room, Vector3(1.45, 0.4, -1.2), 1.3)
	await _wait(0.5)
	await _shot("ch2_stove")
	room.player.position = Vector3(0.2, 0, 0.6)
	room.yaw = atan2(-(1.45 - 0.2), -(-1.2 - 0.6))
	room.pitch = -0.25
	await _wait(0.5)
	await _shot("ch2_stove_far")
	# 3장 다이어리: 조사 단계에서 앞면 누르기
	Game.show_brief(Game.EPISODES[2])
	await _wait(0.3)
	Game.enter_room()
	for i in range(80):
		if Game.pause_root.visible:
			break
		await _wait(0.1)
	Game.hide_pause()
	await _wait(0.5)
	room = Game.world
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _face(room, Vector3(1.0, 0.85, 1.5), 1.2)
	await _wait(0.5)
	await _shot("ch3_kitchen")
	for it in room.items:
		if it.state != "gone":
			room.sort_item(it, it.def.kind != "trash")
	for s2 in room.stains:
		s2.done = true
		s2.progress = 1.0
	room.complete = true
	room.try_exit()
	await _wait(2.6)
	for k in range(60):
		if Game.stage == "inspect":
			break
		await _wait(0.1)
	var ins = Game.world
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ins.select("diary")
	await _wait(1.0)
	await _shot("ch3_diary")
	print("LOOK read button visible=", ins.U.read.visible, " text=", ins.U.read.text)
	ins.U.read.pressed.emit()
	await _wait(0.4)
	print("LOOK read button modal=", Game.modal_open)
	await _shot("ch3_diary_read")
	Game.close_modal()
	await _wait(0.2)
	for sp in ins.cur.m.spots:
		var c: Vector3 = sp.body.global_position
		var sc: Vector2 = ins.cam.unproject_position(c)
		var picked = ins._pick(sc)
		print("LOOK diary spot ", sp.name, " screen=", sc, " pick=", picked.name if picked != null else "none", " facing=", ins.cam.global_position.direction_to(c).dot(-(sp.body.global_transform.basis * Vector3.UP).normalized()))
		if sp.name == "front":
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.position = _wp(sc)
			e.global_position = e.position
			e.pressed = true
			Input.parse_input_event(e)
			await get_tree().process_frame
			var r := InputEventMouseButton.new()
			r.button_index = MOUSE_BUTTON_LEFT
			r.position = _wp(sc)
			r.global_position = r.position
			r.pressed = false
			Input.parse_input_event(r)
			await _wait(0.5)
			print("LOOK diary click modal=", Game.modal_open)
			await _shot("ch3_diary_click")
			Game.close_modal()
			await _wait(0.2)
	# 메이크업 박스 이중 바닥: 열기 → 닫기 → 열기
	ins.select("mkbox")
	await _wait(0.6)
	for sp in ins.cur.m.spots:
		if sp.name == "bottom":
			ins._activate(sp)
			await _wait(1.0)
			var z1: float = ins.cur.m.res.drawer.position.z
			ins._activate(sp)
			await _wait(1.0)
			var z2: float = ins.cur.m.res.drawer.position.z
			ins._activate(sp)
			await _wait(1.0)
			print("LOOK false bottom z open %.2f closed %.2f reopen %.2f" % [z1, z2, ins.cur.m.res.drawer.position.z])
	# 4장 싱크대
	Game.show_brief(Game.EPISODES[3])
	await _wait(0.3)
	Game.enter_room()
	for i in range(80):
		if Game.pause_root.visible:
			break
		await _wait(0.1)
	Game.hide_pause()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _wait(0.5)
	await _face(Game.world, Vector3(0.85, 0.83, 1.55), 1.1)
	await _wait(0.5)
	await _shot("ch4_sink")
	get_tree().quit()


# ───────────── 얼룩 판정 · 숙이기 점검 (--cleantest)
func _look_at_point(room, p: Vector3) -> void:
	var c: Vector3 = room.cam.global_position
	var to := p - c
	room.yaw = atan2(-to.x, -to.z)
	room.pitch = atan2(to.y, Vector2(to.x, to.z).length())
	await get_tree().physics_frame
	await get_tree().physics_frame


func clean_test(o: String, ei: int) -> void:
	out = o
	DirAccess.make_dir_recursive_absolute(out)
	await _wait(1.0)
	Game.show_brief(Game.EPISODES[ei])
	await _wait(0.3)
	Game.enter_room()
	for i in range(80):
		if Game.pause_root.visible:
			break
		await _wait(0.1)
	Game.hide_pause()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _wait(0.6)
	var room = Game.world
	# 숙이기
	var y0: float = room.head.position.y
	var e := InputEventKey.new()
	e.physical_keycode = KEY_CTRL
	e.keycode = KEY_CTRL
	e.pressed = true
	Input.parse_input_event(e)
	await _wait(0.6)
	var y1: float = room.head.position.y
	await _shot("crouch")
	var r := InputEventKey.new()
	r.physical_keycode = KEY_CTRL
	r.keycode = KEY_CTRL
	r.pressed = false
	Input.parse_input_event(r)
	await _wait(0.6)
	print("CLEAN crouch eye %.2f -> %.2f -> %.2f" % [y0, y1, room.head.position.y])
	for st in room.stains:
		var center: Vector3 = st.node.global_position
		await _face(room, center, 1.0)
		await _wait(0.1)
		# 가장자리 바로 바깥
		var edge: Vector3 = st.node.to_global(Vector3(st.w * 0.5 + 0.05, 0, 0))
		await _look_at_point(room, edge)
		var edge_ok: bool = room.stain_aim != null and room.stain_aim.obj == st
		# 얼룩 위에 물건을 올려 두고 가운데를 겨누기
		var blocker = null
		for it in room.items:
			if it.state == "idle" and not it.hidden:
				blocker = it
				break
		var keep_pos: Vector3 = blocker.root.global_position
		blocker.root.global_position = center + st.node.global_transform.basis.y * 0.02
		await _look_at_point(room, center)
		await _wait(0.05)
		var blocked_type: String = room.aim.type if room.aim else "none"
		var through_ok: bool = room.stain_aim != null and room.stain_aim.obj == st
		blocker.root.global_position = keep_pos
		# 뿌리고 문지르기: 얼룩 전체를 훑는다
		var t0 := Time.get_ticks_msec()
		var pts := []
		var nx := int(ceil(st.w / 0.14))
		var nz := int(ceil(st.h / 0.14))
		for j in nz + 1:
			for i in nx + 1:
				pts.append(st.node.to_global(Vector3(-st.w * 0.5 + st.w * i / nx, 0, -st.h * 0.5 + st.h * j / nz)))
		room.select_tool(2, true)
		room.set_use(true)
		for p in pts:
			await _look_at_point(room, p)
			await _wait(0.06)
		room.set_use(false)
		room.select_tool(3, true)
		var passes := 0
		while not st.done and passes < 4:
			passes += 1
			room.set_use(true)
			for p in pts:
				await _look_at_point(room, p)
				for f in range(8):
					room.scrub_motion += 25.0
					await get_tree().physics_frame
				if st.done:
					break
			room.set_use(false)
		print("CLEAN %s %s edge=%s item_on_top=%s(%s) done=%s progress=%.2f passes=%d secs=%.1f" % [st.def.id, st.def.surf, edge_ok, through_ok, blocked_type, st.done, st.progress, passes, (Time.get_ticks_msec() - t0) / 1000.0])
	get_tree().quit()


# ───────────── 이용 안내 화면 (--termstest)
func terms_test(o: String) -> void:
	out = o
	DirAccess.make_dir_recursive_absolute(out)
	await _wait(1.0)
	Game.open_terms(func(): print("TERMS agreed"))
	await _wait(0.4)
	await _shot("terms_agree")
	for b in Game.modal_root.find_children("*", "Button", true, false):
		if b.text == "동의하고 시작":
			b.pressed.emit()
	await _wait(0.3)
	print("TERMS saved=", Game.save.get("terms_ok", ""), " modal=", Game.modal_open)
	Game.save.erase("terms_ok")
	Game.write_save()
	Game.open_settings(4)
	await _wait(0.3)
	await _shot("settings_info")
	get_tree().quit()


## 물건마다 서서 · 숙여서 손이 닿는 자리에서 겨눌 수 있는지 (--reachtest, --ep=-1 이면 모든 장)
func reach_test(ei: int) -> void:
	await _wait(0.8)
	var eps: Array = [ei] if ei >= 0 else range(Game.EPISODES.size())
	for e in eps:
		Game.show_brief(Game.EPISODES[e])
		await _wait(0.2)
		Game.enter_room()
		for i in range(80):
			if Game.pause_root.visible:
				break
			await _wait(0.1)
		Game.hide_pause()
		await _wait(0.4)
		var room = Game.world
		for en in room.envs:
			if en.def.has("reveal"):
				room.use_env(en)
		await _wait(0.8)
		var space: PhysicsDirectSpaceState3D = room.get_world_3d().direct_space_state
		var cap := CapsuleShape3D.new()
		cap.radius = 0.27
		cap.height = 1.5
		var bodies := []
		for it in room.items:
			bodies.append(it.body.get_rid())
		var bad := []
		for it in room.items:
			if it.hidden or it.state != "idle":
				continue
			var c: Vector3 = it.shape.global_position
			var half: Vector3 = (it.shape.shape as BoxShape3D).size * 0.35
			var targets := [c]
			for sx in [-1, 1]:
				for sy in [-1, 1]:
					for sz in [-1, 1]:
						targets.append(it.shape.global_transform * Vector3(sx * half.x, sy * half.y, sz * half.z))
			var ex: Array[RID] = []
			for r in bodies:
				if r != it.body.get_rid():
					ex.append(r)
			var ok := false
			var x: float = -room.W / 2 + 0.28
			while x < room.W / 2 - 0.27 and not ok:
				var z: float = -room.D / 2 + 0.28
				while z < room.D / 2 - 0.27 and not ok:
					if Vector2(x - c.x, z - c.z).length() < 2.3:
						var qs := PhysicsShapeQueryParameters3D.new()
						qs.shape = cap
						qs.transform = Transform3D(Basis(), Vector3(x, 0.86, z))
						qs.collision_mask = 1
						if space.intersect_shape(qs, 1).is_empty():
							for eye in [room.eye, max(0.85, room.eye - 0.62)]:
								for tg in targets:
									var from := Vector3(x, eye, z)
									var to: Vector3 = from + (tg - from).normalized() * 3.2
									var q := PhysicsRayQueryParameters3D.create(from, to, 1 | 2 | 4 | 16)
									q.exclude = ex
									var hit := space.intersect_ray(q)
									if not hit.is_empty() and hit.collider != it.body and not hit.collider.has_meta("ref"):
										var q2 := PhysicsRayQueryParameters3D.create(from, to, 2)
										q2.exclude = ex
										var h2 := space.intersect_ray(q2)
										if not h2.is_empty() and from.distance_to(h2.position) - from.distance_to(hit.position) < 0.08:
											hit = h2
									if not hit.is_empty() and hit.collider == it.body and from.distance_to(hit.position) < 2.4:
										ok = true
										break
								if ok:
									break
					z += 0.15
				x += 0.15
			if not ok:
				bad.append("%s %s (%.2f, %.2f, %.2f)" % [it.def.id, it.def.name, c.x, c.y, c.z])
		print("REACH ", Game.EPISODES[e].id, " items=", room.items.size(), " unreachable=", bad)
	get_tree().quit()


func _mouse(p: Vector2, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = _wp(p)
	e.global_position = e.position
	e.pressed = pressed
	Input.parse_input_event(e)
	for i in 3:
		await get_tree().process_frame


func _mouse_move(p: Vector2, rel: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = _wp(p)
	e.global_position = e.position
	e.relative = rel
	Input.parse_input_event(e)
	for i in 2:
		await get_tree().process_frame


## 버튼 · 조사 · 집기가 씹히지 않는지 (--clicktest)
func click_test(o: String) -> void:
	out = o
	await _wait(1.0)
	# 1) 글자 버튼: 글자 오른쪽 12px 바깥을 눌러도 눌린다
	Game.open_settings(0)
	await _wait(0.4)
	var close_b: Button = null
	for b in Game.modal_root.find_children("*", "Button", true, false):
		if b.text == "닫기":
			close_b = b
	var r := close_b.get_global_rect()
	await _mouse(Vector2(r.end.x + 12, r.get_center().y), true)
	await _mouse(Vector2(r.end.x + 12, r.get_center().y), false)
	await _wait(0.4)
	print("CLICK text button 12px outside -> closed=", not Game.modal_open)
	# 2) 집기: 작은 물건에서 1.4° 비껴 겨눠도 잡힌다 (3장 포스트잇)
	Game.show_brief(Game.EPISODES[2])
	await _wait(0.3)
	Game.enter_room()
	for i in range(80):
		if Game.pause_root.visible:
			break
		await _wait(0.1)
	Game.hide_pause()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _wait(0.5)
	var room = Game.world
	var target = null
	for it in room.items:
		if it.def.id == "postit":
			target = it
	await _face(room, target.shape.global_position, 1.0)
	await _wait(0.2)
	room.player.rotation.y = room.yaw
	room.head.rotation.x = room.pitch
	room._raycast()
	var center_ok: bool = room.aim != null and room.aim.obj == target
	room.yaw += 0.025
	room.player.rotation.y = room.yaw
	room._raycast()
	var off_ok: bool = room.aim != null and room.aim.obj == target
	print("CLICK aim center=", center_ok, " offset 1.4deg=", off_ok)
	# 3) 조사: 누르는 사이 20px 움직여도 펼쳐진다 (다이어리 앞면)
	for it in room.items:
		if it.state != "gone":
			room.sort_item(it, it.def.kind != "trash")
	for s2 in room.stains:
		s2.done = true
		s2.progress = 1.0
	room.complete = true
	room.try_exit()
	await _wait(2.6)
	var ins = Game.world
	ins.select("diary")
	await _wait(1.0)
	var front = null
	for sp in ins.cur.m.spots:
		if sp.name == "front":
			front = sp
	var sc: Vector2 = ins.cam.unproject_position(front.body.global_position)
	# 사람이 짧게 누르는 것처럼: 누르기 → 두 번 움직임 → 떼기를 한 번에 보낸다
	for ev in [[sc, true, Vector2.ZERO], [sc + Vector2(8, 4), null, Vector2(8, 4)], [sc + Vector2(14, 8), null, Vector2(6, 4)], [sc + Vector2(14, 8), false, Vector2.ZERO]]:
		if ev[1] == null:
			var m := InputEventMouseMotion.new()
			m.position = _wp(ev[0])
			m.global_position = m.position
			m.relative = ev[2]
			Input.parse_input_event(m)
		else:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.position = _wp(ev[0])
			e.global_position = e.position
			e.pressed = ev[1]
			Input.parse_input_event(e)
	for i in 40:
		if Game.modal_open:
			break
		await _wait(0.05)
	print("CLICK inspect click with 22px jitter -> opened=", Game.modal_open, " spot_done=", Game.S.spots.has("diary:front"), " drag=", ins.drag, " pick_at_release=", ins._pick_near(sc + Vector2(14, 8)) != null)
	get_tree().quit()


## 2장 자개장: 열어 둔 장 안의 자개함이 집히는지, 열지 않고도 21개로 끝내고 나갈 수 있는지 (--hiddentest)
func _enter(ei: int):
	Game.show_brief(Game.EPISODES[ei])
	await _wait(0.3)
	Game.enter_room()
	for i in range(80):
		if Game.pause_root.visible:
			break
		await _wait(0.1)
	Game.hide_pause()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _wait(0.6)
	return Game.world


func _aim_at(room, target: Vector3) -> void:
	var p: Vector3 = room.player.position
	var to: Vector3 = target - Vector3(p.x, room.eye, p.z)
	room.yaw = atan2(-to.x, -to.z)
	room.pitch = atan2(to.y, Vector2(to.x, to.z).length())
	room.player.rotation.y = room.yaw
	room.head.rotation.x = room.pitch
	room._raycast()


func hidden_test(o: String) -> void:
	out = o
	DirAccess.make_dir_recursive_absolute(out)
	await _wait(0.8)
	# (가) 자개장을 열고 바로 앞에서 자개함을 겨눈다
	var room = await _enter(1)
	var ward = null
	for en in room.envs:
		if en.def.id == "ward":
			ward = en
	var jbox = null
	for it in room.items:
		if it.def.id == "jbox":
			jbox = it
	room.use_env(ward)
	await _wait(1.2)
	room.player.position = Vector3(-0.5, 0, -0.1)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_aim_at(room, jbox.shape.global_position)
	print("HIDDEN open wardrobe, aim at jbox -> ", room.aim.type if room.aim else "none", " is_jbox=", room.aim != null and room.aim.obj == jbox, " dist=%.2f" % (room.aim.dist if room.aim else -1.0))
	await _wait(0.3)
	await _shot("jbox_aim")
	room.interact()
	await _wait(0.4)
	print("HIDDEN press E on jbox -> card=", room.card != null and room.card == jbox, " wardrobe_open=", ward.get("open", true))
	room.card_action("keep")
	await _wait(0.3)
	_aim_at(room, Vector3(-1.2, 1.35, -0.7))
	print("HIDDEN aim at wardrobe door -> ", room.aim.type if room.aim else "none")
	# (나) 자개장을 열지 않고 보이는 물건만 분류 → 21 / 21, 다 닦으면 나갈 수 있고 자개함은 챙겨 간다
	room = await _enter(1)
	for it in room.items:
		if not it.hidden and it.state != "gone":
			room.sort_item(it, it.def.kind != "trash")
	await _wait(0.3)
	print("HIDDEN visible sorted hud=", room.H_.o2.text)
	await _shot("hidden_hud")
	Game.open_inventory()
	await _wait(0.4)
	await _shot("hidden_inventory")
	Game.close_modal()
	for st in room.stains:
		st.done = true
		st.progress = 1.0
		room._stain_done(st)
	await _wait(0.3)
	print("HIDDEN complete=", room.complete)
	room.try_exit()
	await _wait(2.8)
	print("HIDDEN after exit stage=", Game.stage, " kept_has_jbox=", Game.S.kept.has("jbox"), " sorted_jbox=", Game.S.sorted.get("jbox", ""))
	# (다) 작업실: 챙겨 온 자개함의 숫자 자물쇠를 0314로 연다 (사진 뒷면 "3월 14일")
	var ins = Game.world
	var in_list := false
	for d in ins._item_defs():
		if d.id == "jbox":
			in_list = true
	ins.select("jbox")
	await _wait(0.6)
	for sp in ins.cur.m.spots:
		if sp.def.get("action", "") == "combo":
			ins._activate(sp)
	await _wait(0.4)
	for k in [KEY_0, KEY_3, KEY_1, KEY_4, KEY_ENTER]:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		ev.keycode = k
		ev.pressed = true
		Game.modal_key_cb.call(ev)
		await _wait(0.05)
	await _wait(1.2)
	print("HIDDEN workshop jbox_in_list=", in_list, " opened=", Game.S.opened.get("jbox", false), " got bank+letter=", Game.S.kept.has("bank2") and Game.S.kept.has("letter2"), " has_letter=", ins.has_letter())
	get_tree().quit()


## 타이틀 의뢰 서류철 (--titletest)
func title_test(o: String) -> void:
	out = o
	DirAccess.make_dir_recursive_absolute(out)
	Game.save.done = {"ep1": {"grade": "S", "score": 92, "choice": "deliver", "best": 92}, "ep2": {"grade": "B", "score": 65, "choice": "burn", "best": 65}}
	Game.title_sel = -1
	Game.show_title()
	await _wait(1.2)
	print("TITLE default sel=", Game.title_sel)
	await _shot("title_default")
	Game._title_pick(0)
	await _wait(0.3)
	await _shot("title_done")
	Game._title_pick(3)
	await _wait(0.3)
	await _shot("title_locked")
	await _key(KEY_UP)
	await _wait(0.2)
	print("TITLE after up sel=", Game.title_sel)
	await _key(KEY_ENTER)
	await _wait(0.4)
	print("TITLE enter -> stage=", Game.stage)
	# 기록 지우기: 설정 → 기록에서
	Game.show_title()
	await _wait(0.4)
	Game.save.seen_notes = "0"
	Game.show_title()
	await _wait(0.4)
	await _shot("title_menu_new")
	Game.open_settings(3)
	await _wait(0.4)
	await _shot("settings_record_reset")
	for bt in Game.modal_root.find_children("*", "Button", true, false):
		if bt.text == "지우기":
			bt.pressed.emit()
			break
	await _wait(0.45)
	await _shot("reset_confirm")
	for bt in Game.modal_root.find_children("*", "Button", true, false):
		if bt.get_meta("label", "") == "기록을 지운다":
			bt.pressed.emit()
			break
	await _wait(0.4)
	print("TITLE after reset done=", Game.save.done.size(), " stage=", Game.stage, " settings_kept=", Game.settings.size() > 5, " seen_notes_kept=", Game.save.get("seen_notes", ""))
	get_tree().quit()


## 3장 침대 · 창문 · 링 라이트 모양 확인 (--furntest)
func furn_test(o: String) -> void:
	out = o
	DirAccess.make_dir_recursive_absolute(out)
	await _wait(0.8)
	var room = await _enter(2)
	var views := [
		["window_bed", Vector3(-0.2, 0, 0.7), Vector3(1.15, 1.0, -1.6)],
		["bed_head", Vector3(0.35, 0, 0.1), Vector3(1.3, 0.55, -1.55)],
		["bed_foot", Vector3(0.3, 0, 1.0), Vector3(1.35, 0.45, -0.2)],
		["bed_top", Vector3(1.35, 0, 1.05), Vector3(1.35, 0.3, -0.75)],
		["window_close", Vector3(0.45, 0, -0.85), Vector3(1.0, 1.45, -1.79)],
		["ring_back", Vector3(-0.35, 0, 0.85), Vector3(-1.0, 1.25, -0.15)],
		["ring_front", Vector3(-0.45, 0, -1.05), Vector3(-1.0, 1.35, -0.15)],
		["rack_front", Vector3(0.55, 0, 0.8), Vector3(1.75, 1.0, 0.77)],
		["rack_angle", Vector3(0.45, 0, 0.0), Vector3(1.75, 0.95, 0.85)],
	]
	for v in views:
		room.player.position = v[1]
		for i in range(3):
			await get_tree().physics_frame
		await _look_at_point(room, v[2])
		await _wait(0.6)
		await _shot(v[0])
	for en in room.envs:
		if en.def.id == "ring":
			room.use_env(en)
	await _wait(0.4)
	room.player.position = Vector3(-0.35, 0, 0.85)
	await _look_at_point(room, Vector3(-1.0, 1.25, -0.15))
	await _wait(0.5)
	await _shot("ring_off")
	# 1장 벽 옷 봉
	room = await _enter(0)
	room.player.position = Vector3(0.0, 0, 0.35)
	for i in range(3):
		await get_tree().physics_frame
	await _look_at_point(room, Vector3(1.04, 1.45, -0.2))
	await _wait(0.6)
	await _shot("ch1_rail")
	get_tree().quit()


# ───────────── 방 전체 · 모델 시트 사진 (--roomshots --modelsheet)
const ROOM_VIEWS := {
	0: [[Vector3(0.5, 0, 1.2), Vector3(-0.3, 1.0, -1.6)], [Vector3(-0.3, 0, -0.6), Vector3(0.6, 1.0, 1.6)]],
	1: [[Vector3(1.2, 0, 1.1), Vector3(-1.0, 0.8, -1.4)], [Vector3(-0.8, 0, -0.9), Vector3(1.4, 0.9, 1.2)]],
	2: [[Vector3(-1.4, 0, 1.25), Vector3(1.0, 1.0, -1.6)], [Vector3(0.3, 0, -1.0), Vector3(-1.2, 1.0, 1.5)]],
	3: [[Vector3(-0.9, 0, 1.25), Vector3(0.5, 0.9, -1.6)], [Vector3(0.6, 0, -0.7), Vector3(-1.0, 1.0, 1.4)]],
	4: [[Vector3(1.1, 0, 1.15), Vector3(-0.8, 0.9, -1.4)], [Vector3(-0.5, 0, -0.2), Vector3(1.2, 1.0, 1.3)]],
}


func room_shots(o: String, only: int) -> void:
	out = o
	DirAccess.make_dir_recursive_absolute(out)
	await _wait(0.8)
	for ei in ROOM_VIEWS:
		if only >= 0 and ei != only:
			continue
		var room = await _enter(ei)
		var vs: Array = ROOM_VIEWS[ei]
		await _wait(0.6)
		await _shot("ep%d_spawn" % (ei + 1))
		for i in vs.size():
			room.player.position = vs[i][0]
			for k in range(3):
				await get_tree().physics_frame
			await _look_at_point(room, vs[i][1])
			await _wait(0.7)
			await _shot("ep%d_view%d" % [ei + 1, i])
		await _wait(3.5)
		print("ROOM ep", ei + 1, " draws=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " objs=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME), " prims=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " fps=", Engine.get_frames_per_second())
	get_tree().quit()


## 방 구석구석 (--looks --ep=N): 화면 글자 · 손을 숨기고 [서는 자리 (x, z), 보는 곳, 숙이기]
const LOOKS := {
	0: [[Vector2(0.45, 0.6), Vector3(-0.45, 1.0, -1.5), false], [Vector2(0.6, -0.9), Vector3(-0.8, 0.6, 0.7), false], [Vector2(-0.2, 0.2), Vector3(0.8, 0.2, 1.6), false], [Vector2(0.2, 0.6), Vector3(0.0, 2.3, -0.5), false], [Vector2(0.3, 0.0), Vector3(-0.6, 0.15, -1.3), true], [Vector2(0.2, -0.6), Vector3(0.85, 0.5, -1.4), false]],
	1: [[Vector2(1.0, 1.0), Vector3(-1.0, 0.9, -1.5), false], [Vector2(-0.3, 0.6), Vector3(1.5, 0.6, -1.2), false], [Vector2(0.2, -0.6), Vector3(-1.5, 0.4, 1.4), false], [Vector2(0.0, 0.3), Vector3(0.5, 2.15, -0.6), false], [Vector2(0.8, 0.3), Vector3(1.7, 0.5, 0.6), false], [Vector2(0.2, 0.9), Vector3(-1.5, 0.15, -1.5), true]],
	2: [[Vector2(-1.4, 1.2), Vector3(1.0, 1.0, -1.6), false], [Vector2(0.3, -0.2), Vector3(-1.6, 1.0, 1.3), false], [Vector2(0.0, 0.6), Vector3(1.0, 0.8, 1.6), false], [Vector2(0.5, 0.0), Vector3(1.5, 0.5, -1.5), false], [Vector2(-0.5, 0.4), Vector3(-1.8, 0.8, 0.5), false], [Vector2(0.0, 0.0), Vector3(0.0, 2.5, 0.5), false]],
	3: [[Vector2(-0.9, 1.25), Vector3(0.5, 0.9, -1.6), false], [Vector2(0.4, 0.3), Vector3(-1.3, 0.8, -1.2), false], [Vector2(0.0, -0.6), Vector3(0.8, 0.9, 1.6), false], [Vector2(-0.5, 0.0), Vector3(1.0, 0.6, -1.3), false], [Vector2(0.0, 0.0), Vector3(0.2, 1.7, -1.8), false], [Vector2(0.2, 0.3), Vector3(-1.2, 0.2, 0.4), true]],
	4: [[Vector2(1.1, 1.15), Vector3(-0.8, 0.9, -1.4), false], [Vector2(0.6, 0.6), Vector3(-1.5, 1.0, 0.6), false], [Vector2(-0.6, 0.2), Vector3(1.2, 0.6, -0.6), false], [Vector2(-0.3, 0.6), Vector3(0.5, 0.4, 1.5), false], [Vector2(0.0, -0.2), Vector3(-0.5, 1.0, -1.6), false], [Vector2(0.3, 0.3), Vector3(0.0, 2.4, 0.0), false]],
}


func looks(o: String, ei: int) -> void:
	out = o
	DirAccess.make_dir_recursive_absolute(out)
	await _wait(0.6)
	var room = await _enter(ei)
	var layers := []
	for cl in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if cl.visible:
			cl.visible = false
			layers.append(cl)
	for k in room.tools:
		room.tools[k].visible = false
	var vs: Array = LOOKS[ei]
	for i in vs.size():
		var v: Array = vs[i]
		room.player.position = Vector3(v[0].x, 0, v[0].y)
		room.crouch_toggle = v[2]
		for k in range(20):
			await get_tree().physics_frame
		if Game.paused:
			Game.hide_pause()
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			for k in range(10):
				await get_tree().physics_frame
		room.player.position = Vector3(v[0].x, 0, v[0].y)
		await _look_at_point(room, v[1])
		room.player.rotation.y = room.yaw
		room.head.rotation.x = room.pitch
		await _wait(0.6)
		print("LOOK ", i, " paused=", Game.paused, " pos=", room.player.position, " yaw=", room.yaw)
		for k in room.tools:
			room.tools[k].visible = false
		await _shot("ep%d_look%d" % [ei + 1, i])
	get_tree().quit()


## 모델 사진용 작은 화면: 배경 · 빛 · 카메라
func _sheet_stage(cell: int) -> Array:
	var vp := SubViewport.new()
	vp.size = Vector2i(cell, cell)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_4X
	add_child(vp)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.42, 0.42, 0.43)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.85, 0.9)
	env.ambient_light_energy = 0.3
	env.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.ssao_enabled = true
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.85, 0.7, 0)
	sun.light_energy = 0.8
	sun.shadow_enabled = true
	vp.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation = Vector3(-0.3, -2.3, 0)
	fill.light_energy = 0.22
	vp.add_child(fill)
	var cam := Camera3D.new()
	cam.fov = 28.0
	cam.near = 0.01
	vp.add_child(cam)
	return [vp, cam]


## 모델을 한 장에 격자로 찍는다. kind: furniture / item, 각 칸 CELL px
func model_sheet(o: String, kind: String, filter: String) -> void:
	out = o
	DirAccess.make_dir_recursive_absolute(out)
	await _wait(0.5)
	var list := _sheet_list(kind)
	if filter != "":
		var keep := filter.split(",")
		list = list.filter(func(e): return e[0] in keep)
	const CELL := 520
	const COLS := 4
	const PER := 12
	var stage := _sheet_stage(CELL)
	var vp: SubViewport = stage[0]
	var cam: Camera3D = stage[1]
	var page := 0
	var i := 0
	while i < list.size():
		var sheet := Image.create(CELL * COLS, CELL * int(PER / COLS), false, Image.FORMAT_RGB8)
		for slot in PER:
			if i >= list.size():
				break
			var e: Array = list[i]
			var res: Dictionary = Build.furniture(e[0], e[1]) if kind == "furniture" else Build.item(e[0], e[1])
			var g: Node3D = res.g
			vp.add_child(g)
			var a := _world_aabb(g)
			var c := a.get_center()
			var r: float = maxf(a.size.length() * 0.5, 0.03)
			var dir := Vector3(0.62, 0.55, 1.0).normalized()
			cam.position = c + dir * (r / sin(deg_to_rad(cam.fov * 0.5)) * 1.05)
			cam.near = maxf(0.005, r * 0.1)
			cam.look_at(c, Vector3.UP)
			for f in range(3):
				await RenderingServer.frame_post_draw
			var img := vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(img, Rect2i(0, 0, CELL, CELL), Vector2i((slot % COLS) * CELL, int(slot / COLS) * CELL))
			g.free()
			i += 1
		sheet.save_png(out.path_join("sheet_%s_%02d.png" % [kind, page]))
		print("SHEET ", kind, " page ", page, " up to ", i)
		page += 1
	get_tree().quit()


## 한 장의 물건과 가구를 실제 설정값 그대로 세 방향(앞 · 위 · 뒤)에서 찍는다 (--propsheet --ep=N --only=id,id).
## 설명 글에 적힌 모습이 모델에 있는지 눈으로 대조할 때 쓴다
func prop_sheet(o: String, ei: int, filter: String) -> void:
	out = o
	DirAccess.make_dir_recursive_absolute(out)
	await _wait(0.5)
	const CELL := 640
	const ROWS := 3
	var ep: Dictionary = Game.EPISODES[ei]
	var list := []
	for d in ep.items:
		list.append([d.id, d.model, d.get("p", {}), "item"])
	for f in ep.room.furniture:
		list.append([f.t, f.t, f.get("p", {}), "furniture"])
	if filter != "":
		var keep := filter.split(",")
		list = list.filter(func(e): return e[0] in keep)
	var stage := _sheet_stage(CELL)
	var vp: SubViewport = stage[0]
	var cam: Camera3D = stage[1]
	var dirs := [Vector3(0.45, 0.5, 1.0), Vector3(0.0, 1.0, 0.12), Vector3(-0.5, 0.25, -1.0)]
	var page := 0
	var i := 0
	while i < list.size():
		var cnt := mini(ROWS, list.size() - i)
		var sheet := Image.create(CELL * 3, CELL * cnt, false, Image.FORMAT_RGB8)
		var names := []
		for row in cnt:
			var e: Array = list[i]
			var res: Dictionary = Build.furniture(e[1], e[2]) if e[3] == "furniture" else Build.item(e[1], e[2])
			var g: Node3D = res.g
			vp.add_child(g)
			var a := _world_aabb(g)
			var c := a.get_center()
			var r: float = maxf(a.size.length() * 0.5, 0.02)
			for k in 3:
				cam.position = c + (dirs[k] as Vector3).normalized() * (r / sin(deg_to_rad(cam.fov * 0.5)) * 0.98)
				cam.near = maxf(0.005, r * 0.1)
				cam.look_at(c, Vector3.UP)
				for f in range(3):
					await RenderingServer.frame_post_draw
				var img := vp.get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				sheet.blit_rect(img, Rect2i(0, 0, CELL, CELL), Vector2i(k * CELL, row * CELL))
			g.free()
			names.append(e[0])
			i += 1
		sheet.save_jpg(out.path_join("props_ep%d_%02d.jpg" % [ei + 1, page]), 0.9)
		print("PROPS page ", page, " ", names)
		page += 1
	get_tree().quit()


func _world_aabb(g: Node3D) -> AABB:
	var out_a := AABB()
	var first := true
	for m in g.find_children("*", "MeshInstance3D", true, false):
		if m.has_meta("uv_only") or not m.is_visible_in_tree():
			continue
		var a: AABB = m.global_transform * m.get_aabb()
		out_a = a if first else out_a.merge(a)
		first = false
	return out_a


func _sheet_list(kind: String) -> Array:
	var seen := {}
	var list := []
	for ep in Game.EPISODES:
		if kind == "furniture":
			for f in ep.room.furniture:
				var key: String = f.t + str(f.get("p", {}).get("style", ""))
				if not seen.has(key):
					seen[key] = true
					list.append([f.t, f.get("p", {})])
		else:
			for d in ep.items:
				var key: String = d.model + str(d.get("p", {}).get("tex", ""))
				if not seen.has(d.model):
					seen[d.model] = true
					seen[key] = true
					list.append([d.model, d.get("p", {})])
	return list


## 글자 아틀라스 굽기 (--glyphs): assets/tex/pbr/glyphs.png
func glyph_atlas() -> void:
	var cell := 64
	var vp := SubViewport.new()
	vp.size = Vector2i(cell * Build.GLYPH_COLS, cell * Build.GLYPH_ROWS)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var c := Control.new()
	vp.add_child(c)
	var font: Font = load("res://assets/fonts/NanumGothic-Bold.ttf")
	c.draw.connect(func():
		var s: String = Build.GLYPHS
		for i in s.length():
			var ch := s[i]
			var fs: int = 46
			var w := font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var x := (i % Build.GLYPH_COLS) * cell + (cell - w) / 2.0
			var y := int(i / Build.GLYPH_COLS) * cell + cell * 0.5 + font.get_ascent(fs) * 0.5 - font.get_descent(fs) * 0.22
			c.draw_string(font, Vector2(x, y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE))
	c.queue_redraw()
	for k in 4:
		await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://assets/tex/pbr/glyphs.png"))
	print("GLYPHS ", Build.GLYPHS.length(), " cells of ", Build.GLYPH_COLS * Build.GLYPH_ROWS)
	get_tree().quit()


## 손 · 분무기 · 스크러버 사진 (--toolshots)
func tool_shots(o: String) -> void:
	out = o
	DirAccess.make_dir_recursive_absolute(out)
	await _wait(0.8)
	var room = await _enter(0)
	room.player.position = Vector3(0.1, 0, 0.1)
	await _look_at_point(room, Vector3(-0.3, 0.9, -1.4))
	await _wait(0.5)
	await _shot("tool_hand")
	room.select_tool(2)
	await _wait(2.6)
	await _shot("tool_spray")
	room.using = true
	await _wait(0.5)
	await _shot("tool_spray_on")
	room.using = false
	room.select_tool(3)
	await _wait(2.6)
	await _shot("tool_scrub")
	get_tree().quit()


## 장마다 모델 만드는 시간 (--buildtime)
func build_time() -> void:
	await _wait(0.3)
	for ep in Game.EPISODES:
		var t0 := Time.get_ticks_usec()
		var parts := []
		for f in ep.room.furniture:
			parts.append(Build.furniture(f.t, f.get("p", {})))
		var t1 := Time.get_ticks_usec()
		for d in ep.items:
			parts.append(Build.item(d.model, d.get("p", {})))
		var t2 := Time.get_ticks_usec()
		print("BUILD ep", int(ep.no), " furniture=", (t1 - t0) / 1000, "ms items=", (t2 - t1) / 1000, "ms")
		for r in parts:
			r.g.free()
	get_tree().quit()


## 작업실에서 유품을 하나씩 찍어 한 장에 모은다 (--inspectshots)
func inspect_shots(o: String, only: int) -> void:
	out = o
	DirAccess.make_dir_recursive_absolute(out)
	await _wait(0.8)
	const W_C := 640
	const H_C := 360
	const COLS := 3
	for ei in range(Game.EPISODES.size()):
		if only >= 0 and ei != only:
			continue
		var room = await _enter(ei)
		for it in room.items:
			if it.state != "gone":
				room.sort_item(it, it.def.kind != "trash")
		for s2 in room.stains:
			s2.done = true
			s2.progress = 1.0
		room.complete = true
		room.try_exit()
		for k in range(120):
			if Game.stage == "inspect":
				break
			await _wait(0.1)
		await _wait(1.0)
		var ins = Game.world
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		var defs: Array = ins._item_defs()
		var rows := int(ceil(defs.size() / float(COLS)))
		var sheet := Image.create(W_C * COLS, H_C * rows, false, Image.FORMAT_RGB8)
		for i in defs.size():
			ins.select(defs[i].id)
			await _wait(0.9)
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			img.resize(W_C, H_C, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(img, Rect2i(0, 0, W_C, H_C), Vector2i((i % COLS) * W_C, int(i / COLS) * H_C))
		sheet.save_png(out.path_join("inspect_ep%d.png" % (ei + 1)))
		print("INSPECT ep", ei + 1, " items=", defs.size())
	get_tree().quit()


## 물건이 가구 위에 제대로 놓였는지 (--restcheck): 물건 위 3cm에서 아래로 쏘아 윗면과의 차이를 잰다
func rest_check() -> void:
	await _wait(0.5)
	for ei in range(Game.EPISODES.size()):
		var room = await _enter(ei)
		await _wait(0.2)
		var space: PhysicsDirectSpaceState3D = room.get_world_3d().direct_space_state
		var bad := []
		for it in room.items:
			var p: Vector3 = it.root.global_position
			if it.get("hidden", false):
				continue
			var from := p + Vector3(0, 0.03, 0)
			var q := PhysicsRayQueryParameters3D.create(from, p - Vector3(0, 0.3, 0), 1)
			var hit := space.intersect_ray(q)
			if hit.is_empty():
				bad.append("%s noraycast y=%.3f" % [it.def.id, p.y])
				continue
			var gap: float = p.y - hit.position.y
			if absf(gap) > 0.012:
				bad.append("%s model=%s y=%.3f top=%.3f gap=%.3f" % [it.def.id, it.def.model, p.y, hit.position.y, gap])
		print("REST ep", ei + 1, " ", bad)
	get_tree().quit()


## 한 방에 오래 머무르며 프레임 재기 (--fpswatch --ep=N)
func fps_watch(ei: int) -> void:
	await _wait(0.6)
	var room = await _enter(ei)
	room.player.position = ROOM_VIEWS[ei][0][0]
	await _look_at_point(room, ROOM_VIEWS[ei][0][1])
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("--msaa="):
			get_viewport().msaa_3d = int(ar.substr(7))
		if ar == "--nofog":
			room.world_env.environment.volumetric_fog_enabled = false
		if ar == "--nossao":
			room.world_env.environment.ssao_enabled = false
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	await _wait(2.5)
	var sum := 0.0
	var n2 := 0
	for k in range(120):
		await RenderingServer.frame_post_draw
		sum += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		n2 += 1
	print("GPU ep", ei + 1, " ms=", "%.2f" % (sum / n2), " prims=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " draws=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit()


## 손 · 분무기 · 솔을 세 각도로 (--vmsheet)
func vm_sheet(o: String) -> void:
	out = o
	DirAccess.make_dir_recursive_absolute(out)
	await _wait(0.4)
	const CELL := 620
	var vp := SubViewport.new()
	vp.size = Vector2i(CELL, CELL)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_4X
	add_child(vp)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.34, 0.34, 0.35)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.85, 0.9)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.ssao_enabled = true
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.85, 0.7, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	vp.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation = Vector3(-0.3, -2.3, 0)
	fill.light_energy = 0.3
	vp.add_child(fill)
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.near = 0.02
	vp.add_child(cam)
	var root := Node3D.new()
	vp.add_child(root)
	var vm := Viewmodel.make(root, true)
	var sheet := Image.create(CELL * 3, CELL * 3, false, Image.FORMAT_RGB8)
	var views := [Vector3(0.22, 0.2, 0.42), Vector3(-0.42, 0.14, -0.46), Vector3(-0.1, 0.62, -0.2)]
	var look := [Vector3(-0.03, -0.01, -0.09), Vector3(-0.02, 0.01, -0.1), Vector3(-0.02, 0.0, -0.11)]
	for t in 3:
		for k in [1, 2, 3]:
			vm[k].visible = k == t + 1
			vm[k].rotation = Vector3.ZERO
		for v in 3:
			cam.position = look[t] + views[v] * (1.0 if t != 1 else 1.1)
			cam.look_at(look[t], Vector3.UP)
			for f in range(3):
				await RenderingServer.frame_post_draw
			var img := vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(img, Rect2i(0, 0, CELL, CELL), Vector2i(v * CELL, t * CELL))
	sheet.save_png(out.path_join("vm.png"))
	get_tree().quit()


## 사진용: 글자를 숨기고 가장자리 어둠과 (keep이면) 가운데 안내만 남긴다
func _site_hud(room, keep: bool) -> void:
	var root: Control = room.H_.vignette.get_parent()
	var pr: Node = room.H_.pname.get_parent()
	for c in root.get_children():
		if c != room.H_.vignette and not (keep and (c == pr or c == room.H_.cross)):
			c.visible = false


func _site_jpg(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var w := img.get_width()
	var h := img.get_height()
	var cw := mini(w, int(h * 1.6))
	var ch := int(cw / 1.6)
	var crop := img.get_region(Rect2i((w - cw) / 2, (h - ch) / 2, cw, ch))
	crop.resize(1280, 800, Image.INTERPOLATE_LANCZOS)
	crop.save_jpg(ProjectSettings.globalize_path("res://site/img/%s.jpg" % name), 0.86)
	print("SITE ", name)


## 내려받기 사이트 사진 찍기 (--siteshots)
func site_shots() -> void:
	await _wait(0.8)
	var room = await _enter(0)
	await _wait(6.0)
	# 대표 사진: 고시원 책상 쪽, 손은 그대로, 글자는 숨김
	room.player.position = Vector3(0.45, 0, 0.75)
	await _look_at_point(room, Vector3(-0.42, 0.98, -1.5))
	_site_hud(room, false)
	await _wait(1.0)
	await _site_jpg("hero")
	# 얼룩 닦기: 바닥 얼룩에 소독약을 뿌리는 화면
	var target = room.stains[0]
	for st in room.stains:
		if float(st.def.pos[1]) < 0.1:
			target = st
	var p: Vector3 = Vector3(target.def.pos[0], target.def.pos[1], target.def.pos[2])
	room.player.position = Vector3(p.x + 0.35, 0, p.z + 1.05)
	await _look_at_point(room, p)
	room.select_tool(2)
	await _wait(2.4)
	room.using = true
	_site_hud(room, true)
	await _wait(1.1)
	await _site_jpg("clean")
	room.using = false
	# 유품 조사: 2장 폴더폰
	room = await _enter(1)
	for it in room.items:
		if it.state != "gone":
			room.sort_item(it, it.def.kind != "trash")
	for s2 in room.stains:
		s2.done = true
		s2.progress = 1.0
	room.complete = true
	room.try_exit()
	for k in range(120):
		if Game.stage == "inspect":
			break
		await _wait(0.1)
	await _wait(1.0)
	var ins = Game.world
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ins.select("flip2")
	for c in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if c.layer < 45:
			c.visible = false
	ins.dist *= 0.74
	await _wait(1.6)
	await _site_jpg("inspect")
	get_tree().quit()


## 시작 화면 배경: 방마다 왼쪽 · 오른쪽 끝 사진, 바뀌는 순서, 만들다 나가기 (--titlebg)
func title_bg_test(o: String) -> void:
	out = o
	DirAccess.make_dir_recursive_absolute(out)
	for k in range(100):
		if Game.stage == "title":
			break
		await _wait(0.1)
	const W_C := 800
	const H_C := 450
	var sheet := Image.create(W_C * 2, H_C * 5, false, Image.FORMAT_RGB8)
	var worst := 1000.0
	for i in 5:
		var room = Game.world
		var no := int(room.ep.no)
		var yaw0: float = room.player.rotation.y
		while room.t < 1.6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.resize(W_C, H_C, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(img, Rect2i(0, 0, W_C, H_C), Vector2i(0, i * H_C))
		while is_instance_valid(room) and room.shot_left() > 1.3:
			worst = minf(worst, Engine.get_frames_per_second())
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img2 := get_viewport().get_texture().get_image()
		img2.convert(Image.FORMAT_RGB8)
		img2.resize(W_C, H_C, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(img2, Rect2i(0, 0, W_C, H_C), Vector2i(W_C, i * H_C))
		print("TITLEBG ep", no, " yaw ", "%.2f" % yaw0, " -> ", "%.2f" % room.player.rotation.y, " len=", "%.1f" % room.shot_len, " next_ready=", Game.title_next != null and Game.title_next.bg_done, " fps_low=", worst)
		worst = 1000.0
		while Game.world == room:
			await get_tree().process_frame
		await _wait(1.3)
	sheet.save_png(out.path_join("titlebg.png"))
	# 다음 방을 만드는 중에 시작 화면을 떠나도 문제없는지
	while Game.title_next == null:
		await get_tree().process_frame
	await get_tree().process_frame
	var building: bool = not Game.title_next.bg_done
	var nx = Game.title_next
	Game.show_brief(Game.EPISODES[0])
	await _wait(1.0)
	print("TITLEBG leave while building=", building, " next_cleared=", Game.title_next == null, " freed=", not is_instance_valid(nx), " stage=", Game.stage)
	get_tree().quit()


## 가구끼리 파고든 곳 찾기 (--overlapcheck): 충돌 상자를 방 좌표로 옮겨 서로 겹친 깊이를 잰다
func overlap_check() -> void:
	await _wait(0.3)
	for ep in Game.EPISODES:
		var boxes := []
		for f in ep.room.furniture:
			var res: Dictionary = Build.furniture(f.t, f.get("p", {}))
			var root: Node3D = res.g
			var fx := Transform3D(Basis(Vector3.UP, deg_to_rad(f.get("ry", 0.0))), Vector3(f.x, f.get("y", 0.0), f.z))
			var nodes: Array = root.find_children("*", "Node3D", true, false)
			nodes.append(root)
			for n in nodes:
				if not n.has_meta("solids"):
					continue
				var chain := Transform3D.IDENTITY
				var p: Node = n
				while p != root and p != null:
					chain = (p as Node3D).transform * chain
					p = p.get_parent()
				for s in n.get_meta("solids"):
					boxes.append([f.t, fx * chain * (s[0] as Transform3D), (s[1] as Vector3) * 0.5])
			root.free()
		var found := {}
		for i in boxes.size():
			for j in range(i + 1, boxes.size()):
				if boxes[i][0] == boxes[j][0]:
					continue
				var d := _obb_depth(boxes[i][1], boxes[i][2], boxes[j][1], boxes[j][2])
				if d > 0.01:
					var key := "%s x %s" % [boxes[i][0], boxes[j][0]]
					if not found.has(key) or found[key][0] < d:
						var c: Vector3 = (boxes[i][1].origin + boxes[j][1].origin) * 0.5
						found[key] = [d, c]
		var out_s := []
		for k in found:
			out_s.append("%s depth=%.3f near(%.2f, %.2f, %.2f)" % [k, found[k][0], found[k][1].x, found[k][1].y, found[k][1].z])
		print("OVERLAP ep", int(ep.no), " ", out_s)
	get_tree().quit()


## 두 회전 상자가 겹친 깊이 (안 겹치면 0)
func _obb_depth(a: Transform3D, ha: Vector3, b: Transform3D, hb: Vector3) -> float:
	var ax := [a.basis.x.normalized(), a.basis.y.normalized(), a.basis.z.normalized()]
	var bx := [b.basis.x.normalized(), b.basis.y.normalized(), b.basis.z.normalized()]
	var axes := []
	axes.append_array(ax)
	axes.append_array(bx)
	for p in ax:
		for q in bx:
			var c: Vector3 = (p as Vector3).cross(q)
			if c.length() > 0.001:
				axes.append(c.normalized())
	var t: Vector3 = b.origin - a.origin
	var best := 1000.0
	for l in axes:
		var ra: float = 0.0
		var rb: float = 0.0
		for i in 3:
			ra += absf((ax[i] as Vector3).dot(l)) * ha[i]
			rb += absf((bx[i] as Vector3).dot(l)) * hb[i]
		var depth: float = ra + rb - absf(t.dot(l))
		if depth <= 0.0:
			return 0.0
		best = minf(best, depth)
	return best


## 방마다 창문과 문을 정면에서 (--openshots)
func opening_shots(o: String) -> void:
	out = o
	DirAccess.make_dir_recursive_absolute(out)
	await _wait(0.6)
	if (OS.get_cmdline_args() + OS.get_cmdline_user_args()).has("--setup"):
		await _setup_shots()
		return
	if (OS.get_cmdline_args() + OS.get_cmdline_user_args()).has("--rowtest"):
		await _row_test()
		return
	const W_C := 800
	const H_C := 450
	var sheet := Image.create(W_C * 2, H_C * 5, false, Image.FORMAT_RGB8)
	for ei in 5:
		var room = await _enter(ei)
		var win := {}
		for f in room.R.furniture:
			if f.t == "window":
				win = f
		room.flash_on = false
		room.flash.visible = false
		await _wait(2.0)
		var cols := [[Vector3(float(win.x) * 0.92, 0, float(win.z) + 1.25), Vector3(win.x, float(win.y) - 0.05, win.z)], [Vector3(float(room.R.door.x) * 0.92, 0, float(room.D) / 2.0 - 1.45), Vector3(room.R.door.x, 1.05, float(room.D) / 2.0)]]
		for c in 2:
			room.player.position = cols[c][0]
			for k in range(3):
				await get_tree().physics_frame
			await _look_at_point(room, cols[c][1])
			await _wait(1.0)
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			img.resize(W_C, H_C, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(img, Rect2i(0, 0, W_C, H_C), Vector2i(c * W_C, ei * H_C))
	sheet.save_png(out.path_join("openings.png"))
	print("OPENINGS done")
	get_tree().quit()


## 처음 화면 의뢰 줄 누르기 (--openshots --rowtest): 뒤 배경을 만들고 바꾸는 동안에도 눌리는지 본다
func _row_test() -> void:
	for i in range(100):
		if Game.stage == "title" and Game.T_.has("tabs"):
			break
		await _wait(0.1)
	await _wait(1.0)
	var miss := 0
	var n := 0
	var slowest := 0
	var end_ms := Time.get_ticks_msec() + 26000
	while Time.get_ticks_msec() < end_ms:
		var target: int = wrapi(int(Game.title_sel) + 1 + randi() % 3, 0, Game.EPISODES.size())
		var b: Button = Game.T_.tabs[target]
		var r := b.get_global_rect()
		var p := Vector2(r.position.x + r.size.x * randf_range(0.03, 0.97), r.position.y + r.size.y * randf_range(0.06, 0.94))
		var t0 := Time.get_ticks_msec()
		await _mouse(p, true)
		await _mouse(p, false)
		var ok := false
		for k in range(40):
			if Game.title_sel == target:
				ok = true
				break
			await get_tree().process_frame
		slowest = maxi(slowest, Time.get_ticks_msec() - t0)
		n += 1
		if not ok:
			miss += 1
			print("ROW miss target=", target, " at ", p, " hovered=", get_viewport().gui_get_hovered_control(), " building=", Game.title_next != null, " swapping=", Game.title_swapping)
		await _wait(randf_range(0.1, 1.3))
	print("ROW clicks=", n, " misses=", miss, " slowest_ms=", slowest, " room_index=", Game.title_i)
	get_tree().quit()


## 설치 화면 그림 재료 (--openshots --setup): 카메라를 수평으로 두고 화각을 넓혀 세로줄이 기울지 않게 찍는다
func _setup_shots() -> void:
	for ei in 5:
		var room = await _enter(ei)
		await _wait(4.0)
		_site_hud(room, false)
		room.H_.vignette.visible = false
		room.cam.cull_mask &= ~Viewmodel.LAYER
		var dz := float(room.D) / 2.0
		var dx := float(room.R.door.x)
		room.player.position = Vector3(dx, 0, dz - minf(2.2, float(room.D) - 0.5))
		for k in range(3):
			await get_tree().physics_frame
		await _look_at_point(room, Vector3(dx, room.cam.global_position.y, dz))
		room.cam.fov = 100.0
		await _wait(1.2)
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.save_png(out.path_join("door_%d.png" % ei))
		print("SETUP door ", ei, " D=", room.D, " fov=", room.cam.fov, " cam=", room.cam.global_position)
	get_tree().quit()


## 시작 화면 배경을 만드는 동안 프레임이 얼마나 걸리는지 (--titleprobe)
func title_build_probe() -> void:
	for k in range(100):
		if Game.stage == "title":
			break
		await _wait(0.1)
	for round in 5:
		while Game.title_next == null:
			await get_tree().process_frame
		var nx = Game.title_next
		var last := Time.get_ticks_usec()
		var t0 := last
		var over33 := 0
		var over66 := 0
		var worst := 0
		var frames := 0
		while is_instance_valid(nx) and not nx.bg_done:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			var d := (now - last) / 1000
			last = now
			frames += 1
			worst = maxi(worst, d)
			if d > 33:
				over33 += 1
			if d > 66:
				over66 += 1
		print("PROBE next=ep", int(nx.ep.no), " total=", (Time.get_ticks_usec() - t0) / 1000, "ms frames=", frames, " worst=", worst, "ms over33=", over33, " over66=", over66)
		while Game.title_next == nx:
			await get_tree().process_frame
		await _wait(0.5)
	get_tree().quit()


# ───────────── 1.5.0: 이어 하기 · 키 바꾸기 · 게임패드 · 기록 보관소 · 자동 멈춤
## 조건이 맞을 때까지 기다린다 (첫 화면은 그림자 · 재질을 처음 준비하느라 프레임이 아주 느릴 수 있다)
func _until(cond: Callable, max_sec := 30.0) -> void:
	var t0 := Time.get_ticks_msec()
	while not cond.call() and Time.get_ticks_msec() - t0 < max_sec * 1000.0:
		await get_tree().process_frame
	for i in 3:
		await get_tree().process_frame


func _fresh_save() -> void:
	Game.save = {"done": {}, "terms_ok": str(Game.TERMS.get("version", ""))}
	Game.keys = Game._default_keys()
	Game.write_save()


## 현장 → 저장 → 다시 읽기 → 이어 하기가 같은 상태로 열리는지, 2 · 3단계도 (--resumetest --ep=N)
func resume_test(o: String, ei: int) -> void:
	out = o
	DirAccess.make_dir_recursive_absolute(out)
	await _wait(1.0)
	_fresh_save()
	var room = await _enter(ei)
	var it = null
	for x in room.items:
		if not x.hidden and x.def.kind != "clue":
			it = x
			break
	room.sort_item(it, it.def.kind != "trash")
	var st = room.stains[0]
	for i in st.dirt.size():
		st.dirt[i] *= 0.4
	st.update_progress()
	var opened := -1
	for i in room.envs.size():
		if room.envs[i].def.has("anim"):
			room.use_env(room.envs[i])
			opened = i
			break
	await _wait(1.0)
	room.player.position = Vector3(room.player.position.x + 0.3, 0, room.player.position.z)
	room.yaw = 1.1
	await _wait(0.2)
	var before: Dictionary = room._counts()
	var pos: Vector3 = room.player.position
	var prog: float = st.progress
	Game.save_run()
	print("RESUME saved stage=", Game.save.run.stage, " size=", JSON.stringify(Game.save).length())
	# 다시 읽기 (기록 파일에서)
	var raw = JSON.parse_string(FileAccess.get_file_as_string(Game.save_path))
	print("RESUME file run keys=", (raw.get("run", {}) as Dictionary).keys(), " clean=", Game._clean_run(raw.get("run")).keys())
	Game._load_save()
	Game.show_title()
	await _wait(1.0)
	await _shot("title_run")
	Game.resume_run()
	await _until(func(): return Game.stage == "room" and Game.pause_root.visible)
	await _shot("resume_pause")
	Game.hide_pause()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _wait(0.6)
	room = Game.world
	var after: Dictionary = room._counts()
	var st2 = room.stains[0]
	print("RESUME room counts before=", before.sorted, "/", before.total, " after=", after.sorted, "/", after.total, " pos_ok=", room.player.position.distance_to(pos) < 0.05, " yaw=", snappedf(room.yaw, 0.01), " stain ", snappedf(prog, 0.01), "->", snappedf(st2.progress, 0.01), " env_open=", room.envs[opened].used if opened >= 0 else "none", " item_gone=", room.items[room.items.find(room.items.filter(func(x): return x.def.id == it.def.id)[0])].state)
	await _shot("resume_room")
	# 현장 끝내기 → 유품 조사에서 저장 · 이어 하기
	for x in room.items:
		if x.state != "gone":
			x.hidden = false
			room.sort_item(x, x.def.kind != "trash")
	for s in room.stains:
		if not s.done:
			for i in s.dirt.size():
				s.dirt[i] = 0.0
			if s.update_progress():
				room._stain_done(s)
	await _wait(0.5)
	room.try_exit()
	await _until(func(): return Game.stage == "inspect")
	print("RESUME stage after exit=", Game.stage, " run.stage=", Game.save.run.stage)
	var kept: int = Game.S.kept.size()
	Game._load_save()
	Game.show_title()
	await _wait(0.8)
	Game.resume_run()
	await _until(func(): return Game.stage != "title")
	await _wait(0.5)
	print("RESUME inspect stage=", Game.stage, " kept ", kept, "->", Game.S.kept.size())
	# 사건 재구성: 한 문제 풀고 저장 → 이어 하기에서 다음 문제부터
	for k in Game.ep.clues:
		Game.add_clue(k)
	if Game.stage == "inspect" and not Game.world.has_letter():
		Game.S.kept.append(Game.ep.letter.item)
	Game.go_board()
	await _wait(0.6)
	if Game.modal_open:
		var rows := Game.modal_root.find_children("*", "Button", true, false)
		for b in rows:
			if b.get_meta("label", "") == "재구성한다":
				b.pressed.emit()
	await _until(func(): return Game.stage == "board")
	var bd = Game.board
	bd.sel_opt = int(Game.ep.questions[0].answer)
	bd._submit()
	await _wait(0.3)
	Game._load_save()
	Game.show_title()
	await _wait(0.8)
	Game.resume_run()
	await _until(func(): return Game.stage != "title")
	await _wait(0.5)
	print("RESUME board stage=", Game.stage, " qi=", Game.board.qi, " answers=", Game.S.answers.size())
	await _shot("resume_board")
	# 의뢰 목록으로 나가도 남는지
	Game.quit_to_title()
	var t_q := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_q < 700:
		await get_tree().process_frame
	for b in Game.modal_root.find_children("*", "Button", true, false):
		if b.get_meta("label", "") == "의뢰 목록으로 나간다" and not b.is_queued_for_deletion():
			b.pressed.emit()
	await _until(func(): return Game.stage == "title")
	print("RESUME after quit run=", Game.run_info().get("stage", "none"), " stage=", Game.stage)
	await _shot("title_after_quit")
	get_tree().quit()


## 키 바꾸기: 붙이기 · 서로 바꾸기 · 현장에서 그 키로 동작 (--keytest)
func key_test(o: String) -> void:
	out = o
	DirAccess.make_dir_recursive_absolute(out)
	await _wait(1.0)
	_fresh_save()
	Game.open_settings(3)
	await _wait(0.4)
	await _shot("settings_control")
	Game.open_keys()
	await _wait(0.3)
	Game._key_start("use")
	await _wait(0.2)
	await _shot("keys_capture")
	await _key(KEY_G)
	await _wait(0.2)
	print("KEY use=", Game.key_name("use"), " modal=", Game.modal_open)
	Game._key_start("trash")
	await _key(KEY_G)
	await _wait(0.2)
	print("KEY swap use=", Game.key_name("use"), " trash=", Game.key_name("trash"))
	Game._key_start("flash")
	await _key(KEY_ESCAPE)
	await _wait(0.2)
	print("KEY esc keeps modal=", Game.modal_open, " flash=", Game.key_name("flash"), " capture='", Game.key_capture, "'")
	await _shot("keys_after")
	Game.close_modal(true)
	Game._load_save()
	print("KEY reloaded use=", Game.key_name("use"), " trash=", Game.key_name("trash"))
	var room = await _enter(0)
	var e := InputEventKey.new()
	e.physical_keycode = KEY_G
	print("KEY in room: G is use=", Game.key_is(e, "use"), " E is use=", Game.key_is(_kev(KEY_E), "use"), " up arrow fwd=", Game.key_is(_kev(KEY_UP), "fwd"))
	room._update_prompt()
	await _wait(0.4)
	await _shot("room_keys")
	Game.open_help()
	await _wait(0.3)
	await _shot("help")
	Game.close_modal(true)
	Game.keys = Game._default_keys()
	Game.write_save()
	get_tree().quit()


func _kev(k: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = k
	return e


func _joy_btn(b: int) -> void:
	for p in [true, false]:
		var e := InputEventJoypadButton.new()
		e.device = 0
		e.button_index = b
		e.pressed = p
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame


func _joy_axis(a: int, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = 0
	e.axis = a
	e.axis_value = v
	Input.parse_input_event(e)
	await get_tree().process_frame


## 게임패드: 처음 화면에서 화살표로 '다른 앱'을 눌러 열고, 현장에서 걷고 둘러보고 집기 (--padtest)
func pad_test(o: String, ei: int) -> void:
	out = o
	DirAccess.make_dir_recursive_absolute(out)
	await _wait(1.2)
	_fresh_save()
	Game.show_title()
	await _wait(0.8)
	var target: Control = null
	for nb in Game.screen.find_children("*", "Button", true, false):
		if nb.text == "다른 앱":
			target = nb
	var goal: Vector2 = target.get_global_rect().get_center()
	await _joy_btn(JOY_BUTTON_DPAD_DOWN)
	print("PAD mode=", Game.pad_mode, " title_sel=", Game.title_sel)
	# 왼쪽 스틱으로 화살표를 목표까지
	for i in 240:
		var d: Vector2 = goal - Game.pad.cursor
		if d.length() < 6.0:
			break
		var v: Vector2 = d.normalized() * clampf(d.length() / 300.0, 0.3, 1.0)
		await _joy_axis(JOY_AXIS_LEFT_X, v.x)
		await _joy_axis(JOY_AXIS_LEFT_Y, v.y)
		await get_tree().process_frame
	await _joy_axis(JOY_AXIS_LEFT_X, 0.0)
	await _joy_axis(JOY_AXIS_LEFT_Y, 0.0)
	await _wait(0.2)
	print("PAD cursor=", Game.pad.cursor.round(), " goal=", goal.round(), " arrow=", Game.pad.arrow.visible)
	await _shot("pad_title")
	await _joy_btn(JOY_BUTTON_A)
	await _wait(0.4)
	print("PAD apps modal open=", Game.modal_open)
	await _shot("pad_apps")
	await _joy_btn(JOY_BUTTON_B)
	await _wait(0.3)
	print("PAD B closes modal=", not Game.modal_open)
	# 현장
	var room = await _enter(ei)
	Game.pad._set_pad(true)
	var p0: Vector3 = room.player.position
	var y0: float = room.yaw
	await _joy_axis(JOY_AXIS_LEFT_Y, -1.0)
	await _joy_axis(JOY_AXIS_RIGHT_X, 0.8)
	await _wait(0.6)
	await _joy_axis(JOY_AXIS_LEFT_Y, 0.0)
	await _joy_axis(JOY_AXIS_RIGHT_X, 0.0)
	await _wait(0.2)
	print("PAD walked=", snappedf(room.player.position.distance_to(p0), 0.01), " turned=", snappedf(y0 - room.yaw, 0.01))
	await _joy_btn(JOY_BUTTON_RIGHT_SHOULDER)
	print("PAD RB tool=", room.tool)
	await _joy_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _wait(0.2)
	print("PAD RT using=", room.using)
	await _joy_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await _wait(0.1)
	await _joy_btn(JOY_BUTTON_LEFT_SHOULDER)
	room._update_prompt()
	await _shot("pad_room")
	await _joy_btn(JOY_BUTTON_START)
	await _wait(0.4)
	print("PAD start pauses=", Game.pause_root.visible)
	await _shot("pad_pause")
	get_tree().quit()


## 기록 보관소 · 다른 앱 · 글자 설정 화면 (--archivetest)
func archive_test(o: String) -> void:
	out = o
	DirAccess.make_dir_recursive_absolute(out)
	await _wait(1.0)
	_fresh_save()
	var E: Dictionary = Game.EPISODES[0]
	Game.save.done = Game._clean_done({E.id: {"grade": "A", "score": 81, "best": 81, "choice": "deliver", "clues": E.clues.keys().slice(0, 4)}})
	Game.write_save()
	Game.show_title()
	await _wait(0.8)
	Game._title_pick(0)
	await _wait(0.3)
	await _shot("title_done")
	for sec in ["recon", "letter", "burn", "clues"]:
		Game.arch_sec = sec
		Game.open_archive(0)
		await _wait(0.3)
		await _shot("archive_" + sec)
	Game.close_modal(true)
	Game.open_apps()
	await _wait(0.4)
	await _shot("apps")
	Game.close_modal(true)
	Game.settings.text = 1.3
	Game.settings.sub_bg = true
	Game.open_settings(1)
	await _wait(0.3)
	Game._text_sample()
	await _wait(0.3)
	await _shot("settings_text")
	Game.close_modal(true)
	Game.settings.text = 1.0
	Game.settings.sub_bg = false
	# 사건 재구성만 다시 하기
	Game.start_replay(E)
	await _wait(1.4)
	print("REPLAY stage=", Game.stage, " clues=", Game.S.clues.size(), " kept=", Game.S.kept.size(), " replay=", Game.S.get("replay", false))
	await _shot("replay_board")
	get_tree().quit()


## 다른 창으로 가면 현장이 멈추고 저장되는지 (--focustest)
func focus_test(o: String, ei: int) -> void:
	out = o
	DirAccess.make_dir_recursive_absolute(out)
	await _wait(1.0)
	_fresh_save()
	var room = await _enter(ei)
	Game.save.erase("run")
	Game._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _wait(0.4)
	print("FOCUS paused=", Game.paused, " pause_visible=", Game.pause_root.visible, " run=", Game.run_info().get("stage", "none"), " focused=", Game.focused)
	Game._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	await _shot("focus_pause")
	get_tree().quit()


## 겹침 전체 점검 (--overlap2): 가구끼리 · 유품과 가구 · 유품끼리 · 벽 설비와 가구 · 가구와 벽
func _solid_boxes(root: Node3D) -> Array:
	var out := []
	var nodes: Array = root.find_children("*", "Node3D", true, false)
	nodes.append(root)
	for n in nodes:
		if not n.has_meta("solids"):
			continue
		for s in n.get_meta("solids"):
			out.append([(n as Node3D).global_transform * (s[0] as Transform3D), (s[1] as Vector3) * 0.5])
	return out


## 물건에 딸린 잡동사니(껍질 · 다른 고지서)는 물건 상자에서 빼고 따로 본다
func _in_litter(n: Node, root: Node) -> bool:
	while n != null and n != root:
		if n.has_meta("litter"):
			return true
		n = n.get_parent()
	return false


func _mesh_box(root: Node3D, shrink := 0.0) -> Array:
	var a := AABB()
	var first := true
	var inv := root.global_transform.affine_inverse()
	for m in root.find_children("*", "MeshInstance3D", true, false):
		if m.has_meta("uv_only") or not m.visible or _in_litter(m, root):
			continue
		var b: AABB = (inv * m.global_transform) * m.get_aabb()
		a = b if first else a.merge(b)
		first = false
	if first:
		return []
	var he := (a.size * 0.5 - Vector3.ONE * shrink).max(Vector3.ONE * 0.001)
	return [root.global_transform * Transform3D(Basis(), a.get_center()), he]


func overlap2() -> void:
	await _wait(0.5)
	var total := 0
	for ep in Game.EPISODES:
		var RS: GDScript = load("res://scripts/room.gd")
		var room = RS.new()
		add_child(room)
		room.setup(ep, Game._new_state(), true)
		await get_tree().process_frame
		var W: float = room.W
		var D: float = room.D
		var furn := []
		for c in room.get_children():
			if c is Node3D and c.has_meta("furn"):
				var boxes := _solid_boxes(c)
				if boxes.size() > 0:
					furn.append([str(c.get_meta("furn")), boxes, c])
		var issues := []
		# 가구끼리 (부품 상자)
		for i in furn.size():
			for j in range(i + 1, furn.size()):
				var best := 0.0
				for a in furn[i][1]:
					for b in furn[j][1]:
						best = maxf(best, _obb_depth(a[0], a[1], b[0], b[1]))
				if best > 0.008:
					issues.append("FURN %s x %s %.3f" % [furn[i][0], furn[j][0], best])
		# 가구와 벽 (창 · 문은 벽 구멍에 들어가 있으므로 뺀다)
		for f in furn:
			# 창 · 문 자물쇠는 벽 구멍에, 연탄 난로 연통은 벽을 뚫고 나간다
			if f[0] in ["window", "doorlock", "stove"]:
				continue
			var ox := 0.0
			var oz := 0.0
			for b in f[1]:
				var xf: Transform3D = b[0]
				var he: Vector3 = b[1]
				for sx in [-1, 1]:
					for sy in [-1, 1]:
						for sz in [-1, 1]:
							var p: Vector3 = xf * Vector3(he.x * sx, he.y * sy, he.z * sz)
							if absf(p.x) - W / 2.0 > absf(ox):
								ox = signf(p.x) * (absf(p.x) - W / 2.0)
							if absf(p.z) - D / 2.0 > absf(oz):
								oz = signf(p.z) * (absf(p.z) - D / 2.0)
			if maxf(absf(ox), absf(oz)) > 0.006:
				issues.append("WALL %s pokes x=%.3f z=%.3f" % [f[0], ox, oz])
		# 유품: 가구 · 다른 유품과
		var its := []
		for it in room.items:
			if it.hidden:
				continue
			var bx := _mesh_box(it.root, 0.004)
			if bx.is_empty():
				continue
			# 바닥에 닿는 아랫면은 1.2cm 띄워서 본다 (놓인 면과 맞닿는 것은 겹침이 아니다)
			var xf: Transform3D = bx[0]
			var he: Vector3 = bx[1]
			xf.origin.y += 0.006
			he.y = maxf(0.001, he.y - 0.006)
			its.append([it.def.id, xf, he])
			for c in it.root.get_children():
				if not c.has_meta("litter"):
					continue
				var lb := _mesh_box(c, 0.004)
				var lx: Transform3D = lb[0]
				var lh: Vector3 = lb[1]
				lx.origin.y += 0.006
				its.append([it.def.id + ".litter", lx, Vector3(lh.x, maxf(0.001, lh.y - 0.006), lh.z)])
		for a in its:
			for f in furn:
				# 이불 · 요처럼 물렁한 면은 상자가 실제 면보다 커서 따로 (--rest2: 보이는 면) 본다
				if f[0] in ["bed", "futons"]:
					continue
				var best := 0.0
				var bb = null
				for b in f[1]:
					var dd := _obb_depth(a[1], a[2], b[0], b[1])
					if dd > best:
						best = dd
						bb = b
				if best > 0.01:
					issues.append("ITEM %s in %s %.3f  item c=%s he=%s | part c=%s he=%s" % [a[0], f[0], best, (a[1] as Transform3D).origin.snapped(Vector3.ONE * 0.001), (a[2] as Vector3).snapped(Vector3.ONE * 0.001), (bb[0] as Transform3D).origin.snapped(Vector3.ONE * 0.001), (bb[1] as Vector3).snapped(Vector3.ONE * 0.001)])
		for i in its.size():
			for j in range(i + 1, its.size()):
				var d := _obb_depth(its[i][1], its[i][2], its[j][1], its[j][2])
				if d > 0.01:
					issues.append("ITEM %s x %s %.3f" % [its[i][0], its[j][0], d])
		# 벽 · 천장 설비 (콘센트 · 스위치 · 감지기 · 조명)
		for c in room.get_children():
			if not (c is Node3D) or c.get_child_count() == 0:
				continue
			var nm := str(c.get_meta("fixture", ""))
			if nm == "":
				continue
			var bx := _mesh_box(c, 0.002)
			if bx.is_empty():
				continue
			for f in furn:
				var best := 0.0
				for b in f[1]:
					best = maxf(best, _obb_depth(bx[0], bx[1], b[0], b[1]))
				if best > 0.004:
					issues.append("FIX %s x %s %.3f at %s" % [nm, f[0], best, (bx[0] as Transform3D).origin.snapped(Vector3.ONE * 0.01)])
		print("OV2 ep", int(ep.no), " n=", issues.size())
		for s in issues:
			print("   ", s)
		total += issues.size()
		room.queue_free()
		await get_tree().process_frame
	print("OV2 total=", total)
	get_tree().quit()


## 유품이 놓인 실제 표면 (보이는 면의 삼각형)과의 틈 (--rest2): 음수면 파묻힘, 양수면 뜸
func _tri_cache(room) -> Array:
	var tris := []
	for c in room.get_children():
		if not (c is Node3D) or not c.has_meta("furn"):
			continue
		for m in c.find_children("*", "MeshInstance3D", true, false):
			var mesh: Mesh = m.mesh
			if mesh == null or not m.visible:
				continue
			var xf: Transform3D = m.global_transform
			for si in mesh.get_surface_count():
				var arr := mesh.surface_get_arrays(si)
				var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var I = arr[Mesh.ARRAY_INDEX]
				var n: int = I.size() if I != null and I.size() > 0 else V.size()
				for k in range(0, n, 3):
					var a: Vector3 = xf * V[I[k] if I != null and I.size() > 0 else k]
					var b: Vector3 = xf * V[I[k + 1] if I != null and I.size() > 0 else k + 1]
					var cc: Vector3 = xf * V[I[k + 2] if I != null and I.size() > 0 else k + 2]
					tris.append([a, b, cc, str(c.get_meta("furn"))])
	return tris


func _top_at(tris: Array, x: float, z: float, below: float) -> Array:
	var best := -1.0
	var who := ""
	var p := Vector2(x, z)
	for t in tris:
		var a: Vector3 = t[0]
		var b: Vector3 = t[1]
		var c: Vector3 = t[2]
		if minf(a.y, minf(b.y, c.y)) > below:
			continue
		var A := Vector2(a.x, a.z)
		var B := Vector2(b.x, b.z)
		var C := Vector2(c.x, c.z)
		var den := (B.y - C.y) * (A.x - C.x) + (C.x - B.x) * (A.y - C.y)
		if absf(den) < 1e-10:
			continue
		var l1 := ((B.y - C.y) * (p.x - C.x) + (C.x - B.x) * (p.y - C.y)) / den
		var l2 := ((C.y - A.y) * (p.x - C.x) + (A.x - C.x) * (p.y - C.y)) / den
		var l3 := 1.0 - l1 - l2
		if l1 < 0.0 or l2 < 0.0 or l3 < 0.0:
			continue
		var y := l1 * a.y + l2 * b.y + l3 * c.y
		if y <= below and y > best:
			best = y
			who = t[3]
	return [best, who]


func rest2() -> void:
	await _wait(0.5)
	for ep in Game.EPISODES:
		var RS: GDScript = load("res://scripts/room.gd")
		var room = RS.new()
		add_child(room)
		room.setup(ep, Game._new_state(), true)
		await get_tree().process_frame
		var tris := _tri_cache(room)
		if OS.get_cmdline_user_args().has("--bedmap") and int(ep.no) == 5:
			for zi in 19:
				var z := -1.5 + zi * 0.1
				var row := "z=%.1f " % z
				for xi in 9:
					var x := 0.75 + xi * 0.1
					row += "%.3f " % _top_at(tris, x, z, 1.0)[0]
				print("MAP ", row)
		var out := []
		for it in room.items:
			if it.hidden:
				continue
			var bx := _mesh_box(it.root)
			if bx.is_empty():
				continue
			var xf: Transform3D = bx[0]
			var he: Vector3 = bx[1]
			var bottom: float = xf.origin.y - he.y
			# 가운데와 네 귀퉁이 아래의 가장 높은 표면 (물건 밑면 위 6cm까지 본다)
			var worst := 99.0
			var hi := -1.0
			var who := ""
			for o in [Vector3.ZERO, Vector3(he.x, 0, he.z) * 0.8, Vector3(-he.x, 0, he.z) * 0.8, Vector3(he.x, 0, -he.z) * 0.8, Vector3(-he.x, 0, -he.z) * 0.8]:
				var q: Vector3 = xf * (o - Vector3(0, 0, 0))
				var r := _top_at(tris, q.x, q.z, bottom + 0.06)
				if r[0] > hi:
					hi = r[0]
					who = r[1]
			if hi < 0.0:
				continue
			var gap := bottom - hi
			if gap < -0.008 or gap > 0.015:
				out.append("%s on %s gap=%.3f (bottom %.3f top %.3f)" % [it.def.id, who, gap, bottom, hi])
		print("REST2 ep", int(ep.no), " ", out.size())
		for s in out:
			print("   ", s)
		room.queue_free()
		await get_tree().process_frame
	get_tree().quit()
