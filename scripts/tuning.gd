extends Node
## ALL GAME NUMBERS LIVE HERE. Distances are in metres, times in seconds.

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
var camera_follow_speed := 12.0      # higher = sticks closer to the hero

# --- Arena ---
var arena_size := 36.0
