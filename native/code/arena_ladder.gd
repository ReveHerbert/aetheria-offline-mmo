extends RefCounted

# Offline results only. The match controller never reads scores when
# selecting actors, spawning teams or planning their actions.
const START := 1000
const MAX_SCORE := 999999
const WIN := 25
const LOSS := 15
const MVP := 5

static func clean(raw: Variant, archive: Variant = null) -> Dictionary:
	var board := {}
	for mode in [2,3,5,222]:
		var key := str(mode)
		var roster: Variant = raw.get(key,[]) if raw is Dictionary else []
		# Older clients preserve these two brackets in the passage archive.
		# Start with the validated backup, then let every valid field of the
		# main board win, including a zero rating or a lower recent score.
		var backup: Variant = archive.get("ladder_"+key) if archive is Dictionary and mode in [5,222] else null
		var sources := [backup,roster]
		var rows := []
		for id in (6 if mode==222 else 2*mode):
			var row := {"rating":START,"wins":0,"losses":0,"draws":0,"peak":START}
			for source in sources:
				if not source is Array or id>=source.size() or not source[id] is Dictionary:continue
				for field in row:
					var n: Variant = source[id].get(field)
					if n is int and n>=0 and n<=MAX_SCORE:row[field]=n
			row.peak=maxi(START,maxi(row.peak,row.rating))
			rows.append(row)
		board[key]=rows
	return board

static func standings(rows: Array) -> Array:
	var order := range(rows.size())
	order.sort_custom(func(a,b):return rows[a].rating>rows[b].rating)
	return order

static func place(rows:Array,id:int) -> int:
	var rank:=1
	for row in rows:
		if row.rating>rows[id].rating:rank+=1
	return rank

# The caller leaves battle before invoking this, and commits the board
# and seasonal XP together. Passing through a menu never records a match.
static func finish(rows:Array,units:Array,winner:int) -> Dictionary:
	var best:=0.
	for u in units:
		if u.team==winner:best=maxf(best,u.damage+u.healing)
	var old:int=rows[0].rating
	var lead:=false
	for i in units.size():
		var u:Dictionary=units[i]
		var row:Dictionary=rows[i]
		var change:=0
		var field:="draws"
		if winner==u.team:
			field="wins"
			change=WIN
			if best>0. and is_equal_approx(u.damage+u.healing,best):
				change+=MVP
				if i==0:lead=true
		elif winner>=0:
			field="losses"
			change=-LOSS
		row[field]=mini(MAX_SCORE,row[field]+1)
		row.rating=clampi(row.rating+change,0,MAX_SCORE)
		row.peak=maxi(row.peak,row.rating)
	return {"delta":rows[0].rating-old,"rating":rows[0].rating,"rank":place(rows,0),"lead":lead}

