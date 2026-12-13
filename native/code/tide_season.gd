extends RefCounted
const SeaRoutes=preload("res://code/sea_routes.gd")

# Experience belongs to the wizard, regardless of character appearance.
# A milestone is a permanent earned chest. Opening and wearing are separate.
const KILL_XP:=10
var moons:=preload("res://code/six_moons.gd").new()
var _pending:=false
const ID:="moonwake_01"
const TITLE:="Moonwake"
const VICTORY_XP:=150
const FINISH_XP:=30
const MAX_XP:=9223372036854775800
const FOCUS_XP:=[0,150,750,450]
const ORDER:=[0,6,1,7,2,3,8,4,5]
const MILESTONES:=[150,300,450,750,1050,1500,1950,2550,3150]
const NAMES:=["Moonwake Ring","Tidekeeper Boots","Brine Gauntlets","Lantern Pendant","Abyssal Mantle","Crown of Tides","Duskweave Trousers","Sunken Admiral","Pale Meridian"]
const SLOTS:=["Ring","Boots","Gloves","Amulet","Shoulders","Crown","Legs","Chest armour","Sword"]
const ICONS:=[0,1,2,3,4,5,10,9,8]
const Lore=preload("res://code/legendary_lore.gd")
var _forms:Array=[-1,-1,-1,-1,-1,-1,-1,-1,-1]
const TIERS:=[0,0,1,1,2,2,0,1,2]
const RARITY:=["Epic","Legendary","Mythical"]
const COLORS:=[Color("#bd83ff"),Color("#ffa346"),Color("#f6fbff")]
const EFFECTS:=["+100 armour","+5% running speed","+6% spell damage","+10% healing","+300 armour","+8% spell damage and healing","+120 armour","+240 armour","+12% spell damage"]
const FLAVOUR:=[
	"An old tide chart turns inside the stone. Its silver dot always points home.",
	"The soles remember the short way across the water.",
	"Salt crystals line each knuckle. Thunder rolls when you close your hand.",
	"A pinprick of dawn from the lamp of the last lighthouse keeper.",
	"A strip of the sail that carried the first ship beneath the sea.",
	"Nine pearls for nine drowned bells. The last still rings.",
	"Under the violet silk, a tailor stitched nine little fish. One swims upstream.",
	"Rows of storm brass hold the glow of a setting sun beneath the waves.",
	"The moon left this blade behind when it rose from the harbour."
]
var xp:=0
var opened:=0
var equipped:=0
var game
var notice:=""
var last_chest:=-1
var saved:=true
var last_gain:=0

static func expedition_xp(site:int,high:bool)->int:
	return (225 if site in SeaRoutes.RAIDS else 150)+(75 if high else 0)

func setup(g)->void:
	game=g
	restore(g.profile.get("season",{}))
	moons.restore(g.profile.get("previous_passages",{}).get(moons.ARCHIVE,{}),xp,int(Time.get_unix_time_from_system()))
	_sync()

func restore(raw:Variant)->void:
	xp=0
	opened=0
	equipped=0
	_forms.fill(-1)
	if not raw is Dictionary or not (raw.get("id") is String) or raw.id!=ID:return
	var value:Variant=raw.get("xp",0)
	if value is int and value>=0 and value<=MAX_XP and value%5==0:xp=value
	var opened_raw:Variant=raw.get("opened",0)
	var worn:Variant=raw.get("equipped",0)
	if opened_raw is int and opened_raw>=0:
		for id in ORDER:
			if unlocked(id):opened|=(1<<id)&opened_raw
	if worn is int and worn>=0:equipped=opened&worn
	var saved_forms:Variant=raw.get("forms",[])
	if saved_forms is Array:
		for i in mini(_forms.size(),saved_forms.size()):
			if owned(i) and saved_forms[i] is int and saved_forms[i] in range(8):_forms[i]=saved_forms[i]

func variant(id:int)->int:
	return _forms[id] if owned(id) else -1

func legendary_name(id:int,index:int)->String:
	return Lore.NAMES[id][index] if id in ORDER and index in range(8) else ""

func legendary_text(id:int,index:int=-1)->String:
	if id not in ORDER or index< -1 or index>7:return ""
	return Lore.text(game,id,index if index>=0 else variant(id))

func attune(id:int,index:int)->bool:
	if not game.town or not owned(id) or index< -1 or index>7:return false
	var before:=equipped
	var prior:int=_forms[id]
	_forms[id]=index
	if index>=0:equipped|=1<<id
	if not _commit():
		_forms[id]=prior
		equipped=before
		_sync()
		return false
	game.rebuild_player()
	if is_instance_valid(game.hud.fight_hud):game.hud.fight_hud.refresh_tooltips()
	return true

func target(id:int)->int:
	var index:=ORDER.find(id)
	return MILESTONES[index] if index>=0 else -1

func unlocked(id:int)->bool:
	return id in ORDER and xp>=target(id)

func owned(id:int)->bool:
	return id in ORDER and (opened & (1<<id))!=0

func wearing(id:int,mask:int=-1)->bool:
	if mask<0:mask=equipped
	return id in ORDER and (mask & (1<<id))!=0

func next_reward()->int:
	for id in ORDER:
		if not owned(id):return id
	return ORDER.back()

func armour_bonus(mask:int=-1)->float:
	if mask<0:mask=equipped
	return moons.stat(mask,moons.ARMOUR,100)+(100. if wearing(0,mask) else 0.)+(120. if wearing(6,mask) else 0.)+(240. if wearing(7,mask) else 0.)+(300. if wearing(4,mask) else 0.)

func power(mask:int=-1)->float:
	if mask<0:mask=equipped
	return 1.+.01*moons.stat(mask,moons.POWER,5)+(.06 if wearing(2,mask) else .0)+(.08 if wearing(5,mask) else .0)+(.12 if wearing(8,mask) else .0)

func mending(mask:int=-1)->float:
	if mask<0:mask=equipped
	return 1.+.01*moons.stat(mask,moons.HEALS,5)+(.10 if wearing(3,mask) else .0)+(.08 if wearing(5,mask) else .0)

# The comparison panel reads the very same bonuses as a real outfit.
# The seal bonus in moons.stat() depends on wearing all nine pieces.
func expedition_stats(mask:int)->Vector4i:
	return Vector4i(
		roundi(game.Balance.WIZARD+armour_bonus(mask)),
		roundi(100.*(power(mask)-1.)),
		roundi(100.*(mending(mask)-1.)),
		5 if wearing(1,mask) else 0
	)

func _sync()->void:
	if moons.ready and game.profile.has("previous_passages"):
		game.profile.previous_passages[moons.ARCHIVE]=moons.state()
	game.profile.season={"id":ID,"xp":xp,"opened":opened,"equipped":equipped,"forms":_forms.duplicate()}
	game.armour=game.Balance.WIZARD+armour_bonus()
	if game.town:game.hp=game.armour

func _commit()->bool:
	_pending=false
	_sync()
	saved=game.save()==OK
	return saved

func defeated(count:int=1)->void:
	if count<=0:return
	award(KILL_XP*mini(count,10000),true)

func _flush()->void:
	if not _pending or not is_instance_valid(game):return
	_pending=false
	saved=game.save()==OK

func award(amount:int=VICTORY_XP,deferred:=false)->void:
	if amount<=0 or amount%5!=0:return
	var old:=xp
	last_gain=mini(MAX_XP-xp,amount)
	xp+=last_gain
	moons.earn(last_gain,int(Time.get_unix_time_from_system()))
	last_chest=-1
	for id in ORDER:
		if old<target(id) and unlocked(id):last_chest=id
	if deferred:
		_sync()
		if not _pending:
			_pending=true
			_flush.call_deferred()
	else:_commit()
	notice="+%d seasonal XP    ·    %d total"%[last_gain,xp] if old<MAX_XP else "Seasonal XP at maximum"
	if last_chest>=0:notice+="    ·    New chest!  Open with %s at college"%game.key_label(KEY_J)
	if game.free_flight:notice+="    ·    Session only"
	elif not saved:notice+="    ·    Save failed"

# Story discoveries and their XP share one save. A repeat visit, reopening
# the same page or swapping an item back cannot claim another reward.
func discover(key:String,amount:int)->String:
	if game.profile.discoveries.has(key):return ""
	game.profile.discoveries[key]=true
	award(amount)
	return "    ·    +%d seasonal XP"%last_gain+("    ·    Save failed" if not saved else "")

static func dress(figure:Node3D,mask:int)->void:
	preload("res://code/season_regalia.gd").dress(figure,mask)
	preload("res://code/season_jewels.gd").dress(figure,mask)

func open_chest(id:int)->bool:
	if not game.town or not unlocked(id) or owned(id):return false
	opened|=1<<id
	if not _commit():
		opened&=~(1<<id)
		_sync()
		return false
	game.sound("chime",true,1.04+TIERS[id]*.09)
	return true

func toggle(id:int)->bool:
	if not game.town or not owned(id):return false
	equipped^=1<<id
	if not _commit():
		equipped^=1<<id
		_sync()
		return false
	game.rebuild_player()
	if is_instance_valid(game.hud.fight_hud):game.hud.fight_hud.refresh_tooltips()
	return true

