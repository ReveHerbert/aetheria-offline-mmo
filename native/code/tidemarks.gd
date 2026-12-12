extends RefCounted

# A relic is earned by visiting three plinths in order. Progress belongs
# to the wizard and survives leaving the world. Only one relic is active.
const NAMES := ["Rime Lens","Hartseed","Wind Bell","Glass Compass","River Knot","Amber Lantern"]
const DESCRIPTIONS := [
	"Wake a plinth from farther away.",
	"Walk faster through the six outer worlds.",
	"Climb faster on a flying mount.",
	"See the bearing of your next sleeping relic.",
	"Ride faster along the ground.",
	"Wake a plinth from up to four metres above the ground."
]
const ROUTES := [
	[Vector2(3.8,1.9), Vector2(-4.3,-1.7), Vector2(.4,-7.3)],
	[Vector2(-3.9,.6), Vector2(1.3,-5.7), Vector2(6.6,2.1)],
	[Vector2(4.7,-.8), Vector2(1.1,-7.), Vector2(-6.9,-2.8)],
	[Vector2(-4.2,2.), Vector2(4.2,2.), Vector2(0.,-7.4)],
	[Vector2(-4.,-1.), Vector2(4.8,-3.3), Vector2(-3.4,-7.3)],
	[Vector2(4.4,1.2), Vector2(-4.9,1.1), Vector2(.7,-7.6)]
]
var progress := [0,0,0,0,0,0]
var equipped := -1

func restore(data:Variant)->void:
	equipped=-1
	progress=[0,0,0,0,0,0]
	if not data is Dictionary:return
	var levels:Variant=data.get("progress")
	if levels is Array:
		for i in mini(levels.size(),6):
			if levels[i] is int and levels[i] in range(4):progress[i]=levels[i]
	var slot:Variant=data.get("equipped")
	if slot is int:equip(slot)

func state()->Dictionary:
	return {"progress":progress.duplicate(),"equipped":equipped}

func mask()->int:
	var bits:=0
	for i in 6:
		if progress[i]==3:bits|=1<<i
	return bits

func equip(gate:int)->bool:
	if gate==-1:
		equipped=-1
		return true
	if gate<3 or gate>8 or progress[gate-3]!=3:return false
	equipped=gate
	return true

func target(gate:int)->Vector3:
	if gate<3 or gate>8:return Vector3.INF
	var index:int=progress[gate-3]
	if index==3:return Vector3.INF
	var pt:Vector2=ROUTES[gate-3][index]
	return Vector3(pt.x,0.,pt.y)

func step(gate:int,point:Vector3)->int:
	if not point.is_finite() or point.y<-.1 or point.y>(4. if equipped==8 else 1.15):return 0
	var goal:=target(gate)
	if not goal.is_finite():return 0
	var radius:=2.25 if equipped==3 else 1.35
	if point.slide(Vector3.UP).distance_to(goal)>radius:return 0
	progress[gate-3]+=1
	if progress[gate-3]==3 and equipped==-1:equipped=gate
	return progress[gate-3]

