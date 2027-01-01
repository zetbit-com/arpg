extends Node
## ALL GAME NUMBERS LIVE HERE. Distances are in metres, times in seconds.

# --- Hero ---
var hero_health := 100.0
var hero_mana := 60.0
var hero_health_per_level := 8.0
var hero_mana_per_level := 1.5
var hero_damage_per_level := 0.03    # all damage grows 3% with every hero level
## The class decides the first weapon.
var classes := {
	"mage": {"name": "Mage", "weapon": "staff", "color": Color(0.22, 0.42, 0.85), "bonus": {"mana_percent": 15},
			"about": "Staff. Fire, ice and lightning from a distance. Fragile, but nothing stands for long."},
	"warrior": {"name": "Warrior", "weapon": "sword", "color": Color(0.78, 0.20, 0.17), "bonus": {"health_percent": 25, "guard": 12},
			"about": "Sword. Breaks the ground and jumps into the middle of them. Takes a lot of damage."},
	"ranger": {"name": "Ranger", "weapon": "bow", "color": Color(0.36, 0.60, 0.22), "bonus": {"move_speed": 6, "crit": 5},
			"about": "Bow. Quick feet and many arrows, from far away."},
	"hunter": {"name": "Hunter", "weapon": "crossbow", "color": Color(0.80, 0.50, 0.20), "bonus": {"health_percent": 8, "area": 8},
			"about": "Crossbow. Grenades, ballistas and big explosions."},
	"assassin": {"name": "Assassin", "weapon": "dagger", "color": Color(0.27, 0.42, 0.40), "bonus": {"crit": 8, "dodge": 10, "guard": 6},
			"about": "Dagger. Poison, critical hits and a dash through everything."},
	"summoner": {"name": "Summoner", "weapon": "sceptre", "color": Color(0.45, 0.24, 0.62), "bonus": {"mana_percent": 10, "minion_damage": 10},
			"about": "Sceptre. Skeletons fight for you while you throw bones and souls."},
}
var start_weapon_damage := 10
var weapon_drop_same := 0.8          # chance that a dropped weapon is the type you use

# --- Levels ---
var max_level := 60
# Experience for the next level, about one map (its monsters, and 10 for the boss).
# Values at level 1, 10, 20, 30, 40, 50 and 60.
var kills_for_level := [39.0, 50.0, 70.0, 77.0, 103.0, 114.0, 140.0]
var armour_base := 50.0              # armour / (armour + base + per level) = part of the damage that is blocked
var armour_per_level := 8.0
var mana_regen := 3.0                # mana that comes back each second

# --- Potions (1 = health, 2 = mana) ---
var potion_uses := 3.0               # how many you can carry of each
var potion_health := 0.5             # how much one gives back, 0.5 = half of the full bar
var potion_mana := 0.65
var potion_time := 0.8               # it works over this many seconds
var potion_per_kill := 0.25          # 0.25 = four kills refill one potion
var potion_per_second := 0.04        # 0.04 = one potion every 25 seconds

# --- Skills ---
# damage: 2.0 = 200% of the weapon damage. time: between two casts. wait: before the same skill can be used again.
# blast: radius. The texts and colors are in skill_list.gd.
## The free attack of each weapon.
var basics := {
	"staff": {"damage": 1.0, "time": 0.42, "speed": 19.0, "range": 16.0, "look": "ball", "knockback": 4.0},
	"sword": {"damage": 1.0, "time": 0.38, "reach": 2.8, "angle": 130.0, "knockback": 7.0},
	"bow": {"damage": 1.05, "time": 0.42, "speed": 27.0, "range": 17.0, "look": "arrow", "knockback": 3.0},
	"crossbow": {"damage": 1.3, "time": 0.54, "speed": 30.0, "range": 16.0, "look": "quarrel", "knockback": 8.0},
	"dagger": {"damage": 0.85, "time": 0.27, "reach": 2.5, "angle": 85.0, "knockback": 3.0},
	"sceptre": {"damage": 0.95, "time": 0.42, "speed": 15.0, "range": 16.0, "look": "wisp", "homing": 160.0, "knockback": 3.0},
}
var skills := {
	# Mage
	"fireball": {"damage": 2.0, "mana": 15.0, "time": 0.4, "blast": 2.0, "speed": 19.0, "range": 16.0, "catch": 1.0, "knockback": 8.0, "look": "ball"},
	"lightning": {"damage": 1.5, "mana": 14.0, "time": 0.45, "jumps": 3, "knockback": 3.0},
	"comet": {"damage": 4.2, "mana": 30.0, "time": 0.95, "blast": 2.8, "range": 13.0, "knockback": 5.0},
	"frost": {"damage": 1.4, "mana": 20.0, "time": 0.5, "blast": 4.2, "power": 2.0, "knockback": 3.0},
	"lance": {"damage": 2.4, "mana": 14.0, "time": 0.5, "speed": 30.0, "range": 17.0, "look": "lance", "cold_bonus": 0.6, "knockback": 5.0},
	"surge": {"mana": 25.0, "time": 0.35, "life": 9.0, "wait": 14.0, "gives": {"cast_speed": 30, "mana_regen": 4},
			"does": {"on": "cast", "nth": 3, "do": "cast", "form": "shot", "look": "ball", "projectiles": 3, "fan": 40.0, "homing": 260.0, "damage": 0.6}},
	"blink": {"damage": 1.6, "mana": 16.0, "time": 0.2, "blast": 2.6, "wait": 2.2, "range": 10.0, "style": "blink", "look": "shock"},
	# Warrior
	"breaker": {"damage": 4.4, "mana": 12.0, "time": 0.6, "reach": 3.2, "angle": 80.0, "targets": 1, "splash": 2.4, "windup": 0.14, "knockback": 10.0},
	"quake": {"damage": 1.6, "mana": 18.0, "time": 0.6, "blast": 3.4, "ahead": 2.0, "again": 1.3, "again_wait": 1.1, "delay": 0.12, "knockback": 4.0, "look": "quake"},
	"fissure": {"damage": 2.1, "mana": 15.0, "time": 0.5, "blast": 1.5, "steps": 7, "knockback": 5.0, "look": "fissure"},
	"cry": {"mana": 20.0, "time": 0.4, "life": 10.0, "wait": 15.0, "gives": {"all_damage": 25, "guard": 20},
			"does": {"on": "hit", "of": ["strike"], "nth": 3, "do": "cast", "form": "area", "look": "wave", "blast": 3.0, "damage": 0.9}},
	"leap": {"damage": 2.3, "mana": 13.0, "time": 0.2, "blast": 3.0, "wait": 2.2, "range": 10.0, "style": "leap", "fly": 0.42, "high": 3.0, "knockback": 7.0, "look": "quake"},
	# Ranger
	"snipe": {"damage": 3.9, "mana": 15.0, "time": 0.75, "speed": 38.0, "range": 20.0, "pierce": 20, "look": "arrow", "big": 1.7, "knockback": 9.0},
	"rain": {"damage": 0.55, "mana": 20.0, "time": 0.55, "blast": 3.2, "range": 14.0, "ticks": 8, "every": 0.25, "delay": 0.35, "look": "rain", "knockback": 0.0},
	"static": {"damage": 1.5, "mana": 13.0, "time": 0.42, "speed": 27.0, "range": 17.0, "strikes": 3, "look": "arrow", "knockback": 3.0},
	"wind": {"mana": 22.0, "time": 0.3, "life": 10.0, "wait": 15.0, "gives": {"attack_speed": 20, "cast_speed": 20, "move_speed": 20, "shots": 1}},
	"vault": {"damage": 1.1, "mana": 14.0, "time": 0.2, "wait": 2.2, "range": 7.0, "style": "vault", "fly": 0.34, "high": 1.6, "projectiles": 5, "fan": 14.0,
			"speed": 25.0, "power": 2.5, "look": "arrow", "knockback": 6.0},
	# Hunter
	"siege": {"damage": 6.0, "mana": 16.0, "time": 0.8, "speed": 34.0, "range": 18.0, "look": "quarrel", "big": 1.8, "knockback": 16.0},
	"scatter": {"damage": 0.85, "mana": 14.0, "time": 0.5, "speed": 30.0, "range": 9.0, "projectiles": 7, "fan": 7.0, "look": "quarrel", "big": 0.6, "knockback": 6.0},
	"grenade": {"damage": 2.9, "mana": 16.0, "time": 0.5, "blast": 2.7, "range": 13.0, "delay": 0.5, "look": "grenade", "knockback": 9.0},
	"ballista": {"damage": 0.95, "mana": 24.0, "time": 0.4, "life": 14.0, "most": 2, "count": 1, "range": 11.0, "every": 0.55, "speed": 30.0, "look": "ballista", "wait": 1.0},
	"rounds": {"mana": 22.0, "time": 0.3, "life": 9.0, "wait": 14.0, "gives": {"fire": 15},
			"does": {"on": "hit", "of": ["shot"], "pause": 0.12, "do": "cast", "form": "area", "look": "boom", "element": "fire", "blast": 1.9, "damage": 0.7}},
	"rocket": {"damage": 1.6, "mana": 14.0, "time": 0.2, "blast": 2.8, "wait": 2.4, "range": 11.0, "style": "rocket", "fly": 0.48, "high": 3.4, "knockback": 10.0, "look": "boom"},
	# Assassin
	"viper": {"damage": 1.5, "mana": 9.0, "time": 0.34, "reach": 2.8, "angle": 90.0, "targets": 1, "windup": 0.06, "poison": 0.9, "knockback": 2.0},
	"knives": {"damage": 1.0, "mana": 15.0, "time": 0.48, "speed": 24.0, "range": 9.0, "projectiles": 10, "fan": 36.0, "pierce": 1, "look": "knife", "knockback": 4.0},
	"flask": {"damage": 0.45, "mana": 18.0, "time": 0.5, "blast": 3.0, "range": 12.0, "ticks": 9, "every": 0.4, "delay": 0.4, "poison": 0.4, "look": "cloud", "knockback": 0.0},
	"shade": {"mana": 20.0, "time": 0.25, "life": 8.0, "wait": 14.0, "gives": {"dodge": 35, "crit": 20, "move_speed": 15}},
	"step": {"damage": 2.4, "mana": 10.0, "time": 0.12, "wait": 1.6, "range": 9.0, "style": "dash", "fly": 0.15, "knockback": 2.0},
	# Summoner
	"spear": {"damage": 2.7, "mana": 13.0, "time": 0.48, "speed": 28.0, "range": 17.0, "pierce": 2, "look": "bone", "knockback": 5.0},
	"raise": {"damage": 0.45, "mana": 22.0, "time": 0.5, "life": 30.0, "most": 5, "count": 2, "every": 0.7, "look": "skeleton", "wait": 1.0},
	"spirit": {"damage": 1.8, "mana": 18.0, "time": 0.55, "blast": 2.8, "range": 13.0, "delay": 0.15, "look": "spirit", "knockback": 4.0},
	"pact": {"mana": 24.0, "time": 0.35, "life": 10.0, "wait": 15.0, "gives": {"minion_damage": 60, "minion_speed": 35, "all_damage": 12}},
	"grave": {"damage": 1.8, "mana": 15.0, "time": 0.2, "blast": 3.0, "wait": 2.4, "range": 10.0, "style": "blink", "look": "spirit", "bring": true},
}
## Damage of attacks and skills is physical, fire, cold or lightning.
var buff_per_gem_level := 0.02       # buffs give 2% more of everything with each gem level
var poison_time := 3.0
var poison_most := 10                # poisons on one monster at the same time
var crit_damage := 1.0               # a critical hit deals 100% more
var minion_health := 0.6             # compared to the hero
var minion_see := 12.0
var arrow_strike_damage := 0.6       # Lightning Arrow: each jump
var arrow_strike_range := 6.0
var melee_splash := 0.5              # Bone Breaker: the monsters next to it
var trigger_most := 14               # most extra spells from the skill tree in a quarter of a second

var frost_slow := 0.5                # 0.5 = half speed
var lightning_range := 11.0
var lightning_jump_range := 5.5
var comet_fall_time := 0.55

# --- Sound ---
var sound_volume := 0.7              # 0 = silent, 1 = full

# --- Gems ---
var damage_per_gem_level := 0.08     # 0.08 = 8% more damage for each spell level
var mana_per_gem_level := 0.04
var gem_level_every := 3.2           # dropped skill gems are one level higher for every 3.2 monster levels
var drop_support_gem := 0.03         # chance for each dead monster, 0.03 = 3 in 100
var drop_skill_gem := 0.015
var pickup_range := 8.0              # how far F reaches
var drop_take_back := 2.0            # F takes something you threw away yourself only from this close
var respawn_back := 12.0             # after dying you stand up this far back on the path
var respawn_safe := 2.5              # seconds without damage afterwards
var portal_range := 3.0              # how close you must be to leave through the portal
var portal_pause := 0.6              # F does not use the portal this soon after picking something up
var chest_range := 7.0               # how close you must be to open a chest

# --- Legendary items ---
# Jeweler's Orbs give a skill gem more sockets. A new gem has start_sockets.
var start_sockets := 2
var most_sockets := 5
var orb_per_map := 0.2               # 0.2 = one orb in 5 maps
var map_worth := 1.3                 # a map with its events gives about this many levels of experience (measured)
## from: the first monster level that drops it. Only the best one possible drops.
var orbs := {
	"minor": {"name": "Minor Jeweler's Orb", "sockets": 3, "from": 1},
	"major": {"name": "Major Jeweler's Orb", "sockets": 4, "from": 20},
	"perfect": {"name": "Perfect Jeweler's Orb", "sockets": 5, "from": 50},
}

# --- Gear ---
# --- How hard the player wants it ---
## Chosen in the menu, for the next map. The host decides for the group. Numbers multiply those of the monsters and of the loot.
var tiers := [
	{"name": "Normal", "about": "Feel strong and have fun.", "gives": {}},
	{"name": "Hard", "about": "Monsters have 60% more health and hit 40% harder.\n40% more experience, 35% more loot, 50% more legendary items.",
			"gives": {"health": 1.6, "damage": 1.4, "xp": 1.4, "gear": 1.35, "gems": 1.35, "shards": 1.35, "legendary": 1.5}},
	{"name": "Nightmare", "about": "Monsters have 3 times as much health and hit twice as hard.\nTwice the experience, 70% more loot, twice as many legendary items.",
			"gives": {"health": 3.0, "damage": 2.0, "xp": 2.0, "gear": 1.7, "gems": 1.7, "shards": 1.7, "legendary": 2.0}},
	{"name": "Diabolic", "about": "Monsters have 6 times as much health and hit 3 times as hard. You were warned.\n3 times the experience, twice the loot, 4 times as many legendary items.",
			"gives": {"health": 6.0, "damage": 3.0, "xp": 3.0, "gear": 2.0, "gems": 2.0, "shards": 2.0, "legendary": 4.0}},
]

# --- Loot that only the events have (relics.gd). 1.4 = one for certain, a second one with a chance of 40% ---
var relic_jewels := 1.4              # The Rift
var relic_chisels := 0.75
var relic_blood := 1.5               # Blood Circle
var relic_eyes := 1.3                # Spectral Cat
var gem_level_most := 30             # with Cat's Eyes. Gems that drop end at 20

# --- Star levels after the highest level ---
var star_first := 0.7                # the first one needs this part of what level 60 needed
var star_growth := 0.015             # and every next one 1.5% more
## What one point gives. most: no more points than this.
var stars := {
	"damage": {"name": "More damage", "unit": "%", "gives": {"all_damage": 1.0}},
	"health": {"name": "More health", "unit": "%", "gives": {"health_percent": 1.0}},
	"speed": {"name": "Faster attacks and skills", "unit": "%", "gives": {"attack_speed": 0.5, "cast_speed": 0.5}},
	"crit": {"name": "Harder critical hits", "unit": "%", "gives": {"crit_damage": 2.0}},
	"minions": {"name": "Stronger minions", "unit": "%", "gives": {"minion_damage": 2.0}},
	"area": {"name": "Bigger blasts", "unit": "%", "gives": {"area": 1.0}, "most": 50},
	"walk": {"name": "Faster walking", "unit": "%", "gives": {"move_speed": 0.5}, "most": 50},
	"regen": {"name": "Health per second", "unit": "", "gives": {"health_regen": 3.0}},
	"mana": {"name": "Mana per second", "unit": "", "gives": {"mana_regen": 0.5}},
	"luck": {"name": "More loot", "unit": "%", "gives": {"luck": 1.0}},
}

# --- Shrines and kill streaks ---
var shrines := [1, 3]                # how many in a map
var shrine_reach := 1.9
var shrine_time := 30.0
var streak_time := 4.0               # a streak ends when nothing dies for this long
## [kills, name]. From each step on you are stronger while it lasts.
var streak_steps := [[15, "Killing Spree"], [30, "Rampage"], [60, "Massacre"], [100, "Unstoppable"], [160, "Godlike"], [250, "Diabolic"]]
var streak_damage := 5               # % more damage for each step
var streak_speed := 4                # % faster walking for each step
var streak_xp := 0.15                # at the end each kill counts for this much more

# --- Legendary items (what they do is in legendaries.gd) ---
var legendary_from := 8              # the first monster level that drops them
var legendary_per_map := 0.35        # from all monsters of a map together
var boss_legendary_chance := 0.12    # and this from each boss
var blood_part := 0.25                # Blood Oath: a skill that costs 10% of the mana costs 2.5% of the health
var legend_cost := 6                  # shards for putting a power from the book on an item
var gamble := [0.3, 2.1]             # Gambler's Grip: the least and the most of the damage
var walk_step := 2.4                 # every so many meters something can happen while walking
var legendary_own_class := 0.5       # the part that belongs to the class of the hero

var drop_gear := 0.04                # chance for each dead monster
var gear_magic_chance := 0.38
var gear_rare_chance := 0.12         # the rest is normal
# --- Crafting ---
# One shard is one roll. Shards must stay rare (about 4 in a map), or heroes get too strong.
var drop_shards := 0.008             # chance for each dead monster, more for magic and rare ones
var break_shards := [0, 0, 1, 5]     # for breaking a normal, magic, rare or legendary item

# --- Gear stats ---
## What every item of that type has at item level 1: [lowest, highest].
var gear_base := {
	"weapon": {"damage": [9, 13]}, "helmet": {"health": [6, 12]}, "amulet": {"spell": [4, 9]},
	"chest": {"health": [12, 22]}, "ring": {"mana": [5, 10]}, "gloves": {"attack_speed": [3, 6]},
	"belt": {"health": [5, 10], "mana": [3, 6]}, "boots": {"move_speed": [3, 6]},
}
## How much those grow for each item level, 0.1 = 10% of the level 1 value.
var gear_base_growth := {"damage": 0.05, "health": 0.07, "mana": 0.03, "spell": 0.04,
		"attack_speed": 0.02, "move_speed": 0.015}

## Tiers: 7 is the worst, 1 the best. The item level from which each tier can appear.
var tier_from_level := {7: 1, 6: 10, 5: 20, 4: 30, 3: 40, 2: 50, 1: 60}
## Chance (percent) of the best tier an item can have: at the start and at the end of its level range.
var best_tier_chance := [15.0, 45.0]
var tier_one_chance := 10.0          # tier 1 only exists at item level 60
var next_tier_share := 0.65          # what is left goes mostly to the next tier down, and so on

const ARMOUR_SLOTS := ["helmet", "chest", "gloves", "belt", "boots"]
const JEWEL_SLOTS := ["weapon", "ring", "amulet"]
## The random stats. "tiers" goes from tier 7 to tier 1. No slots listed = can be on any item.
var gear_stats := {
	"health": {"kind": "prefix", "stat": "health", "word": "Sturdy", "slots": [],
			"tiers": [[6, 9], [10, 15], [16, 23], [24, 32], [33, 43], [44, 55], [56, 70]]},
	"mana": {"kind": "prefix", "stat": "mana", "word": "Clear", "slots": [],
			"tiers": [[4, 6], [7, 9], [10, 13], [14, 17], [18, 22], [23, 28], [29, 34]]},
	"health_percent": {"kind": "prefix", "stat": "health_percent", "word": "Vital", "slots": ARMOUR_SLOTS,
			"tiers": [[2, 2], [3, 4], [5, 6], [7, 8], [9, 10], [11, 13], [14, 16]]},
	"armour": {"kind": "prefix", "stat": "armour", "word": "Plated", "slots": ARMOUR_SLOTS,
			"tiers": [[4, 7], [8, 14], [15, 23], [24, 35], [36, 50], [51, 68], [69, 90]]},
	"sword": {"kind": "prefix", "stat": "sword", "word": "Sharp", "slots": ["weapon", "ring", "amulet", "gloves"],
			"tiers": [[6, 8], [9, 12], [13, 17], [18, 23], [24, 30], [31, 38], [39, 46]]},
	"spell": {"kind": "prefix", "stat": "spell", "word": "Glowing", "slots": ["weapon", "ring", "amulet", "helmet"],
			"tiers": [[6, 8], [9, 12], [13, 17], [18, 23], [24, 30], [31, 38], [39, 46]]},
	"fire": {"kind": "prefix", "stat": "fire", "word": "Burning", "slots": JEWEL_SLOTS,
			"tiers": [[8, 11], [12, 16], [17, 22], [23, 30], [31, 39], [40, 49], [50, 60]]},
	"cold": {"kind": "prefix", "stat": "cold", "word": "Freezing", "slots": JEWEL_SLOTS,
			"tiers": [[8, 11], [12, 16], [17, 22], [23, 30], [31, 39], [40, 49], [50, 60]]},
	"shock": {"kind": "prefix", "stat": "shock", "word": "Crackling", "slots": JEWEL_SLOTS,
			"tiers": [[8, 11], [12, 16], [17, 22], [23, 30], [31, 39], [40, 49], [50, 60]]},
	"phys": {"kind": "prefix", "stat": "phys", "word": "Brutal", "slots": JEWEL_SLOTS,
			"tiers": [[8, 11], [12, 16], [17, 22], [23, 30], [31, 39], [40, 49], [50, 60]]},
	# Added to every hit of every skill and attack, see _added in gems.gd.
	"add_fire": {"kind": "prefix", "stat": "add_fire", "word": "Ember", "slots": ["weapon", "gloves", "ring"],
			"tiers": [[1, 2], [2, 3], [4, 5], [6, 7], [8, 10], [11, 13], [14, 17]]},
	"add_cold": {"kind": "prefix", "stat": "add_cold", "word": "Rimed", "slots": ["weapon", "gloves", "ring"],
			"tiers": [[1, 2], [2, 3], [4, 5], [6, 7], [8, 10], [11, 13], [14, 17]]},
	"add_shock": {"kind": "prefix", "stat": "add_shock", "word": "Charged", "slots": ["weapon", "gloves", "ring"],
			"tiers": [[1, 2], [2, 3], [4, 5], [6, 7], [8, 10], [11, 13], [14, 17]]},
	"weapon_percent": {"kind": "prefix", "stat": "weapon_percent", "word": "Heavy", "slots": ["weapon"],
			"tiers": [[8, 11], [12, 16], [17, 22], [23, 30], [31, 39], [40, 49], [50, 60]]},
	"attack_speed": {"kind": "suffix", "stat": "attack_speed", "word": "of Fury", "slots": ["weapon", "gloves", "ring"],
			"tiers": [[3, 3], [4, 5], [6, 7], [8, 9], [10, 11], [12, 13], [14, 16]]},
	"cast_speed": {"kind": "suffix", "stat": "cast_speed", "word": "of Focus", "slots": ["weapon", "helmet", "amulet", "ring"],
			"tiers": [[3, 3], [4, 5], [6, 7], [8, 9], [10, 11], [12, 13], [14, 16]]},
	"move_speed": {"kind": "suffix", "stat": "move_speed", "word": "of Haste", "slots": ["boots"],
			"tiers": [[3, 4], [5, 6], [7, 8], [9, 10], [11, 12], [13, 15], [16, 18]]},
	"health_regen": {"kind": "suffix", "stat": "health_regen", "word": "of Healing", "slots": [],
			"tiers": [[1, 1], [2, 2], [3, 4], [5, 6], [7, 8], [9, 10], [11, 13]]},
	"mana_regen": {"kind": "suffix", "stat": "mana_regen", "word": "of Springs", "slots": [],
			"tiers": [[1, 1], [2, 2], [3, 3], [4, 4], [5, 5], [6, 6], [7, 7]]},
	"health_kill": {"kind": "suffix", "stat": "health_kill", "word": "of Hunger", "slots": [],
			"tiers": [[1, 2], [3, 4], [5, 6], [7, 9], [10, 12], [13, 16], [17, 20]]},
	"mana_kill": {"kind": "suffix", "stat": "mana_kill", "word": "of Thirst", "slots": [],
			"tiers": [[1, 1], [2, 2], [3, 3], [4, 4], [5, 5], [6, 6], [7, 7]]},
	"potion": {"kind": "suffix", "stat": "potion", "word": "of Brewing", "slots": [],
			"tiers": [[4, 6], [7, 9], [10, 13], [14, 17], [18, 21], [22, 25], [26, 30]]},
}

# --- Special nodes of the skill tree (the nodes themselves are in passives.gd) ---
var tree_glass_damage := 0.4         # Glass Soul
var tree_glass_health := 0.35
var tree_skin_part := 0.4            # Mana Skin: this part of the damage is paid with mana
var tree_second_life_wait := 60.0
var tree_potion_damage := 0.25       # Alchemist
var tree_potion_time := 6.0
var tree_phantom_damage := 0.7       # Phantom Step
var tree_phantom_time := 3.0
var tree_dance_damage := 0.14        # Elemental Dance
var tree_twin_every := 4             # Twin Cast
var tree_spark_damage := 0.4         # Living Storm
var tree_spark_range := 6.0
var tree_shatter_damage := 0.25      # Shatter, part of the full health of the monster
var tree_shatter_range := 3.8
var tree_wildfire_damage := 0.8      # Wildfire, part of the weapon damage
var tree_wildfire_range := 4.0

# --- Ailments, like Path of Exile 2 ---
# Hits fill a bar. It is full after this part of the health of the monster in that element.
var ailment_threshold := {"fire": 0.35, "cold": 0.6, "shock": 0.5}
var ailment_fade := 0.06             # the bars go down by this much each second
var ignite_time := 4.0
var ignite_damage := 0.8             # all of it together, compared to the hit that ignited
var chill_time := 2.5                # every cold hit slows for this long
var freeze_time := 2.0               # every freeze makes the next one 50% harder
var shock_time := 5.0
var shock_more_damage := 0.3         # 0.3 = shocked monsters take 30% more damage
var boss_tough := 0.16               # a boss has so much health that its bars need less of it

# --- Supports ---
# Based on the popular supports of Path of Exile 2. Its support levels 1-5 fit our tiers like this:
# 1 = T7, 2 = T6, 3 = T4, 4 = T3, 5 = T2. T1 is better than anything there and only drops at level 60.
## from: the first tier it exists in, so new players see only a few at the start. mana: 1.2 = the spell costs 20% more. values: T7 to T1.
var supports := {
	"damage": {"from": 7, "mana": 1.1, "values": [14, 18, 22, 26, 30, 34, 40]},      # % more damage
	"heavy": {"from": 6, "mana": 1.15, "values": [24, 28, 32, 35, 39, 43, 50]},      # % more damage, casts slower
	"zenith": {"from": 5, "mana": 1.1, "values": [20, 24, 28, 32, 36, 40, 48]},      # % more damage with almost full mana
	"storm": {"from": 4, "mana": 1.2, "values": [6, 7, 8, 9, 10, 12, 14]},           # % more damage for each element used
	"haste": {"from": 7, "mana": 1.0, "values": [12, 15, 18, 21, 24, 27, 32]},       # % faster casting
	"cheap": {"from": 7, "mana": 1.0, "values": [20, 24, 28, 32, 36, 40, 45]},       # % less mana
	"blast": {"from": 7, "mana": 1.2, "values": [15, 19, 23, 27, 31, 35, 40]},       # % wider
	"focus": {"from": 6, "mana": 1.0, "values": [22, 25, 28, 31, 35, 39, 45]},       # % more damage, but 30% smaller
	"echo": {"from": 6, "mana": 1.4, "values": [40, 46, 52, 58, 64, 70, 80]},        # % damage of the repeat
	"cascade": {"from": 6, "mana": 1.2, "values": [45, 42, 39, 35, 31, 27, 22]},     # % less damage, but 3 blasts
	"multi": {"from": 7, "mana": 1.15, "values": [38, 35, 32, 29, 26, 23, 20]},      # % less damage, 2 extra projectiles
	"pierce": {"from": 6, "mana": 1.1, "values": [1, 1, 2, 2, 3, 3, 4]},             # groups it flies through
	"homing": {"from": 5, "mana": 1.1, "values": [110, 140, 170, 200, 230, 260, 300]},   # degrees per second
	"burn": {"from": 6, "mana": 1.1, "values": [25, 30, 35, 41, 48, 56, 66]},        # % of the damage again in 3 seconds
	"chain": {"from": 7, "mana": 1.1, "values": [1, 2, 2, 3, 3, 4, 5]},              # more monsters
	"lasting": {"from": 7, "mana": 1.1, "values": [20, 26, 32, 38, 44, 50, 60]},     # % longer buffs and minions
	"ready": {"from": 6, "mana": 1.0, "values": [15, 19, 23, 27, 31, 35, 40]},       # % shorter wait
	"horde": {"from": 6, "mana": 1.2, "values": [30, 27, 24, 21, 18, 15, 10]},       # % less damage, 1 more minion
}
var support_heavy_slower := 0.85     # casting speed with Heavy Casting
var support_focus_size := 0.7        # size of the blast with Focused Blast
var support_multi_slower := 0.87
var support_extra_projectiles := 2
var support_projectile_spread := 13.0  # degrees between projectiles
var support_echo_delay := 0.3
var support_storm_time := 8.0        # an element counts this long after it was used
var support_zenith_mana := 0.9       # 0.9 = 90% of the mana

# --- Dodge roll (space) ---
var roll_distance := 4.6
var roll_time := 0.34                # nothing can hurt you during the roll
var roll_pause := 0.06               # shortest wait before the next roll

# --- Playing together ---
var health_per_extra_player := 0.6   # monsters have 60% more health for every extra player

# --- Difficulty ---
# While levelling the game is a bit on the easy side: monsters have only this part of the
# health and damage below. At the highest level they have all of it. 1.0 = no help.
var easy_health := 0.8
var easy_damage := 0.75

# --- The red portal ---
# After the boss you can choose +1 to +5: monsters of the next map are that many levels above the hero.
# Their loot has that level too, so better tiers come earlier.
var challenge_most := 5
var challenge_xp := 0.15             # +15% experience for each step
var challenge_tier_one := 3.0        # item level above 60: +3% chance of tier 1 for each level
var portal_side := 4.5               # how far the two portals are from the middle

# --- Endgame: the Infinite Path ---
# From the highest level heroes live in the hideout and open maps with the map device.
# Depth 1 has monsters one level above 60, depth 2 two levels, and so on without an end.
var depth_luck := 0.04               # 4% more loot with each depth
var tier_one_most := 40.0            # the chance of tier 1 never gets higher than this
var curses_from := {1: 1, 5: 2, 15: 3}   # depth -> how many curses a map has
## Each curse has something bad and something good. gives: numbers that multiply (see Net.mod) or are added (Net.more).
var map_curses := {
	"storm": {"name": "Storm Wind", "bad": "Monsters are 25% faster", "good": "Twice as many Jeweler's Orbs", "gives": {"speed": 1.25, "orbs": 2.0}},
	"iron": {"name": "Iron Hides", "bad": "Monsters have 50% more health", "good": "60% more gear", "gives": {"health": 1.5, "gear": 1.6}},
	"blood": {"name": "Blood Moon", "bad": "Monsters hit 40% harder", "good": "Twice as many shards", "gives": {"damage": 1.4, "shards": 2.0}},
	"swarm": {"name": "Swarm", "bad": "50% more groups of monsters", "good": "50% more gems, and more monsters to loot", "gives": {"packs": 1.5, "gems": 1.5}},
	"champions": {"name": "Champions", "bad": "4 more elite monsters", "good": "Elites have much better loot than others", "gives": {"elites": 4}},
	"crowded": {"name": "Crowded Path", "bad": "4 events, with 30% more monsters in them", "good": "Each event chest has one more rare item", "gives": {"events": 4, "event_monsters": 1.3, "event_items": 1}},
	"twins": {"name": "Two Kings", "bad": "Two bosses at the same time", "good": "Both drop their loot", "gives": {"bosses": 1}},
	"volatile": {"name": "Volatile Blood", "bad": "Every monster explodes a moment after it dies", "good": "Twice as many support gems", "gives": {"volatile": 1, "supports": 2.0}},
	# Not one of the random curses: it has its own button at the map device.
	"gauntlet": {"name": "The Gauntlet", "bad": "All six bosses, one after the other", "good": "Each one drops its loot, and there are only few other monsters", "gives": {"packs": 0.45}},
	"chests": {"name": "Guarded Treasure", "bad": "Monsters have 25% more health and hit 20% harder", "good": "3 more chests, and all are golden", "gives": {"health": 1.25, "damage": 1.2, "chests": 3}},
}

# --- Monster ---
# Monsters are always at your level. These follow what a hero with average drops can do
# (measured with tools/balance.gd). Values at level 1, 10, 20, 30, 40, 50 and 60.
# With the skill tree a hero gets 2 to 3 times stronger, so from level 20 they have about twice the health they need without it.
var monster_health := [30.0, 118.0, 365.0, 820.0, 1650.0, 3050.0, 5750.0]
var monster_damage := [8.0, 25.5, 37.0, 53.0, 75.0, 101.0, 138.5]
var monster_speed := 4.6
var monster_attack_range := 1.7      # starts its attack this close
var monster_attack_reach := 2.3      # the strike can hit this far
var monster_windup := 0.5            # warning time (orange glow) before the strike
var monster_rest := 0.8              # pause after a strike
var monster_lunge_speed := 7.0
var monster_wake_range := 17.5       # waits until you are this close (the top of the screen is about 14 away)

## The kinds of monsters. health, damage: compared to the normal one. weight: how common.
## range: how close it comes before it attacks. windup: the warning. rest: the pause afterwards.
var monster_kinds := {
	"brute": {"from_level": 1, "weight": 10.0, "size": 1.0, "health": 1.0, "damage": 1.0, "speed": 4.6,
			"range": 1.7, "windup": 0.5, "rest": 0.8, "color": Color(0.75, 0.25, 0.22)},
	"spitter": {"from_level": 1, "weight": 4.0, "size": 0.95, "health": 0.7, "damage": 0.9, "speed": 3.8,
			"range": 9.0, "windup": 0.6, "rest": 1.7, "color": Color(0.35, 0.65, 0.25)},
	"charger": {"from_level": 3, "weight": 3.0, "size": 1.3, "health": 1.6, "damage": 1.5, "speed": 3.9,
			"range": 7.5, "windup": 0.75, "rest": 1.4, "color": Color(0.8, 0.5, 0.15)},
	"bomber": {"from_level": 5, "weight": 3.0, "size": 0.75, "health": 0.45, "damage": 1.8, "speed": 6.0,
			"range": 1.8, "windup": 0.75, "rest": 1.0, "color": Color(0.95, 0.85, 0.2)},
	"caster": {"from_level": 8, "weight": 2.5, "size": 1.05, "health": 0.8, "damage": 1.4, "speed": 3.4,
			"range": 10.0, "windup": 0.9, "rest": 2.4, "color": Color(0.6, 0.3, 0.85)},
}
## Magic monsters come as a whole group with one ability, rare ones (elites) stand alone in a group with two.
var magic_groups := [1.0, 2.0, 2.0, 3.0, 3.0, 4.0, 4.0]    # in a map, at level 1, 10, 20 ... 60
var rare_monsters := [1.0, 1.0, 2.0, 2.0, 3.0, 3.0, 4.0]
var monster_ranks := {
	"normal": {"health": 1.0, "damage": 1.0, "size": 1.0, "worth": 1.0, "luck": 1.0, "abilities": 0},
	"magic": {"tough": 0.8, "health": 1.6, "damage": 1.15, "size": 1.08, "worth": 1.5, "luck": 2.5, "abilities": 1,
			"color": Color(0.35, 0.55, 1.0)},
	"rare": {"tough": 0.45, "health": 5.0, "damage": 1.4, "size": 1.35, "worth": 5.0, "luck": 10.0, "abilities": 2,
			"color": Color(1.0, 0.8, 0.2)},
}
var swift_speed := 1.35
var sturdy_health := 1.5
var savage_damage := 1.35
var regenerating := 0.03             # part of its health each second
var volatile_size := 2.8             # the circle it leaves when it dies
var charge_speed := 16.0
var charge_time := 0.6
var bomb_size := 2.3
var caster_circle_size := 2.0

# --- Boss (all damage is compared to one hit of a normal monster) ---
var boss_health := [32.0, 46.0, 60.0, 74.0, 82.0, 86.0, 88.0]   # times a normal monster, at level 1, 10 ... 60
var boss_speed := 3.9
var boss_strike_range := 2.6
var boss_strike_reach := 3.6
var boss_strike_damage := 1.6
var boss_special_every := 3.0        # seconds between circles and orbs
var boss_special_windup := 0.95      # time to get out of the circle
var boss_charge_time := 0.75
var boss_circle_size := 2.7
var boss_circle_damage := 2.5
var boss_orb_speed := 8.5
var boss_orb_damage := 1.2
var boss_worth_kills := 10.0         # experience and potion refill
var boss_gear := 3                   # items it drops, the first one is always rare
var boss_rare_chance := 0.3          # for the others, the rest is magic
var boss_shards := 1
var boss_gem_chance := 0.35          # when a gem already dropped in this map, otherwise it is certain

# --- Hero movement ---
var hero_speed := 7.0
var hero_acceleration := 70.0        # higher = starts and stops more sharply

# --- Attacks ---
var basic_damage_per_level := 0.026  # basic attacks have no gem, so they grow with your level
var attack_windup := 0.07            # delay between the click and the hit of a melee attack
var attack_move_factor := 0.45       # walking speed while attacking (1 = full speed)
var attack_click_memory := 0.2       # a click this early still counts

var danger_health := 0.35            # below this part of the health the edges of the screen turn red

# --- Hit effects ---
var hit_flash_time := 0.12
var knockback_slowdown := 35.0       # higher = targets stop sliding sooner

var shake_strength := 0.12           # how far the camera jumps, 0 = off
var shake_time := 0.14
var number_size := 1.0               # damage numbers, 1 = normal
var number_time := 0.7

# --- Camera ---
var camera_height := 13.0
var camera_distance := 9.0           # how far behind the hero
var camera_fov := 45.0
# The camera looks ahead, so the hero stands on the opposite side of the screen.
var camera_ahead_up := 2.5           # metres, when going up on the screen
var camera_ahead_down := 3.2         # more, because the view is shorter that way
var camera_ahead_side := 3.5
var camera_ahead_speed := 1.8        # higher = the camera swings over faster
var camera_fight_range := 13.0       # monsters this close count more than where you walk
var camera_follow_speed := 12.0      # higher = sticks closer to the hero

# --- Map ---
# --- Events in the maps (map_event.gd) ---
var events := [1, 4]                 # how many in a map. The map gets longer when they need the room
var event_first := 26.0              # metres from the start to the first one
var event_gap := 14.0                # at least this far between two of them
var event_last := 22.0               # this far before the boss there is none
var event_monsters := [11.0, 15.0, 19.0, 23.0, 27.0, 31.0, 36.0]   # in one event, at level 1, 10 ... 60. More with friends
var event_elite_level := 10          # from this level the last monsters have an elite with them
var event_worth := 0.4               # experience compared to a normal monster
var event_luck := 0.5                # loot of the monsters, the chest is the reward
var event_range := 4.0               # how close F works
var rift_length := 22.0
var rift_time := 9.0                 # seconds until it is fully open
var rift_wake := 6.0                 # opens when a hero is this close
var circle_radius := 8.5
var circle_wave_time := 9.0          # the next wave comes after this time, or when the last one is dead
var cat_time := 30.0
var cat_speed := 2.5
var cat_area := 11.0                 # she walks while a hero is this close, and monsters this close get stronger
var cat_levels := 1                  # so many levels more, until they die
var cat_size := 1.45
var cat_wave_time := 3.4

var chests := [2, 3]                 # how many in a map
var chest_golden_chance := 0.12      # a golden chest has a rare item
var chest_gear_chance := 0.5
var chest_gem_chance := 0.08
var chest_extra_shard := 0.15        # a chest without gear always has a shard, one with gear sometimes
var map_width := 13.0                # average width of the path
var map_rocks := 0.16                # how often a big stone stands in the path
var first_pack_distance := 24.0      # no monsters closer to the start than this
# These grow with your level. Values at level 1, 10, 20, 30, 40, 50 and 60.
var pack_spacing := [21.0, 19.0, 18.0, 17.0, 16.0, 15.0, 14.0]   # distance between groups
var pack_smallest := [2, 2, 3, 3, 4, 4, 5]
var pack_biggest := [2, 4, 5, 6, 6, 7, 8]


## Reads a table with values at level 1, 10, 20 ... 60.
## Like at_level, but it keeps growing the same way above the highest level.
func monster_at_level(table: Array, level: int) -> float:
	var last: float = table[table.size() - 1]
	return at_level(table, level) * pow(last / float(table[table.size() - 2]), maxi(level - max_level, 0) / 10.0)


## Easy to read: 950, 5k, 12.4k, 100k, 1.22M, 3B.
func short(number: float) -> String:
	var names := ["", "k", "M", "B", "T"]
	var step := 0
	while absf(number) >= 999.5 and step < names.size() - 1:
		number /= 1000.0
		step += 1
	if step == 0:
		return str(roundi(number))
	var digits := 2 if absf(number) < 9.995 else (1 if absf(number) < 99.95 else 0)
	return String.num(number, digits).trim_suffix(".0") + names[step]


func at_level(table: Array, level: int) -> float:
	var spot := level / 10.0 if level >= 10 else (level - 1) / 9.0
	var i := mini(int(spot), table.size() - 2)
	return lerpf(table[i], table[i + 1], clampf(spot - i, 0.0, 1.0))
