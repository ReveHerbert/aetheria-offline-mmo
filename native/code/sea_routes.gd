extends RefCounted

# Stable save IDs, independent of the order of the tabs.
const DUNGEONS:=[0,1,2,3,4,5,6,7,8,9,18,19,20]
const RAIDS:=[10,11,12,13,14,15,16,17]
const HEART:={18:1480.,19:1650.,20:1880.}
const COAST:={18:6,19:7,20:5}
const COMPANIONS:={18:30,19:31,20:32}

static func coast(id:int)->int:
	return COAST.get(id,id)

static func tab(start:int)->Array:
	return RAIDS if start==10 else DUNGEONS
