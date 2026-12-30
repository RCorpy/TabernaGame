class_name TouchArea
extends Control
## Distingue un toque, deslizar un dedo y pellizcar con dos.

signal tapped(at: Vector2)
signal drag_started(at: Vector2)
signal dragged(from: Vector2, to: Vector2)
signal drag_ended
## factor mayor que 1 acerca. "at" es el punto que no debe moverse de su sitio.
signal zoomed(factor: float, at: Vector2)

## Lo que puede temblar el dedo sin que deje de ser un toque.
const TAP_DISTANCE := 24.0
const WHEEL_ZOOM := 1.1

var _start := Vector2.INF
var _last := Vector2.ZERO
var _dragging := false
## Dedo -> dónde está.
var _fingers: Dictionary[int, Vector2] = {}


# El móvil imita un ratón con el primer dedo: tocar y deslizar se leen del ratón, y así valen
# también en el PC. Los dedos solo se miran para pellizcar.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_touch(event)
	elif event is InputEventScreenDrag:
		_pinch(event)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_press(event.position)
			else:
				_release(event.position)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoomed.emit(WHEEL_ZOOM, event.position)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoomed.emit(1.0 / WHEEL_ZOOM, event.position)
	elif event is InputEventMouseMotion:
		_move(event.position)


func _press(at: Vector2) -> void:
	if _fingers.size() > 1:
		return
	_start = at
	_last = at
	_dragging = false


func _move(at: Vector2) -> void:
	if _start == Vector2.INF:
		return
	if not _dragging and at.distance_to(_start) > TAP_DISTANCE:
		_dragging = true
		drag_started.emit(_start)
	if _dragging:
		dragged.emit(_last, at)
		_last = at


func _release(at: Vector2) -> void:
	if _start != Vector2.INF and not _dragging:
		tapped.emit(at)
	_cancel()


func _touch(event: InputEventScreenTouch) -> void:
	if not event.pressed:
		_fingers.erase(event.index)
		return
	_fingers[event.index] = event.position
	if _fingers.size() > 1:
		_cancel()


func _pinch(event: InputEventScreenDrag) -> void:
	if not _fingers.has(event.index):
		return
	if _fingers.size() != 2:
		_fingers[event.index] = event.position
		return
	var before := _finger_distance()
	_fingers[event.index] = event.position
	var points := _fingers.values()
	if before > 1.0:
		zoomed.emit(_finger_distance() / before, (points[0] + points[1]) / 2.0)


func _finger_distance() -> float:
	var points := _fingers.values()
	return points[0].distance_to(points[1])


func _cancel() -> void:
	_start = Vector2.INF
	if _dragging:
		_dragging = false
		drag_ended.emit()


# Al salir de la app se pierden los avisos de soltar el dedo.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_fingers.clear()
		_cancel()
