extends RefCounted

# Every center has a partner under a half-turn about the origin. Both
# teams enter with the same options for screening, healing and pursuit.
const NAMES := ["The Oathstones", "The Tidal Gate", "The Sunken Orrery",
	"The Glass Narrows", "The Silent Choir", "The Inverted Sea"]
const RADII := [.91, 1.03, 1.05, .77, .87, .82]
const LAYOUTS := [
	[Vector3(-3.4,0,-1.85), Vector3(3.4,0,1.85)],
	# Two piers leave a broad straight approach between the arches.
	[Vector3(0,0,-2.62), Vector3(0,0,2.62)],
	# The central obstruction and two satellites favor angled crossings.
	[Vector3.ZERO, Vector3(-3.36,0,2.54), Vector3(3.36,0,-2.54)],
	# Staggered pairs leave short channels to exchange cover across mid.
	[Vector3(-3.05,0,-1.6), Vector3(-1.6,0,2.05),
	 Vector3(3.05,0,1.6), Vector3(1.6,0,-2.05)],
	# Three columns divide the long axis into two open lanes.
	[Vector3(-3.78,0,0), Vector3.ZERO, Vector3(3.78,0,0)],
	# The four outer stones shelter a rotation around the central one.
	[Vector3.ZERO, Vector3(-3.14,0,-2.58), Vector3(3.14,0,2.58),
	 Vector3(3.14,0,-2.58), Vector3(-3.14,0,2.58)]
]
