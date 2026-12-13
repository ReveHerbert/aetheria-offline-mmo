extends RefCounted

const Powers=preload("res://code/legendary_powers.gd")

# Rows use the stable save slot, never the order of the seasonal chests.
const NAMES:=[
	["Whispering Shell","Stormcoil","Kraken's Eye","Ring of Lost Hours","Daybreak Signet","Blood in the Foam","The Last Anchorage","Pole Star"],
	["Steps of the Drowned","Lightning Striders","Keelbreakers","Second Footfall","Harbour Lights","Eelskin Runners","Leviathan's Tread","Path of the Gull"],
	["Ghosthand","Forked Current","Depth Charge","Borrowed Seconds","Keeper's Mercy","Grasp of the Abyss","Pearlguard","Starharpoon"],
	["Song in a Bottle","Chain of Thunder","The Undertaker","Diver's Watch","Beacon of Dawn","Viper's Locket","Oath of Salt","Northbound"],
	["Twin Sails","Storm Pennants","Cliffs of Rime","Untorn Hour","Sunlit Shoals","Wyrm's Embrace","Breakwater","Aurora's Wake"],
	["Choir of Wrecks","Lord of Squalls","The Dread Sovereign","Crown of Yesterday","Saint of the Shoal","Sea Witch's Vow","Bastion of Kings","The Eighth Star"],
	["Echoes in Silk","Stormthread","Trawl of Iron","The Long Watch","Pilgrim's Gold","Kelpskin","Undertow Weave","Cartographer's Knot"],
	["Hull of the Lost","Thundercage","Iron Leviathan","Tide Reversal","Dawnplate","Fang of the Deep","Admiral's Last Stand","Lodestar Cuirass"],
	["Echo of the Cutlass","Fulminant","The Third Tooth","Sundial","Rising Sun","Blackwake","Aegis Edge","Orion's Wake"]
]
const SIGNS:=[
	"root a foe","chill and freeze","arc lightning","mark for shatter","siphon health","spread embers",
	"mend the weakest","grow a healing sprout","heal more below half","weave two heals","sow a healing bud","send two healing waves"
]
const EXTRAS:=[
	["Repeat it after 0.6s.","Strike two foes with lightning.","Double it below half target HP.","Cut {2} cooldown by 0.7s.","Mend the weakest ally.","Steal 60 health.","Block 90 damage for 4s.","Gain 4 charge."],
	["Repeat from your landing.","Strike foes near takeoff.","Stun nearby guards for 1s.","Cut {3} cooldown by 1.2s.","Heal yourself for 140.","Leech from two enemies.","Gain a 160 shield for 4s.","Restore 12 mana."],
	["Repeat twice at half strength.","Split lightning three ways.","Blast a 3m circle.","Recover 25% of its cooldown.","Heal two injured allies.","Drain the strongest foe.","Block 200 damage for 5s.","Gain 8 charge."],
	["Repeat after 0.9s.","Shock a second target.","Bind guards around the target.","Cut {4} cooldown by 1.5s.","Mend the Warden.","Drain life into the weakest ally.","Give the Warden 180 shielding.","Refund 10 mana."],
	["Repeat after 1s and 2s.","Electrify foes within 5m.","Halt the closest guard for 2s.","Refresh Mist Step.","Mend four injured allies.","Siphon from nearby foes.","Reduce group damage 15% for 3s.","Gain 9 charge and 8 mana."],
	["Repeat three times.","Lightning strikes every foe.","Stun all guards for 2s.","Reset spells 2, 3 and 4.","Heal up to 20 wounded allies.","Drain every foe into your party.","Reduce group damage 25% for 4s.","Retain 20 charge."],
	["Repeat after 0.4s.","Zap the nearest foe.","Stagger one guard for 1s.","Cut Mist Step cooldown by 1s.","Mend you and the Warden.","Draw 100 health from a foe.","Block 120 damage for 3s.","Gain 5 charge and 5 mana."],
	["Repeat after 1.2s.","Shock all nearby foes.","Stun the strongest guard.","Cut {2} and {3} by 1s.","Heal yourself more below half.","Leech from three foes.","Block 270 damage for 6s.","Recover 20 mana and 6 charge."],
	["Repeat at half strength.","Chain to three foes.","Strike harder below 35% foe HP.","Cut {3} and {4} by 0.6s.","Mend two nearby wounds.","Steal 120 health.","Shield the weakest ally for 170.","Gain 7 charge."]
]

static func text(g,id:int,index:int)->String:
	var school:int=g.profile.school
	var book:Array=g.schools.book(school)
	if index<0:
		match id:
			2:return "%s returns 6 mana."%book[2].title
			3:return "%s cuts Mist Step cooldown by 0.6s."%book[1].title
			7:return "%s gives you 100 shielding for 4s."%book[3].title
		return ""
	var hero:int=school if school!=6 else 6+g.profile.healing_path
	var starts:=["Every 4th "+book[0].title,"Mist Step",book[2].title,book[1].title,book[3].title,book[4].title,
		"Cast after moving 4m","Cast after a hit (6s CD)",book[0].title+" after spells 2–5"]
	var extra:String=EXTRAS[id][index]
	if school==6 and id in [0,6,7,8]:
		# The ring and sword trigger only on spell one. Boots, gloves and
		# other spell slots never convert their secondary attack this way.
		var patients:=Powers.extra_patients(id,index)
		if patients>0:
			var mend:="Mend up to two allies." if patients==2 else "Mend one ally."
			if id in [6,7]:
				extra="Basic heals mend %s. Other casts %s"%["two" if patients==2 else "one",extra.left(1).to_lower()+extra.substr(1)]
			else:extra=mend
		elif id==0 and index==2:extra="Double it below half ally HP."
	for pos in [2,3,4]:extra=extra.replace("{%d}"%pos,book[pos-1].title)
	return "%s   ·   %s. %s"%[starts[id],SIGNS[hero],extra]

