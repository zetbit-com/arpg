extends Node
## ALL GAME NUMBERS LIVE HERE. Distances are in metres, times in seconds.

# --- Hero ---
var hero_health := 100.0
var hero_mana := 60.0
var hero_health_per_level := 8.0
var hero_mana_per_level := 1.5
var hero_damage_per_level := 0.03    # all damage grows 3% with every hero level
var start_weapon := "staff"          # later this comes from the class
var start_weapon_damage := 10
var weapon_drop_same := 0.8          # chance that a dropped weapon is the type you use

# --- Levels ---
var max_level := 60
var kills_first_level := 8.0         # kills needed for level 2
var kills_more_each_level := 1.6     # every next level needs this many more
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

# --- Fireball (right click) ---
var fireball_mana := 15.0
var fireball_damage := 2.0           # 2.0 = 200% of the weapon damage
var fireball_blast := 2.0            # size of the explosion
var fireball_catch := 1.0             # how close it must pass to explode on a monster
var fireball_speed := 19.0
var fireball_range := 16.0
var fireball_knockback := 8.0
var fireball_time := 0.4             # time between casts

# --- Frost Ring ---
var frost_mana := 20.0
var frost_damage := 1.4
var frost_size := 4.2
var frost_time := 0.5
var frost_freeze_time := 1.0         # monsters cannot move or attack
var frost_slow_time := 2.5           # afterwards they are slow for this long
var frost_slow := 0.5                # 0.5 = half speed
var frost_knockback := 3.0

# --- Leaping Lightning ---
var lightning_mana := 14.0
var lightning_damage := 1.5
var lightning_time := 0.45
var lightning_range := 11.0
var lightning_jumps := 3             # monsters hit after the first one
var lightning_jump_range := 5.5
var lightning_knockback := 3.0

# --- Sound ---
var sound_volume := 0.7              # 0 = silent, 1 = full

# --- Gems ---
var damage_per_gem_level := 0.08     # 0.08 = 8% more damage for each spell level
var mana_per_gem_level := 0.04
var gem_level_every := 3.2           # dropped skill gems are one level higher for every 3.2 monster levels
var drop_support_gem := 0.03         # chance for each dead monster, 0.03 = 3 in 100
var drop_skill_gem := 0.015
var pickup_range := 8.0              # how far F reaches

# --- Gear ---
var drop_gear := 0.04                # chance for each dead monster
var gear_magic_chance := 0.38
var gear_rare_chance := 0.12         # the rest is normal
# --- Crafting ---
var drop_shards := 0.05              # chance for each dead monster
var shards_smallest := 1             # how many in one drop
var shards_biggest := 3
var break_shards := [1, 3, 6]        # for breaking a normal, magic or rare item
var craft_costs := [1, 2, 3, 4, 6, 8, 8]   # shards for one roll, by how many stats the item already has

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

# --- Supports ---
var support_extra_projectiles := 2
var support_multi_damage := 0.7      # each projectile deals this part of the damage
var support_projectile_spread := 13.0  # degrees between projectiles
var support_cast_speed := 1.4
var support_more_damage := 1.35
var support_blast_size := 1.5
var support_pierce := 2
var support_homing_turn := 200.0     # degrees per second
var support_echo_delay := 0.3
var support_echo_damage := 0.6      # damage of the repeat
var support_extra_jumps := 3
var support_mana_cost := {           # 1.2 = the spell costs 20% more mana
	"multi": 1.2, "haste": 1.1, "damage": 1.2, "blast": 1.1, "pierce": 1.1, "homing": 1.1,
	"echo": 1.3, "leap": 1.1,
}

# --- Dodge roll (space) ---
var roll_distance := 4.6
var roll_time := 0.34                # nothing can hurt you during the roll
var roll_pause := 0.06               # shortest wait before the next roll

# --- Difficulty ---
# While levelling the game is a bit on the easy side: monsters have only this part of the
# health and damage below. At the highest level they have all of it. 1.0 = no help.
var easy_health := 0.8
var easy_damage := 0.75

# --- Monster ---
# Monsters are always at your level. These follow what a hero with average drops can do
# (measured with tools/balance.gd). Values at level 1, 10, 20, 30, 40, 50 and 60.
var monster_health := [30.0, 73.0, 182.0, 377.0, 712.0, 1259.0, 2428.0]
var monster_damage := [8.0, 21.5, 33.5, 46.0, 64.5, 86.5, 121.0]
var monster_speed := 4.6
var monster_attack_range := 1.7      # starts its attack this close
var monster_attack_reach := 2.3      # the strike can hit this far
var monster_windup := 0.5            # warning time (orange glow) before the strike
var monster_rest := 0.8              # pause after a strike
var monster_lunge_speed := 7.0
var monster_wake_range := 17.5       # waits until you are this close (the top of the screen is about 14 away)

# --- Boss (all damage is compared to one hit of a normal monster) ---
var boss_health := [14.0, 16.0, 18.0, 20.0, 22.0, 24.0, 26.0]   # times a normal monster, at level 1, 10 ... 60
var boss_speed := 3.9
var boss_strike_range := 2.6
var boss_strike_reach := 3.6
var boss_strike_damage := 1.6
var boss_special_every := 3.6        # seconds between circles and orbs
var boss_special_windup := 0.95      # time to get out of the circle
var boss_circle_size := 2.7
var boss_circle_damage := 2.5
var boss_orb_speed := 8.5
var boss_orb_damage := 1.2
var boss_worth_kills := 10.0         # experience and potion refill
var boss_gear := 3                   # items it drops, the first one is always rare
var boss_rare_chance := 0.3          # for the others, the rest is magic
var boss_shards := [8, 14]
var boss_gem_chance := 0.35          # when a gem already dropped in this map, otherwise it is certain

# --- Hero movement ---
var hero_speed := 7.0
var hero_acceleration := 70.0        # higher = starts and stops more sharply

# --- Magic Bolt (free basic attack with a staff) ---
var bolt_damage := 1.0               # 1.0 = 100% of the weapon damage
var bolt_time := 0.42
var bolt_knockback := 4.0

# --- Sword swing (free basic attack with a sword) ---
var attack_damage := 1.0             # 1.0 = 100% of the weapon damage
var basic_damage_per_level := 0.026  # basic attacks have no gem, so they grow with your level
var attack_range := 2.8              # how far the swing reaches
var attack_angle := 130.0            # width of the swing, in degrees
var attack_time := 0.38              # time between swings
var attack_windup := 0.07            # delay between the click and the hit
var attack_move_factor := 0.45       # walking speed while swinging (1 = full speed)
var attack_knockback := 7.0
var attack_click_memory := 0.2       # a click this early still counts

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
var camera_look_ahead := 2.5         # higher = the hero stands lower on the screen
var camera_follow_speed := 12.0      # higher = sticks closer to the hero

# --- Map ---
var map_steps := 9                   # number of straight parts, more = longer map
var map_width := 13.0                # average width of the path
var map_rocks := 0.16                # how often a big stone stands in the path
var first_pack_distance := 24.0      # no monsters closer to the start than this
# These grow with your level. Values at level 1, 10, 20, 30, 40, 50 and 60.
var pack_spacing := [21.0, 19.0, 18.0, 17.0, 16.0, 15.0, 14.0]   # distance between groups
var pack_smallest := [2, 2, 3, 3, 4, 4, 5]
var pack_biggest := [2, 4, 5, 6, 6, 7, 8]


## Reads a table with values at level 1, 10, 20 ... 60.
func at_level(table: Array, level: int) -> float:
	var spot := level / 10.0 if level >= 10 else (level - 1) / 9.0
	var i := mini(int(spot), table.size() - 2)
	return lerpf(table[i], table[i + 1], clampf(spot - i, 0.0, 1.0))
