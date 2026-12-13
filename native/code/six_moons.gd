extends RefCounted

# A season runs from the first earned point to the same instant six
# calendar months later. Short months use their final day, in UTC.
const ARCHIVE:="six_moons_v10"
const NAMES:=["Shellwake","Sea Glass","Stormcall","Night Bloom","Starfall","Blue Hour"]
const ORDER:=[0,6,1,7,2,3,8,4,5]
const SEALS:=[1,3,6,9,12,16,20,24,28]
const FEES:=[250,450,650,850,1050,1250]
const ARMOUR:=[70,40,0,0,150,0,80,120,0]
const POWER:=[0,0,5,0,0,5,0,0,8]
const HEALS:=[0,0,0,10,0,6,0,0,0]
const LIMIT:=180
const TOTAL:=135000
var start:=0
var finish:=0
var points:=0
var rank:=0
var best:=0
var number:=1
var ready:=false

static func six_months(t:int)->int:
	var utc:=Time.get_datetime_dict_from_unix_time(t)
	var m:=int(utc.month)+6
	if m>12:
		m-=12
		utc.year+=1
	utc.month=m
	var y:=int(utc.year)
	var feb:=29 if y%4==0 and (y%100!=0 or y%400==0) else 28
	utc.day=mini(utc.day,[0,31,feb,31,30,31,30,31,31,30,31,30,31][m])
	return Time.get_unix_time_from_datetime_dict(utc)

static func threshold(level:int)->int:
	var cost:=0
	for fee in FEES:
		cost+=clampi(level,0,30)*int(fee)
		level-=30
		if level<=0:break
	return cost

static func rank_for(amount:int)->int:
	var earned:=0
	for rate in FEES:
		var fee:int=rate
		if amount<30*fee:return earned+floori(float(amount)/fee)
		earned+=30
		amount-=30*fee
	return earned

func _read(raw:Dictionary,key:String,upper:int)->int:
	var v:Variant=raw.get(key,0)
	return v if v is int and v>=0 and v<=upper else 0

func restore(data:Variant,career:int,now:int)->void:
	var raw:Dictionary=data if data is Dictionary else {}
	start=_read(raw,"start",253370764800)
	number=maxi(1,_read(raw,"number",1000000))
	points=_read(raw,"points",mini(career,TOTAL)) if start>0 else 0
	rank=rank_for(points)
	best=maxi(rank,_read(raw,"best",rank_for(career)))
	finish=six_months(start) if start>0 else 0
	ready=true
	refresh(now)

func refresh(now:int)->bool:
	if finish==0 or now<finish:return false
	start=0
	finish=0
	number+=1
	points=0
	rank=0
	return true

func earn(amount:int,now:int)->void:
	if amount<=0:return
	refresh(now)
	if start==0:
		start=now
		finish=six_months(now)
	points+=mini(TOTAL-points,amount)
	rank=rank_for(points)
	best=maxi(rank,best)

func state()->Dictionary:
	return {"start":start,"number":number,"points":points,"best":best}

func tier(slot:int)->int:
	var offset:int=SEALS[ORDER.find(slot)]
	return clampi(ceili(float(best-offset+1)/30.),0,6)

func bonus(slot:int,count:int)->String:
	if ARMOUR[slot]>0:return "+%d armour"%(ARMOUR[slot]*count)
	if slot==5:return "+%d%% power, +%d%% healing"%[POWER[slot]*count,HEALS[slot]*count]
	if POWER[slot]>0:return "+%d%% power"%(POWER[slot]*count)
	return "+%d%% healing"%(HEALS[slot]*count)

func effect(slot:int,base:String)->String:
	var n:=tier(slot)
	if n==0:return base
	var label:String=NAMES[n-1]+"    ·    "
	match slot:
		1:return label+"+5%% speed, +%d armour"%(n*ARMOUR[1])
		2,8:return label+"+%d%% spell damage"%((6 if slot==2 else 12)+POWER[slot]*n)
		3:return label+"+%d%% healing"%(10+HEALS[3]*n)
		5:return label+"+%d%% power, +%d%% healing"%[8+POWER[5]*n,8+HEALS[5]*n]
	return label+"+%d armour"%([100,0,0,0,300,0,120,240,0][slot]+n*ARMOUR[slot])

# Each of the six chapter seals empowers the entire suit. Unworn
# equipment contributes neither its own stat nor the chapter bonus.
func stat(mask:int,values:Array,seal_bonus:int)->int:
	var total:=0
	for slot in ORDER:
		if mask & (1<<slot):total+=tier(slot)*values[slot]
	if mask==511:
		var seals:=floori(float(best)/30.)
		total+=seals*seal_bonus
	return total
