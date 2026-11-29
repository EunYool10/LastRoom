extends Node
## 게임패드: 현장에서는 스틱으로 걷고 둘러보며 버튼으로 동작한다.
## 그 밖의 화면(메뉴 · 멈춤 · 유품 조사 · 사건 재구성)에서는 왼쪽 스틱으로 화살표를 움직이고 A로 누른다.

## 패드가 대신 만든 마우스 · 키 입력에 붙이는 기기 번호 (진짜 마우스와 구별한다)
const SYNTH := 4242
const DEAD := 0.2
const CURSOR_SPEED := 1250.0
const LOOK_X := 2.7
const LOOK_Y := 1.9

var cursor := Vector2(800, 450)
var layer: CanvasLayer
var arrow: Control
var a_down := false
var rt_on := false
var scroll_t := 0.0
var _moved_cursor := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = CanvasLayer.new()
	layer.layer = 60
	add_child(layer)
	arrow = Arrow.new()
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.visible = false
	layer.add_child(arrow)
	Input.joy_connection_changed.connect(_on_joy)


func _on_joy(device: int, connected: bool) -> void:
	if Game.testing:
		return
	if connected:
		Game.toast("게임패드를 연결했다 · " + Input.get_joy_name(device).left(40))
	else:
		Game.toast("게임패드 연결이 끊겼다")
		_release_all()
		if _room_mode():
			Game.show_pause(false)


## 연결된 패드 중 가장 많이 기운 스틱 (작은 떨림은 버린다)
func _stick(ax: int, ay: int) -> Vector2:
	var best := Vector2.ZERO
	for d in _devices():
		var v := Vector2(Input.get_joy_axis(d, ax), Input.get_joy_axis(d, ay))
		if v.length() > best.length():
			best = v
	var l := best.length()
	if l < DEAD:
		return Vector2.ZERO
	return best / l * min(1.0, (l - DEAD) / (1.0 - DEAD))


## 연결된 패드 (하나도 없으면 0번만 본다: 값은 0이라 아무 일도 없다)
func _devices() -> Array:
	var d := Input.get_connected_joypads()
	return d if d.size() > 0 else [0]


func _axis(a: int) -> float:
	var best := 0.0
	for d in _devices():
		best = max(best, Input.get_joy_axis(d, a))
	return best


## 현장에서 몸을 움직이는 중 (멈춤 · 창 · 나가는 중이 아님)
func _room_mode() -> bool:
	var w = Game.world
	return Game.stage == "room" and not Game.paused and not Game.modal_open and w != null and w.get("preview") == false and not w.exiting


func _cursor_mode() -> bool:
	return Game.stage != "intro" and not _room_mode()


func _process(dt: float) -> void:
	var ls := _stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
	var rs := _stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
	var rt := _axis(JOY_AXIS_TRIGGER_RIGHT)
	var lt := _axis(JOY_AXIS_TRIGGER_LEFT)
	if ls != Vector2.ZERO or rs != Vector2.ZERO or rt > 0.5 or lt > 0.5:
		_set_pad(true)
	var w = Game.world
	if _room_mode():
		arrow.visible = false
		w.padmove = Vector2(ls.x, -ls.y)
		var ps := float(Game.settings.get("pad_sens", 1.0)) * float(Game.settings.get("sens", 1.0))
		var scrubbing: bool = w.using and w.tool == 3
		if scrubbing:
			w.scrub_motion += (700.0 + rs.length() * 500.0) * dt
		var k := 0.3 if scrubbing else 1.0
		w.yaw -= rs.x * LOOK_X * ps * k * dt
		w.pitch = clamp(w.pitch - rs.y * LOOK_Y * ps * k * dt * (-1.0 if Game.settings.get("invert", false) else 1.0), -1.45, 1.45)
		# RT: 도구 사용 (누르는 순간 · 떼는 순간만)
		if not rt_on and rt > 0.55:
			rt_on = true
			w.set_use(true)
		elif rt_on and rt < 0.3:
			rt_on = false
			w.set_use(false)
		return
	if w != null and w.get("padmove") != null:
		w.padmove = Vector2.ZERO
	if rt_on and rt < 0.3:
		rt_on = false
	if not _cursor_mode() or not Game.pad_mode:
		arrow.visible = false
		return
	# 화살표: 왼쪽 스틱 (조금 기울이면 천천히, 끝까지 기울이면 빠르게)
	var vr := get_viewport().get_visible_rect().size
	if ls != Vector2.ZERO:
		var sp := CURSOR_SPEED * pow(ls.length(), 1.7)
		var nc := (cursor + ls.normalized() * sp * dt).clamp(Vector2.ZERO, vr - Vector2.ONE)
		var rel := nc - cursor
		cursor = nc
		_emit_motion(rel)
	arrow.visible = true
	arrow.position = cursor
	if not Game.touch and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	# 유품 조사: 오른쪽 스틱으로 돌리고 LT · RT로 확대 · 축소
	if Game.stage == "inspect" and w != null and not Game.modal_open:
		if rs != Vector2.ZERO:
			w._rotate(rs * 2.4 * dt)
			w.vel = Vector2.ZERO
		if rt > 0.3:
			w.zoom = clamp(w.zoom * (1.0 + rt * 1.4 * dt), 0.6, 2.8)
		if lt > 0.3:
			w.zoom = clamp(w.zoom / (1.0 + lt * 1.4 * dt), 0.6, 2.8)
		return
	# 그 밖: 오른쪽 스틱 위아래로 글 · 목록 굴리기
	scroll_t -= dt
	if abs(rs.y) > 0.3 and scroll_t <= 0.0:
		scroll_t = 0.11 / abs(rs.y)
		_emit_button(MOUSE_BUTTON_WHEEL_DOWN if rs.y > 0 else MOUSE_BUTTON_WHEEL_UP, true)
		_emit_button(MOUSE_BUTTON_WHEEL_DOWN if rs.y > 0 else MOUSE_BUTTON_WHEEL_UP, false)


func _set_pad(on: bool) -> void:
	if Game.pad_mode == on:
		return
	Game.pad_mode = on
	if on:
		# 화살표는 마우스가 있던 자리에서 시작한다
		var vr := get_viewport().get_visible_rect().size
		var mp := get_viewport().get_mouse_position()
		cursor = mp.clamp(Vector2.ZERO, vr - Vector2.ONE) if mp != Vector2.ZERO else vr / 2.0
	else:
		arrow.visible = false
		if Input.mouse_mode == Input.MOUSE_MODE_HIDDEN:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if Game.world and Game.stage == "room" and Game.world.has_method("refresh_hints"):
		Game.world.refresh_hints()


func _window_pos(p: Vector2) -> Vector2:
	var vr := get_viewport().get_visible_rect().size
	return p * Vector2(DisplayServer.window_get_size()) / vr


func _emit_motion(rel: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.device = SYNTH
	e.position = _window_pos(cursor)
	e.global_position = e.position
	e.relative = rel
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if a_down else 0
	Input.parse_input_event(e)


func _emit_button(b: MouseButton, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.device = SYNTH
	e.button_index = b
	e.position = _window_pos(cursor)
	e.global_position = e.position
	e.pressed = pressed
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if (pressed and b == MOUSE_BUTTON_LEFT) else 0
	Input.parse_input_event(e)


func _emit_key(k: Key) -> void:
	for p in [true, false]:
		var e := InputEventKey.new()
		e.device = SYNTH
		e.physical_keycode = k
		e.keycode = k
		e.pressed = p
		Input.parse_input_event(e)


func _release_all() -> void:
	if a_down:
		a_down = false
		_emit_button(MOUSE_BUTTON_LEFT, false)
	if rt_on and Game.world and Game.world.has_method("set_use"):
		Game.world.set_use(false)
	rt_on = false


func _input(event: InputEvent) -> void:
	# 진짜 마우스 · 키보드 · 터치를 쓰면 패드 안내를 거둔다
	if event.device != SYNTH:
		if event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch:
			if not (event is InputEventJoypadButton):
				_set_pad(false)
		elif event is InputEventMouseMotion and event.relative.length() > 3.0:
			_set_pad(false)
			cursor = event.position * get_viewport().get_visible_rect().size / Vector2(DisplayServer.window_get_size())
	if not (event is InputEventJoypadButton):
		return
	_set_pad(true)
	var b: int = event.button_index
	if not event.pressed:
		if b == JOY_BUTTON_A and a_down:
			a_down = false
			_emit_button(MOUSE_BUTTON_LEFT, false)
		return
	if Game.stage == "intro":
		_emit_key(KEY_SPACE)
		return
	var w = Game.world
	if _room_mode():
		match b:
			JOY_BUTTON_A: w.interact()
			JOY_BUTTON_B:
				if w.card != null:
					w.card_action("cancel")
			JOY_BUTTON_X: w.quick_trash()
			JOY_BUTTON_Y: w.toggle_flash()
			JOY_BUTTON_LEFT_SHOULDER: w.select_tool((w.tool + 1) % 3 + 1)
			JOY_BUTTON_RIGHT_SHOULDER: w.select_tool(w.tool % 3 + 1)
			JOY_BUTTON_BACK: Game.open_inventory()
			JOY_BUTTON_START: _emit_key(KEY_ESCAPE)
			JOY_BUTTON_LEFT_STICK: w.crouch_toggle = not w.crouch_toggle
		get_viewport().set_input_as_handled()
		return
	match b:
		JOY_BUTTON_A:
			a_down = true
			_emit_button(MOUSE_BUTTON_LEFT, true)
		JOY_BUTTON_B, JOY_BUTTON_START:
			_emit_key(KEY_ESCAPE)
		JOY_BUTTON_DPAD_UP:
			_emit_key(KEY_UP)
		JOY_BUTTON_DPAD_DOWN:
			_emit_key(KEY_DOWN)
		JOY_BUTTON_Y:
			if Game.stage == "inspect" and w and not Game.modal_open:
				w.toggle_uv()
		JOY_BUTTON_X:
			if Game.stage == "inspect" and w and not Game.modal_open:
				w.hint()
		JOY_BUTTON_RIGHT_STICK:
			if Game.stage == "inspect" and w and not Game.modal_open:
				w.reset_view()
		JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER:
			if Game.stage == "inspect" and w and not Game.modal_open and w.has_method("cycle"):
				w.cycle(-1 if b == JOY_BUTTON_LEFT_SHOULDER else 1)
	get_viewport().set_input_as_handled()


## 패드 화살표: 흰 화살표에 검은 테두리
class Arrow extends Control:
	func _draw() -> void:
		var pts := PackedVector2Array([Vector2(0, 0), Vector2(0, 22), Vector2(6, 17), Vector2(10, 26), Vector2(14, 24), Vector2(10, 16), Vector2(17, 16)])
		draw_colored_polygon(pts, Color(1, 1, 1, 0.96))
		var outline := pts.duplicate()
		outline.append(pts[0])
		draw_polyline(outline, Color(0, 0, 0, 0.9), 1.6, true)
