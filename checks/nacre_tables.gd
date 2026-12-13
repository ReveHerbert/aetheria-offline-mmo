extends SceneTree
const Table = preload("res://code/arcana_table.gd")
const Sim = preload("res://code/castaway_table.gd").CastawaySim
var n:=0
var bad:=[]
func check(ok:bool,what:String):
	n+=1
	if not ok and not bad.has(what):bad.append(what)
func _initialize():
	var off:=0
	for k in range(1,81):
		var board:=Table.new()
		board.deck=board.duel.starter()
		board.seed_value=k
		board.duel.start(board.deck,k,true)
		var d=board.duel
		var first:=true
		while d.result==-1:
			var id:int=d.hand[0]
			for c in d.hand:
				var frost=d.stats(c,0)
				d.nacrewing=false
				var regular=d.stats(c,0)
				d.nacrewing=true
				var wrong:bool=d.CARDS[c].tide!=d.tide
				if first and wrong:id=c
				check(frost.block-regular.block==(2 if wrong else 0),"block")
				check(frost.attack-regular.attack==(2 if d.frost_ready() and not wrong else 0),"attack")
			var cold:bool=d.CARDS[id].tide!=d.tide
			if cold:off+=1
			if not d.play(id):bad.append("move");break
			check(d.frost_ready()==cold,"primer")
			first=false
			var copy:=Table.new()
			check(copy.restore(board.snapshot()) and copy.duel.nacrewing and copy.duel.history==d.history and copy.duel.hp==d.hp,"history")
			copy.free()
		board.free()
		var result=Sim.resolve([6],[0,-1,-1,-1,0],k)
		var hit:=false
		for e in result.events:
			if e.tag=="Ice shard":
				hit=true
				check(e.actor==0 and e.target==8 and e.amount<=3,"shard")
		check(hit,"column")
		for e in Sim.resolve([6],[-1,-1,-1,-1,0],k).events:check(e.tag!="Ice shard","empty back")
	check(off>80,"mismatches")
	print("FROST TABLES checks=",n," failures=",bad)
	quit(0 if bad.is_empty() else 1)
