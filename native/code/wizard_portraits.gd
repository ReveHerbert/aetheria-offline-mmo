extends RefCounted

const ATLAS = preload("res://art/party_portraits.png")
const COUNT := 6

static func region(look: int) -> Rect2:
	var index := clampi(look, 0, COUNT - 1)
	var cell := ATLAS.get_size() / Vector2(3, 2)
	var tile := Vector2(index % 3, floori(index / 3.0))
	# Keep neighboring paintings outside the field sampled by small portraits.
	return Rect2((tile + Vector2(0.13, 0.025)) * cell, Vector2(0.84, 0.93) * cell)
