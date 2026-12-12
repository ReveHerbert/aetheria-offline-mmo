extends RefCounted

# One durability pool per combatant. The former unarmoured health budget
# is the rating for its tier. A hit is converted exactly once on receipt.
const ARMOUR:=10.
const DAMAGE:=10.
const BOSS_DURABILITY:=10.
const BOSS_SPELL_POWER:=3.
const SPELL_POWER:=1.65
const HEALING_POWER:=1.4
const RESTORE:=ARMOUR
const WIZARD:=320.*ARMOUR
const DUELIST:=430.*ARMOUR
const RESIDENT:=100.*ARMOUR

static func personal_damage(raw:float,gear:float,boss:bool=false)->float:
	return raw*DAMAGE*(gear*SPELL_POWER)*(BOSS_SPELL_POWER if boss else 1.)

static func equip(unit:Dictionary,rating:float)->void:
	unit.armour=rating*ARMOUR
	unit.max_hp=unit.armour
	unit.hp=unit.armour

