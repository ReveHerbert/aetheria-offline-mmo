extends RefCounted

# Stable IDs never move. New companions use the same pace and input rules
# as their corresponding gait, regardless of livery or unlock order.
const NAMES := ["Ivory Drake","Veil Manta","Obsidian Seadrake","The Starwhale","Hart of the Undertow",
	"Wispveil Panther",
	"Eclipse Panther",
	"Opal Snow Leopard",
	"Ghostlight Tiger",
	"Aurora Polar Bear",
	"Shrine Grizzly",
	"Coral Sun Bear",
	"Vesperhart",
	"The Hollow Choir",
	"Frostglass Regent",
	"Whiteout",
	"Amaranth Vault",
	"Ashfall",
	"The Sun’s Thousand Eyes",
	"The Wandering Reef",
	"Cinder Atoll",
	"Jade Meridian",
	"Neris, Keeper of Bells",
	"The River Empress",
	"Thundersound",
	"Saint of the Spiral",
	"Geode Ram",
	"Prism Stag",
	"Sunvault Scarab",
	"Crown of the Abyss"
]
const KEYS := ["","","","starwhale","undertow_hart",
	"wispveil",
	"eclipse_cat",
	"opal_leopard",
	"ghostlight_tiger",
	"aurora_bear",
	"shrine_grizzly",
	"coral_bear",
	"vesperhart",
	"hollow_choir",
	"frostglass",
	"whiteout",
	"amaranth_vault",
	"ashfall",
	"sun_eyes",
	"wandering_reef",
	"cinder_atoll",
	"jade_meridian",
	"neris",
	"river_empress",
	"thundersound",
	"spiral_saint",
	"geode_ram",
	"prism_stag",
	"sunvault",
	"abyss_crown"
]
# Milestones are cumulative. A bond earned in the earlier preview still
# grants access, independent of the current season's total.
const UNLOCK_XP := [
	0,150,225,450,1350,
	300,825,600,1650,750,900,375,
	1800,2475,1200,975,2175,1500,2850,
	675,1275,2025,1425,2325,1575,2700,525,1950,1050,3150
]
const RIG := [0,1,2,1,0,
	0,
	0,
	0,
	0,
	0,
	0,
	0,
	0,
	0,
	0,
	0,
	0,
	0,
	0,
	0,
	0,
	0,
	0,
	0,
	0,
	0,
	0,
	0,
	0,
	0
]
const PORTRAIT := [
	"The tide remembers the shape of its wings. When the sea falls still, so does its heart.",
	"A slow turn and a long glide. Each downstroke draws a ripple through the mist.",
	"A four-footed drake with a basalt hide. Give it room on the turn.",
	"Listen when the sky goes dark. Each star in its throat sings a different note.",
	"At the turn of the tide it lifts its head, and the drowned forest rises with it.",
	"Follow her pawprints in the air. The last one is always a heartbeat ahead of her.",
	"A ring of sun survived the eclipse, caught on the shoulders of a black cat.",
	"On the first clear night of winter, the spots on his coat rearrange into a map.",
	"When the tiger steps into moonlight, his stripes peel away and travel beside him.",
	"A cub once bit a ribbon from the northern lights. The whole sky followed him home.",
	"Every spring the bells wake him, one small golden note at a time.",
	"He naps on the reef at low tide. Little gardens take root in his fur.",
	"A spectral dragon carries the last green light from a forest lost beneath the sea.",
	"Listen between his ribs. A hundred ghost dragons are learning to sing again.",
	"Sunlight takes seven years to travel through the ice in her crown.",
	"The wings vanish first. Then the snow lifts, and you are above the storm.",
	"Split by lightning, the black mountain unfolded two wings full of amethyst.",
	"Each morning she leaves a warm egg of ash in a cold fireplace somewhere in Lysmer.",
	"When he fans his tail, every eye reflects a different summer.",
	"The people of the little city have never seen land. They think you are a visiting star.",
	"A sleeping volcano breathes through her shell. The sand on its shore is still warm.",
	"The great turtle follows a star that vanished before the first sailor was born.",
	"His white markings are the shadows of bells that ring far below the harbor.",
	"One golden scale bought the moon its passage across the river.",
	"When the storm reaches shore, this shark is already swimming between the clouds.",
	"At the center of the shell is a door. Every tide turns the lock a little farther.",
	"The crystal in his horns hums when you turn toward the mountain of his birth.",
	"A little constellation turns between his antlers. One of its stars blinks back.",
	"Once a year, the beetle folds a whole afternoon beneath its wings.",
	"Her lanterns answer the lights of ships that have long since sailed beyond the horizon."
]

static func sanitize(value: Variant) -> Dictionary:
	var owned:={}
	if value is Dictionary:
		for id in range(3,NAMES.size()):
			var key:String=KEYS[id]
			if value.get(key) is bool and value[key]:owned[key]=true
	return owned
