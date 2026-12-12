extends RefCounted

# Three tangent pairs on an equilateral triangle. The closest two rivals
# across each side are 9.88 m apart, just outside the 9.8 m spell range.
const SIDE := 11.0
const HALF_PAIR := 1.12
const COS_30 := 0.8660254037844386

# X of the two eastern team centres, in arena_courts.LAYOUTS order.
# Translate the entire triangle to thread all three opening approaches
# past the pillars. The Glass Narrows needs the far side of the east pier.
const EAST_X := [1.15, 1.58, 1.00, 3.18, 1.55, 1.02]

static func spawn(map_id: int, index: int) -> Vector3:
	var east: float = EAST_X[map_id]
	var inset := -HALF_PAIR if index % 2 == 0 else HALF_PAIR
	if index < 2:
		return Vector3(east - SIDE * COS_30, 0.0, inset)
	var flank := -1.0 if index < 4 else 1.0
	return Vector3(east + inset * COS_30, 0.0, flank * (SIDE - inset) * 0.5)
