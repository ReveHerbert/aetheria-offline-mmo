extends RefCounted

## All distances are metres on the XZ plane. Terrain uses physical edges.
## Movement reserves 30 cm for the unit's feet on either side of an edge.
const HALF := Vector2(112,96)
const START := [Vector2(-104,0),Vector2(104,0)]
const LANE := 68.0
const _LIMIT := Vector2(111.70,95.70)
const _PAD := Vector2(.30,.30)
const BRIDGES := [Vector2(-68,6), Vector2(-34,4.5), Vector2(0,6), Vector2(34,4.5), Vector2(68,6)]
const BANKS := [Vector2(-96,-74),Vector2(-62,-38.5),Vector2(-29.5,-6),Vector2(6,29.5),Vector2(38.5,62),Vector2(74,96)]
const WELLS := [Vector2(-40,-34),Vector2(-40,34),Vector2(40,-34),Vector2(40,34)]
const BEDS := [Vector4(23,21,8,6),Vector4(49,47,10,6),Vector4(65,19,7,5)]
static var _boxes:Array[Vector4]=[]
static var _vertices:=PackedVector2Array()
static var _graph:=AStar2D.new()
static var _next:Dictionary[Vector2,PackedVector2Array]={}
static var _recent:Dictionary[Vector2,PackedVector2Array]={}

static func groves()->Array[Rect2]:
	var result:Array[Rect2]=[]
	for x in [-1,1]:
		for z in [-1,1]:
			for patch:Vector4 in BEDS:
				var half:=Vector2(patch.z,patch.w)
				result.append(Rect2(Vector2(x*patch.x,z*patch.y)-half,2.*half))
	return result

static func _add(lo:Vector2,hi:Vector2)->void:
	_boxes.append(Vector4(lo.x,lo.y,hi.x,hi.y))
	# River obstacles at the world limits extend beyond the chart.
	for y in [lo.y,hi.y]:
		if absf(y)>_LIMIT.y:continue
		_vertices.append(Vector2(lo.x,y))
		_vertices.append(Vector2(hi.x,y))

static func _static_init()->void:
	for bank:Vector2 in BANKS:
		_add(Vector2(-5.,bank.x)-_PAD,Vector2(5.,bank.y)+_PAD)
	for g in groves():_add(g.position-_PAD,g.end+_PAD)
	_graph.reserve_space(_vertices.size()+2)
	for i in _vertices.size():
		_graph.add_point(i,_vertices[i])
		for j in i:
			if _clear(_vertices[i],_vertices[j]):_graph.connect_points(i,j)

## At most two groves in a quadrant overlap on X, and those are separated
## by a full road on Z. Resolve a single candidate for each moving foot.
static func _box(p:Vector2)->int:
	var x:=absf(p.x)
	var i:int
	if x<6.:
		i=0 if p.y< -68. else 1 if p.y< -34. else 2 if p.y<0. else 3 if p.y<34. else 4 if p.y<68. else 5
	else:
		var y:=absf(p.y)
		if x<14. or x>73. or y<13. or y>54.:return -1
		i=6+(6 if p.x>0. else 0)+(3 if p.y>0. else 0)
		if y>34.:i+=1
		elif x>49.:i+=2
	var b:=_boxes[i]
	return i if p.x>b.x and p.x<b.z and p.y>b.y and p.y<b.w else -1

static func inside(p:Vector2)->bool:
	return p.is_finite() and absf(p.x)<=_LIMIT.x and absf(p.y)<=_LIMIT.y and _box(p)<0

static func clamp_point(p:Vector2)->Vector2:
	if not p.is_finite():return Vector2.ZERO
	p=p.clamp(-_LIMIT,_LIMIT)
	# Disjoint obstacles ensure a projection never enters a different box.
	var i:=_box(p)
	if i<0:return p
	var b:=_boxes[i]
	var x:=b.x if p.x-b.x<b.z-p.x else b.z
	var y:=b.y if p.y-b.y<b.w-p.y else b.w
	if absf(y)>_LIMIT.y or absf(p.x-x)<absf(p.y-y):p.x=x
	else:p.y=y
	return p

## Open rectangle tests keep corners and tangents legal. Both endpoints
## must be on the usable chart. The outer boundary itself is convex.
static func _clear(p:Vector2,q:Vector2)->bool:
	var west:=minf(p.x,q.x)
	var east:=maxf(p.x,q.x)
	var north:=minf(p.y,q.y)
	var south:=maxf(p.y,q.y)
	if west>72.31 or east< -72.31 or (north> -5.69 and south<5.69):return true
	if (north>62.31 and south<73.69) or (south< -62.31 and north> -73.69):return true
	var dx:=q.x-p.x
	var dy:=q.y-p.y
	for b in _boxes:
		if west>=b.z or east<=b.x or north>=b.w or south<=b.y:continue
		if dx==0. or dy==0.:return false
		var x0:=((b.x if dx>0. else b.z)-p.x)/dx
		var y1:=((b.w if dy>0. else b.y)-p.y)/dy
		if x0>=y1:continue
		var y0:=((b.y if dy>0. else b.w)-p.y)/dy
		var x1:=((b.z if dx>0. else b.x)-p.x)/dx
		if y0<x1:return false
	return true

## A shortest walk can only turn at an obstacle vertex. Fixed edges are
## shared across matches. Only the two endpoints change per route query.
static func _route(p:Vector2,q:Vector2)->PackedVector2Array:
	var a:=_vertices.size()
	var b:=a+1
	_graph.add_point(a,p)
	_graph.add_point(b,q)
	for i in a:
		var corner:=_vertices[i]
		if _clear(p,corner):_graph.connect_points(a,i)
		if _clear(q,corner):_graph.connect_points(i,b)
	var chain:=_graph.get_point_path(a,b)
	_graph.remove_point(a)
	_graph.remove_point(b)
	var route:=PackedVector2Array()
	var anchor:=p
	for i in range(1,chain.size()):
		if chain[i]==anchor:continue
		if i+1<chain.size() and _clear(anchor,chain[i+1]):continue
		anchor=chain[i]
		route.append(anchor)
	return route

static func path(p:Vector2,goal:Vector2)->PackedVector2Array:
	p=clamp_point(p)
	var q:=clamp_point(goal)
	if p==q:return PackedVector2Array()
	if _clear(p,q):return PackedVector2Array([q])
	return _route(p,q)

static func advance(p:Vector2,goal:Vector2,meters:float)->Vector2:
	p=clamp_point(p)
	if meters<=0.:return p
	var q:=clamp_point(goal)
	if p==q:return p
	if _clear(p,q):return clamp_point(p.move_toward(q,meters))
	# Reuse a walk only from the exact position reached on the prior tick.
	# During a chase, retain the fixed corners until the destination drifts
	# by a metre or changes side. Always walk to the live endpoint.
	var route:PackedVector2Array
	if _next.has(p):
		route=_next[p]
		_next.erase(p)
	elif _recent.has(p):
		route=_recent[p]
		_recent.erase(p)
	if route.size()<2 or (route[-1]!=q and (q.distance_squared_to(route[-1])>1. or not _clear(route[-2],q))):
		route=_route(p,q)
	var index:=0
	while index<route.size():
		var target:=q if index==route.size()-1 else route[index]
		var distance:=p.distance_to(target)
		if meters<distance:
			var next:=clamp_point(p.move_toward(target,meters))
			if route.size()>index+1:
				if _next.size()>=512:
					_recent=_next
					_next={}
				_next[next]=route if index==0 else route.slice(index)
			return next
		meters-=distance
		p=target
		index+=1
	return p

## Sweep first. Cancel only the component normal to the first face hit.
## Recheck the new chord, since a long dash can meet a second obstacle.
static func drive(p:Vector2,delta:Vector2)->Vector2:
	p=clamp_point(p)
	if not delta.is_finite():return p
	var q:=(p+delta).clamp(-_LIMIT,_LIMIT)
	for pass_id in 3:
		if _clear(p,q):return q
		var dx:=q.x-p.x
		var dy:=q.y-p.y
		var first:=INF
		var horizontal:=false
		var face:=0.
		for b in _boxes:
			if minf(p.x,q.x)>=b.z or maxf(p.x,q.x)<=b.x or minf(p.y,q.y)>=b.w or maxf(p.y,q.y)<=b.y:continue
			var x:=b.x if dx>0. else b.z
			var y:=b.y if dy>0. else b.w
			var tx:=(x-p.x)/dx if dx!=0. else -INF
			var ty:=(y-p.y)/dy if dy!=0. else -INF
			if dx!=0. and ty>=((b.z if dx>0. else b.x)-p.x)/dx:continue
			if dy!=0. and tx>=((b.w if dy>0. else b.y)-p.y)/dy:continue
			var at:=maxf(tx,ty)
			if at>=first:continue
			first=at
			horizontal=ty>tx
			face=y if horizontal else x
		if first==INF:return p
		if horizontal:q.y=face
		else:q.x=face
	return q if _clear(p,q) else p
