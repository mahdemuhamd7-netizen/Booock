class_name Pace
extends RefCounted
## Watches how long the frames really take, and says when the device cannot keep up and must be given less.
## It only counts; Settings does what a rung asks for.

## what each rung allows: how sharp the picture, how much finery, frames a second (0: as the player chose).
## Sixty first, giving up sharpness; and if that is not enough a steady thirty, with the full picture back.
const RUNGS := [[1.0, 2, 0], [0.8, 2, 0], [0.65, 1, 0], [1.0, 2, 30], [0.8, 2, 30], [0.65, 1, 30]]
const WINDOW := 4.0        # seconds looked at together, so one stumble changes nothing
const LATE := 1.25         # a frame this much longer than it should be is a missed one
const MANY := 0.25         # this share of missed frames is a device that cannot keep up
const HITCH := 0.25        # longer than this is a load, or the phone doing something else

var rung := 0
var _time := 0.0
var _frames := 0
var _late := 0
var _wait := 2.0
var _known := {}           # the rung each world settled on

func forget(wait := 2.0) -> void:
	_time = 0.0
	_frames = 0
	_late = 0
	_wait = wait

## A new world: its own rung if it was seen before, otherwise one better than here, to try.
func enter(world: String) -> void:
	rung = _known.get(world, maxi(rung - 1, 0))
	forget()

## One frame of `dt` seconds where `rate` a second were wanted. True when the rung has just gone down.
func feed(dt: float, rate: float, world := "") -> bool:
	if dt > HITCH:
		return false
	if _wait > 0.0:
		_wait -= dt
		return false
	_time += dt
	_frames += 1
	_late += int(dt * rate > LATE)
	if _time < WINDOW:
		return false
	var down := _late > _frames * MANY and rung < RUNGS.size() - 1
	forget(1.0 if down else 0.0)
	rung += int(down)
	_known[world] = rung
	return down
