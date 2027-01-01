extends RefCounted
## All legendary items. Each has one power that no other item has, and random stats like a rare one, so it can be crafted.
## slot: where it is worn. for: the class it belongs to, "" = everybody.
## A power has one or more of these:
##   gives: numbers added like those of gear and skill tree (names in stat_texts.gd), and
##          gem_level (skills count as higher level), blood (skills cost health), gamble (random damage)
##   skills: changes one skill: {skill: {"more": % damage, "size": % bigger, "wait": % of the cooldown, or any number of its stats}}
##   does: a rule that makes one thing start another, see triggers.gd
##   key: works like this big node of the skill tree
## How often they drop is in game.cfg (legendary_...).

const COLOR := Color(1.0, 0.52, 0.08)

const ITEMS := {
	# --- For everybody ---
	"feast": {"name": "The Last Feast", "slot": "belt", "for": "", "text": "Each elite or boss you kill gives you one of its gifts for 15 seconds: strength, speed, luck, stone skin or more projectiles.",
			"does": {"on": "kill", "if": "elite", "pause": 0.0, "do": "gift", "life": 15.0}},
	"gambler": {"name": "Gambler's Grip", "slot": "gloves", "for": "", "text": "Every hit deals between 30% and 210% of its damage. Only luck decides.",
			"gives": {"gamble": 1}},
	"ashwalker": {"name": "Ashwalkers", "slot": "boots", "for": "", "text": "The ground burns where you walk.",
			"does": {"on": "walk", "do": "cast", "form": "area", "look": "burning", "element": "fire", "ticks": 6, "every": 0.4, "blast": 1.7, "damage": 0.35, "knockback": 0.0}},
	"winter": {"name": "Winter's Wake", "slot": "boots", "for": "", "text": "A ring of frost bursts around you at the end of every roll.",
			"does": {"on": "roll", "do": "cast", "skill": "nova", "form": "ring", "element": "cold", "damage": 1.6, "blast": 3.8, "power": 2.5}},
	"whisper": {"name": "Whispering Band", "slot": "ring", "for": "", "text": "When you use a skill, there is a 25% chance that another one of your attack skills is cast too, for free.",
			"does": {"on": "cast", "chance": 0.25, "pause": 0.4, "do": "free"}},
	"moonwell": {"name": "Moonwell Ring", "slot": "ring", "for": "", "text": "40% of the damage you take is paid with mana, as long as you have some. You have 30% more mana.",
			"gives": {"mana_percent": 30}, "key": "sorceress_skin"},
	"blood": {"name": "Blood Oath", "slot": "amulet", "for": "", "text": "Your skills cost life instead of mana, and you deal 25% more damage.",
			"gives": {"blood": 1, "all_damage": 25}},
	"elder": {"name": "Elder Knot", "slot": "amulet", "for": "", "text": "All your skills count as 4 levels higher.",
			"gives": {"gem_level": 4}},
	"mountain": {"name": "Heart of the Mountain", "slot": "chest", "for": "", "text": "You have 60% more life. But potions give 50% less.",
			"gives": {"health_percent": 60, "potion": -50}},
	"bramble": {"name": "Bramble Coat", "slot": "chest", "for": "", "text": "When you are hit, 14 thorns fly out in all directions.",
			"does": {"on": "hurt", "pause": 0.5, "do": "cast", "form": "shot", "look": "bone", "big": 0.6, "projectiles": 14, "around": true, "damage": 1.6, "range": 8.0, "pierce": 2}},
	"stars": {"name": "Crown of Restless Stars", "slot": "helmet", "for": "", "text": "Every 10 seconds you get another gift for 10 seconds: strength, speed, luck, stone skin or more projectiles.",
			"does": {"on": "time", "pause": 9.9, "do": "gift", "life": 10.0}},
	"tyrant": {"name": "Tyrant's Crown", "slot": "helmet", "for": "", "text": "Every 6th hit on an elite or a boss pulls all monsters to it. You deal 25% more damage to elites and bosses.",
			"gives": {"elite": 25},
			"does": {"on": "hit", "if": "elite", "nth": 6, "pause": 2.0, "do": "cast", "form": "area", "look": "wave", "damage": 1.2, "blast": 7.0, "knockback": -14.0, "color": Color(1.0, 0.7, 0.25)}},
	"executioner": {"name": "Executioner's Cord", "slot": "belt", "for": "", "text": "Monsters with less than 15% life die at once when you hit them. Not bosses.",
			"key": "shadow_cruel"},
	"bell": {"name": "The Hollow Bell", "slot": "gloves", "for": "", "text": "Every 6th kill rings a bell: a huge wave hits everything around the dead monster.",
			"does": {"on": "kill", "nth": 6, "pause": 0.0, "do": "cast", "form": "area", "look": "spirit", "damage": 3.0, "blast": 5.0, "knockback": 10.0}},

	# --- Sorceress ---
	"cinderfall": {"name": "Cinderfall", "slot": "weapon", "for": "sorceress", "text": "Fireball throws 2 more balls of fire, and they explode 20% bigger.",
			"skills": {"fireball": {"projectiles": 2, "size": 20}}},
	"starcaller": {"name": "Starcaller's Hood", "slot": "helmet", "for": "sorceress", "text": "Comet drops 3 comets next to each other.",
			"skills": {"comet": {"cascade": true}}},
	"stormthread": {"name": "Stormthread Gloves", "slot": "gloves", "for": "sorceress", "text": "Spark throws 4 more sparks and deals 30% more damage.",
			"skills": {"spark": {"projectiles": 4, "more": 30}}},
	"icebound": {"name": "Icebound Heart", "slot": "amulet", "for": "sorceress", "text": "Ice Nova also throws 8 lances of ice in all directions.",
			"does": {"on": "cast", "of": ["nova"], "do": "cast", "form": "shot", "look": "lance", "element": "cold", "damage": 1.4, "projectiles": 8, "around": true, "speed": 26.0, "range": 13.0, "cold_bonus": 0.6, "from_hero": true}},
	"riftstep": {"name": "Riftstep Slippers", "slot": "boots", "for": "sorceress", "text": "Blink is ready 40% sooner, and lightning strikes from the place where you land.",
			"skills": {"blink": {"wait": 60}},
			"does": {"on": "move", "do": "cast", "form": "chain", "element": "shock", "damage": 1.5, "jumps": 3}},

	# --- Duelist ---
	"worldsplitter": {"name": "Worldsplitter", "slot": "weapon", "for": "duelist", "text": "When Cyclone or Perforate hits, 4 quakes break out around the monster.",
			"does": {"on": "hit", "of": ["cyclone", "perforate"], "pause": 1.2, "do": "cast", "form": "area", "look": "quake", "ring_of": 4, "blast": 2.4, "damage": 1.0, "later": 0.2}},
	"warlord": {"name": "Warlord's Shell", "slot": "chest", "for": "duelist", "text": "War Cry is ready 40% sooner and throws 12 burning rocks in all directions.",
			"skills": {"cry": {"wait": 60}},
			"does": {"on": "cast", "of": ["cry"], "do": "cast", "form": "shot", "look": "rock", "element": "fire", "blast": 1.6, "damage": 2.0, "projectiles": 12, "around": true, "range": 9.0, "speed": 15.0, "from_hero": true}},
	"butcher": {"name": "Butcher's Fists", "slot": "gloves", "for": "duelist", "text": "Every 3rd Sword Swing sends a wave of burning rock along the ground.",
			"does": {"on": "basic", "of": ["sword"], "nth": 3, "do": "cast", "form": "line", "look": "fissure", "element": "fire", "steps": 6, "blast": 1.5, "damage": 1.8}},
	"avalanche": {"name": "Boots of the Falling Mountain", "slot": "boots", "for": "duelist", "text": "Leap Slam hits a 35% bigger area, and pulls all monsters around to the place where you land.",
			"skills": {"leap": {"size": 35}},
			"does": {"on": "move", "do": "cast", "form": "area", "look": "wave", "damage": 0.5, "blast": 7.5, "knockback": -16.0, "later": 0.3, "color": Color(1.0, 0.6, 0.35)}},
	"redfury": {"name": "Ring of Red Fury", "slot": "ring", "for": "duelist", "text": "Every 8th kill makes all your hits critical for 4 seconds.",
			"does": {"on": "kill", "nth": 8, "pause": 0.0, "do": "gain", "life": 4.0, "gives": {"crit": 100}}},

	# --- Ranger ---
	"skyripper": {"name": "Skyripper", "slot": "weapon", "for": "ranger", "text": "Snipe shoots 2 more arrows, and lightning jumps from the monsters it hits.",
			"skills": {"snipe": {"projectiles": 2}},
			"does": {"on": "hit", "of": ["snipe"], "pause": 0.4, "do": "cast", "form": "chain", "element": "shock", "damage": 1.6, "jumps": 3}},
	"rainmaker": {"name": "Rainmaker", "slot": "gloves", "for": "ranger", "text": "Lightning Rod drops 2 more rods, and their bursts are 20% bigger.",
			"skills": {"rod": {"projectiles": 2, "size": 20}}},
	"falcon": {"name": "Eye of the Falcon", "slot": "helmet", "for": "ranger", "text": "Every 5th Quick Shot becomes a free Snipe.",
			"does": {"on": "basic", "of": ["arrow"], "nth": 5, "do": "cast", "skill": "snipe", "form": "shot", "look": "arrow", "big": 1.7, "damage": 4.0, "speed": 42.0, "range": 22.0}},
	"windrunner": {"name": "Windrunners", "slot": "boots", "for": "ranger", "text": "While you run, arrows fly out by themselves and look for a monster.",
			"does": {"on": "walk", "do": "cast", "form": "shot", "look": "arrow", "projectiles": 2, "around": true, "homing": 420.0, "damage": 1.1, "speed": 20.0, "range": 15.0}},
	"stormquiver": {"name": "Storm in a Bottle", "slot": "amulet", "for": "ranger", "text": "The lightning of Lightning Arrow jumps to 4 more monsters. Lightning Arrow deals 30% more damage.",
			"skills": {"lightningarrow": {"strikes": 4, "more": 30}}},

	# --- Mercenary ---
	"dragonmouth": {"name": "Dragonmouth", "slot": "weapon", "for": "mercenary", "text": "The shards of Permafrost Bolts have a 35% chance to explode in fire.",
			"does": {"on": "hit", "of": ["permafrost"], "chance": 0.35, "pause": 0.05, "do": "cast", "form": "area", "look": "boom", "element": "fire", "damage": 1.3, "blast": 2.2}},
	"siegemaster": {"name": "Siegemaster's Helm", "slot": "helmet", "for": "mercenary", "text": "Explosive Grenade throws 2 more grenades, and they explode 30% wider.",
			"skills": {"grenade": {"projectiles": 2, "size": 30}}},
	"powder": {"name": "Powder Hands", "slot": "gloves", "for": "mercenary", "text": "You throw 3 Explosive Grenades at once, next to each other.",
			"skills": {"grenade": {"cascade": true}}},
	"cinderjump": {"name": "Cinderjump Boots", "slot": "boots", "for": "mercenary", "text": "After Rocket Jump, 5 grenades explode around the place where you land.",
			"does": {"on": "move", "do": "cast", "skill": "grenade", "form": "area", "look": "boom", "element": "fire", "ring_of": 5, "blast": 2.3, "damage": 1.7, "later": 0.3}},
	"earthbreaker": {"name": "Earthbreaker Belt", "slot": "belt", "for": "mercenary", "text": "High Velocity Rounds make a huge explosion when they hit.",
			"does": {"on": "hit", "of": ["velocity"], "pause": 0.2, "do": "cast", "form": "area", "look": "boom", "element": "fire", "damage": 3.0, "blast": 3.8, "knockback": 12.0}},

	# --- Shadow ---
	"widow": {"name": "Widow's Kiss", "slot": "weapon", "for": "shadow", "text": "Viper Strike hits 2 more monsters, and its poison is twice as strong.",
			"skills": {"viper": {"targets": 2, "poison": 0.9}}},
	"thousand": {"name": "Thousand Cuts", "slot": "gloves", "for": "shadow", "text": "Fan of Knives throws 6 more knives, and all of them fly back to you and hit again.",
			"skills": {"knives": {"projectiles": 6, "back": true, "fan": -13.5}}},
	"shadowmail": {"name": "Shadowmail", "slot": "chest", "for": "shadow", "text": "When you are hit you fade into the shadows: for 2.5 seconds 60% of all hits miss you, and you have 30% more critical chance. Once every 6 seconds.",
			"does": {"on": "hurt", "pause": 6.0, "do": "gain", "life": 2.5, "gives": {"dodge": 60, "crit": 30}}},
	"nightfall": {"name": "Nightfall Boots", "slot": "boots", "for": "shadow", "text": "Each kill has a 40% chance to make Shadow Step ready at once. Shadow Step deals 50% more damage.",
			"skills": {"step": {"more": 50}},
			"does": {"on": "kill", "chance": 0.4, "do": "ready"}},
	"plague": {"name": "Plaguebearer's Ring", "slot": "ring", "for": "shadow", "text": "Poison Flask makes a 40% bigger cloud. When a poisoned monster dies, the poison jumps to all others around it.",
			"skills": {"flask": {"size": 40}},
			"does": {"on": "kill", "if": "poisoned", "do": "spread", "blast": 4.5, "damage": 2.5}},

	# --- Witch ---
	"gravecaller": {"name": "Gravecaller", "slot": "weapon", "for": "witch", "text": "You can have 3 more Skeletal Arsonists, and 3 come at once.",
			"skills": {"arsonist": {"most": 3, "count": 1}}},
	"deadking": {"name": "Mask of the Dead King", "slot": "helmet", "for": "witch", "text": "Every 6th hit of your minions explodes.",
			"does": {"on": "hit", "of": ["minion"], "nth": 6, "do": "cast", "form": "area", "look": "spirit", "damage": 4.0, "blast": 3.0}},
	"gravebloom": {"name": "Gravebloom Gloves", "slot": "gloves", "for": "witch", "text": "When one of your minions falls or its time is over, 4 souls fly out and hunt monsters. Minions deal 20% more damage.",
			"gives": {"minion_damage": 20},
			"does": {"on": "expire", "pause": 0.05, "do": "cast", "form": "shot", "look": "wisp", "element": "cold", "projectiles": 4, "around": true, "homing": 420.0, "damage": 1.8, "speed": 13.0}},
	"lantern": {"name": "Soul Lantern", "slot": "amulet", "for": "witch", "text": "Every Essence Drain or Bonestorm is followed by 3 souls that hunt monsters.",
			"does": {"on": "cast", "of": ["drain", "bonestorm"], "do": "cast", "form": "shot", "look": "wisp", "element": "cold", "projectiles": 3, "fan": 50.0, "homing": 420.0, "damage": 1.5, "speed": 15.0, "range": 16.0, "from_hero": true}},
	"ossuary": {"name": "The Ossuary", "slot": "chest", "for": "witch", "text": "You take 4% less damage for each of your minions, and they take 40% less damage.",
			"gives": {"minion_guard": 40}, "key": "witch_living"},
	# --- Warrior ---
	"mountainfist": {"name": "Mountainfist", "slot": "weapon", "for": "warrior", "text": "Boneshatter's shockwave is 40% bigger, and it deals 30% more damage.",
			"skills": {"boneshatter": {"size": 40, "more": 30}}},
	"emberplate": {"name": "Emberplate", "slot": "chest", "for": "warrior", "text": "When you are hit, the ground around you explodes in fire.",
			"does": {"on": "hurt", "pause": 1.2, "do": "cast", "form": "area", "look": "boom", "element": "fire", "damage": 2.2, "blast": 3.4, "knockback": 10.0}},
	"quakestep": {"name": "Quakestep", "slot": "boots", "for": "warrior", "text": "While you run, the ground cracks behind you.",
			"does": {"on": "walk", "do": "cast", "form": "area", "look": "quake", "damage": 1.2, "blast": 2.0, "from_hero": true}},
	"hornofwar": {"name": "Horn of War", "slot": "amulet", "for": "warrior", "text": "Infernal Cry and War Cry last 60% longer, and you deal 10% more damage.",
			"gives": {"buff_time": 60, "all_damage": 10}},
	"stonegrip": {"name": "Stonegrip", "slot": "gloves", "for": "warrior", "text": "Every 3rd Mace Swing sends a crack through the ground.",
			"does": {"on": "basic", "of": ["maul"], "nth": 3, "do": "cast", "form": "line", "look": "fissure", "steps": 6, "blast": 1.5, "damage": 1.8}},

	# --- Huntress ---
	"stormtalon": {"name": "Stormtalon", "slot": "weapon", "for": "huntress", "text": "Lightning Spear sends 4 more bolts and deals 20% more damage.",
			"skills": {"lightningspear": {"strikes": 4, "more": 20}}},
	"windmask": {"name": "Mask of the Wind", "slot": "helmet", "for": "huntress", "text": "Twister throws 1 more twister, and they are 25% stronger.",
			"skills": {"twister": {"projectiles": 1, "more": 25}}},
	"packmother": {"name": "Packmother's Collar", "slot": "amulet", "for": "huntress", "text": "Your companion deals 60% more damage and takes 25% less.",
			"gives": {"minion_damage": 60, "minion_guard": 25}},
	"galefeet": {"name": "Galefeet", "slot": "boots", "for": "huntress", "text": "When you land after a movement skill, 3 twisters fly out.",
			"does": {"on": "move", "do": "cast", "form": "shot", "look": "twister", "projectiles": 3, "around": true, "speed": 7.0, "range": 13.0, "pierce": 999, "rehit": 0.45, "wander": 2.0, "catch": 1.0, "damage": 0.9}},
	"skewer": {"name": "Skewer", "slot": "gloves", "for": "huntress", "text": "Every 4th Spear Thrust throws 3 spears.",
			"does": {"on": "basic", "of": ["jab"], "nth": 4, "do": "cast", "form": "shot", "look": "spear", "element": "shock", "projectiles": 3, "fan": 14.0, "damage": 1.6, "speed": 27.0, "range": 15.0, "pierce": 2}},

	# --- Monk ---
	"thousandbells": {"name": "Thousand Bells", "slot": "weapon", "for": "monk", "text": "You can have 1 more Tempest Bell, and they ring 30% harder.",
			"skills": {"bell": {"most": 1, "more": 30}}},
	"icehands": {"name": "Hands of Winter", "slot": "gloves", "for": "monk", "text": "Ice Strike also throws 2 lances of ice.",
			"does": {"on": "cast", "of": ["icestrike"], "do": "cast", "form": "shot", "look": "lance", "element": "cold", "projectiles": 2, "fan": 20.0, "damage": 0.8, "speed": 26.0, "range": 12.0, "from_hero": true}},
	"flickerstep": {"name": "Flickerstep", "slot": "boots", "for": "monk", "text": "Flicker Strike hits 3 more times.",
			"skills": {"flicker": {"count": 3}}},
	"stillwater": {"name": "Stillwater", "slot": "ring", "for": "monk", "text": "Every 10th hit heals 8% of your life.",
			"does": {"on": "hit", "nth": 10, "pause": 0.0, "do": "heal", "amount": 8}},
	"cyclonesash": {"name": "Cyclone Sash", "slot": "belt", "for": "monk", "text": "Whirling Assault is 30% wider and ends in a ring of frost.",
			"skills": {"whirlassault": {"size": 30}},
			"does": {"on": "move", "do": "cast", "skill": "nova", "form": "ring", "element": "cold", "damage": 2.0, "blast": 3.6, "power": 2.5}},

	# --- Druid ---
	"elderroot": {"name": "Elderroot", "slot": "weapon", "for": "druid", "text": "Entangle is 40% wider and deals 40% more damage.",
			"skills": {"entangle": {"size": 40, "more": 40}}},
	"stormcrown": {"name": "Crown of Storms", "slot": "helmet", "for": "druid", "text": "Thunderstorm is 30% bigger and strikes 30% harder.",
			"skills": {"thunderstorm": {"size": 30, "more": 30}}},
	"bearskin": {"name": "Bearskin", "slot": "chest", "for": "druid", "text": "Rampage is 25% bigger, and you take 10% less damage.",
			"gives": {"guard": 10}, "skills": {"rampage": {"size": 25}}},
	"tarclaws": {"name": "Tar Claws", "slot": "gloves", "for": "druid", "text": "Oil Barrage spits 2 more times at once.",
			"skills": {"oil": {"projectiles": 2}}},
	"moonstone": {"name": "Moonstone", "slot": "amulet", "for": "druid", "text": "Every 5th hit calls a beam of moonlight, also without Lunar Blessing.",
			"does": {"on": "hit", "nth": 5, "pause": 0.1, "do": "cast", "form": "area", "look": "moon", "element": "cold", "damage": 2.0, "blast": 2.0}},
}

## What shrines, The Last Feast and the Crown of Restless Stars can give: [text, numbers, a rule or {}, color].
const GIFTS := [
	["Strength: 35% more damage", {"all_damage": 35}, {}, Color(1.0, 0.35, 0.25)],
	["Speed: everything is 30% faster", {"attack_speed": 30, "cast_speed": 30, "move_speed": 25, "minion_speed": 30}, {}, Color(1.0, 0.85, 0.30)],
	["Luck: 40% more critical chance", {"crit": 40}, {}, Color(0.45, 1.0, 0.45)],
	["Stone skin: 30% less damage taken", {"guard": 30, "health_regen": 10}, {}, Color(0.65, 0.68, 0.80)],
	["Splitting: 2 more projectiles, 25% bigger blasts", {"shots": 2, "area": 25}, {}, Color(0.75, 0.50, 1.0)],
	["Storm: lightning flies from you to monsters", {}, {"on": "time", "do": "cast", "form": "shot", "look": "ball", "element": "shock", "projectiles": 6, "around": true,
			"homing": 420.0, "damage": 1.6, "speed": 17.0, "range": 14.0}, Color(0.45, 0.60, 1.0)],
]


static func of_class(id: String) -> Array:
	return ITEMS.keys().filter(func(one: String) -> bool: return ITEMS[one]["for"] == id)
