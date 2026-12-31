extends Node
## ALL GAME NUMBERS LIVE HERE. Distances are in metres, times in seconds.

# --- Hero ---
var hero_health := 100.0
var hero_mana := 60.0
var mana_regen := 3.0                # mana that comes back each second

# --- Potions (1 = health, 2 = mana) ---
var potion_uses := 3.0               # how many you can carry of each
var potion_health := 50.0            # how much one gives back
var potion_mana := 40.0
var potion_time := 0.8               # it works over this many seconds
var potion_per_kill := 0.25          # 0.25 = four kills refill one potion
var potion_per_second := 0.04        # 0.04 = one potion every 25 seconds

# --- Fireball (right click) ---
var fireball_mana := 15.0
var fireball_damage := 20.0
var fireball_blast := 2.0            # size of the explosion
var fireball_catch := 1.0             # how close it must pass to explode on a monster
var fireball_speed := 19.0
var fireball_range := 16.0
var fireball_knockback := 8.0
var fireball_time := 0.4             # time between casts

# --- Frost Ring ---
var frost_mana := 20.0
var frost_damage := 14.0
var frost_size := 4.2
var frost_time := 0.5
var frost_freeze_time := 1.0         # monsters cannot move or attack
var frost_slow_time := 2.5           # afterwards they are slow for this long
var frost_slow := 0.5                # 0.5 = half speed
var frost_knockback := 3.0

# --- Leaping Lightning ---
var lightning_mana := 14.0
var lightning_damage := 15.0
var lightning_time := 0.45
var lightning_range := 11.0
var lightning_jumps := 3             # monsters hit after the first one
var lightning_jump_range := 5.5
var lightning_knockback := 3.0

# --- Sound ---
var sound_volume := 0.7              # 0 = silent, 1 = full

# --- Gems ---
var damage_per_gem_level := 0.12     # 0.12 = 12% more damage for each spell level
var drop_support_gem := 0.03         # chance for each dead monster, 0.03 = 3 in 100
var drop_skill_gem := 0.015
var drop_level_up_chance := 0.4      # chance that a dropped skill gem is one level higher, again and again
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
var craft_cost := 4                  # shards for one roll
var roll_chances := [60, 30, 10]     # chance for a low, middle or high roll, also for dropped gear

# --- Gear stats ---
var gear_base := {                   # what every item of that type has: [lowest, highest]
	"weapon": {"sword_flat": [2, 5]}, "helmet": {"health": [6, 12]}, "amulet": {"spell": [4, 9]},
	"chest": {"health": [12, 22]}, "ring": {"mana": [5, 10]}, "gloves": {"attack_speed": [3, 6]},
	"belt": {"health": [5, 10], "mana": [3, 6]}, "boots": {"move_speed": [3, 6]},
}
## The random stats. No slots listed = can be on any item.
var gear_stats := {
	"health": {"kind": "prefix", "stat": "health", "word": "Sturdy", "roll": [8, 30], "slots": []},
	"mana": {"kind": "prefix", "stat": "mana", "word": "Clear", "roll": [6, 20], "slots": []},
	"sword": {"kind": "prefix", "stat": "sword", "word": "Sharp", "roll": [8, 25],
			"slots": ["weapon", "gloves", "ring", "amulet"]},
	"spell": {"kind": "prefix", "stat": "spell", "word": "Glowing", "roll": [8, 25],
			"slots": ["weapon", "helmet", "ring", "amulet"]},
	"attack_speed": {"kind": "suffix", "stat": "attack_speed", "word": "of Fury", "roll": [4, 12],
			"slots": ["weapon", "gloves", "ring"]},
	"cast_speed": {"kind": "suffix", "stat": "cast_speed", "word": "of Focus", "roll": [4, 12],
			"slots": ["weapon", "helmet", "amulet", "ring"]},
	"move_speed": {"kind": "suffix", "stat": "move_speed", "word": "of Haste", "roll": [5, 14], "slots": ["boots"]},
	"health_regen": {"kind": "suffix", "stat": "health_regen", "word": "of Healing", "roll": [1, 3], "slots": []},
	"mana_regen": {"kind": "suffix", "stat": "mana_regen", "word": "of Springs", "roll": [1, 3], "slots": []},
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

# --- Monster ---
var monster_health := 30.0
var monster_speed := 4.6
var monster_damage := 8.0
var monster_attack_range := 1.7      # starts its attack this close
var monster_attack_reach := 2.3      # the strike can hit this far
var monster_windup := 0.5            # warning time (orange glow) before the strike
var monster_rest := 0.8              # pause after a strike
var monster_lunge_speed := 7.0
var monster_wake_range := 17.5       # waits until you are this close (the top of the screen is about 14 away)

# --- Hero movement ---
var hero_speed := 7.0
var hero_acceleration := 70.0        # higher = starts and stops more sharply

# --- Basic attack (left click) ---
var attack_damage := 10.0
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
var pack_spacing := 17.0             # distance between groups of monsters
var pack_smallest := 3
var pack_biggest := 6
