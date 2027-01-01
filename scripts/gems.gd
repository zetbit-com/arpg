extends Node
## The bag, the socketed skill gems, and the rules for cutting and socketing.
## Works like Path of Exile 2: raw gems drop, you choose what to cut them into,
## then you socket them. Everything here is saved between games.
##
## An item is a Dictionary: kind, id, level, count. An empty bag slot is {}.
## Kinds: raw_skill, raw_support, skill (with "sockets"), support, orb (legendary, see `orbs` in game.cfg), and gear (see gear.gd).
## For supports and raw supports, level is the tier: 7 is the worst, 1 the best.
## A socketed skill is {id, level, supports: ["", ""], tiers: [0, 0]}, one entry for each socket. An empty slot is {}.

signal changed
signal message(text: String)
signal open_window(page: String)     # something in the world wants a window, like the map device

const Relics := preload("res://scripts/relics.gd")
const SAVE_FILE := "gems.cfg"
const GEAR_SLOTS := 40      # the first slots of the bag are for gear
const GEM_SLOTS := 200      # the rest is for gems and special things. So many that it is never full
const BAG_SIZE := GEAR_SLOTS + GEM_SLOTS
const SKILL_SLOTS := 5
const LEGENDARY := Color(1.0, 0.52, 0.08)
const MAX_LEVEL := 20

const SkillList := preload("res://scripts/skill_list.gd")
const SKILLS := SkillList.SKILLS
const SUPPORTS := {
	"heavy": {"name": "Heavy Swing", "color": Color(0.8, 0.35, 0.2)},
	"haste": {"name": "Rapid Attacks", "color": Color(0.35, 0.6, 1.0)},
	"blast": {"name": "Magnified Area", "color": Color(1.0, 0.75, 0.2)},
	"focus": {"name": "Concentrated Area", "color": Color(1.0, 0.55, 0.25)},
	"echo": {"name": "Spell Echo", "color": Color(0.95, 0.55, 0.8)},
	"cascade": {"name": "Spell Cascade", "color": Color(0.85, 0.7, 0.45)},
	"multi": {"name": "Multishot", "color": Color(0.35, 0.8, 0.35)},
	"pierce": {"name": "Pierce", "color": Color(0.3, 0.85, 0.75)},
	"chain": {"name": "Chain", "color": Color(0.7, 0.8, 0.25)},
	"lasting": {"name": "Prolonged Duration", "color": Color(0.55, 0.75, 0.95)},
	"ready": {"name": "Cooldown Recovery", "color": Color(0.95, 0.85, 0.4)},
	"infuse_fire": {"name": "Fire Attunement", "color": Color(1.0, 0.50, 0.25)},
	"payload": {"name": "Payload", "color": Color(0.85, 0.50, 0.30)},
	"fuse": {"name": "Short Fuse", "color": Color(1.0, 0.75, 0.40)},
	"potent": {"name": "Potent Exposure", "color": Color(0.80, 0.60, 0.90)},
	"barrel": {"name": "Double Barrel", "color": Color(0.70, 0.72, 0.78)},
	"icicle": {"name": "Icicle", "color": Color(0.65, 0.88, 1.0)},
	"penetrate": {"name": "Elemental Penetration", "color": Color(0.85, 0.45, 0.75)},
	"brutality": {"name": "Brutality", "color": Color(0.90, 0.30, 0.25)},
	"heft": {"name": "Heft", "color": Color(0.75, 0.50, 0.40)},
	"impale": {"name": "Impale", "color": Color(0.80, 0.35, 0.40)},
	"pulverize": {"name": "Pulverize", "color": Color(0.85, 0.60, 0.45)},
	"bleed": {"name": "Bleed", "color": Color(0.85, 0.15, 0.20)},
	"deepcuts": {"name": "Deep Cuts", "color": Color(0.65, 0.12, 0.18)},
	"knockback": {"name": "Knockback", "color": Color(0.70, 0.75, 0.85)},
	"swift": {"name": "Swift Affliction", "color": Color(0.60, 0.80, 0.40)},
	"momentum": {"name": "Momentum", "color": Color(0.55, 0.80, 0.90)},
	"lifeleech": {"name": "Life Leech", "color": Color(0.90, 0.35, 0.45)},
	"vitality": {"name": "Vitality", "color": Color(0.45, 0.85, 0.50)},
	"premeditation": {"name": "Premeditation", "color": Color(0.95, 0.70, 0.35)},
	"accelerate": {"name": "Projectile Acceleration", "color": Color(0.40, 0.85, 0.75)},
	"arcane": {"name": "Rapid Casting", "color": Color(0.40, 0.60, 1.0)},
	"mastery": {"name": "Lightning Mastery", "color": Color(0.72, 0.68, 1.0)},
	"fortress": {"name": "Fortress", "color": Color(0.95, 0.50, 0.30)},
	"projection": {"name": "Astral Projection", "color": Color(0.70, 0.75, 1.0)},
	"unleash": {"name": "Unleash", "color": Color(0.85, 0.60, 1.0)},
	"considered": {"name": "Considered Casting", "color": Color(0.55, 0.50, 0.95)},
	"controlled": {"name": "Controlled Destruction", "color": Color(0.50, 0.45, 0.85)},
	"hinder": {"name": "Hinder", "color": Color(0.55, 0.70, 0.55)},
	"chaosfreeze": {"name": "Chaotic Freeze", "color": Color(0.60, 0.65, 0.95)},
	"pin": {"name": "Pin", "color": Color(0.80, 0.65, 0.40)},
	"feeding": {"name": "Feeding Frenzy", "color": Color(0.95, 0.45, 0.35)},
	"minionmastery": {"name": "Minion Mastery", "color": Color(0.65, 0.90, 0.60)},
	"meatshield": {"name": "Meat Shield", "color": Color(0.80, 0.55, 0.45)},
	"elemarmy": {"name": "Elemental Army", "color": Color(0.75, 0.80, 0.50)},
	"lastgasp": {"name": "Last Gasp", "color": Color(0.75, 0.70, 0.90)},
	"instability": {"name": "Minion Instability", "color": Color(1.0, 0.60, 0.25)},
	"overpower": {"name": "Stun", "color": Color(1.0, 0.82, 0.35)},
	"fontrage": {"name": "Font of Rage", "color": Color(0.95, 0.35, 0.25)},
	"overabundance": {"name": "Overabundance", "color": Color(0.70, 0.85, 0.45)},
	"ruthless": {"name": "Ruthless", "color": Color(0.90, 0.40, 0.30)},
	"icebite": {"name": "Ice Bite", "color": Color(0.50, 0.85, 1.0)},
	"crescentslash": {"name": "Crescent Slash", "color": Color(0.80, 0.85, 0.95)},
	"perpetual": {"name": "Perpetual Charge", "color": Color(0.45, 0.75, 1.0)},
	"windwave": {"name": "Wind Wave", "color": Color(0.65, 0.95, 0.80)},
	"eternalflame": {"name": "Eternal Flame", "color": Color(1.0, 0.60, 0.20)},
	"searing": {"name": "Searing Flame", "color": Color(1.0, 0.35, 0.10)},
	"impactwave": {"name": "Impact Shockwave", "color": Color(0.95, 0.75, 0.50)},
	"brink": {"name": "Brink", "color": Color(0.90, 0.80, 0.55)},
	"aftershock": {"name": "Aftershock", "color": Color(0.75, 0.55, 0.35)},
	"jagged": {"name": "Jagged Ground", "color": Color(0.65, 0.58, 0.50)},
	"fistofwar": {"name": "Fist of War", "color": Color(1.0, 0.65, 0.30)},
	"ragingcry": {"name": "Raging Cry", "color": Color(1.0, 0.30, 0.20)},
	"corruptcry": {"name": "Corrupting Cry", "color": Color(0.75, 0.15, 0.25)},
	"volt": {"name": "Volt", "color": Color(0.75, 0.75, 1.0)},
	"longshot": {"name": "Longshot", "color": Color(0.65, 0.80, 0.55)},
	"fork": {"name": "Fork", "color": Color(0.45, 0.85, 0.45)},
	"blind": {"name": "Blinding Potency", "color": Color(0.85, 0.85, 0.70)},
	"rage": {"name": "Rage", "color": Color(1.0, 0.25, 0.15)},
	"maim": {"name": "Maim", "color": Color(0.65, 0.50, 0.40)},
	"bounce": {"name": "Ricochet", "color": Color(0.50, 0.80, 0.65)},
	"salvo": {"name": "Salvo", "color": Color(0.85, 0.75, 0.35)},
	"elemfocus": {"name": "Elemental Focus", "color": Color(0.80, 0.50, 0.90)},
	"conduction": {"name": "Shock", "color": Color(0.68, 0.65, 1.0)},
	"overcharge": {"name": "Overamplification", "color": Color(0.60, 0.45, 1.0)},
	"expose_fire": {"name": "Fire Exposure", "color": Color(1.0, 0.45, 0.30)},
	"chaosmastery": {"name": "Chaos Mastery", "color": Color(0.70, 0.40, 0.90)},
	"acrimony": {"name": "Acrimony", "color": Color(0.55, 0.75, 0.35)},
	"muster": {"name": "Muster", "color": Color(0.80, 0.80, 0.60)},
	"hulking": {"name": "Hulking Minions", "color": Color(0.75, 0.55, 0.40)},
	"crazed": {"name": "Crazed Minions", "color": Color(1.0, 0.40, 0.35)},
	"loyalty": {"name": "Loyalty", "color": Color(0.50, 0.70, 0.95)},
	"splash": {"name": "Minion Splash", "color": Color(0.85, 0.85, 0.55)},
	"infernal": {"name": "Infernal Legion", "color": Color(1.0, 0.50, 0.15)},
	"ritualcurse": {"name": "Ritualistic Curse", "color": Color(0.75, 0.55, 0.95)},
	"heightened": {"name": "Heightened Curse", "color": Color(0.95, 0.45, 0.80)},
	"hexbloom": {"name": "Hex Bloom", "color": Color(0.85, 0.65, 0.95)},
	"doom": {"name": "Impending Doom", "color": Color(0.60, 0.25, 0.65)},
	"cursedground": {"name": "Cursed Ground", "color": Color(0.50, 0.35, 0.60)},
	"keeps": {"name": "Corpse Conservation", "color": Color(0.80, 0.90, 0.70)},
	"profanity": {"name": "Profanity", "color": Color(0.75, 0.30, 0.55)},
	"bigoffer": {"name": "Sacrificial Offering", "color": Color(0.90, 0.25, 0.25)},
	"withertouch": {"name": "Withering Touch", "color": Color(0.60, 0.40, 0.75)},
	"extraction": {"name": "Extraction", "color": Color(0.90, 0.35, 0.60)},
	"clarity": {"name": "Clarity", "color": Color(0.35, 0.60, 1.0)},
	"culling": {"name": "Culling Strike", "color": Color(0.85, 0.25, 0.25)},
	"execute": {"name": "Execute", "color": Color(0.95, 0.35, 0.25)},
	"confluence": {"name": "Elemental Confluence", "color": Color(0.75, 0.75, 0.55)},
	"stoicism": {"name": "Stoicism", "color": Color(0.60, 0.62, 0.70)},
	"livinglight": {"name": "Living Lightning", "color": Color(0.80, 0.78, 1.0)},
	"shockcond": {"name": "Shock Conduction", "color": Color(0.55, 0.55, 0.95)},
	"demolisher": {"name": "Armour Demolisher", "color": Color(0.72, 0.74, 0.82)},
	"armourboom": {"name": "Armour Explosion", "color": Color(1.0, 0.55, 0.30)},
	"longfuse": {"name": "Long Fuse", "color": Color(0.90, 0.50, 0.25)},
	"splintertotem": {"name": "Splinter Totem", "color": Color(0.70, 0.60, 0.45)},
	"escalating": {"name": "Escalating Totems", "color": Color(0.85, 0.70, 0.35)},
	"hardytotem": {"name": "Hardy Totems", "color": Color(0.55, 0.50, 0.45)},
	"innervate": {"name": "Innervate", "color": Color(0.65, 0.70, 1.0)},
	"ballistics": {"name": "Ballistics", "color": Color(0.75, 0.80, 0.90)},
	"heavyproj": {"name": "Heavy Projectiles", "color": Color(0.60, 0.58, 0.55)},
	"direstrike": {"name": "Direstrike", "color": Color(0.90, 0.20, 0.30)},
	"precision": {"name": "Precision", "color": Color(0.95, 0.90, 0.60)},
	"herbalism": {"name": "Herbalism", "color": Color(0.45, 0.80, 0.45)},
	"refraction": {"name": "Refraction", "color": Color(0.60, 0.85, 0.95)},
	"mobility": {"name": "Mobility", "color": Color(0.50, 0.85, 0.60)},
	"pursuit": {"name": "Pursuit", "color": Color(0.85, 0.60, 0.40)},
	"retreat": {"name": "Retreat", "color": Color(0.55, 0.75, 0.90)},
	"rageforged": {"name": "Rageforged", "color": Color(1.0, 0.30, 0.15)},
	"chargedshots": {"name": "Charged Shots", "color": Color(0.80, 0.80, 1.0)},
	"ancestral": {"name": "Ancestral Call", "color": Color(1.0, 0.80, 0.35)},
	"spectral": {"name": "Spectral Volley", "color": Color(0.65, 0.95, 1.0)},
	"eternalmark": {"name": "Eternal Mark", "color": Color(0.95, 0.75, 0.50)},
	"siphoning": {"name": "Mark of Siphoning", "color": Color(0.35, 0.55, 1.0)},
	"chargedmark": {"name": "Charged Mark", "color": Color(0.65, 0.60, 1.0)},
	"bounty": {"name": "Bounty", "color": Color(0.95, 0.80, 0.45)},
	"profusion": {"name": "Charge Profusion", "color": Color(0.60, 0.80, 1.0)},
	"deadlypoison": {"name": "Deadly Poison", "color": Color(0.45, 0.80, 0.20)},
	"burstnova": {"name": "Burst Nova", "color": Color(0.95, 0.70, 0.90)},
	"secondwind": {"name": "Second Wind", "color": Color(0.80, 0.90, 1.0)},
	"frozenspite": {"name": "Frozen Spite", "color": Color(0.70, 0.92, 1.0)},
	"cannibalism": {"name": "Cannibalism", "color": Color(0.75, 0.25, 0.25)},
	"coldmastery": {"name": "Cold Mastery", "color": Color(0.50, 0.80, 1.0)},
	"firemastery": {"name": "Fire Mastery", "color": Color(1.0, 0.45, 0.20)},
	"igniter": {"name": "Ignite", "color": Color(1.0, 0.60, 0.15)},
	"wildfire": {"name": "Wildfire", "color": Color(1.0, 0.35, 0.05)},
	"ancestralfire": {"name": "Ancestral Inferno", "color": Color(1.0, 0.70, 0.25)},
	"abundant": {"name": "Abundant Remnants", "color": Color(0.75, 0.90, 1.0)},
	"remnantpower": {"name": "Remnant Potency", "color": Color(0.90, 0.75, 1.0)},
	"wildshards": {"name": "Wildshards", "color": Color(0.70, 0.85, 0.95)},
	"shiftingcast": {"name": "Shifting Rapid Casting", "color": Color(0.45, 0.70, 1.0)},
	"deliberation": {"name": "Deliberation", "color": Color(0.55, 0.50, 0.70)},
	"zenith": {"name": "Zenith", "color": Color(0.60, 0.80, 1.0)},
	"risingtempest": {"name": "Rising Tempest", "color": Color(0.85, 0.70, 0.90)},
	"expand": {"name": "Expand", "color": Color(0.95, 0.80, 0.55)},
	"hourglass": {"name": "Hourglass", "color": Color(0.90, 0.80, 0.45)},
	"mysticism": {"name": "Mysticism", "color": Color(0.55, 0.70, 0.95)},
	"expose_cold": {"name": "Cold Exposure", "color": Color(0.50, 0.75, 0.95)},
	"brambleslam": {"name": "Brambleslam", "color": Color(0.45, 0.60, 0.25)},
	"enragedcry": {"name": "Enraged Warcry", "color": Color(1.0, 0.25, 0.20)},
	"enduring": {"name": "Enduring Impact", "color": Color(0.85, 0.70, 0.45)},
	"upheaval": {"name": "Upheaval", "color": Color(0.75, 0.50, 0.30)},
	"eruption": {"name": "Volcanic Eruption", "color": Color(1.0, 0.45, 0.15)},
	"culmination": {"name": "Culmination", "color": Color(0.90, 0.75, 0.90)},
	"cadence": {"name": "Cadence", "color": Color(0.60, 0.80, 0.95)},
	"clash": {"name": "Clash", "color": Color(0.90, 0.50, 0.40)},
	"bloodlust": {"name": "Bloodlust", "color": Color(0.85, 0.10, 0.15)},
	"fierydeath": {"name": "Fiery Death", "color": Color(1.0, 0.35, 0.15)},
	"physmastery": {"name": "Physical Mastery", "color": Color(0.80, 0.78, 0.75)},
	"battershout": {"name": "Battershout", "color": Color(0.80, 0.70, 0.60)},
	"openwound": {"name": "Open Wound", "color": Color(0.80, 0.15, 0.20)},
	"dismember": {"name": "Dismember", "color": Color(0.70, 0.10, 0.10)},
	"vampirism": {"name": "Vampirism", "color": Color(0.75, 0.05, 0.20)},
	"giantblade": {"name": "Impaling Blade", "color": Color(0.85, 0.88, 1.0)},
	"excision": {"name": "Excision", "color": Color(0.90, 0.45, 0.45)},
	"galvanising": {"name": "Galvanising Blades", "color": Color(0.70, 0.72, 1.0)},
	"multitrap": {"name": "Multitrap", "color": Color(0.75, 0.65, 0.45)},
	"rearm": {"name": "Rearm", "color": Color(0.60, 0.75, 0.55)},
	"skitter": {"name": "Skitterbots", "color": Color(0.55, 0.65, 0.80)},
	"chainreaction": {"name": "Chain Reaction", "color": Color(1.0, 0.65, 0.35)},
	"chaosattune": {"name": "Chaos Attunement", "color": Color(0.62, 0.35, 0.78)},
	"blazingcrit": {"name": "Blazing Critical", "color": Color(1.0, 0.55, 0.20)},
	"leverage": {"name": "Leverage", "color": Color(0.90, 0.80, 0.50)},
	"electrocute": {"name": "Electrocute", "color": Color(0.80, 0.78, 1.0)},
	"frostnexus": {"name": "Frost Nexus", "color": Color(0.60, 0.90, 1.0)},
	"crater": {"name": "Crater", "color": Color(0.95, 0.50, 0.25)},
	"holydescent": {"name": "Holy Descent", "color": Color(1.0, 0.92, 0.60)},
	"retaliate": {"name": "Retaliate", "color": Color(0.85, 0.45, 0.30)},
	"fanflames": {"name": "Fan the Flames", "color": Color(1.0, 0.60, 0.30)},
	"accelgrowth": {"name": "Accelerated Growth", "color": Color(0.85, 0.50, 0.75)},
	"crescendo": {"name": "Crescendo", "color": Color(0.90, 0.85, 1.0)},
	"behead": {"name": "Behead", "color": Color(0.75, 0.20, 0.20)},
	"ferocity": {"name": "Ferocity", "color": Color(0.95, 0.65, 0.25)},
	"horde": {"name": "One More", "color": Color(0.6, 0.85, 0.55)},
	"armament": {"name": "Elemental Armament", "color": Color(0.95, 0.55, 0.45)},
	"infuse_shock": {"name": "Lightning Attunement", "color": Color(0.70, 0.65, 1.0)},
	"infuse_cold": {"name": "Cold Attunement", "color": Color(0.45, 0.80, 1.0)},
	"expose_shock": {"name": "Lightning Exposure", "color": Color(0.60, 0.50, 0.95)},
	"comorbid": {"name": "Escalating Poison", "color": Color(0.55, 0.85, 0.25)},
	"plague": {"name": "Bursting Plague", "color": Color(0.70, 0.80, 0.20)},
	"corrosion": {"name": "Corrosion", "color": Color(0.80, 0.70, 0.25)},
	"glaciation": {"name": "Freeze", "color": Color(0.55, 0.90, 0.95)},
	"bitefrost": {"name": "Biting Frost", "color": Color(0.35, 0.65, 0.95)},
	"window": {"name": "Window of Opportunity", "color": Color(1.0, 0.82, 0.35)},
	"supercrit": {"name": "Supercritical", "color": Color(1.0, 0.45, 0.35)},
	"close": {"name": "Close Combat", "color": Color(0.90, 0.60, 0.35)},
	"ambush": {"name": "Find Weakness", "color": Color(0.75, 0.35, 0.55)},
}
const MELEE := ["sword", "dagger", "mace", "spear", "quarterstaff"]
const OLD_NAMES := {"leap": "chain"}

var bag: Array = []
var skill_slots: Array = []
var shards := 0   # the crafting currency
var title_shown := false
var gem_dropped := false   # in this map
var _elements := {}        # element -> when it was last used, for the key Elemental Dance
var chosen := 0   # supports from the bag go into the spell in this slot


func _ready() -> void:
	load_character()


func load_character() -> void:
	shards = 0
	chosen = 0
	bag.resize(BAG_SIZE)
	bag.fill({})
	skill_slots.resize(SKILL_SLOTS)
	skill_slots.fill({})
	var file := ConfigFile.new()
	if Save.fetch(file, Save.path(SAVE_FILE)) == OK:
		# Shards from before one shard was one roll are worth less now.
		shards = file.get_value("gems", "craft_shards", ceili(file.get_value("gems", "shards", 0) / 6.0))
		var old_bag: Array = file.get_value("gems", "bag", [])
		var old_slots: Array = file.get_value("gems", "skill_slots", [])
		var moved: Array = []
		for i in mini(old_bag.size(), BAG_SIZE):
			var item: Dictionary = old_bag[i]
			if item.is_empty():
				continue
			if item.kind == "gear":
				Gear.update_old(item)
			if belongs(item, i):
				bag[i] = item
			else:
				moved.append(item)   # from before gems had their own place
		for item: Dictionary in moved:
			var spot := _free_slot(item.kind)
			if spot < 0:
				spot = bag.find({})
			if spot < 0:   # no free place at all
				spot = bag.size()
				bag.append({})
			bag[spot] = item
		for i in mini(old_slots.size(), SKILL_SLOTS):
			skill_slots[i] = old_slots[i]
		_replace_old()
		if not file.get_value("gems", "has_tiers", false):
			_add_tiers()
		if not file.get_value("gems", "has_sockets", false):   # gems from before there were orbs keep their 3 sockets
			for item: Dictionary in bag:
				if item.get("kind", "") == "skill":
					item.sockets = 3
	for item: Dictionary in bag + Gear.worn.values():
		Gear.learn(item)
	_choose_any()
	changed.emit()


## The same for the gems in the stash.
func replace_old_gem(item: Dictionary) -> void:
	if item.get("kind", "") == "skill":
		item.id = SkillList.OLD_SKILLS.get(item.id, item.id)
	elif item.get("kind", "") == "support":
		item.id = SkillList.OLD_SUPPORTS.get(item.id, item.id)


## Skills and supports that are gone become one of the new ones, with the same level and tier.
func _replace_old() -> void:
	for item: Dictionary in bag:
		replace_old_gem(item)
	for skill: Dictionary in skill_slots:
		if skill.is_empty():
			continue
		skill.id = SkillList.OLD_SKILLS.get(skill.id, skill.id)
		var fits: Array = SKILLS[skill.id].supports
		for i: int in skill.supports.size():
			if skill.supports[i] != "" and not fits.has(skill.supports[i]):
				var free := fits.filter(func(id: String) -> bool: return not skill.supports.has(id))
				skill.supports[i] = "" if free.is_empty() else free[0]


## Supports from before there were tiers get the tier that fits the level of the hero.
func _add_tiers() -> void:
	var tier: int = Gear.best_tier(Progress.level)
	for item: Dictionary in bag:
		if item.get("kind", "") in ["support", "raw_support"]:
			item.level = tier
			item.id = OLD_NAMES.get(item.id, item.id)
	for skill: Dictionary in skill_slots:
		if skill.is_empty():
			continue
		skill.tiers = [0, 0, 0]
		for i in 3:
			skill.supports[i] = OLD_NAMES.get(skill.supports[i], skill.supports[i])
			if skill.supports[i] != "":
				skill.tiers[i] = tier


func _save() -> void:
	var file := ConfigFile.new()
	file.set_value("gems", "has_tiers", true)
	file.set_value("gems", "has_sockets", true)
	file.set_value("gems", "bag", bag)
	file.set_value("gems", "craft_shards", shards)
	file.set_value("gems", "skill_slots", skill_slots)
	Save.store(file, Save.path(SAVE_FILE))
	changed.emit()


# --- Names and descriptions ---

## With the number of a stack: "Support Gem (T5)  x3".
func stack_name(item: Dictionary) -> String:
	var count: int = item.get("count", 1) if item.kind != "shards" else 1
	return item_name(item) + ("  x%d" % count if count > 1 else "")


func item_name(item: Dictionary) -> String:
	match item.kind:
		"gear": return item.name
		"shards": return "%d Shards" % item.count if item.count > 1 else "1 Shard"
		"raw_skill": return "Skill Gem (level %d)" % item.level
		"raw_support": return "Support Gem (T%d)" % item.level
		"skill": return "%s (level %d)" % [SKILLS[item.id].name, item.level] + (", %d sockets" % sockets_of(item) if sockets_of(item) > Tuning.start_sockets else "")
		"orb": return Tuning.orbs[item.id].name
		"tool", "jewel": return Relics.name_of(item)
	return support_name(item.id, item.level)


func item_text(item: Dictionary) -> String:
	match item.kind:
		"raw_skill": return "Right click to cut it into a spell, or to raise the level of a spell you have."
		"raw_support": return "Right click to cut it into a tier %d support of your choice. T1 is the best." % item.level
		"skill": return "%d sockets for supports. Right click to socket it." % sockets_of(item)
		"orb": return "Legendary. Gives one of your skill gems %d sockets for supports. Right click to use it." % Tuning.orbs[item.id].sockets
		"tool", "jewel": return Relics.text_of(item)
	return support_text(item.id, item.level) + " Right click to socket it."


func item_color(item: Dictionary) -> Color:
	match item.kind:
		"gear": return Gear.RARITY_COLORS[item.rarity]
		"shards": return Color(1.0, 0.45, 0.25)
		"raw_skill": return Color(0.55, 0.8, 0.95)
		"raw_support": return Color(0.8, 0.8, 0.8)
		"skill": return SKILLS[item.id].color
		"orb": return LEGENDARY
		"tool", "jewel": return Relics.color_of(item)
	return SUPPORTS[item.id].color


func support_name(id: String, tier: int) -> String:
	return "%s (T%d)" % [SUPPORTS[id].name, tier]


func support_value(id: String, tier: int) -> float:
	return Tuning.supports[id].values[7 - tier]


func support_text(id: String, tier: int) -> String:
	var value := roundi(support_value(id, tier))
	var text := ""
	match id:
		"heavy": text = "Deals %d%% more damage, but casts %d%% slower." % [value, roundi((1.0 - Tuning.support_heavy_slower) * 100)]
		"haste": text = "Casts %d%% faster." % value
		"blast": text = "The blast is %d%% wider." % value
		"focus": text = "Deals %d%% more damage, but the blast is %d%% smaller." % [value, roundi((1.0 - Tuning.support_focus_size) * 100)]
		"echo": text = "Casts a second time by itself, with %d%% of the damage." % value
		"cascade": text = "Also hits on both sides. Each blast deals %d%% less damage." % value
		"multi": text = "%d extra projectiles. Each deals %d%% less damage, and it casts %d%% slower." % [
				Tuning.support_extra_projectiles, value, roundi((1.0 - Tuning.support_multi_slower) * 100)]
		"pierce": text = "Flies on through %d group%s of monsters." % [value, "" if value == 1 else "s"]
		"lasting": text = "Lasts %d%% longer." % value
		"openwound": text = "Bleeding monsters it hits take %d%% more physical damage from everything you do." % value
		"dismember": text = "Bleeding monsters it kills explode for %d%% of the damage." % value
		"vampirism": text = "Every 6 seconds one use deals 30%% more damage and heals you for %d%% of it." % value
		"giantblade": text = "Every 4th strike a row of giant swords breaks out of the ground for %d%% of the damage." % value
		"excision": text = "Hits pull one more splinter out of impaled monsters, %d%% stronger." % value
		"galvanising": text = "Deals %d%% more damage for each buried blade close to you, up to 5." % value
		"multitrap": text = "Throws 2 more traps. Each deals %d%% less damage." % value
		"rearm": text = "%d%% chance that a trap is ready again after it went off." % value
		"skitter": text = "The traps have legs and run at monsters. They deal %d%% more damage." % value
		"chainreaction": text = "Deals %d%% more damage for each trap that went off in the last 2 seconds." % value
		"chaosattune": text = "Deals %d%% of its damage again as chaos damage." % value
		"blazingcrit": text = "Critical hits give all your attacks %d%% extra fire damage for 5 seconds." % value
		"leverage": text = "Hits on stunned or frozen monsters have %d%% more chance to be critical." % value
		"electrocute": text = "Hits on shocked monsters hold them in place for a moment, %d%% chance." % value
		"frostnexus": text = "Frozen monsters leave icy ground for 5 seconds. It slows and deals %d%% of the hit twice a second." % value
		"crater": text = "Where you land, three burning cracks deal %d%% of the damage." % value
		"holydescent": text = "Where you land is holy ground for 7 seconds. It heals you for %d%% of your life each second." % value
		"retaliate": text = "Deals %d%% more damage for 4 seconds after you were hit." % value
		"fanflames": text = "The wind drives the fire of burning monsters on: %d%% of the hit to everybody behind them." % value
		"accelgrowth": text = "Five flowers grow in it and explode, each for %d%% of your weapon damage." % value
		"crescendo": text = "The third strike comes twice. The second time it deals %d%% of the damage." % value
		"behead": text = "When it kills a rare monster, you have one of its powers for %d seconds." % value
		"ferocity": text = "Uses one charge if you have one: %d%% faster and 20%% more damage." % value
		"brambleslam": text = "Slams leave 4 brambles in the ground. Each deals %d%% of the damage to who steps on it, and slows." % value
		"enragedcry": text = "The cry is %d%% stronger. With 12 rage it uses them up and is ready again at once." % value
		"enduring": text = "%d%% chance for a charge each time it stuns a monster." % value
		"upheaval": text = "Two more cracks run through the ground. Each deals %d%% less damage." % value
		"eruption": text = "Hits on burning monsters explode for %d%% of the damage." % value
		"culmination": text = "Uses up your melee hits in a row: %d%% more damage for each, up to 9." % value
		"cadence": text = "Each use in a row is %d%% faster, up to 6 times." % value
		"clash": text = "Deals %d%% more damage to monsters that have a bigger part of their life left than you." % value
		"bloodlust": text = "Deals %d%% more damage to bleeding monsters." % value
		"fierydeath": text = "Burning monsters it hit explode when they die, for %d%% of their full life." % value
		"physmastery": text = "The skill counts %d level%s higher." % [value, "" if value == 1 else "s"]
		"battershout": text = "The cry breaks broken armour apart: %d%% of your weapon damage around each monster." % value
		"firemastery": text = "The skill counts %d level%s higher." % [value, "" if value == 1 else "s"]
		"igniter": text = "Ignites monsters %d%% faster." % value
		"wildfire": text = "Hits on a burning monster also set everybody around it on fire, for %d%% of the damage." % value
		"ancestralfire": text = "Every 6 seconds one cast deals %d%% more damage and ignites harder." % value
		"abundant": text = "%d%% chance to leave a second infusion." % value
		"remnantpower": text = "Deals %d%% more damage when it uses an infusion, on top of everything else." % value
		"wildshards": text = "%d%% chance to shoot 8 more in all directions." % value
		"shiftingcast": text = "Casts %d%% faster for each different spell you used in the last 8 seconds." % value
		"deliberation": text = "Deals %d%% more damage, but you walk slower while you use it." % value
		"zenith": text = "Deals %d%% more damage while you have more than 80%% of your mana." % value
		"risingtempest": text = "Deals %d%% more damage for each element you used in the last 8 seconds." % value
		"expand": text = "%d%% bigger for each second you did not use it, up to 3 times." % value
		"hourglass": text = "Deals %d%% more damage, but you have to wait 8 seconds before you can use it again." % value
		"mysticism": text = "While it is active and your energy shield is full, you deal %d%% more spell damage." % value
		"pursuit": text = "Deals %d%% more damage when you have hit with a projectile in the last 8 seconds." % value
		"retreat": text = "Deals %d%% more damage when you have hit in melee in the last 8 seconds." % value
		"rageforged": text = "Uses 8 rage if you have it, to deal %d%% more damage." % value
		"chargedshots": text = "Every third shot deals %d%% of its damage again as lightning, and gives its mana back." % value
		"ancestral": text = "Every 4 seconds one hit deals %d%% more damage and reaches all around you." % value
		"spectral": text = "A ghost of each shot stays in the air, and flies a moment later for %d%% of the damage." % value
		"eternalmark": text = "The mark stays %d%% longer, and is only used up the second time." % value
		"siphoning": text = "Each hit on the marked monster gives you %s%% of your mana." % String.num(support_value(id, tier), 1).trim_suffix(".0")
		"chargedmark": text = "When the mark is used, lightning strikes there for %d%% of your weapon damage." % value
		"bounty": text = "Each monster it kills fills your flasks %d%% more." % value
		"profusion": text = "Each hit has a %d%% chance to give you a charge." % value
		"deadlypoison": text = "Poison is %d%% stronger, but the hits deal 15%% less damage." % value
		"burstnova": text = "Shoots 6 more, in all directions. Each deals %d%% less damage." % value
		"secondwind": text = "You can use it twice in a row%s." % (", but then wait %d%% longer" % value if value > 0 else "")
		"frozenspite": text = "Frozen monsters it kills leave 3 sharp pieces of ice, for %d%% of the damage." % value
		"cannibalism": text = "While it is active each kill gives you %s%% of your life." % String.num(support_value(id, tier), 1).trim_suffix(".0")
		"coldmastery": text = "The skill counts %d level%s higher." % [value, "" if value == 1 else "s"]
		"culling": text = "Rare monsters and bosses with less than %d%% life die at once. Others with less than twice that." % value
		"execute": text = "Deals %d%% more damage to monsters with less than a third of their life." % value
		"confluence": text = "Deals %d%% more damage for each of these on the monster: burning, cold, shocked." % value
		"stoicism": text = "Up to %d%% more damage when you have not rolled or jumped for 5 seconds." % value
		"livinglight": text = "Every few hits a living bolt of lightning hunts another monster, with %d%% of the damage." % value
		"shockcond": text = "Hits on shocked monsters also hit all others close by with %d%% of the damage as lightning." % value
		"demolisher": text = "Breaks armour %d%% faster." % value
		"armourboom": text = "When it breaks the armour of a monster, there is an explosion of %d%% of the damage." % value
		"longfuse": text = "Explodes later, but deals %d%% more damage." % value
		"splintertotem": text = "You can have one more of them. Each deals %d%% less damage." % value
		"escalating": text = "Stays 30%% longer, and gets up to %d%% faster the longer it stands." % value
		"hardytotem": text = "Takes %d%% less damage." % value
		"innervate": text = "After hitting a shocked monster you deal %d%% of all damage as extra lightning for 5 seconds." % value
		"ballistics": text = "Flies 40%% faster, and deals %d%% more damage." % value
		"heavyproj": text = "Deals %d%% more damage, but flies 25%% slower." % value
		"direstrike": text = "While it is active and you have little life, you deal %d%% more damage." % value
		"precision": text = "While it is active you have %d more accuracy: more critical hits." % value
		"herbalism": text = "While it is active your flasks give %d%% more." % value
		"refraction": text = "Near the banner %d%% of your armour also works against fire, cold and lightning." % value
		"mobility": text = "You walk %d%% faster while you use it." % value
		"chaosmastery": text = "The skill counts %d level%s higher." % [value, "" if value == 1 else "s"]
		"acrimony": text = "Deals %d%% more damage over time." % value
		"muster": text = "Minions deal %d%% more damage for each different kind of minion you have." % value
		"hulking": text = "The minions are giants: %d%% more damage and life, but 15%% slower." % value
		"crazed": text = "Minions that fell and stood up again deal %d%% more damage." % value
		"loyalty": text = "Each of these minions takes %d%% of the damage you would take, together up to half." % value
		"splash": text = "Their hits also hurt everything close to the monster, for %d%% of the damage." % value
		"infernal": text = "The minions burn: monsters close to them take %d%% of their hit as fire every second. They burn up slowly." % value
		"ritualcurse": text = "The curse is %d%% wider, but comes 30%% later." % value
		"heightened": text = "The curse is %d%% stronger." % value
		"hexbloom": text = "When a cursed monster dies, the curse jumps to all others within %d metres." % value
		"doom": text = "When a cursed monster dies, it explodes with %d%% of your weapon damage as chaos." % value
		"cursedground": text = "The ground stays cursed for %d seconds. Who walks on it is cursed too." % value
		"keeps": text = "%d%% chance that the corpse is not used up." % value
		"profanity": text = "Uses up a corpse close to you, and deals %d%% more damage when it finds one." % value
		"bigoffer": text = "The offering is %d%% stronger, but costs 10%% of your life." % value
		"withertouch": text = "Hits have a %d%% chance to wither: 5%% more chaos damage taken, up to 50%%." % value
		"extraction": text = "Deals %d%% more damage, but each use costs 5%% of your life." % value
		"clarity": text = "While it is active your mana comes back %d%% faster." % value
		"ready": text = "You wait %d%% less before you can use it again." % value
		"horde": text = "One more minion at the same time. Each deals %d%% less damage." % value
		"chain": text = "Jumps on to %d more monster%s. An arrow deals %d%% less damage after each jump." % [value, "" if value == 1 else "s", roundi(Tuning.support_chain_less * 100)]
		"armament": text = "Deals %d%% more fire, cold and lightning damage. Physical skills deal %d%% extra lightning damage." % [value, roundi(value * 0.6)]
		"infuse_shock": text = "Deals %d%% more lightning damage, and shocks are 25%% stronger. Other elements deal %d%% less." % [value, roundi(Tuning.support_infuse_less * 100)]
		"infuse_fire": text = "Deals %d%% more fire damage, and ignites are 25%% stronger. Other elements deal %d%% less." % [value, roundi(Tuning.support_infuse_less * 100)]
		"infuse_cold": text = "Deals %d%% more cold damage, and freezes last 25%% longer. Other elements deal %d%% less." % [value, roundi(Tuning.support_infuse_less * 100)]
		"expose_shock", "expose_fire", "expose_cold": text = "Monsters it hits take %d%% more %s damage from you for %d seconds." % [value, {"expose_fire": "fire", "expose_cold": "cold"}.get(id, "lightning"), roundi(Tuning.support_expose_time)]
		"overpower": text = "Fills the yellow bar %d%% faster. When it is full the monster is stunned." % value
		"fontrage": text = "Each time it rings you get %d rage." % value
		"overabundance": text = "%d more at the same time, but each stays %d%% shorter." % [1 if value > 25 else 2, value]
		"ruthless": text = "Every third use deals %d%% more damage and stuns more." % value
		"icebite": text = "Hitting a frozen monster gives you %d%% more cold damage for 6 seconds." % value
		"crescentslash": text = "Reaches %d%% farther and wider." % value
		"perpetual": text = "%d%% chance that your charges are not used up." % value
		"windwave": text = "Ends with a wave around you, for %d%% of the damage." % value
		"eternalflame": text = "Ignite burns on and deals %d%% more." % value
		"searing": text = "Ignite deals %d%% more, but the hit itself 15%% less." % value
		"impactwave": text = "Hitting a stunned monster sends out a shockwave for %d%% of the damage." % value
		"brink": text = "Fills the yellow bar %d%% faster, but never to the end: ready for Boneshatter." % value
		"aftershock": text = "%d%% chance that the ground breaks a second time." % value
		"jagged": text = "Leaves sharp rocks for 4 seconds that deal %d%% of the damage every half second." % value
		"fistofwar": text = "Once every 5 seconds a slam deals %d%% more damage and is 40%% bigger." % value
		"ragingcry": text = "The cry gives you %d rage for each monster close by." % value
		"corruptcry": text = "Monsters close by bleed for %d%% of your weapon damage." % value
		"volt": text = "Walking charges it: up to %d%% more damage and 2 more beams after 10 metres." % value
		"longshot": text = "Deals up to %d%% more damage the farther away the monster is." % value
		"fork": text = "Splits in two when it hits. Deals %d%% more damage." % value
		"blind": text = "Blinds for %s seconds: monsters deal %d%% less damage." % [String.num(support_value(id, tier), 1).trim_suffix(".0"), roundi(Tuning.blind_less * 100)]
		"rage": text = "Every hit gives you %s rage." % String.num(support_value(id, tier), 1).trim_suffix(".0")
		"maim": text = "Slows what it hits for %s seconds." % String.num(support_value(id, tier), 1).trim_suffix(".0")
		"bounce": text = "Bounces off walls %d more times." % value
		"salvo": text = "For each second you wait it throws one more, up to %d." % value
		"elemfocus": text = "Deals %d%% more fire, cold and lightning damage, but cannot ignite, freeze or shock." % value
		"conduction": text = "Shocks %d%% faster." % value
		"overcharge": text = "Shocks are %d%% stronger, but build up a bit slower." % value
		"comorbid": text = "Every hit adds a second poison with %d%% of the strength." % value
		"plague": text = "Monsters it poisons burst when they die, and deal %d%% of their full life to all others around them." % value
		"corrosion": text = "Each hit makes the monster take %s%% more physical and poison damage from you, up to %d times." % [String.num(support_value(id, tier), 1).trim_suffix(".0"), Tuning.support_corrosion_most]
		"glaciation": text = "Freezes monsters %d%% faster." % value
		"bitefrost": text = "Deals %d%% more damage to a frozen monster, but that ends the freeze." % value
		"window": text = "The golden moment is %d%% longer, and letting go in it deals %d%% more damage." % [roundi((Tuning.support_window_longer - 1.0) * 100), value]
		"supercrit": text = "Critical hits deal %d%% more damage, but your critical chance is %d%% smaller. A certain critical hit stays certain." % [value, roundi(Tuning.support_supercrit_less * 100)]
		"close": text = "Deals up to %d%% more damage the closer you are. Nothing from %d metres on." % [value, Tuning.support_close_range[1]]
		"accelerate": text = "Flies %d%% faster and farther." % value
		"arcane": text = "Casts %d%% faster." % value
		"mastery": text = "Counts %d level%s higher." % [value, "" if value == 1 else "s"]
		"minionmastery": text = "The minions count %d level%s higher." % [value, "" if value == 1 else "s"]
		"fortress": text = "The wall becomes a ring, so everything you shoot out of it flies through fire. Deals %d%% less damage." % value
		"projection": text = "Bursts where you point instead of around you, and is %d%% bigger." % value
		"unleash": text = "While you do not cast it, it saves up to %d repeats, one every %.1f seconds. Each deals %d%% of the damage." % [Tuning.seals_most, Tuning.seal_time, value]
		"considered": text = "Deals %d%% more damage, but casts %d%% slower." % [value, roundi(Tuning.support_considered_slower * 100)]
		"controlled": text = "Deals %d%% more damage, but never critical hits." % value
		"hinder": text = "Slows what it hits for %s seconds." % String.num(support_value(id, tier), 1).trim_suffix(".0")
		"chaosfreeze": text = "Its damage over time also freezes. Works %d%% as well as cold." % value
		"pin": text = "Hits pin monsters down: they fill the yellow bar %d%% faster, and a full one cannot move." % value
		"feeding": text = "Minions deal %d%% more damage and are faster, but take 20%% more." % value
		"meatshield": text = "Minions take %d%% less damage, and monsters attack them first." % value
		"elemarmy": text = "Minions take %d%% less damage." % value
		"lastgasp": text = "Minions fight on for %d seconds after they should be dead." % value
		"instability": text = "Minions explode when they die, for %d%% of their hit times ten." % value
		"payload": text = "%d%% chance that it explodes a second time." % value
		"fuse": text = "Explodes after %d%% less time." % value
		"potent": text = "Monsters it hits take %d%% more fire, cold and lightning damage from you for %d seconds." % [value, roundi(Tuning.support_expose_time)]
		"barrel": text = "Every %s shot is fired twice." % ("2nd" if value <= 2 else ("3rd" if value == 3 else "%dth" % value))
		"icicle": text = "The ice crystals break after %s of yours." % ("1 hit" if value >= 60 else "2 hits")
		"penetrate": text = "Ignores the resistance of elites and bosses: %d%% more damage to them." % value
		"brutality": text = "Deals %d%% more physical damage. Added elements deal half." % value
		"heft": text = "Each hit deals up to %d%% more damage, at random." % value
		"impale": text = "%d%% of each hit stays in the monster and is dealt again by your next hit, up to 5 times." % value
		"pulverize": text = "Deals %d%% more damage in a wider area, but attacks 10%% slower." % value
		"bleed": text = "Monsters bleed for %d%% of the hit. Twice as much while they move." % value
		"deepcuts": text = "Bleeding is %d%% stronger, but hits deal %d%% less." % [value, roundi(Tuning.support_deepcuts_less * 100)]
		"knockback": text = "Throws monsters back %d%% farther. Bleeding monsters that move bleed twice as much." % value
		"swift": text = "Poison, bleeding and other damage over time is %d%% stronger, but %d%% shorter." % [value, roundi(Tuning.support_swift_less * 100)]
		"momentum": text = "Deals %d%% more damage when you have just walked at least 2 metres." % value
		"lifeleech": text = "%s%% of the damage of each hit heals you." % String.num(support_value(id, tier), 1).trim_suffix(".0")
		"vitality": text = "While it is active you get back %s%% of your life each second." % String.num(support_value(id, tier), 1).trim_suffix(".0")
		"premeditation": text = "While it is active you deal %d%% more damage." % value
		"ambush": text = "Deals %d%% more damage to monsters with full life, with %d%% more critical chance." % [value, value]
	var extra_cost := roundi((Tuning.supports[id].mana - 1.0) * 100)
	return text + (" Costs %d%% more mana." % extra_cost if extra_cost > 0 else "")


# --- Bag ---

## An empty slot in the part of the bag where such an item belongs, -1 = full.
func _free_slot(kind: String) -> int:
	var spot := bag.find({}, 0 if kind == "gear" else GEAR_SLOTS)
	if kind == "gear" and (spot < 0 or spot >= GEAR_SLOTS):    # gems make room for gear, they go to their own tab
		for i in GEAR_SLOTS:
			if is_gem(bag[i]) and put_away(i, false):
				return i
		return -1
	return spot


func is_gem(item: Dictionary) -> bool:
	return item.get("kind", "") in ["raw_skill", "raw_support", "skill", "support"]


## Gems can lie between the gear, where they come first, or in their own tab. Everything else has one place.
func belongs(item: Dictionary, slot: int) -> bool:
	return is_gem(item) or (item.kind == "gear") == (slot < GEAR_SLOTS)


## From between the gear into the tab for gems.
func put_away(slot: int, save := true) -> bool:
	var item: Dictionary = bag[slot]
	if slot >= GEAR_SLOTS or not is_gem(item):
		return false
	var spot := find_same(item, GEAR_SLOTS)
	if spot >= 0:
		bag[spot].count += item.count
	else:
		spot = bag.find({}, GEAR_SLOTS)
		if spot < 0:
			return false
		bag[spot] = item
	bag[slot] = {}
	if save:
		Sound.play("socket")
		_save()
	return true


func put_all_away() -> void:
	var any := false
	for i in GEAR_SLOTS:
		any = put_away(i, false) or any
	if any:
		Sound.play("socket")
		_save()


func gear_fits() -> bool:
	return _free_slot("gear") >= 0


## Gear and jewels are all different, everything else makes stacks.
func is_single(item: Dictionary) -> bool:
	return item.kind in ["gear", "jewel"]


## Looks in the slots from first on, until last.
func find_same(item: Dictionary, first := 0, last := BAG_SIZE) -> int:
	if is_single(item):
		return -1
	for i in range(first, maxi(last, bag.size()) if last == BAG_SIZE else last):
		var other: Dictionary = bag[i]
		if not other.is_empty() and other.kind == item.kind and other.id == item.id and other.level == item.level \
				and (item.kind != "skill" or sockets_of(other) == sockets_of(item)):
			return i
	return -1


func has_room(item: Dictionary) -> bool:
	return item.kind == "shards" or find_same(item) >= 0 or _free_slot(item.kind) >= 0


## Same gems share one slot. Returns false when the bag is full.
## is_new: found in the world. It is highlighted until the player has looked at its tab of the bag.
func add_item(item: Dictionary, is_new := false) -> bool:
	Gear.learn(item)
	if item.kind == "shards":
		shards += item.count
		_save()
		return true
	var fresh_gem := is_new and is_gem(item)    # found gems come between the gear first
	var spot := find_same(item, 0, GEAR_SLOTS) if fresh_gem else find_same(item)
	if fresh_gem and spot < 0:
		var place := bag.find({})
		if place < GEAR_SLOTS and place >= 0:
			bag[place] = item.duplicate(true)
			bag[place].count = 0
			bag[place].erase("new")
			spot = place
		else:
			spot = find_same(item)
	if spot >= 0:
		bag[spot].count += item.get("count", 1)
	else:
		spot = _free_slot(item.kind)
		if spot < 0:
			return false
		bag[spot] = item.duplicate(true)
		bag[spot].count = item.get("count", 1)
		bag[spot].erase("new")
	if is_new:
		bag[spot].new = true
	_save()
	return true


## The player has looked at these things.
func seen(which: Callable) -> void:
	var any := false
	for i in bag.size():
		if bag[i].has("new") and which.call(i):
			bag[i].erase("new")
			any = true
	if any:
		_save()


func start_over() -> void:
	bag.fill({})
	skill_slots.fill({})
	shards = 0
	chosen = 0
	_save()


func save_bag() -> void:
	_save()


## Inside the bag: to a free place, on the same gems, or the two change places.
func move(from: int, to: int) -> void:
	if from == to or bag[from].is_empty():
		return
	var item: Dictionary = bag[from]
	var other: Dictionary = bag[to]
	if not is_single(item) and not other.is_empty() and other.kind == item.kind and other.id == item.id and other.level == item.level \
			and sockets_of(other) == sockets_of(item):
		other.count += item.count
		bag[from] = {}
	else:
		bag[from] = other
		bag[to] = item
	Sound.play("socket")
	_save()


## Throws one item on the ground, or the whole stack.
func drop(slot: int, all := false) -> void:
	var hero: Node3D = Net.local_hero
	if bag[slot].is_empty() or not is_instance_valid(hero) or hero.is_dead():
		return
	var item: Dictionary = bag[slot].duplicate(true)
	item.erase("new")
	if all:
		bag[slot] = {}
	else:
		item.count = 1
		_take_one(slot)
	Sound.play("roll")
	_save()
	hero.throw_away(item)


func break_jewel(slot: int) -> void:
	if bag[slot].get("kind", "") != "jewel":
		return
	bag[slot] = {}
	shards += 1
	message.emit("+1 shard")
	Sound.play("cut")
	_save()


## Destroys a piece of gear. Rare ones leave a shard.
func break_gear(slot: int) -> void:
	Relics.rescue(bag[slot])
	var gain: int = Tuning.break_shards[bag[slot].rarity]
	shards += gain
	message.emit("+1 shard" if gain == 1 else "Destroyed")
	bag[slot] = {}
	Sound.play("cut")
	_save()


## Destroys all these pieces of gear at once.
func recycle_gear(slots: Array) -> void:
	var gain := 0
	var count := 0
	for slot: int in slots:
		if bag[slot].get("kind", "") != "gear":
			continue
		Relics.rescue(bag[slot])
		gain += Tuning.break_shards[bag[slot].rarity]
		count += 1
		bag[slot] = {}
	if count == 0:
		return
	shards += gain
	message.emit("Recycled %d item%s" % [count, "" if count == 1 else "s"] + ("   +%d shard%s" % [gain, "" if gain == 1 else "s"] if gain > 0 else ""))
	Sound.play("cut")
	_save()


func _take_one(slot: int) -> void:
	bag[slot].count -= 1
	if bag[slot].count <= 0:
		bag[slot] = {}


# --- Cutting raw gems ---

func socketed_skill(id: String) -> Dictionary:
	for skill: Dictionary in skill_slots:
		if not skill.is_empty() and skill.id == id:
			return skill
	return {}


## One gem leaves this slot and another one comes into the bag. Is there a place for it?
func _old_fits(bag_slot: int, comes: Dictionary) -> bool:
	if bag[bag_slot].count > 1 and not has_room(comes):
		message.emit("Your bag is full")
		return false
	return true


## Cuts a raw skill gem. It raises the socketed spell if there is one, else makes a new gem.
func cut_skill(bag_slot: int, id: String) -> void:
	var level: int = bag[bag_slot].level
	var owned := socketed_skill(id)
	if not owned.is_empty() and owned.level >= level:
		return
	if owned.is_empty() and not _old_fits(bag_slot, {"kind": "skill", "id": id, "level": level}):
		return
	Sound.play("cut")
	_take_one(bag_slot)
	if owned.is_empty():
		add_item({"kind": "skill", "id": id, "level": level})
	else:
		owned.level = level
		_save()


## What cutting this support for this spell would do:
## "new", "upgrade", "have" (already as good) or "low" (does not exist in this tier).
func cut_result(id: String, tier: int, spell: String) -> String:
	if tier > Tuning.supports[id].from:
		return "low"
	var skill := socketed_skill(spell)
	var place: int = skill.supports.find(id)
	if place < 0:
		return "new"
	return "upgrade" if tier < skill.tiers[place] else "have"


## The new support goes straight into the spell it was cut for, or takes the place of a worse one
## of the same kind. If all sockets of the spell are used it goes to the bag, and the player decides.
func cut_support(bag_slot: int, id: String, spell: String) -> void:
	var tier: int = bag[bag_slot].level
	var skill := socketed_skill(spell)
	var place: int = skill.supports.find(id)
	var to_bag := {}
	if not skill.supports.has(""):
		place = -1
		to_bag = {"kind": "support", "id": id, "level": tier}
	elif place >= 0:
		to_bag = {"kind": "support", "id": id, "level": skill.tiers[place]}
	else:
		place = skill.supports.find("")
	if not to_bag.is_empty() and bag[bag_slot].count > 1 and not has_room(to_bag):
		message.emit("Your bag is full")
		return
	Sound.play("cut")
	_take_one(bag_slot)
	if place >= 0:
		skill.supports[place] = id
		skill.tiers[place] = tier
	if to_bag.is_empty():
		_save()
	else:
		add_item(to_bag)
		message.emit("%s is in your bag" % item_name(to_bag))


## The support tier a skill gem turns into: what fits the monsters that drop such a gem.
## T1 only drops, it never comes from recycling.
func recycle_tier(gem_level: int) -> int:
	return maxi(Gear.best_tier(1 + roundi((gem_level - 1) * Tuning.gem_level_every)), 2)


# --- Sockets and orbs ---

func sockets_of(item: Dictionary) -> int:
	return item.get("sockets", Tuning.start_sockets)


## Sets the sockets of a socketed skill. An orb that would change nothing is never used up.
func use_orb(bag_slot: int, id: String) -> bool:
	var orb: Dictionary = bag[bag_slot]
	var skill := socketed_skill(id)
	if orb.get("kind", "") != "orb" or skill.is_empty():
		return false
	var goal: int = Tuning.orbs[orb.id].sockets
	if skill.supports.size() >= goal:
		message.emit("%s already has %d sockets" % [SKILLS[id].name, skill.supports.size()])
		return false
	_grow(skill, goal)
	_take_one(bag_slot)
	Sound.play("legendary")
	message.emit("%s now has %d sockets" % [SKILLS[id].name, goal])
	_save()
	return true


func _grow(skill: Dictionary, goal: int) -> void:
	while skill.supports.size() < goal:
		skill.supports.append("")
		skill.tiers.append(0)


## About one orb in 5 maps. worth: how much experience the monster gives, so elites and bosses drop it more often.
func roll_orb(monster_level: int, worth: float) -> Dictionary:
	var map := Tuning.map_kills(monster_level)
	if randf() >= Tuning.orb_per_map * Net.mod("orbs") * worth / map:
		return {}
	var best := "minor"
	for id: String in Tuning.orbs:
		if monster_level >= Tuning.orbs[id].from:
			best = id
	return {"kind": "orb", "id": best, "level": 1, "count": 1}


var _sure_slot := -1      # recycling a gem with extra sockets asks once more
var _sure_at := -10000


## Turns one skill gem from the bag into a raw support gem.
func recycle(bag_slot: int) -> void:
	if sockets_of(bag[bag_slot]) > Tuning.start_sockets and not (_sure_slot == bag_slot and Time.get_ticks_msec() - _sure_at < 5000):
		_sure_slot = bag_slot
		_sure_at = Time.get_ticks_msec()
		message.emit("This gem has %d sockets, they would be lost. Click again if you are sure" % sockets_of(bag[bag_slot]))
		return
	_sure_slot = -1
	var gems := 0
	for skill: Dictionary in skill_slots:
		gems += 0 if skill.is_empty() else 1
	for item: Dictionary in bag:
		if item.get("kind", "") in ["skill", "raw_skill"]:
			gems += item.count
	if gems <= 1:
		message.emit("This is your only skill gem. Keep it")
		return
	var gem := {"kind": "raw_support", "id": "", "level": recycle_tier(bag[bag_slot].level)}
	if bag[bag_slot].count > 1 and not has_room(gem):
		message.emit("Your bag is full")
		return
	Sound.play("cut")
	_take_one(bag_slot)
	add_item(gem)
	message.emit("You got a %s" % item_name(gem))


# --- Sockets ---

func socket_from_bag(bag_slot: int) -> void:
	var item: Dictionary = bag[bag_slot]
	if item.kind == "skill":
		_socket_skill(bag_slot, item)
	elif item.kind == "support":
		_socket_support(bag_slot, item)


func _socket_skill(bag_slot: int, item: Dictionary) -> void:
	var owned := socketed_skill(item.id)
	if not owned.is_empty():
		# Swap the gem, keep its supports.
		# The gem in use always keeps the most sockets of the two.
		var old := {"kind": "skill", "id": owned.id, "level": owned.level, "sockets": mini(owned.supports.size(), sockets_of(item))}
		if not _old_fits(bag_slot, old):
			return
		owned.level = item.level
		_grow(owned, sockets_of(item))
		_take_one(bag_slot)
		add_item(old)
		return
	var free := skill_slots.find({})
	if free < 0:
		message.emit("All skill slots are used")
		return
	skill_slots[free] = {"id": item.id, "level": item.level, "supports": [], "tiers": []}
	_grow(skill_slots[free], sockets_of(item))
	chosen = free
	Sound.play("socket")
	_take_one(bag_slot)
	_save()


func choose(skill_slot: int) -> void:
	chosen = skill_slot
	changed.emit()


func _choose_any() -> void:
	if not skill_slots[chosen].is_empty():
		return
	for i in skill_slots.size():
		if not skill_slots[i].is_empty():
			chosen = i
			return


## Goes into the chosen spell. A spell cannot hold the same support twice.
func _socket_support(bag_slot: int, item: Dictionary) -> void:
	_choose_any()
	var skill: Dictionary = skill_slots[chosen]
	if skill.is_empty():
		message.emit("Socket a spell first")
	elif not SKILLS[skill.id].supports.has(item.id):
		message.emit("%s does not work with %s" % [SUPPORTS[item.id].name, SKILLS[skill.id].name])
	elif skill.supports.has(item.id):
		# The same support: they change places.
		var place: int = skill.supports.find(item.id)
		var old := {"kind": "support", "id": item.id, "level": skill.tiers[place]}
		if not _old_fits(bag_slot, old):
			return
		skill.tiers[place] = item.level
		_take_one(bag_slot)
		Sound.play("socket")
		add_item(old)
	elif not skill.supports.has(""):
		message.emit("All %d sockets are used. Click a support to take it out" % skill.supports.size())
	else:
		var free: int = skill.supports.find("")
		skill.supports[free] = item.id
		skill.tiers[free] = item.level
		_take_one(bag_slot)
		Sound.play("socket")
		_save()


func unsocket_support(skill_slot: int, socket: int) -> void:
	var skill: Dictionary = skill_slots[skill_slot]
	var gem := {"kind": "support", "id": skill.supports[socket], "level": skill.tiers[socket]}
	if not has_room(gem):
		message.emit("Your bag is full")
		return
	Sound.play("socket")
	skill.supports[socket] = ""
	skill.tiers[socket] = 0
	add_item(gem)


## Takes a spell out. Its supports go back to the bag too.
func unsocket_skill(skill_slot: int) -> void:
	var skill: Dictionary = skill_slots[skill_slot]
	var gems := [{"kind": "skill", "id": skill.id, "level": skill.level, "sockets": skill.supports.size()}]
	for i: int in skill.supports.size():
		if skill.supports[i] != "":
			gems.append({"kind": "support", "id": skill.supports[i], "level": skill.tiers[i]})
	if bag.slice(GEAR_SLOTS).count({}) < gems.size():
		message.emit("Your bag is full")
		return
	Sound.play("socket")
	skill_slots[skill_slot] = {}
	_choose_any()
	for gem: Dictionary in gems:
		add_item(gem)


# --- What a spell does with its level and supports ---

## The hero used a spell of this element (for the key Elemental Dance).
func note_element(spell: String) -> void:
	if SKILLS[spell].element != "":
		_elements[SKILLS[spell].element] = Time.get_ticks_msec()


func elements_used(own: String) -> int:
	var count := 1
	for element: String in _elements:
		if element != own and Time.get_ticks_msec() - _elements[element] < Tuning.support_storm_time * 1000:
			count += 1
	return count


## Every number a skill can have. What it does not need stays as it is here.
const EMPTY := {"id": "", "role": "", "form": "shot", "element": "", "color": Color.WHITE, "damage": 0.0, "mana": 0.0, "time": 0.4,
	"blast": 0.35, "power": 1.0, "boost": 1.0, "knockback": 3.0, "jumps": 0, "echo": 0.0, "poison": 0.0, "crit": 0.0,
	"cascade": false, "fall": 1.0, "look": "ball", "big": 1.0, "speed": 24.0, "range": 13.0, "catch": 0.85, "projectiles": 1, "fan": 13.0, "around": false,
	"pierce": 0, "homing": 0.0, "ricochet": 0, "fork": false, "back": false, "strikes": 0, "cold_bonus": 0.0,
	"ticks": 1, "every": 0.5, "delay": 0.0, "again": 0.0, "again_wait": 0.6, "steps": 1, "ahead": 0.0, "ring_of": 0,
	"reach": 2.8, "angle": 100.0, "targets": 99, "splash": 0.0, "windup": 0.07,
	"life": 0.0, "wait": 0.0, "most": 1, "count": 1, "health": 0.0, "style": "", "fly": 0.0, "high": 0.0, "bring": false, "depth": 0,
	"strong_crit": 0.0, "crit_part": 1.0, "sure": false, "close": 0.0, "ambush": 0.0, "thaw": 0.0, "expose": 0.0, "twice": 0.0, "plague": 0.0, "corrode": 0.0,
	"charge": false, "window": 0.0, "in_time": 0.0, "shatter": 0.0, "cone": 0.0, "cone_part": 0.0, "pulse": 0.0, "pulse_wait": 0.35, "bursts": 99, "boom": 0.0, "grow": 0.0, "burst": 0.0,
	"base": 1.0, "stun": 0.0, "vs_broken": 0.0, "heft": 0.0, "penetrate": 0.0, "potent": 0.0, "far": 0.0, "armour_break": 0.0, "impale": 0.0, "impale_more": 0.0,
	"rupture": 0.0, "bleed": 0.0, "dot_more": 0.0, "dot_time": 1.0, "drain": 0.0, "heal": 0.0, "leech_part": 0.0, "slows": 0.0, "blinds": 0.0, "rage": 0.0, "fuse": 0.0,
	"chance_again": 0.0, "hard": 3, "walk": 0.0, "here": false, "third": {}, "double": 0, "life_cost": 0.0, "seals": 0.0, "step_in": 0.0, "full": {}, "golden": {}, "wave": 0.0,
	"wander": 0.0, "bounce": 0, "small": 0, "remote": false, "contagion": 0.0, "spread": 3.0, "stack": 0, "stack_every": 0.11, "chaos_cold": 0.0, "circle": false, "adds_fire": 0.0,
	"pace": 1.0, "taken": 1.0, "taunt": false, "bursts_low": 0.0, "lingers": 0.0,
	"payoff": 0.0, "wakes": "shock", "slam": false, "combo_need": 0, "sky": 0.0, "marks": 0.0, "uses_charges": "", "keep_charges": 0.0, "rehit": 0.0, "shape": "", "pool": {},
	"pulse_rage": 0.0, "ruthless": 0.0, "icebite": 0.0, "end_wave": 0.0, "impact_wave": 0.0, "brink": false, "jagged": 0.0, "fist": 0.0, "cry_rage": 0.0, "cry_bleed": 0.0,
	"volt": 0.0, "salvo": 0, "expose_kind": "", "along": 0.0,
	"jitter": 0.0, "heat": 0, "uses_heat": 0.0, "beam": 0.0, "vs_shocked": 0.0, "reignite": 0.0, "sets_off": 0.0, "trigger": "step", "seek": 0.0, "vs_held": 0.0, "cluster": 0, "holds": 0.0, "load": {}, "waited": 0.0,
	"cull": 0.0, "finish": 0.0, "each_ailment": 0.0, "stoic": 0.0, "living": 0.0, "conducts": 0.0, "armour_boom": 0.0, "speeds_up": 0.0, "innervates": 0.0, "dire": 0.0,
	"pursuit": 0.0, "retreat": 0.0, "rage_cost": 0.0, "charged": 0.0, "ancestral": 0.0, "spectral": 0.0, "eternal": false, "siphons": 0.0, "mark_boom": 0.0, "frostwave": 0.0, "bounty": 0.0, "profusion": 0.0, "second": false, "spite": 0.0,
	"electro": 0.0, "nexus": 0.0, "craters": 0.0, "holy": 0.0, "retaliates": 0.0, "fans": 0.0, "blooms": 0.0, "finals": 0.0, "beheads": 0.0, "ferocious": 0.0, "mantra": false, "full_slam": false,
	"wounds": 0.0, "dismembers": 0.0, "vampire": 0.0, "giant": 0.0, "excise": 0.0, "galvanises": 0.0, "rearms": 0.0, "runs": false, "chained": 0.0, "chaotic": 0.0, "blazes": 0.0, "levers": 0.0, "follows": false, "pulls": 0.0, "hunts": 0.0,
	"brambles": 0.0, "enraged": false, "enduring": 0.0, "lines": 0, "erupts": 0.0, "culminates": 0.0, "cadence": 0.0, "clash": 0.0, "bloodlust": 0.0, "fiery": 0.0, "batters": 0.0, "bang": 0.0,
	"emits": 0.0, "infused": {}, "infusion": 0.0, "abundant": 0.0, "wild": 0.0, "zenith": 0.0, "swells": 0.0, "inferno": 0.0, "shifting": 0.0, "wildfire": 0.0, "mystic": 0.0,
	"mark": "", "leaves": {}, "piece": "", "ends": false, "burst_look": "", "stage": 1, "enter": false,
	"size": 1.0, "crazed": 0.0, "loyal": 0.0, "splashes": 0.0, "burns": 0.0, "curse": "", "strength": 0.0, "bloom": 0.0, "doom": 0.0, "ground": 0.0, "keeps": 0.0, "profanity": 0.0, "withers": 0.0, "hex": 0.0, "reap": 0.0, "part": 0.0, "hurt": 0.0,
	"extra": {}}   # added damage: element -> [part of the damage, power, boost]


func _fresh_stats(numbers: Dictionary) -> Dictionary:
	var stats := EMPTY.duplicate()
	stats.merge(numbers, true)
	stats.base = maxf(stats.damage, 0.001)
	if stats.has("gives"):
		stats.gives = stats.gives.duplicate()   # supports add to it
	stats.chased = []   # shared by all shots of one cast
	return stats


## small: other numbers instead of the usual ones, when a rule of the tree casts it. Gem level and supports count the same.
func spell_stats(spell: String, small := {}) -> Dictionary:
	var info: Dictionary = SKILLS[spell]
	var stats := _fresh_stats(Tuning.skills[spell] if small.is_empty() else small)
	stats.id = spell
	for key: String in ["role", "form", "element", "color"]:
		stats[key] = info[key]
	stats.percent = stats.damage
	stats.damage *= Gear.weapon_damage()
	var gem := socketed_skill(spell)
	if gem.is_empty():
		return stats
	var element: String = info.element
	var tags: String = info.tags
	var main_factor := increases(tags, element)
	stats.damage *= main_factor
	var level: int = gem.level + _more_levels(tags, element)
	stats.mana *= 1.0 + Tuning.mana_per_gem_level * (gem.level - 1)
	var faster: float = 1.0 + Gear.total("attack_speed" if "Attack" in tags else "cast_speed") / 100.0
	stats.time /= faster
	var more: float = 1.0 + Tuning.damage_per_gem_level * (level - 1)
	var elements := 1.0      # Primal Armament
	var brutal := false      # Brutality: no added elements
	var infused := {}         # element -> more damage, from the infusions
	stats.window = Tuning.snipe_window if stats.charge else 0.0
	for i: int in gem.supports.size():
		var id: String = gem.supports[i]
		if id == "":
			continue
		stats.mana *= Tuning.supports[id].mana
		var value := support_value(id, gem.tiers[i])
		var part := value / 100.0
		match id:
			"heavy":
				more *= 1.0 + part
				stats.time /= Tuning.support_heavy_slower
			"haste":
				stats.time /= 1.0 + part
				if info.form in ["minion", "spectre"] or stats.every < 1.0 and info.form == "buff":
					stats.every /= 1.0 + part
			"blast": stats.blast *= 1.0 + part
			"focus":
				more *= 1.0 + part
				stats.blast *= Tuning.support_focus_size
			"echo": stats.echo = part
			"cascade":
				stats.cascade = true
				more *= 1.0 - part
			"multi":
				stats.projectiles += Tuning.support_extra_projectiles
				more *= 1.0 - part
				stats.time /= Tuning.support_multi_slower
			"pierce": stats.pierce += int(value)
			"chain":
				if info.form == "shot":
					stats.ricochet += int(value)
				else:
					stats.jumps += int(value)
			"armament":
				elements *= 1.0 + part
				if info.element == "":    # a physical skill gets lightning on top
					infused["shock"] = infused.get("shock", 0.0) + part * 0.6
			"infuse_shock", "infuse_cold", "infuse_fire": infused[id.trim_prefix("infuse_")] = part
			"expose_shock", "expose_fire", "expose_cold":
				stats.expose = part
				stats.expose_kind = id.trim_prefix("expose_")
			"overpower": stats.stun = maxf(stats.stun, 0.6) * (1.0 + part)
			"fontrage": stats.pulse_rage = value
			"overabundance":
				stats.most += 1 if value > 25.0 else 2
				stats.life *= 1.0 - part
			"ruthless": stats.ruthless = part
			"icebite": stats.icebite = value
			"crescentslash":
				stats.reach *= 1.0 + part
				stats.angle = minf(stats.angle * (1.0 + part), 340.0)
			"perpetual": stats.keep_charges = part
			"windwave": stats.end_wave = part
			"eternalflame": stats.boost *= 1.0 + part
			"searing":
				stats.boost *= 1.0 + part
				more *= 0.85
			"impactwave": stats.impact_wave = part
			"brink":
				stats.brink = true
				stats.stun = maxf(stats.stun, 0.6) * (1.0 + part)
			"aftershock": stats.chance_again = part
			"jagged": stats.jagged = part
			"fistofwar": stats.fist = part
			"ragingcry": stats.cry_rage = value
			"corruptcry": stats.cry_bleed = part
			"volt": stats.volt = part
			"longshot": stats.far = part
			"fork":
				stats.fork = true
				more *= 1.0 + part
			"blind": stats.blinds = value
			"rage": stats.rage += value
			"maim": stats.slows = maxf(stats.slows, value)
			"bounce": stats.bounce += int(value)
			"salvo": stats.salvo = int(value)
			"elemfocus":
				elements *= 1.0 + part
				stats.power = 0.0
			"conduction": stats.power *= 1.0 + part
			"overcharge":
				stats.boost *= 1.0 + part
				stats.power *= 0.85
			"comorbid": stats.twice = part
			"plague": stats.plague = part
			"corrosion": stats.corrode = part
			"glaciation": stats.power *= 1.0 + part
			"bitefrost": stats.thaw = part
			"window":
				stats.window *= Tuning.support_window_longer
				stats.in_time = part
			"supercrit":
				stats.strong_crit += value
				stats.crit_part *= 1.0 - Tuning.support_supercrit_less
			"close": stats.close = part
			"ambush": stats.ambush = part
			"payload": stats.chance_again = part
			"accelerate":
				stats.speed *= 1.0 + part
				stats.range *= 1.0 + part
			"arcane":
				stats.time /= 1.0 + part
				stats.stack_every /= 1.0 + part
			"mastery", "minionmastery": more *= 1.0 + Tuning.damage_per_gem_level * value
			"fortress":
				stats.circle = true
				more *= 1.0 - part
			"projection":
				stats.remote = true
				stats.blast *= 1.0 + part
			"unleash": stats.seals = part
			"considered":
				more *= 1.0 + part
				stats.time /= 1.0 - Tuning.support_considered_slower
			"controlled":
				more *= 1.0 + part
				stats.crit_part = 0.0
			"hinder": stats.slows = value
			"chaosfreeze": stats.chaos_cold = part
			"pin": stats.stun = maxf(stats.stun, 0.8) * (1.0 + part)
			"feeding":
				more *= 1.0 + part
				stats.pace *= 1.0 + part * 0.5
				stats.taken *= 1.2
			"meatshield":
				stats.taken *= 1.0 - part
				stats.taunt = true
			"elemarmy": stats.taken *= 1.0 - part
			"lastgasp": stats.lingers = value
			"instability": stats.bursts_low = part
			"fuse":
				stats.fuse *= 1.0 - part
				stats.delay *= 1.0 - part * 0.3
			"potent": stats.potent = part
			"barrel": stats.double = int(value)
			"icicle": stats.hard = 1 if value >= 60.0 else 2
			"penetrate": stats.penetrate = part
			"brutality":
				more *= 1.0 + part
				brutal = true
			"heft": stats.heft = part
			"impale": stats.impale = maxf(stats.impale, 0.0) + part
			"pulverize":
				more *= 1.0 + part
				stats.time /= 0.9
				stats.blast *= 1.2
				stats.reach *= 1.15
			"bleed": stats.bleed += part
			"deepcuts":
				stats.bleed = maxf(stats.bleed, 0.3) * (1.0 + part)
				more *= 1.0 - Tuning.support_deepcuts_less
			"knockback": stats.knockback = maxf(stats.knockback, 7.0) * (1.0 + part)
			"swift":
				stats.dot_more += part
				stats.dot_time *= 1.0 - Tuning.support_swift_less
			"momentum":
				if is_instance_valid(Net.local_hero) and Net.local_hero.just_walked() >= 2.0:
					more *= 1.0 + part
			"lifeleech": stats.leech_part += part
			"vitality": stats.gives["health_regen"] = stats.gives.get("health_regen", 0.0) + part * (Net.local_hero.max_health() if is_instance_valid(Net.local_hero) else 100.0)
			"premeditation": stats.gives["all_damage"] = stats.gives.get("all_damage", 0.0) + value
			"lasting":
				stats.life *= 1.0 + part
				if not stats.pool.is_empty():
					stats.pool = stats.pool.duplicate()
					stats.pool.life *= 1.0 + part
				if stats.wander > 0.0:
					stats.range *= 1.0 + part
				if stats.look in ["gas", "cloud"]:
					stats.ticks = roundi(stats.ticks * (1.0 + part))
			"ready": stats.wait *= 1.0 - part
			"openwound": stats.wounds = part
			"dismember": stats.dismembers = part
			"vampirism": stats.vampire = part
			"giantblade": stats.giant = part
			"excision": stats.excise = part
			"galvanising": stats.galvanises = part
			"multitrap":
				stats.projectiles += 2
				stats.most += 4
				more *= 1.0 - part
			"rearm": stats.rearms = part
			"skitter":
				stats.runs = true
				more *= 1.0 + part
			"chainreaction": stats.chained = part
			"chaosattune": stats.chaotic = part
			"blazingcrit": stats.blazes = value
			"leverage": stats.levers = part
			"electrocute": stats.electro = part
			"frostnexus": stats.nexus = part
			"crater": stats.craters = part
			"holydescent": stats.holy = part
			"retaliate": stats.retaliates = part
			"fanflames": stats.fans = part
			"accelgrowth": stats.blooms = part
			"crescendo":
				if not stats.third.is_empty():
					stats.third = stats.third.duplicate()
					stats.third["finals"] = part
			"behead": stats.beheads = value
			"ferocity": stats.ferocious = part
			"brambleslam": stats.brambles = part
			"enragedcry":
				stats.enraged = true
				if stats.has("gives"):
					for stat: String in stats.gives:
						stats.gives[stat] = roundi(stats.gives[stat] * (1.0 + part))
				more *= 1.0 + part
			"enduring": stats.enduring = part
			"upheaval":
				stats.lines += 2
				more *= 1.0 - part
			"eruption": stats.erupts = part
			"culmination": stats.culminates = part
			"cadence": stats.cadence = part
			"clash": stats.clash = part
			"bloodlust": stats.bloodlust = part
			"fierydeath": stats.fiery = part
			"physmastery": more *= 1.0 + Tuning.damage_per_gem_level * value
			"battershout": stats.batters = part
			"firemastery": more *= 1.0 + Tuning.damage_per_gem_level * value
			"igniter": stats.power *= 1.0 + part
			"wildfire": stats.wildfire = part
			"ancestralfire": stats.inferno = part
			"abundant": stats.abundant = part
			"remnantpower": stats.infusion = part
			"wildshards": stats.wild = part
			"shiftingcast": stats.shifting = part
			"deliberation":
				more *= 1.0 + part
				stats.walk *= 0.7
			"zenith": stats.zenith = part
			"risingtempest": more *= 1.0 + part * elements_used(info.element)
			"expand": stats.swells = part
			"hourglass":
				more *= 1.0 + part
				stats.wait = maxf(stats.wait, 8.0)
			"mysticism": stats.mystic = value
			"pursuit": stats.pursuit = part
			"retreat": stats.retreat = part
			"rageforged": stats.rage_cost = part
			"chargedshots": stats.charged = part
			"ancestral": stats.ancestral = part
			"spectral": stats.spectral = part
			"eternalmark":
				stats.eternal = true
				stats.life *= 1.0 + part
			"siphoning": stats.siphons = part
			"chargedmark": stats.mark_boom = part
			"bounty": stats.bounty = part
			"profusion": stats.profusion = part
			"deadlypoison":
				stats.dot_more += (1.0 + part) / 0.85 - 1.0
				more *= 0.85
			"burstnova":
				stats.projectiles += 6
				stats.around = true
				more *= 1.0 - part
			"secondwind":
				stats.second = true
				stats.wait *= 1.0 + part
			"frozenspite": stats.spite = part
			"cannibalism": stats.gives["health_kill"] = part * (Net.local_hero.max_health() if is_instance_valid(Net.local_hero) else 100.0)
			"coldmastery": more *= 1.0 + Tuning.damage_per_gem_level * value
			"culling": stats.cull = part
			"execute": stats.finish = part
			"confluence": stats.each_ailment = part
			"stoicism": stats.stoic = part
			"livinglight": stats.living = part
			"shockcond": stats.conducts = part
			"demolisher": stats.armour_break = maxf(stats.armour_break, 0.08) * (1.0 + part)
			"armourboom":
				stats.armour_boom = part
				stats.armour_break = maxf(stats.armour_break, 0.12)
			"longfuse":
				more *= 1.0 + part
				stats.fuse = stats.fuse * 1.5 + 0.2
			"splintertotem":
				stats.most += 1
				more *= 1.0 - part
			"escalating":
				stats.life *= 1.3
				stats.speeds_up = part
			"hardytotem": stats.taken *= 1.0 - part
			"innervate": stats.innervates = value
			"ballistics":
				more *= 1.0 + part
				stats.speed *= 1.4
			"heavyproj":
				more *= 1.0 + part
				stats.speed *= 0.75
			"direstrike": stats.dire = part
			"precision": stats.gives["accuracy"] = stats.gives.get("accuracy", 0) + value
			"herbalism": stats.gives["potion"] = value
			"refraction": stats.gives["armour_elemental"] = value
			"mobility": stats.walk = minf(maxf(stats.walk, Tuning.attack_move_factor) * (1.0 + part), 1.15)
			"chaosmastery": more *= 1.0 + Tuning.damage_per_gem_level * value
			"acrimony": more *= 1.0 + part
			"muster":
				var kinds := {}
				if is_instance_valid(Net.local_hero):
					for minion: Node3D in Net.local_hero.my_minions():
						kinds[minion.kind] = true
				more *= 1.0 + part * maxi(kinds.size(), 1)
			"hulking":
				more *= 1.0 + part
				stats.taken /= 1.0 + part
				stats.pace *= 0.85
				stats.size *= 1.35
			"crazed": stats.crazed = part
			"loyalty": stats.loyal = part
			"splash": stats.splashes = part
			"infernal": stats.burns = part
			"ritualcurse":
				stats.blast *= 1.0 + part
				stats.delay *= 1.3
			"heightened": stats.strength *= 1.0 + part
			"hexbloom": stats.bloom = value
			"doom": stats.doom = part
			"cursedground": stats.ground = value
			"keeps": stats.keeps = part
			"profanity": stats.profanity = part
			"bigoffer":
				stats.life_cost += 0.1
				for stat: String in stats.gives:
					stats.gives[stat] = roundi(stats.gives[stat] * (1.0 + part))
			"withertouch": stats.withers = part
			"extraction":
				more *= 1.0 + part
				stats.life_cost += 0.05
			"clarity": stats.gives["mana_rate"] = value
			"horde":
				stats.most += 1
				more *= 1.0 - part
	stats.extra = _added(main_factor, tags)
	if stats.chaotic > 0.0:
		var dark: Array = stats.extra.get("chaos", [0.0, 1.0, 1.0])
		stats.extra["chaos"] = [dark[0] + stats.chaotic, dark[1], dark[2]]
	if brutal:
		for kind: String in stats.extra:
			stats.extra[kind][0] *= 0.5
	_infuse(stats, elements, infused)
	more *= Passives.damage_factor(true, element)
	if element != "" and element != "chaos":
		more *= elements * (1.0 + infused.get(element, 0.0))
	stats.mana *= 1.0 - Gear.total("mana_cheap") / 100.0
	stats.wait /= 1.0 + Gear.total("ready") / 100.0
	_add_tree(stats)
	more *= Gear.change_skill(spell, stats)
	match spell:
		"fireball": stats.projectiles += int(Gear.total("projectiles"))
		"spark": stats.projectiles += int(Gear.total("chain"))
		"comet":
			if Passives.has("sorceress_deep"):
				stats.fall = 0.5
				stats.blast *= 1.25
	match info.form:
		"minion", "tame", "spectre":
			if "Totem" in tags or "Orb" in tags:
				stats.every /= faster
			else:
				stats.most += int(Gear.total("minions"))
				stats.life *= 1.0 + Gear.total("minion_life") / 100.0
			if is_instance_valid(Net.local_hero):
				stats.health = Net.local_hero.max_health() * Tuning.minion_health * (1.0 + Gear.total("minion_health") / 100.0)
		"buff": stats.life *= 1.0 + Gear.total("buff_time") / 100.0
	if is_instance_valid(Net.local_hero) and "Minion" in tags:
		stats.health = Net.local_hero.max_health() * Tuning.minion_health * (1.0 + Gear.total("minion_health") / 100.0)
	stats.percent *= more
	stats.damage *= more
	stats.hurt = Gear.weapon_damage() * main_factor * (1.0 + Tuning.damage_per_gem_level * (level - 1))   # for what a curse does later
	return stats


## The added elements too. They are saved as a part of the main damage, so what makes that stronger must not count twice.
func _infuse(stats: Dictionary, elements: float, infused: Dictionary) -> void:
	if elements == 1.0 and infused.is_empty():
		return
	var main: float = elements * (1.0 + infused.get(stats.element, 0.0)) if stats.element in ["fire", "cold", "shock"] else 1.0
	for other: String in infused:
		stats.boost *= 1.25 if other == stats.element else 1.0
		for kind: String in stats.extra:
			if kind != other:
				stats.extra[kind][0] *= 1.0 - Tuning.support_infuse_less
		if other != stats.element:
			var old: Array = stats.extra.get(other, [0.0, 1.0, 1.0])
			stats.extra[other] = [old[0] + infused[other], old[1], old[2] * 1.25]
	for kind: String in stats.extra:
		stats.extra[kind][0] *= elements / main


## All the "increased" damage that counts for a skill with these tags, added up like in Path of Exile 2. 1.5 = 50% more.
func increases(tags: String, element: String) -> float:
	if "Minion" in tags or "Companion" in tags:
		return 1.0 + Gear.total("minion_damage") / 100.0
	var sum := Gear.total(element if element != "" else "phys")
	if "Attack" in tags:
		sum += Gear.total("attack")
	else:
		sum += Gear.total("spell")
	if element in ["fire", "cold", "shock"]:
		sum += Gear.total("elemental") + (Gear.total("elem_attack") if "Attack" in tags else 0.0)
	if "over time" in tags:
		sum += Gear.total("dot")
	return 1.0 + sum / 100.0


func _more_levels(tags: String, element: String) -> int:
	var sum := Gear.total("gem_level")
	if "Spell" in tags:
		sum += Gear.total("level_spell") + Gear.total("level_" + (element if element != "" else "phys"))
	for tag: String in ["Melee", "Projectile", "Minion"]:
		if tag in tags:
			sum += Gear.total("level_" + tag.to_lower())
	return int(sum)


## What the basic attack or a spell of the weapon in the hand counts as.
func own_tags() -> String:
	return "Spell" if Gear.weapon_type() in Gear.CASTER else "Attack"


## Added fire, cold and lightning damage of the gear. It counts like weapon damage of that element, so a skill with
## 200% of the weapon damage also deals 200% of it, and it grows with the bonus of its own element. Also the part of the damage
## gained as another element. Saved as a part of the main damage, so echoes and so on keep it in balance.
func _added(main_factor: float, tags: String) -> Dictionary:
	var extra := {}
	for element: String in ["fire", "cold", "shock", "chaos"]:
		var flat := Gear.total("add_" + element)
		var gain := Gear.total("gain_" + element) / 100.0
		if flat > 0.0 or gain > 0.0:
			var own := increases(tags, element) / main_factor
			var level: float = 1.0 + Tuning.hero_damage_per_level * (Progress.level - 1)
			extra[element] = [(flat * level / Gear.weapon_damage() + gain) * own,
					1.0 + Gear.total("build_" + element) / 100.0, Passives.ailment_strength(element)]
	return extra


## "+12 fire, +5 cold", or "" without added damage.
func extra_text(stats: Dictionary) -> String:
	var parts: Array[String] = []
	for element: String in stats.extra if stats.damage > 0.0 else {}:
		parts.append("+%s %s" % [Tuning.short(stats.damage * stats.extra[element][0]), "lightning" if element == "shock" else element])
	return ", ".join(parts)


## The numbers of the skill tree that change how something works, for skills and free attacks.
func _add_tree(stats: Dictionary) -> void:
	stats.blast *= 1.0 + Gear.total("area") / 100.0
	stats.splash *= 1.0 + Gear.total("area") / 100.0
	stats.reach *= 1.0 + Gear.total("reach") / 100.0
	stats.stun *= 1.0 + Gear.total("build_stun") / 100.0
	if stats.element != "":
		stats.power *= 1.0 + Gear.total("build_" + stats.element) / 100.0
		stats.boost *= Passives.ailment_strength(stats.element)
	if stats.form == "shot":
		stats.projectiles += int(Gear.total("shots"))
		stats.ricochet += int(Gear.total("ricochet"))
		stats.homing = maxf(stats.homing, Gear.total("homing"))
		stats.fork = stats.fork or Gear.total("fork") > 0.0
		stats.back = stats.back or Gear.total("back") > 0.0
	elif stats.form == "area":
		var again := Gear.total("again") / 100.0
		if again > 0.0:
			stats.again += again


## The free attack of the weapon in the hand.
func basic_stats(damage: float, time: float) -> Dictionary:
	var weapon: String = Gear.weapon_type()
	var stats := _fresh_stats(Tuning.basics[weapon])
	stats.id = SkillList.BASICS[weapon]
	stats.role = "basic"
	stats.form = "strike" if weapon in MELEE else "shot"
	stats.color = SkillList.BASIC_INFO[stats.id][3]
	_add_tree(stats)
	stats.damage = damage
	stats.time = time
	stats.extra = _added(increases(SkillList.BASIC_INFO[stats.id][1], stats.element), SkillList.BASIC_INFO[stats.id][1])
	return stats


## A skill that a rule of the tree or a buff casts, see triggers.gd. With the gem of that skill in a slot it has the level
## and the supports of the gem. Otherwise it has no supports and is as strong as your best gem.
func trigger_stats(does: Dictionary) -> Dictionary:
	if does.has("skill") and not socketed_skill(does.skill).is_empty():
		var own := spell_stats(does.skill, does)
		own.depth = 1
		return own
	var stats := _fresh_stats(does)
	stats.depth = 1
	if not does.has("color"):
		stats.color = {"fire": Color(1.0, 0.5, 0.12), "cold": Color(0.6, 0.88, 1.0), "shock": Color(0.65, 0.62, 1.0)}.get(stats.element, Color(0.85, 0.7, 1.0))
	stats.damage *= Gear.weapon_damage() * increases(own_tags(), stats.element) * Passives.damage_factor(true, stats.element) \
			* (1.0 + Tuning.damage_per_gem_level * (best_gem() - 1))
	stats.extra = _added(increases(own_tags(), stats.element), own_tags())
	stats.blast *= 1.0 + Gear.total("area") / 100.0
	if stats.element != "":
		stats.boost = Passives.ailment_strength(stats.element)
	if stats.form == "minion" and is_instance_valid(Net.local_hero):
		stats.damage *= 1.0 + Gear.total("minion_damage") / 100.0
		stats.health = Net.local_hero.max_health() * Tuning.minion_health
	return stats


func best_gem() -> int:
	var best := 1
	for skill: Dictionary in skill_slots:
		best = maxi(best, skill.get("level", 1))
	return best


# --- Drops ---

## Which gem a dead monster leaves, {} = nothing. The very first one is always a skill gem.
func roll_drop(monster_level: int, luck := 1.0) -> Dictionary:
	if _has_no_spell() and get_tree().get_nodes_in_group("loot").is_empty():
		gem_dropped = true
		return {"kind": "raw_skill", "id": "", "level": 1}
	var roll := randf()
	var map := Tuning.map_kills(monster_level)
	var supports: float = Tuning.gems_support_per_map / map * Net.mod("supports")
	if roll < supports * luck:
		gem_dropped = true
		return _raw_support(monster_level)
	if roll < (supports + Tuning.gems_skill_per_map / map) * luck:
		gem_dropped = true
		return _raw_skill(monster_level)
	return {}


## The tier follows the level of the monster, with the same chances as for gear.
func _raw_support(monster_level: int) -> Dictionary:
	return {"kind": "raw_support", "id": "", "level": Gear.roll_tier(monster_level)}


func _raw_skill(monster_level: int) -> Dictionary:
	var usual := 1 + int((monster_level - 1) / Tuning.gem_level_every)
	return {"kind": "raw_skill", "id": "", "level": clampi(usual + randi_range(-1, 1), 1, MAX_LEVEL)}


## A boss drops gear, shards, and a gem for certain if none dropped in this map.
func boss_drops(boss_level: int) -> Array:
	var drops := []
	for i in Tuning.boss_gear:
		var rarity := 2 if i == 0 or randf() < Tuning.boss_rare_chance else 1
		drops.append(Gear.make(Gear.SLOTS.pick_random(), rarity, boss_level))
	drops.append(_shards(Tuning.boss_shards))
	if not _has_no_spell() and _skill_gems() < 4:
		drops.append(_raw_skill(boss_level))   # until the hero has a skill for everything
	elif not gem_dropped or randf() < Tuning.boss_gem_chance:
		if _has_no_spell() or randf() < 0.5:
			drops.append(_raw_skill(boss_level))
		else:
			drops.append(_raw_support(boss_level))
	gem_dropped = true
	if boss_level >= Tuning.legendary_from and randf() < Tuning.boss_legendary_chance * Net.mod("legendary"):
		drops.append(Gear.any_legendary(boss_level))
	return drops


func chest_drops(level: int, golden: bool) -> Array:
	var drops := []
	if golden:
		drops.append(Gear.make(Gear.SLOTS.pick_random(), 2, level))
	elif randf() < Tuning.chest_gear_chance:
		drops.append(Gear.make(Gear.SLOTS.pick_random(), 1 if randf() < 0.75 else 2, level))
	if drops.is_empty() or randf() < Tuning.chest_extra_shard:
		drops.append(_shards(1))
	if randf() < Tuning.chest_gem_chance:
		gem_dropped = true
		drops.append(_raw_skill(level) if randf() < 0.35 else _raw_support(level))
	return drops


func roll_shards(monster_level: int, luck := 1.0) -> Dictionary:
	if randf() >= Tuning.shards_per_map * luck / Tuning.map_kills(monster_level):
		return {}
	return _shards(1)


func _shards(count: int) -> Dictionary:
	return {"kind": "shards", "id": "", "level": 1, "count": count}


func _has_no_spell() -> bool:
	for skill: Dictionary in skill_slots:
		if not skill.is_empty():
			return false
	for item: Dictionary in bag:
		if not item.is_empty() and item.kind in ["skill", "raw_skill"]:
			return false
	return true


func _skill_gems() -> int:
	var count := 0
	for item: Dictionary in skill_slots + bag:
		if item.get("supports", null) != null or item.get("kind", "") in ["skill", "raw_skill"]:
			count += item.get("count", 1)
	return count
