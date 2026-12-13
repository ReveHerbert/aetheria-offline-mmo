extends RefCounted

# One life per wizard. The same turn and resource rules as the rated courts,
# with independent unranked battles on the wider western shelf.
const ARMOUR:={5:4.7,10:5.3,20:6.}
const RESERVES:=[2,4,6,0,1, 5,0,6,3,4]
const RIVALS:=[1,3,6,5,0, 4,2,6,1,3]
# Mirror all ranks about the centre. Four healers start behind the line,
# two in each wing. Leave the low middle passage open to the two leaders.
const BERTHS:=[
	Vector2(8.7,0.),Vector2(9.2,-3.6),Vector2(12.,-3.85),Vector2(9.2,-5.85),Vector2(11.9,-1.45),
	Vector2(9.2,3.6),Vector2(9.2,5.85),Vector2(12.,3.85),Vector2(11.9,1.45),Vector2(14.,0.),
	Vector2(8.6,-8.),Vector2(8.6,-10.25),Vector2(11.4,-8.6),Vector2(11.9,-6.25),Vector2(14.,-4.3),
	Vector2(8.6,8.),Vector2(8.6,10.25),Vector2(11.4,8.6),Vector2(11.9,6.25),Vector2(14.,4.3)
]

static func chevron(team:int,slot:int)->Vector3:
	var side:=1. if team else -1.
	var flank:float=[0.,-2.,2.,-3.98,3.98][slot]
	return Vector3(side*(7.3 if slot==2 else 6.15),0.,side*flank)

static func spawn(team:int,slot:int)->Vector3:
	var port:Vector2=BERTHS[slot]
	return Vector3(-port.x,0.,port.y)*(1. if team==0 else -1.)

# At the time limit each life counts before remaining health. Never compare
# floating-point totals until after the surviving groups have been counted.
static func winner(lives:Array,health:Array)->int:
	if lives[0]!=lives[1]:return 0 if lives[0]>lives[1] else 1
	if is_equal_approx(health[0],health[1]):return -1
	return 0 if health[0]>health[1] else 1

static func watch(a,direction:=1)->void:
	var active:int=a.spectator
	for n in range(1,a.size_mode+1):
		var next:=posmod(active+n*direction,a.size_mode)
		if next==0 or a.units[next].hp<=0.:continue
		a.spectator=next
		a._isle._wizard=a.units[next].node
		var foe:int=a._best_enemy(next)
		if foe>=0:
			a.target=foe
			a.game.world.face_view(a.units[foe].node.position-a.units[next].node.position)
		return
