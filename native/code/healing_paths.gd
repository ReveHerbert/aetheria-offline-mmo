extends RefCounted

const TITLES:=["Healer","Nature","Holy","Mistweaver","Lifebloom","Water"]
const PVE_PULSES:=[0.,10.,84.,52.,13.,138.]
const SPELLS:=[
	[],
	[["Briar Light","Mend an ally and grow a healing sprout."],["Green Thread","Mend one ally and regrow health for 3 s."],["Living Grove","Roots gradually mend the whole group."],["Bark Mantle","Ward allies and restore health over time."],["Evergreen","Flood the party with renewing sap."]],
	[["Sun Lance","Mend an ally. Stronger below half health."],["Absolution","Greater healing below half health."],["High Bell","Mend the group, favouring the wounded."],["Golden Vault","Ward the party and mend critical wounds."],["Ascension","A huge burst for allies in danger."]],
	[["Silk Needle","Weave a healing thread between allies."],["Veil Stitch","Mend one ally and another wounded ally."],["Rolling Mist","Heal the party and echo to the weakest."],["Silk Veil","Ward allies and strengthen the weakest."],["Cloudbreak","Heal the party and echo a second burst."]],
	[["Sunseed","Sow a healing seed on a wounded ally."],["First Bud","Heal and add a bud. Three buds bloom."],["Meadow","Give each wounded ally a healing bud."],["Rosewall","Ward allies and open their buds."],["Full Bloom","Heal the group and burst every bud."]],
	[["Pearl Bolt","Mend an ally and send out a second pulse."],["Rising Tide","Heal one ally, then another on the ebb."],["Seafoam","Heal the group in two rolling waves."],["Breakwater","Ward the group and start a small wave."],["Spring Tide","A crest of healing with a second surge."]]
]
var _pending:Array[Dictionary]=[]
var _buds:Dictionary={}
var _sets:Array=[]

func buds(id:int)->int:
	return int(_buds.get(id,0))

func pulses_left(id:int)->int:
	# A redirected ebb will choose a recipient at impact.
	var remaining:=0
	for pulse in _pending:
		if not pulse.pvp and not pulse.redirect and pulse.id==id:remaining+=1
	return remaining

func reset()->void:
	_pending.clear()
	_buds.clear()

func spells(base:Array,path:int)->Array:
	if path<1 or path>=TITLES.size():return base
	if _sets.is_empty():
		_sets.append(base)
		for p in range(1,TITLES.size()):
			var list:=base.duplicate(true)
			for i in 5:
				list[i].title=SPELLS[p][i][0]
				list[i].text=SPELLS[p][i][1]
			_sets.append(list)
	return _sets[path]

func _ratio(g,id:int,pvp:bool)->float:
	if pvp:
		var a=g.arena
		if id<0 or id>=a.size_mode:return .0
		var point:Vector3=a.units[id].node.position
		var origin:Vector3=g.player.position
		if origin.distance_to(point)>a.RANGE+.01 or a._blocked(origin,point):return .0
		return a.units[id].hp/a.VITALITY
	return g.mending.health_fraction(g,id)

func _weakest(g,pvp:bool,omit:int=-9)->int:
	var best:=-2
	var low:=1.
	for id in range(0 if pvp else -1,g.arena.size_mode if pvp else g.companions.size()):
		if id==omit:continue
		var ratio:=_ratio(g,id,pvp)
		if ratio>0. and ratio<low:
			low=ratio
			best=id
	return best

func _mend(g,id:int,amount:float,pvp:bool,shine:bool)->float:
	if id< -1 or amount<=0.:return 0.
	var ratio:=_ratio(g,id,pvp)
	if ratio<=.0 or ratio>=1.:return 0.
	if not pvp:return g.schools.restore(id,amount,shine)
	var u:Dictionary=g.arena.units[id]
	var before:float=u.hp
	g.arena._heal(g.arena.units[0],u,amount)
	if shine:g.magic.mend_land(u.node)
	return u.hp-before

func _later(g,id:int,amount:float,delay:float,pvp:bool,secondary:bool=false)->void:
	if _pending.size()>=256:return
	_pending.append({"id":id,"value":amount,"at":g.clock+delay,"pvp":pvp,"redirect":secondary})

func tick(g,pvp:bool)->void:
	if _pending.is_empty():return
	if g.profile.school!=6 or (g.arena.units[0].hp<=0. if pvp else g.hp<=0.):
		reset()
		return
	for i in range(_pending.size()-1,-1,-1):
		var pulse:=_pending[i]
		if pulse.pvp!=pvp:
			_pending.remove_at(i)
			continue
		if pulse.at>g.clock:continue
		_pending.remove_at(i)
		var id:int=pulse.id
		if pulse.redirect:
			var second:=_weakest(g,pvp,id)
			if second>=-1:id=second
		_mend(g,id,pulse.value,pvp,pulse.redirect)

# Both combat modes keep their own range, line of sight, healing caps,
# attrition, and resource rules. The player path only shapes the pulses.
func cast(g,slot:int,selected:int,pvp:bool,scale:float=1.)->float:
	var path:int=g.profile.healing_path
	var weakest:=_weakest(g,pvp)
	if slot==1 and not (_ratio(g,selected,pvp)>0. and _ratio(g,selected,pvp)<1.):selected=weakest
	var group:bool=slot>=3
	var first:int=0 if pvp else -1
	var count:int=g.arena.size_mode if pvp else g.companions.size()
	var base:float=([0.,8.,64.,41.,9.,103.] if pvp else PVE_PULSES)[slot]
	base*=scale
	var total:=0.
	var serial:=0
	for id in range(first,count):
		if not group and id!=selected:continue
		var ratio:=_ratio(g,id,pvp)
		# Rosewall and Full Bloom open existing buds even at the health
		# cap. A blocked or distant ally has ratio zero and keeps theirs.
		if path==4 and slot in [4,5] and ratio>=1.:_buds.erase(id)
		if ratio<=.0 or ratio>=1.:continue
		var amount:=base
		match path:
			1:
				amount*=.55
				for pulse in 4:_later(g,id,base*.149,.75*(pulse+1),pvp)
			2:
				amount*=1.33 if ratio<.5 else .925
			3:
				amount*=.87
			4:
				var buds:int=int(_buds.get(id,0))+1
				amount*=.81
				if buds>=3 or slot in [4,5]:
					amount+=buds*(11. if pvp else 15.)
					buds=0
				_buds[id]=buds
			5:
				amount*=.72
				_later(g,id,base*.39,.35+.085*serial,pvp,slot in [1,2])
		total+=_mend(g,id,amount,pvp,id==selected)
		serial+=1
	if path==3:
		var second:=_weakest(g,pvp,selected if not group else -9)
		if second< -1:second=selected
		total+=_mend(g,second,base*(.64 if group else .46),pvp,true)
	return total

