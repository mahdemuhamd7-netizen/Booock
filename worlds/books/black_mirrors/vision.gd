class_name MirrorVision
extends Node2D
## A great mirror on the way that shows no reflection of his: another road, a page being torn, or nothing at all.

@export var picture := ""
var _t := 0.0

func _process(delta: float) -> void:
	_t += delta
	if OnScreen.near(self, 400.0):
		queue_redraw()

func _draw() -> void:
	SoftGlow.paint(self, Vector2(0, -150), 220.0, Color(BlackMirrors.ROSE if picture != "nothing" else BlackMirrors.SILVER, 0.18 + 0.05 * sin(_t * 1.3)))
	Painted.stand(self, Painted.of(BlackMirrors.ART, picture), Vector2(0, 2), 290.0)
