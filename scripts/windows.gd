extends Control
## The menus. G: skill gems and bag. C: equipment and bag. P: skill tree. The game is paused while they are open.

const MapWindow := preload("res://scripts/map_window.gd")
const DebugWindow := preload("res://scripts/debug_window.gd")
const LegendWindow := preload("res://scripts/legend_window.gd")
const StarWindow := preload("res://scripts/star_window.gd")
const Stash := preload("res://scripts/stash.gd")
const Relics := preload("res://scripts/relics.gd")
const SettingsTool := preload("res://scripts/settings_tool.gd")
const StatsPage := preload("res://scripts/stats_page.gd")
const TreeView := preload("res://scripts/tree_view.gd")
const Icons := preload("res://scripts/icons.gd")
const CELL := 48.0
const COLUMNS := 10
const BAG_WIDTH := 590.0
const GREY := Color(0.62, 0.62, 0.67)
const NEW := Color(1.0, 0.86, 0.50)
const BETTER := Color(0.35, 0.95, 0.40)
## L = line, D = dot (x, y, size), R = ring, F = filled shape. Numbers from -1 to 1.
const SUPPORT_PICTURES := {
	"electrocute": "L0.1,-0.65,-0.2,-0.05,0.15,-0.05,-0.1,0.6 R0,0,0.6",
	"frostnexus": "L0,-0.45,0,0.45 L-0.4,-0.22,0.4,0.22 L-0.4,0.22,0.4,-0.22 R0,0,0.62",
	"crater": "L-0.65,-0.3,-0.25,0.2,0.25,0.2,0.65,-0.3 L0,0.2,0,0.65 L-0.25,0.2,-0.5,0.6 L0.25,0.2,0.5,0.6",
	"holydescent": "L0,-0.65,0,0.25 L-0.3,-0.35,0.3,-0.35 L-0.6,0.5,0.6,0.5",
	"retaliate": "L-0.5,0.4,0.3,-0.4 F0.6,-0.65,0.5,-0.15,0.1,-0.5 R-0.4,0.3,0.22",
	"fanflames": "F-0.3,-0.6,0,0,-0.1,0.5,-0.5,0.5,-0.6,0 L0.1,-0.3,0.65,-0.3 L0.15,0,0.65,0 L0.1,0.3,0.65,0.3",
	"accelgrowth": "D0,-0.25,0.16 R0,-0.52,0.14 R0.26,-0.32,0.14 R0.16,-0.02,0.14 R-0.16,-0.02,0.14 R-0.26,-0.32,0.14 L0,0.1,0,0.65",
	"crescendo": "L-0.6,0.5,-0.6,0.15 L-0.2,0.5,-0.2,-0.1 L0.2,0.5,0.2,-0.6 L0.5,0.5,0.5,-0.6",
	"behead": "D0,-0.2,0.33 L-0.6,0.3,0.6,0.15 F-0.15,0.35,0.15,0.3,0.1,0.65,-0.1,0.65",
	"ferocity": "L-0.5,-0.6,-0.6,0.5 L-0.15,-0.65,-0.2,0.6 L0.2,-0.65,0.2,0.6 L0.5,-0.6,0.6,0.5",
	"openwound": "L-0.5,-0.5,0.3,0.3 F0.2,0.2,0.5,0.45,0.35,0.68,0.1,0.5",
	"dismember": "D-0.3,-0.2,0.25 D0.35,0,0.2 D0,0.45,0.2 L-0.6,0.55,0.6,-0.6",
	"vampirism": "F-0.5,-0.4,0.5,-0.4,0.3,-0.05,-0.3,-0.05 F-0.35,-0.05,-0.15,-0.05,-0.25,0.5 F0.15,-0.05,0.35,-0.05,0.25,0.5",
	"giantblade": "F-0.2,0.5,0,-0.68,0.2,0.5 L-0.45,0.5,0.45,0.5 L0,0.5,0,0.68",
	"excision": "L-0.55,0.55,0.2,-0.2 F0.6,-0.6,0.35,0,0,-0.35 D-0.3,-0.4,0.13 D0.4,0.3,0.13",
	"galvanising": "F-0.45,0.6,-0.3,-0.5,-0.15,0.6 F0.15,0.6,0.3,-0.5,0.45,0.6 L0.05,-0.6,-0.08,-0.1,0.08,-0.1,-0.05,0.4",
	"multitrap": "F-0.65,0.3,-0.55,0,-0.25,0,-0.15,0.3 F0.15,0.3,0.25,0,0.55,0,0.65,0.3 F-0.25,-0.3,-0.15,-0.6,0.15,-0.6,0.25,-0.3",
	"rearm": "R0,0,0.5 F0.35,-0.65,0.65,-0.3,0.2,-0.25 D0,0,0.18",
	"skitter": "D0,-0.1,0.3 L-0.25,0.1,-0.55,0.55 L0.25,0.1,0.55,0.55 L-0.05,0.2,-0.15,0.6 L0.05,0.2,0.15,0.6",
	"chainreaction": "D-0.5,0.35,0.16 D0,0,0.22 D0.45,-0.4,0.28 L-0.5,0.35,0.45,-0.4",
	"chaosattune": "R0,0,0.6 F0,-0.4,0.3,0.1,0,0.35,-0.3,0.1",
	"blazingcrit": "F0,-0.68,0.16,-0.16,0.68,0,0.16,0.16,0,0.68,-0.16,0.16,-0.68,0,-0.16,-0.16",
	"leverage": "L-0.65,0.1,0.65,-0.3 F0,0,0.2,0.5,-0.2,0.5 D-0.5,-0.15,0.17",
	"brambleslam": "L-0.6,0.5,0.6,0.5 F-0.45,0.4,-0.3,-0.2,-0.15,0.4 F0,0.4,0.1,-0.5,0.25,0.4 F0.35,0.4,0.5,0,0.6,0.4",
	"enragedcry": "D-0.3,0,0.24 L0,-0.3,0.25,0 L0.25,0,0,0.3 L0.3,-0.55,0.62,0 L0.62,0,0.3,0.55",
	"enduring": "D0,0.1,0.35 L0,-0.3,0,-0.65 L-0.35,-0.15,-0.6,-0.4 L0.35,-0.15,0.6,-0.4",
	"upheaval": "L0,0.65,-0.5,-0.5 L0,0.65,0,-0.65 L0,0.65,0.5,-0.5",
	"eruption": "F-0.6,0.6,-0.2,-0.1,0.2,-0.1,0.6,0.6 D-0.3,-0.45,0.13 D0.05,-0.58,0.15 D0.4,-0.4,0.12",
	"culmination": "F-0.6,0.6,-0.6,0.3,-0.3,0.3,-0.3,0.6 F-0.15,0.6,-0.15,0,0.15,0,0.15,0.6 F0.3,0.6,0.3,-0.5,0.6,-0.5,0.6,0.6",
	"cadence": "D-0.5,0.3,0.14 D-0.1,0.1,0.18 D0.4,-0.2,0.25 L0.6,-0.2,0.6,-0.65",
	"clash": "L-0.55,-0.55,0.5,0.5 L0.55,-0.55,-0.5,0.5 D0,0,0.16",
	"bloodlust": "F0,-0.65,0.4,0.1,0.25,0.5,0,0.62,-0.25,0.5,-0.4,0.1",
	"fierydeath": "D0,-0.2,0.34 F-0.25,0.15,0.25,0.15,0.2,0.5,-0.2,0.5 L-0.6,-0.1,-0.5,-0.5 L0.6,-0.1,0.5,-0.5",
	"physmastery": "F-0.3,-0.3,0.35,-0.3,0.35,0.3,-0.3,0.3 L0,0.3,0,0.66 L-0.5,-0.6,0.5,-0.6",
	"battershout": "F-0.4,-0.5,-0.05,-0.5,-0.2,0,0,0.5,-0.4,0.2 F0.1,-0.5,0.4,-0.5,0.4,0.2,0.15,0.5,0,0 L-0.65,-0.3,-0.65,0.3 L0.65,-0.3,0.65,0.3",
	"firemastery": "F0,-0.65,0.35,0,0.3,0.4,0,0.6,-0.3,0.4,-0.38,0.05",
	"igniter": "F-0.1,-0.5,0.25,0,0.15,0.4,-0.1,0.5,-0.35,0.35,-0.4,0 L0.4,0.1,0.65,-0.15 L0.35,-0.3,0.5,-0.6",
	"wildfire": "F-0.35,-0.35,-0.1,0.1,-0.35,0.45,-0.6,0.1 F0.35,-0.35,0.6,0.1,0.35,0.45,0.1,0.1 L-0.6,0.65,0.6,0.65",
	"ancestralfire": "F0,-0.45,0.25,0.05,0.18,0.35,-0.18,0.35,-0.25,0.05 R0,0,0.66",
	"abundant": "D-0.3,0.1,0.28 D0.35,-0.25,0.2 L0.3,0.3,0.3,0.6 L0.15,0.45,0.45,0.45",
	"remnantpower": "D0,0.15,0.36 F0,-0.65,0.25,-0.32,-0.25,-0.32",
	"wildshards": "F0,-0.68,0.1,-0.2,-0.1,-0.2 F0,0.68,0.1,0.2,-0.1,0.2 F-0.68,0,-0.2,-0.1,-0.2,0.1 F0.68,0,0.2,-0.1,0.2,0.1",
	"shiftingcast": "L-0.6,-0.35,0.1,-0.35 L-0.6,0,0.35,0 L-0.6,0.35,0.1,0.35 F0.68,0,0.3,-0.3,0.3,0.3",
	"deliberation": "R0,0,0.62 L0,0,0,-0.4 L0,0,0.28,0.15",
	"zenith": "F0,-0.6,0.5,0.1,0.2,0.1,0.2,0.6,-0.2,0.6,-0.2,0.1,-0.5,0.1",
	"risingtempest": "D-0.4,0.4,0.16 D0,0.05,0.2 D0.4,-0.38,0.25",
	"expand": "R0,0,0.25 R0,0,0.66 L0.2,-0.2,0.42,-0.42 L-0.2,0.2,-0.42,0.42",
	"hourglass": "F-0.4,-0.6,0.4,-0.6,0,0 F0,0,0.4,0.6,-0.4,0.6",
	"mysticism": "R0,0,0.64 F0,-0.4,0.12,-0.12,0.4,0,0.12,0.12,0,0.4,-0.12,0.12,-0.4,0,-0.12,-0.12",
	"expose_cold": "R0,0,0.42 L0,-0.68,0,0.68 L-0.68,0,0.68,0 D0,0,0.14",
	"pursuit": "L-0.65,0,0.1,0 F0.6,0,0.1,-0.3,0.1,0.3 D-0.3,-0.45,0.14",
	"retreat": "L0.65,0,-0.1,0 F-0.6,0,-0.1,-0.3,-0.1,0.3 D0.3,-0.45,0.14",
	"rageforged": "F0,-0.65,0.4,0,0.3,0.5,-0.3,0.5,-0.4,0 L-0.55,0.65,0.55,0.65",
	"chargedshots": "L-0.6,0.6,0.2,-0.2 F0.6,-0.6,0.35,0,0,-0.35 D-0.45,-0.4,0.13 D0.45,0.4,0.13",
	"ancestral": "F-0.35,-0.6,0.35,-0.6,0.25,0.6,-0.25,0.6 R0,0,0.68",
	"spectral": "L-0.65,-0.25,0.15,-0.25 F0.6,-0.25,0.15,-0.48,0.15,-0.02 L-0.45,0.35,-0.2,0.35 L-0.05,0.35,0.2,0.35 L0.35,0.35,0.6,0.35",
	"eternalmark": "R-0.3,0,0.32 R0.3,0,0.32",
	"siphoning": "R0,-0.15,0.4 D0,-0.15,0.14 L0,0.25,0,0.68",
	"chargedmark": "R0,0,0.6 L0.12,-0.38,-0.12,0.02,0.12,0.02,-0.1,0.4",
	"bounty": "D0,0.15,0.42 F-0.15,-0.6,0.15,-0.6,0.15,-0.2,-0.15,-0.2",
	"profusion": "D0,-0.4,0.22 D-0.4,0.3,0.22 D0.4,0.3,0.22",
	"deadlypoison": "F0,-0.65,0.42,0.15,0.25,0.55,-0.25,0.55,-0.42,0.15 L-0.55,0.68,0.55,0.68",
	"burstnova": "D0,0,0.16 L0,-0.28,0,-0.66 L0,0.28,0,0.66 L-0.26,-0.14,-0.58,-0.34 L0.26,0.14,0.58,0.34 L-0.26,0.14,-0.58,0.34 L0.26,-0.14,0.58,-0.34",
	"secondwind": "L-0.6,-0.25,0.3,-0.25 L-0.6,0.25,0.3,0.25 F0.65,-0.25,0.28,-0.5,0.28,0 F0.65,0.25,0.28,0,0.28,0.5",
	"frozenspite": "F0,-0.65,0.22,0,-0.22,0 F-0.45,0.05,-0.2,0.62,-0.65,0.62 F0.45,0.05,0.65,0.62,0.2,0.62",
	"cannibalism": "F-0.6,-0.3,0.6,-0.3,0.4,0.05,0.2,-0.15,0,0.1,-0.2,-0.15,-0.4,0.05 F-0.5,0.5,-0.25,0.2,0,0.4,0.25,0.2,0.5,0.5",
	"coldmastery": "L0,-0.65,0,0.2 L-0.38,-0.44,0.38,0 L0.38,-0.44,-0.38,0 L-0.3,0.55,0.3,0.55",
	"culling": "L-0.55,0.55,0.35,-0.35 F0.2,-0.65,0.65,-0.65,0.65,-0.2 L-0.6,0.15,-0.15,0.6",
	"execute": "D0,-0.25,0.3 L-0.55,0.35,0.55,0.35 L-0.4,0.6,0.4,0.6",
	"confluence": "D-0.35,0.25,0.2 D0.35,0.25,0.2 D0,-0.35,0.2 R0,0,0.66",
	"stoicism": "D0,-0.4,0.2 F-0.3,-0.12,0.3,-0.12,0.55,0.55,-0.55,0.55",
	"livinglight": "L-0.55,-0.5,-0.1,-0.2,-0.3,0.05,0.25,0.3 D0.4,0.4,0.2",
	"shockcond": "D0,0,0.18 L-0.15,-0.15,-0.4,-0.3,-0.3,-0.6 L0.15,-0.15,0.4,-0.3,0.35,-0.6 L0,0.2,0.1,0.4,-0.1,0.65",
	"demolisher": "F-0.45,-0.5,0.05,-0.5,-0.15,0,0.05,0.55,-0.38,0.15 F0.2,-0.5,0.5,-0.5,0.4,0.15,0.15,0.4,0,0",
	"armourboom": "F-0.35,-0.25,0.35,-0.25,0.28,0.2,0,0.5,-0.28,0.2 L-0.65,-0.5,-0.45,-0.35 L0.65,-0.5,0.45,-0.35 L0,-0.7,0,-0.45 L-0.65,0.3,-0.45,0.25 L0.65,0.3,0.45,0.25",
	"longfuse": "D-0.2,0.3,0.34 L0,0,0.1,-0.35,0.4,-0.3,0.5,-0.6",
	"splintertotem": "F-0.45,-0.35,-0.15,-0.35,-0.15,0.6,-0.45,0.6 F0.15,-0.1,0.45,-0.1,0.45,0.6,0.15,0.6 D-0.3,-0.52,0.13 D0.3,-0.27,0.13",
	"escalating": "F-0.2,0.1,0.2,0.1,0.2,0.65,-0.2,0.65 L-0.35,-0.1,0,-0.4,0.35,-0.1 L-0.35,-0.35,0,-0.65,0.35,-0.35",
	"hardytotem": "F-0.18,-0.6,0.18,-0.6,0.18,0.65,-0.18,0.65 L-0.5,-0.3,-0.5,0.5 L0.5,-0.3,0.5,0.5",
	"innervate": "R0,0,0.4 L0.1,-0.65,-0.15,0,0.15,0,-0.1,0.65",
	"ballistics": "L-0.65,0.3,0.1,-0.25 F0.6,-0.6,0.25,0.05,-0.05,-0.35 L-0.65,0,-0.35,-0.2 L-0.3,0.45,0,0.25",
	"heavyproj": "D0.15,0,0.42 L-0.65,-0.2,-0.4,-0.2 L-0.65,0.2,-0.4,0.2",
	"direstrike": "F0,0.6,-0.55,0,-0.3,-0.45,0,-0.2,0.3,-0.45,0.55,0 L-0.6,0.6,0.6,-0.6",
	"precision": "R0,0,0.5 L0,-0.68,0,-0.25 L0,0.68,0,0.25 L-0.68,0,-0.25,0 L0.68,0,0.25,0",
	"herbalism": "F0,-0.65,0.35,-0.15,0,0.25,-0.35,-0.15 L0,0.25,0,0.68 L0,0.5,0.3,0.3",
	"refraction": "F-0.3,-0.5,0.3,-0.5,0.3,0.35,0,0.6,-0.3,0.35 L-0.68,-0.3,-0.42,-0.1 L0.42,-0.1,0.68,-0.3",
	"mobility": "D0.15,-0.5,0.16 L0.1,-0.3,-0.05,0.15,0.25,0.35,0.2,0.68 L-0.05,0.15,-0.3,0.55 L-0.35,-0.05,0.05,-0.2,0.4,0",
	"chaosmastery": "R0,0,0.62 L0,0.4,0,-0.4 L-0.28,-0.12,0,-0.42,0.28,-0.12",
	"acrimony": "F0,-0.6,0.36,0.1,0,0.5,-0.36,0.1 L-0.6,0.62,0.6,0.62",
	"muster": "D-0.42,-0.1,0.2 D0,-0.35,0.22 D0.42,-0.1,0.2 L-0.55,0.45,0.55,0.45",
	"hulking": "D0,-0.4,0.22 F-0.55,-0.1,0.55,-0.1,0.35,0.6,-0.35,0.6",
	"crazed": "D0,0,0.5 L-0.5,-0.65,-0.2,-0.4 L0.5,-0.65,0.2,-0.4 L0,-0.75,0,-0.5",
	"loyalty": "F-0.45,-0.5,0.45,-0.5,0.38,0.15,0,0.6,-0.38,0.15",
	"splash": "D0,0.1,0.22 L-0.6,0.1,-0.35,0.1 L0.6,0.1,0.35,0.1 L-0.4,-0.45,-0.22,-0.2 L0.4,-0.45,0.22,-0.2 L-0.5,0.55,0.5,0.55",
	"infernal": "D0,0.25,0.3 F-0.3,0,-0.25,-0.5,0,-0.25,0.05,-0.7,0.3,-0.2,0.3,0.05",
	"ritualcurse": "R0,0,0.64 R0,0,0.35 D0,0,0.1",
	"heightened": "R0,0.15,0.42 F0,-0.68,0.25,-0.3,-0.25,-0.3",
	"hexbloom": "D0,0,0.18 D-0.45,-0.35,0.16 D0.45,-0.35,0.16 D0,0.52,0.16 L0,0,-0.45,-0.35 L0,0,0.45,-0.35 L0,0,0,0.52",
	"doom": "R0,0,0.62 L0,0,0,-0.4 L0,0,0.28,0.15",
	"cursedground": "L-0.65,0.5,0.65,0.5 D0,0.05,0.26 L-0.5,0.25,-0.3,0.5 L0.5,0.25,0.3,0.5",
	"keeps": "D0,-0.1,0.34 R0,0,0.66",
	"profanity": "D0,-0.15,0.32 L-0.5,0.3,0.5,0.62 L0.5,0.3,-0.5,0.62",
	"bigoffer": "F0,-0.7,0.22,0.5,-0.22,0.5 L-0.55,0.6,0.55,0.6 L-0.5,-0.2,-0.3,-0.2 L0.3,-0.2,0.5,-0.2",
	"withertouch": "L0,0.65,0,-0.1 L0,-0.1,-0.4,-0.5 L0,0.15,0.4,-0.25 D-0.42,-0.52,0.12 D0.42,-0.27,0.12",
	"extraction": "D0,0.25,0.28 F0,-0.65,0.25,0.15,-0.25,0.15 L-0.6,-0.4,-0.35,-0.15 L0.6,-0.4,0.35,-0.15",
	"clarity": "F0,-0.65,0.38,0.15,0.2,0.52,-0.2,0.52,-0.38,0.15 L-0.65,-0.3,-0.45,-0.3 L0.45,-0.3,0.65,-0.3",
	"overpower": "D0,0.1,0.3 L-0.5,-0.55,-0.25,-0.3 L0,-0.68,0,-0.38 L0.5,-0.55,0.25,-0.3",
	"fontrage": "F0,-0.65,0.3,-0.1,-0.3,-0.1 D0,0.05,0.3 L-0.55,0.55,0.55,0.55",
	"overabundance": "R-0.25,0.1,0.35 R0.25,0.1,0.35 L0,-0.68,0,-0.35 L-0.17,-0.52,0.17,-0.52",
	"ruthless": "L-0.5,-0.5,-0.5,0.5 L-0.15,-0.5,-0.15,0.5 F0.15,-0.6,0.6,-0.6,0.6,0.6,0.15,0.6",
	"icebite": "L-0.5,-0.3,-0.25,0.15,0,-0.3,0.25,0.15,0.5,-0.3 D0,0.45,0.17",
	"crescentslash": "L-0.6,0.45,-0.35,-0.25,0.15,-0.55,0.65,-0.5 L-0.35,0.5,-0.1,0,0.3,-0.25,0.65,-0.3",
	"perpetual": "D0,0,0.22 L0,-0.6,0.5,-0.3,0.5,0.3,0,0.6,-0.5,0.3,-0.5,-0.3",
	"windwave": "L-0.6,-0.3,0.3,-0.3,0.45,-0.5 L-0.6,0.05,0.5,0.05 L-0.6,0.4,0.2,0.4,0.35,0.6",
	"eternalflame": "F0,-0.65,0.35,0.05,0.25,0.4,-0.25,0.4,-0.35,0.05 L-0.5,0.62,0.5,0.62",
	"searing": "F-0.3,-0.4,-0.05,0.3,-0.5,0.3 F0.3,-0.6,0.6,0.3,0,0.3 L-0.5,0.58,0.5,0.58",
	"impactwave": "D0,0,0.2 R0,0,0.42 R0,0,0.66",
	"brink": "L-0.55,-0.5,-0.55,0.5,0.55,0.5,0.55,-0.5 F-0.4,-0.2,0.4,-0.2,0.4,0.38,-0.4,0.38",
	"aftershock": "L-0.65,0.1,-0.35,-0.3,-0.1,0.3,0.15,-0.5,0.4,0.2,0.65,-0.05",
	"jagged": "F-0.65,0.5,-0.45,-0.2,-0.2,0.5 F-0.2,0.5,0.05,-0.6,0.3,0.5 F0.3,0.5,0.5,-0.1,0.68,0.5",
	"fistofwar": "F-0.4,-0.3,0.4,-0.3,0.45,0.3,-0.45,0.3 L-0.25,0.3,-0.25,0.65,0.25,0.65,0.25,0.3 L-0.2,-0.5,-0.2,-0.3 L0.2,-0.5,0.2,-0.3",
	"ragingcry": "F-0.6,-0.15,-0.3,-0.15,0.05,-0.5,0.05,0.5,-0.3,0.15,-0.6,0.15 L0.25,-0.3,0.35,0,0.25,0.3 L0.48,-0.48,0.64,0,0.48,0.48",
	"corruptcry": "F-0.6,-0.15,-0.3,-0.15,0.05,-0.5,0.05,0.5,-0.3,0.15,-0.6,0.15 D0.4,0.2,0.18 F0.4,-0.35,0.57,0.12,0.23,0.12",
	"volt": "L0.1,-0.65,-0.25,0.05,0.15,0,-0.15,0.65 L-0.6,-0.2,-0.4,-0.2 L-0.65,0.2,-0.45,0.2",
	"longshot": "L-0.65,0,0.35,0 R0.5,0,0.18 D-0.6,0,0.12",
	"fork": "L0,0.65,0,0 L0,0,-0.45,-0.55 L0,0,0.45,-0.55 D-0.45,-0.55,0.13 D0.45,-0.55,0.13",
	"blind": "L-0.6,0,0,-0.35,0.6,0,0,0.35,-0.6,0 L-0.5,0.5,0.5,-0.5",
	"rage": "F0,-0.65,0.35,-0.05,0.4,0.35,0,0.62,-0.4,0.35,-0.35,-0.05",
	"maim": "L-0.45,-0.6,-0.1,0,-0.45,0.6 L-0.1,0,0.55,0.3 L0.3,-0.5,0.5,-0.2",
	"bounce": "L-0.65,-0.5,-0.1,0.45,0.5,-0.4 L0.5,-0.4,0.25,-0.35 L0.5,-0.4,0.5,-0.15 L-0.6,0.6,0.4,0.6",
	"salvo": "L-0.5,0.5,-0.5,-0.3 L-0.17,0.5,-0.17,-0.5 L0.17,0.5,0.17,-0.5 L0.5,0.5,0.5,-0.3",
	"elemfocus": "R0,0,0.66 D0,-0.3,0.15 D-0.28,0.2,0.15 D0.28,0.2,0.15",
	"conduction": "L-0.3,-0.6,-0.5,0,-0.25,0,-0.45,0.6 L0.1,-0.35,0.1,0.35 L0.4,-0.5,0.4,0.5",
	"overcharge": "L0.15,-0.68,-0.3,0.05,0.2,0,-0.15,0.68 L-0.6,-0.35,-0.45,-0.35 L0.45,0.35,0.6,0.35 R0,0,0.68",
	"expose_fire": "L0,-0.65,0.5,-0.4,0.4,0.25,0,0.62,-0.4,0.25,-0.5,-0.4,0,-0.65 F0,-0.35,0.2,0.1,0,0.3,-0.2,0.1",
	"accelerate": "L-0.65,0,0.5,0 L0.2,-0.3,0.55,0,0.2,0.3 L-0.6,-0.35,-0.2,-0.35 L-0.6,0.35,-0.2,0.35",
	"arcane": "L-0.45,-0.4,-0.1,0,-0.45,0.4 L0.0,-0.4,0.35,0,0.0,0.4 D0.58,0,0.1",
	"mastery": "L0.15,-0.65,-0.25,0,0.2,0,-0.15,0.65 D0.5,-0.45,0.13",
	"fortress": "R0,0,0.6 D0,0,0.15 D0,-0.6,0.12 D0,0.6,0.12 D0.6,0,0.12 D-0.6,0,0.12",
	"projection": "R0.3,-0.25,0.33 D-0.4,0.45,0.15 L-0.25,0.3,0.05,0",
	"unleash": "D0,0.1,0.25 R-0.45,-0.35,0.15 R0,-0.52,0.15 R0.45,-0.35,0.15",
	"considered": "R0,0,0.6 L0,0,0,-0.4 L0,0,-0.3,0 D0,0,0.12",
	"controlled": "R0,0,0.45 L-0.65,0,-0.3,0 L0.65,0,0.3,0 D0,0,0.2",
	"hinder": "L-0.5,-0.5,-0.5,0.5 L0,-0.5,0,0.5 L0.5,-0.5,0.5,0.5 L-0.6,0,0.6,0",
	"chaosfreeze": "L0,-0.65,0,0.65 L-0.56,-0.32,0.56,0.32 L-0.56,0.32,0.56,-0.32 D0,0,0.22",
	"pin": "D0,-0.4,0.25 F-0.1,-0.2,0.1,-0.2,0,0.68",
	"feeding": "L-0.5,-0.3,-0.25,0.15,0,-0.3,0.25,0.15,0.5,-0.3 L-0.4,0.5,0.4,0.5",
	"minionmastery": "D0,-0.15,0.3 D-0.5,0.4,0.15 D0.5,0.4,0.15 L-0.25,-0.6,0,-0.5,0.25,-0.6",
	"meatshield": "L0,-0.65,0.5,-0.4,0.4,0.25,0,0.62,-0.4,0.25,-0.5,-0.4,0,-0.65 D0,-0.1,0.22",
	"elemarmy": "D0,-0.35,0.2 D-0.4,0.2,0.2 D0.4,0.2,0.2 L-0.55,0.6,0.55,0.6",
	"lastgasp": "R0,-0.15,0.4 D-0.15,-0.2,0.09 D0.15,-0.2,0.09 L-0.3,0.5,0.3,0.5",
	"instability": "D0,0,0.25 L0,-0.4,0,-0.68 L0.4,0,0.68,0 L-0.4,0,-0.68,0 L0,0.4,0,0.68 L0.3,-0.3,0.48,-0.48 L-0.3,-0.3,-0.48,-0.48",
	"infuse_fire": "R0,0,0.68 F0,-0.5,0.28,0,0.2,0.35,-0.2,0.35,-0.28,0",
	"payload": "D-0.25,0.1,0.3 R0.3,-0.1,0.3 D0.3,-0.1,0.1",
	"fuse": "D0,0.25,0.35 L0.1,-0.1,0.3,-0.4,0.5,-0.35 D0.55,-0.4,0.12",
	"potent": "L0,-0.65,0.5,-0.4,0.4,0.25,0,0.62,-0.4,0.25,-0.5,-0.4,0,-0.65 L-0.25,-0.1,0.25,-0.1 L0,-0.35,0,0.3",
	"barrel": "L-0.25,0.6,-0.25,-0.3 L0.25,0.6,0.25,-0.3 D-0.25,-0.45,0.14 D0.25,-0.45,0.14",
	"icicle": "F-0.45,-0.55,-0.1,-0.55,-0.28,0.3 F0,-0.55,0.4,-0.55,0.2,0.65",
	"penetrate": "L0.45,-0.6,0.45,0.6 L-0.65,0,0.2,0 L-0.05,-0.25,0.2,0,-0.05,0.25 L0.1,-0.6,0.1,-0.35 L0.1,0.6,0.1,0.35",
	"brutality": "L-0.5,-0.5,0.5,0.5 L0.5,-0.5,-0.5,0.5 D0,0,0.18",
	"heft": "F-0.5,0.5,0.5,0.5,0.32,-0.1,-0.32,-0.1 R0,-0.3,0.2",
	"impale": "L0,-0.7,0,0.65 L-0.45,-0.35,-0.45,0.35 L0.45,-0.35,0.45,0.35 F-0.2,0.3,0.2,0.3,0,0.7",
	"pulverize": "F-0.4,-0.6,0.4,-0.6,0.4,-0.1,-0.4,-0.1 L-0.6,0.55,-0.25,0.2 L0,0.6,0,0.15 L0.6,0.55,0.25,0.2",
	"bleed": "D0,0.2,0.34 F0,-0.65,0.31,0.08,-0.31,0.08",
	"deepcuts": "L-0.5,-0.5,-0.2,0.55 L-0.1,-0.6,0.15,0.5 L0.3,-0.5,0.5,0.4",
	"knockback": "L-0.6,-0.4,-0.6,0.4 L-0.4,0,0.6,0 L0.3,-0.3,0.6,0,0.3,0.3",
	"swift": "D-0.3,0.25,0.25 F-0.3,-0.35,-0.07,0.15,-0.53,0.15 L0.1,-0.4,0.45,0,0.1,0.4 L0.35,-0.4,0.7,0,0.35,0.4",
	"momentum": "L-0.65,-0.3,-0.1,-0.3 L-0.5,0,0,0 L-0.65,0.3,-0.1,0.3 D0.35,0,0.28",
	"lifeleech": "F0,0.6,-0.55,-0.1,-0.45,-0.45,-0.15,-0.5,0,-0.25,0.15,-0.5,0.45,-0.45,0.55,-0.1",
	"vitality": "L0,-0.6,0,0.6 L-0.6,0,0.6,0 R0,0,0.68",
	"premeditation": "R0,0.05,0.5 L0,-0.25,0,0.1,0.25,0.25 L-0.3,-0.65,0.3,-0.65",
}
const TABS := {"gear": "Gear", "gems": "Gems", "special": "Special"}
const BAG_PAGES := ["gear", "gems", "stash"]   # the bag is open next to these
const GEM_FILTERS := {"all": "All", "skill": "Skills", "support": "Supports", "uncut": "Uncut"}

var hero: Node3D
var tooltip: Control
var _page := ""               # "gems", "gear" or "" when closed
var _cutting := -1            # bag slot of the raw gem being cut, -1 = none
var _cut_for := ""            # the spell a new support is for
var _craft_item := {}         # the gear being crafted, {} = none
var _selected: Variant = null  # a bag slot (number), a worn slot (text), or null for nothing
var _craft_kind := "prefix"
var _craft_place := 0
var _other_weapons := false   # which skills are shown for a raw gem
var _craft_result := {}       # a new roll waiting for "keep old" or "keep new", {} = none
var _recycling := false       # choosing what to recycle
var _marked := {}             # bag slots chosen for it
var _tree: Control
var _left: PanelContainer
var _right: PanelContainer
var _tab := "gear"            # of the bag
var _gem_filter := "all"
var _bag_scroll := 0
var _dragged := {}             # what the mouse is carrying
var _hover: PanelContainer     # details of the item under the mouse
var _pin: PanelContainer       # the same for the selected item, with buttons or the crafting menu
var _pin_from := Rect2()       # the slot it belongs to


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Gems.changed.connect(_refresh_later)
	Gems.open_window.connect(_open)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo) or hero.is_dead():
		return
	match event.physical_keycode:
		KEY_G: _open("" if _page == "gems" else "gems")
		KEY_C: _open("" if _page == "gear" else "gear")
		KEY_P: _open("" if _page == "tree" else "tree")
		KEY_L: _open("" if _page == "legends" else "legends")
		KEY_K:
			if Progress.level >= Tuning.max_level:
				_open("" if _page == "stars" else "stars")
			else:
				Gems.message.emit("Star levels begin after level %d" % Tuning.max_level)
		KEY_F2:
			if DebugWindow.allowed():
				_open("" if _page == "settings" else "settings")
		KEY_F1:
			if DebugWindow.allowed():
				_open("" if _page == "debug" else "debug")
		KEY_ESCAPE:
			if is_open():
				_open("")


## A window in the middle that covers nearly the whole screen.
func is_big() -> bool:
	return _page in ["maps", "legends", "stars", "tree"]


func is_open() -> bool:
	return _page != ""


func _open(page: String) -> void:
	_selected = null
	_craft_item = {}
	_craft_result = {}
	if page in ["gems", "gear"] and page != _page:
		if _page in BAG_PAGES and _tab != page:
			_leave_tab()
		_tab = page
		_bag_scroll = 0
	elif page not in BAG_PAGES and _page in BAG_PAGES:
		_leave_tab()
	_page = page
	if page == "stash":
		Stash.open()
	_recycling = false
	_marked = {}
	_cutting = -1
	_cut_for = ""
	Net.menu_open = "window" if page != "" else ""
	get_tree().paused = page != "" and not Net.online
	_rebuild()


func _refresh_later() -> void:
	if _page not in ["", "tree", "maps", "debug", "legends", "stars", "settings"]:
		_rebuild.call_deferred()


func _rebuild() -> void:
	for panel: Control in [_left, _right, _pin]:
		if panel:
			panel.queue_free()
	_left = null
	_right = null
	_pin = null
	_unhover()
	tooltip.hide_for()
	if _tree:
		_tree.queue_free()
		_tree = null
	if _page == "":
		return
	var pages := {"maps": MapWindow, "debug": DebugWindow, "settings": SettingsTool, "legends": LegendWindow, "stars": StarWindow}
	if pages.has(_page):
		_tree = pages[_page].new()
		_tree.close = func() -> void: _open("")
		add_child(_tree)
		return
	if _page == "tree":
		_tree = TreeView.new()
		_tree.tooltip = tooltip
		_tree.close = func() -> void: _open("")
		add_child(_tree)
		return
	if _selected_item().is_empty():
		_selected = null
		_craft_item = {}
	for slot: int in _marked.keys():
		if Gems.bag[slot].get("kind", "") != "gear":
			_marked.erase(slot)
	if _cutting >= 0 and not Gems.bag[_cutting].is_empty():
		_fill_cutting()
	elif _page == "gems":
		_left = _panel(Vector2(60, 60), "Skill gems")
		_fill_skills(_left.get_child(0))
	elif _page == "stash":
		_left = _panel(Vector2(60, 40), "Stash      shared by all your characters")
		_fill_stash(_left.get_child(0))
	else:
		_left = _panel(Vector2(30, 30), "Equipment")
		_fill_gear(_left.get_child(0))
	_right = _panel(Vector2(size.x - BAG_WIDTH - 40 - 36, 40), "Bag")
	var shards := _text("%d shard%s" % [Gems.shards, "" if Gems.shards == 1 else "s"], 20, Color(1.0, 0.6, 0.4))
	shards.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_right.get_child(0).get_child(0).add_child(shards)
	shards.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shards.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fill_bag(_right.get_child(0))
	if _selected != null and _cutting < 0:
		_show_pin()


# --- Left side: equipment ---

func _fill_gear(list: VBoxContainer) -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 8)
	list.add_child(grid)
	for slot: String in Gear.SLOTS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row.custom_minimum_size.x = 300
		grid.add_child(row)
		if Gear.worn.has(slot):
			var item: Dictionary = Gear.worn[slot]
			var button := _item_button(item, 54)
			button.pressed.connect(_select.bind(slot, button))
			button.gui_input.connect(_on_right_click.bind(Gear.take_off.bind(slot)))
			button.mouse_entered.connect(_show_hover.bind(button, item, slot))
			_can_drag(button, "worn", slot, item)
			button.mouse_exited.connect(_unhover)
			if _selected is String and _selected == slot:
				_gold_border(button)
			row.add_child(button)
			row.add_child(_text(item.name, 18, Gear.RARITY_COLORS[item.rarity]))
		else:
			var free := _square(54)
			_can_drag(free, "worn", slot, {})
			row.add_child(free)
			row.add_child(_text(Gear.SLOT_NAMES[slot], 18, Color(0.45, 0.45, 0.5)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	list.add_child(row)
	row.add_child(_text("Level %d" % Progress.level, 20, Color(1.0, 0.85, 0.5)))
	var points := Passives.points_left()
	_action(row, "Skill tree (P)" + ("   %d left" % points if points > 0 else ""), _open.bind("tree"))
	_action(row, "Legends (L)", _open.bind("legends"))
	if Progress.level >= Tuning.max_level:
		_action(row, "Stars (K)" + ("   %d left" % Progress.stars_left() if Progress.stars_left() > 0 else ""), _open.bind("stars"))
	if points > 0:
		row.get_child(1).add_theme_color_override("font_color", Color(0.6, 1.0, 0.65))
	var stats := StatsPage.new()
	stats.hero = hero
	list.add_child(stats)


# --- Left side: crafting ---

func _on_right_click(event: InputEvent, action: Callable) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		action.call_deferred()


func _choose_craft_item(item: Dictionary) -> void:
	_craft_item = item
	_craft_result = {}
	_cutting = -1
	_choose_place("prefix")
	_rebuild.call_deferred()


## Picks the first empty place of a kind, or the first one when all are used.
func _choose_place(kind: String) -> void:
	_craft_kind = kind
	_craft_place = 0
	for place in Gear.PLACES:
		if Gear.stat_in(_craft_item, kind, place).is_empty():
			_craft_place = place
			return


## Left: the item with its 3 prefix and 3 suffix places. Right: what can appear, or the result.
func _fill_crafting(list: VBoxContainer) -> void:
	var halves := HBoxContainer.new()
	halves.add_theme_constant_override("separation", 26)
	list.add_child(halves)
	var item_side := VBoxContainer.new()
	item_side.custom_minimum_size.x = 425
	item_side.add_theme_constant_override("separation", 6)
	halves.add_child(item_side)
	var pool_side := VBoxContainer.new()
	pool_side.custom_minimum_size.x = 385
	pool_side.add_theme_constant_override("separation", 4)
	halves.add_child(pool_side)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	item_side.add_child(head)
	head.add_child(_item_button(_craft_item, 84))
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	head.add_child(words)
	var lines := Gear.describe(_craft_item)
	words.add_child(_text(lines[0][0], 22, lines[0][1]))
	for i in range(1, 3 + _craft_item.base.size()):
		words.add_child(_text(lines[i][0], 16, lines[i][1]))

	if _craft_item.has("power"):
		item_side.add_child(_wrapped(Gear.power_text(_craft_item), Gems.LEGENDARY, 425.0))
	if _craft_item.has("jewel"):
		item_side.add_child(_wrapped("Socket:  " + Relics.socket_text(_craft_item).replace("\n", ",  "), Relics.JEWEL_COLOR, 425.0))

	for kind: String in ["prefix", "suffix"]:
		item_side.add_child(_text("Prefixes" if kind == "prefix" else "Suffixes", 18, Gear.KIND_COLORS[kind]))
		for place in Gear.PLACES:
			var roll := Gear.stat_in(_craft_item, kind, place)
			var button := _wide_button("+  empty" if roll.is_empty() else Gear.stat_line(roll), 425)
			_slot_look(button, kind == _craft_kind and place == _craft_place)
			button.add_theme_color_override("font_color", Color(0.5, 0.5, 0.55) if roll.is_empty() else Gear.KIND_COLORS[kind])
			button.disabled = not _craft_result.is_empty()
			button.pressed.connect(func() -> void:
				_craft_kind = kind
				# Empty places fill up from the top.
				_craft_place = mini(place, Gear._count(_craft_item, kind))
				_rebuild.call_deferred())
			item_side.add_child(button)

	if _craft_result.is_empty():
		_fill_pool(pool_side)
	else:
		_fill_result(pool_side)


func _fill_pool(side: VBoxContainer) -> void:
	var old := Gear.stat_in(_craft_item, _craft_kind, _craft_place)
	side.add_child(_text(("Adds a random %s" if old.is_empty() else "Replaces it with a random %s") % _craft_kind, 20))
	var ids := Gear.pool(_craft_item, _craft_kind, _craft_place)
	var tiers := Gear.tier_chances(_craft_item.level)
	var best: int = tiers.keys().min()
	ids.sort_custom(func(a: String, b: String) -> bool: return Gear.weight(_craft_item, a) > Gear.weight(_craft_item, b))
	var all: float = ids.reduce(func(sum: float, id: String) -> float: return sum + maxf(Gear.weight(_craft_item, id), 1.0), 0.0)
	for id: String in ids:
		var row := HBoxContainer.new()
		side.add_child(row)
		var name_label := _text(Gear.stat_name(id), 16, Gear.KIND_COLORS[_craft_kind])
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)
		var sign := "%" if "%%" in Gear.STAT_TEXT[Tuning.gear_stats[id].stat] else ""
		row.add_child(_text("%d-%d%s" % [Gear.limits(id, Gear.WORST_TIER)[0], Gear.limits(id, best)[1], sign], 16, Color.WHITE))
		var chance := _text("%.1f%%" % (100.0 * maxf(Gear.weight(_craft_item, id), 1.0) / all), 16, GREY)
		chance.custom_minimum_size.x = 72
		chance.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(chance)
	side.add_child(HSeparator.new())
	var parts: Array[String] = []
	for tier: int in tiers:
		parts.append("T%d  %s%%" % [tier, String.num(tiers[tier], 0 if tiers[tier] >= 1.0 else 1)])
	side.add_child(_text("Tier chances for item tier %d" % best, 16, GREY))
	var tier_text := _text("     ".join(parts), 16)
	tier_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tier_text.custom_minimum_size.x = 385   # without a width it counts as one word per line and gets very high
	side.add_child(tier_text)

	var craft := _big_button(("Craft" if old.is_empty() else "Craft again") + "     (%d shard%s left)" % [Gems.shards, "" if Gems.shards == 1 else "s"])
	craft.disabled = Gems.shards < 1
	craft.pressed.connect(_craft)
	side.add_child(craft)
	# The selected place is always the one that is crafted. This one goes on to the next place.
	if not old.is_empty() and Gear._count(_craft_item, _craft_kind) < Gear.PLACES:
		var next := _again_button("Craft the next empty %s" % _craft_kind)
		next.pressed.connect(func() -> void:
			_choose_place(_craft_kind)
			_craft())
		side.add_child(next)
	if craft.disabled:
		side.add_child(_text("No shards. Bosses and chests have them, or break a rare item.", 15, Color(1.0, 0.6, 0.4)))


func _craft() -> void:
	var roll := Gear.roll_craft(_craft_item, _craft_kind, _craft_place)
	if roll.is_empty():
		return
	if Gear.stat_in(_craft_item, _craft_kind, _craft_place).is_empty():
		_accept(roll)
	else:
		_craft_result = roll
	_rebuild.call_deferred()


func _accept(roll: Dictionary) -> void:
	Gear.put_in(_craft_item, _craft_kind, _craft_place, roll)   # stays selected, so "Craft again" is about this one
	_craft_result = {}


## Before and after, like Torchlight Infinite. The shards are spent either way.
func _fill_result(side: VBoxContainer) -> void:
	var old := Gear.stat_in(_craft_item, _craft_kind, _craft_place)
	side.add_child(_text("Which one do you keep?", 20))
	for choice: Array in [["Before", old, "Keep the old one"], ["After", _craft_result, "Keep the new one"]]:
		side.add_child(_text(choice[0], 17, GREY))
		side.add_child(_text(Gear.stat_line(choice[1]), 19, Gear.KIND_COLORS[_craft_kind]))
		var button := _big_button(choice[2])
		button.pressed.connect(func() -> void:
			if choice[0] == "After":
				_accept(_craft_result)
			_craft_result = {}
			_rebuild.call_deferred())
		side.add_child(button)
	side.add_child(HSeparator.new())
	var again := _again_button("Craft again     (%d shard%s left)" % [Gems.shards, "" if Gems.shards == 1 else "s"])
	again.pressed.connect(_craft)
	side.add_child(again)
	side.add_child(_text("Keeps the old one and rolls a new one." if Gems.shards > 0 else "No shards left.", 15, GREY))


## Rolls the same place once more, for one shard.
func _again_button(text: String) -> Button:
	var button := _big_button(text)
	button.disabled = Gems.shards < 1
	button.add_theme_color_override("font_color", Color(1.0, 0.9, 0.6))
	return button


func _big_button(text: String) -> Button:
	var button := _wide_button(text, 385)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.custom_minimum_size.y = 52
	button.add_theme_font_size_override("font_size", 21)
	for state: String in ["normal", "hover", "pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.42, 0.2, 0.1) if state == "normal" else Color(0.56, 0.28, 0.13)
		box.border_color = Color(0.9, 0.6, 0.3)
		box.set_border_width_all(1)
		box.set_corner_radius_all(5)
		button.add_theme_stylebox_override(state, box)
	return button


func _slot_look(button: Button, chosen: bool) -> void:
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.16, 0.16, 0.2) if state != "hover" else Color(0.24, 0.24, 0.3)
		box.border_color = Color(0.95, 0.78, 0.3) if chosen else Color(0.32, 0.31, 0.3)
		box.set_border_width_all(2 if chosen else 1)
		box.set_corner_radius_all(4)
		box.set_content_margin_all(6)
		button.add_theme_stylebox_override(state, box)


func _wide_button(text: String, wide: float) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size.x = wide
	button.add_theme_font_size_override("font_size", 17)
	return button


## Blue and with an arrow, so it is easy to find.
func _back_button(text: String, wide: float, action: Callable) -> Button:
	var button := _wide_button("       " + text, wide)
	button.custom_minimum_size.y = 44
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.add_theme_font_size_override("font_size", 20)
	button.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
	for state: String in ["normal", "hover", "pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.13, 0.25, 0.42) if state == "normal" else Color(0.19, 0.36, 0.58)
		box.border_color = Color(0.45, 0.68, 0.95)
		box.set_border_width_all(2)
		box.set_corner_radius_all(5)
		box.content_margin_left = 10
		button.add_theme_stylebox_override(state, box)
	button.draw.connect(func() -> void:
		var tip := Vector2(16, button.size.y / 2.0)
		for way: Vector2 in [Vector2(18, 0), Vector2(8, -8), Vector2(8, 8)]:
			button.draw_line(tip, tip + way, Color(0.92, 0.96, 1.0), 3.0, true))
	button.pressed.connect(action)
	return button


# --- Left side: socketed gems ---

## With pick, a click chooses the spell that a new support is for.
func _fill_skills(list: VBoxContainer, pick := false) -> void:
	for i in Gems.skill_slots.size():
		var skill: Dictionary = Gems.skill_slots[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		list.add_child(row)
		if skill.is_empty():
			var free := _square(72)
			_can_drag(free, "skill", i, {})
			row.add_child(free)
			row.add_child(_text("Empty skill slot", 18, Color(0.5, 0.5, 0.55)))
			continue
		var on_click := _pick_spell.bind(skill.id) if pick else Gems.choose.bind(i)
		var gem := _skill_button(skill.id, 72)
		gem.pressed.connect(on_click)
		if pick:
			_make_clickable(row, on_click)
		else:
			gem.gui_input.connect(_on_right_click.bind(Gems.unsocket_skill.bind(i)))
			_can_drag(gem, "skill", i, {"kind": "skill", "id": skill.id})
		gem.mouse_entered.connect(func() -> void: tooltip.show_for(gem, Skills.describe(skill.id), _left))
		gem.mouse_exited.connect(tooltip.hide_for)
		if i == Gems.chosen and not pick:
			_gold_border(gem)
		row.add_child(gem)
		var middle := VBoxContainer.new()
		middle.custom_minimum_size.x = 440
		row.add_child(middle)
		var title := "%s, level %d" % [Gems.SKILLS[skill.id].name, skill.level]
		if not Skills.fits_weapon(skill.id):
			title += "  (needs a %s)" % Skills.WEAPONS[skill.id]
		middle.add_child(_text(title, 22))
		var free: int = skill.supports.count("")
		if not pick:
			# Never wider than this, or the window slides under the bag.
			for line: String in _stats_text(skill.id).split("\n"):
				var stats := _text(line, 16, Color(0.75, 0.75, 0.8) if not line.begins_with("+") else Color(1.0, 0.82, 0.55))
				stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				stats.custom_minimum_size.x = 440
				middle.add_child(stats)
		elif free > 0:
			middle.add_child(_text("%d empty socket%s" % [free, "" if free == 1 else "s"], 16, Color(0.35, 0.95, 0.4)))
		else:
			middle.add_child(_text("Sockets are full. The new support goes to your bag", 16, Color(1.0, 0.75, 0.4)))
		var sockets := HBoxContainer.new()
		sockets.add_theme_constant_override("separation", 6)
		row.add_child(sockets)
		for socket: int in Tuning.most_sockets:
			if socket >= skill.supports.size():
				sockets.add_child(_locked_socket(socket + 1))
				continue
			var id: String = skill.supports[socket]
			var button := _square(48) if id == "" else _support_button(id, 48)
			if not pick:
				_can_drag(button, "socket", [i, socket], {} if id == "" else {"kind": "support", "id": id})
			button.pressed.connect(on_click)
			if i == Gems.chosen and not pick:
				_gold_border(button)
			if id != "":
				var hint := "Right click takes it out."
				if pick:
					hint = "Click to choose this spell."
				else:
					button.gui_input.connect(_on_right_click.bind(Gems.unsocket_support.bind(i, socket)))
				button.mouse_entered.connect(func() -> void: tooltip.show_for(button, [
						[Gems.support_name(id, skill.tiers[socket]), Gems.SUPPORTS[id].color.lightened(0.35)],
						[Gems.support_text(id, skill.tiers[socket]), Color.WHITE], [hint, GREY]], _left))
				button.mouse_exited.connect(tooltip.hide_for)
			sockets.add_child(button)
	if pick:
		list.add_child(_text("Click the spell that should get the new support." if Gems.skill_slots.any(func(skill: Dictionary) -> bool: return not skill.is_empty()) \
				else "You have no spell yet. Cut a skill gem and socket it first.", 16, GREY))
		list.add_child(_back_button("Back", 200, _open.bind(_page)))
		return
	list.add_child(_text("Right click sockets a gem from the bag, or takes a socketed gem out.\nLeft click selects a spell. Supports from the bag go into the selected one (gold).", 16, GREY))


## A socket that a Jeweler's Orb can open.
func _locked_socket(number: int) -> Control:
	var place := Control.new()
	place.custom_minimum_size = Vector2(48, 48)
	place.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	place.draw.connect(func() -> void:
		var c := Vector2(24, 24)
		place.draw_arc(c, 15.0, 0, TAU, 28, Color(0.30, 0.29, 0.32), 1.5, true)
		place.draw_rect(Rect2(c + Vector2(-5, -1), Vector2(10, 8)), Color(0.36, 0.35, 0.38))
		place.draw_arc(c + Vector2(0, -1), 3.6, PI, TAU, 12, Color(0.36, 0.35, 0.38), 2.0, true))
	place.mouse_entered.connect(func() -> void:
		var names: Array[String] = []
		for id: String in Tuning.orbs:
			if Tuning.orbs[id].sockets >= number:
				names.append(Tuning.orbs[id].name)
		tooltip.show_for(place, [["Locked socket", Color(0.8, 0.78, 0.74)], ["Opened by a legendary item:", Color.WHITE], [" or ".join(names), Gems.LEGENDARY]], _left))
	place.mouse_exited.connect(tooltip.hide_for)
	return place


## An orb: which skill gets the sockets? Skills that would gain nothing cannot be clicked.
func _list_orb(list: VBoxContainer, orb: Dictionary) -> void:
	var goal: int = Tuning.orbs[orb.id].sockets
	var any := false
	for skill: Dictionary in Gems.skill_slots:
		if skill.is_empty():
			continue
		var have: int = skill.supports.size()
		var useless := have >= goal
		any = any or not useless
		var action := _cut.bind(Gems.use_orb.bind(_cutting, skill.id))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		list.add_child(row)
		var picture := _skill_button(skill.id, 64)
		picture.disabled = useless
		picture.pressed.connect(action)
		row.add_child(picture)
		row.add_child(_make_choice("%s\n%s" % [Gems.SKILLS[skill.id].name, "Already has %d sockets" % have if useless else "From %d to %d sockets" % [have, goal]],
				Gems.SKILLS[skill.id].color.lightened(0.15), useless, action))
		row.modulate.a = 0.45 if useless else 1.0
	if not any:
		list.add_child(_text("None of your skills would gain a socket. Keep the orb for later.", 16, Color(1.0, 0.75, 0.4)))
	list.add_child(_text("Only skills in a skill slot are shown. The supports in it stay.", 16, GREY))
	list.add_child(_back_button("Back", 200, _open.bind(_page)))


func _pick_spell(id: String) -> void:
	_cut_for = id
	_rebuild.call_deferred()


## The whole row reacts to the mouse, not only the gem.
func _make_clickable(row: Control, action: Callable) -> void:
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.mouse_entered.connect(func() -> void: row.modulate = Color(1.25, 1.25, 1.25))
	row.mouse_exited.connect(func() -> void: row.modulate = Color.WHITE)
	row.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			action.call())


func _stats_text(id: String) -> String:
	var stats := Gems.spell_stats(id)
	var parts: Array[String] = []
	if stats.damage > 0.0:
		var text := "%s damage (%d%% of weapon)" % [Tuning.short(stats.damage), roundi(stats.percent * 100)]
		var times: int = maxi(stats.projectiles, stats.ticks) if stats.jumps == 0 else stats.jumps + 1
		parts.append(text + (" x %d" % times if times > 1 else ""))
	parts.append("%d mana" % ceili(stats.mana))
	if stats.form == "minion":
		parts.append("at most %d" % stats.most)
	elif stats.wait > 0.0:
		parts.append("every %.1f s" % stats.wait)
	else:
		parts.append("%.1f per second" % (1.0 / stats.time))
	var added := Gems.extra_text(stats)
	return ", ".join(parts) + ("\n" + added + " damage" if added != "" else "")


# --- Left side: cutting a raw gem ---

func _fill_cutting() -> void:
	var raw: Dictionary = Gems.bag[_cutting]
	if raw.kind == "orb":
		_left = _panel(Vector2(60, 60), "Which skill gets %d sockets?" % Tuning.orbs[raw.id].sockets)
		_list_orb(_left.get_child(0), raw)
	elif raw.kind == "tool" and raw.id == "eye":
		_left = _panel(Vector2(60, 60), "Which skill gets a level more?")
		_list_eye(_left.get_child(0))
	elif raw.kind in ["tool", "jewel"]:
		_left = _panel(Vector2(40, 30), "%s: on which item?" % Gems.item_name(raw))
		_list_gear(_left.get_child(0), raw)
	elif raw.kind == "raw_skill":
		_left = _panel(Vector2(60, 60), "What should this gem become?")
		_list_skills(_left.get_child(0), raw)
	elif _cut_for == "":
		_left = _panel(Vector2(60, 60), "Which spell is this support for?")
		_fill_skills(_left.get_child(0), true)
	else:
		_left = _panel(Vector2(30, 40), "Supports for " + Gems.SKILLS[_cut_for].name)
		_list_supports(_left.get_child(0))


## A Void Chisel, a Blood Drop or a jewel: every worn item with what would happen to it.
func _list_gear(list: VBoxContainer, thing: Dictionary) -> void:
	if thing.kind == "jewel":
		list.add_child(_text(Relics.jewel_lines(thing), 17, Color(0.86, 0.74, 1.0)))
	for slot: String in Gear.SLOTS:
		var item: Dictionary = Gear.worn.get(slot, {})
		if item.is_empty():
			continue
		var can := Relics.outcome(item, thing)
		var action := func() -> void:
			Relics.use_on(item, _cutting)
			if thing.kind == "jewel":
				_cutting = -1
			_page = "gear"
			_rebuild.call_deferred()
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		list.add_child(row)
		var picture := _item_button(item, 56)
		picture.disabled = not can[0]
		picture.pressed.connect(action)
		row.add_child(picture)
		row.add_child(_make_choice("%s\n%s" % [item.name, can[1].replace("\n", "   ")], Gear.RARITY_COLORS[item.rarity], not can[0], action))
		row.modulate.a = 1.0 if can[0] else 0.45
	list.add_child(_text("For an item in the bag: drag it there.", 16, GREY))
	list.add_child(_back_button("Back", 200, _open.bind(_page)))


func _list_eye(list: VBoxContainer) -> void:
	for skill: Dictionary in Gems.skill_slots:
		if skill.is_empty():
			continue
		var full: bool = skill.level >= Tuning.gem_level_most
		var action := func() -> void:
			Relics.use_eye(skill.id, _cutting)
			_rebuild.call_deferred()
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		list.add_child(row)
		var picture := _skill_button(skill.id, 64)
		picture.disabled = full
		picture.pressed.connect(action)
		row.add_child(picture)
		row.add_child(_make_choice("%s\n%s" % [Gems.SKILLS[skill.id].name, "Level %d is the highest" % skill.level if full else "From level %d to %d" % [skill.level, skill.level + 1]],
				Gems.SKILLS[skill.id].color.lightened(0.15), full, action))
	list.add_child(_text("Only skills in a skill slot are shown.", 16, GREY))
	list.add_child(_back_button("Back", 200, _open.bind(_page)))


func _list_skills(list: VBoxContainer, raw: Dictionary) -> void:
	# First the skills of the weapon in the hand. The others only when asked for, there are many.
	var grid := GridContainer.new()
	grid.columns = 7 if _other_weapons else 1
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 6)
	list.add_child(grid)
	for id: String in Gems.SKILLS:
		if Skills.made_for(id, Gear.weapon_type()) == _other_weapons:
			continue
		var owned := Gems.socketed_skill(id)
		var text := "Make a new level %d gem" % raw.level
		var useless := false
		if not owned.is_empty():
			useless = owned.level >= raw.level
			text = "Yours is already level %d" % owned.level if useless \
					else "Raise yours from level %d to %d" % [owned.level, raw.level]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		grid.add_child(row)
		var action := _cut.bind(Gems.cut_skill.bind(_cutting, id))
		var picture := _skill_button(id, 64)
		picture.disabled = useless
		picture.pressed.connect(action)
		row.add_child(picture)
		var kind: String = {"single": "one target", "area": "many targets", "buff": "buff", "move": "movement"}[Gems.SKILLS[id].role]
		if Gems.SKILLS[id].form == "minion":
			kind = "minions"
		if not _other_weapons:   # those are only pictures, their tooltip says the rest
			row.add_child(_make_choice("%s  (%s)\n%s" % [Gems.SKILLS[id].name, kind, text], Gems.SKILLS[id].color.lightened(0.15), useless, action))
		picture.mouse_entered.connect(func() -> void: tooltip.show_for(picture, Skills.describe(id), _left))
		picture.mouse_exited.connect(tooltip.hide_for)
		row.modulate.a = 0.5 if useless else 1.0
	_action(list, "Skills for your %s" % Gear.WEAPON_NAMES[Gear.weapon_type()].to_lower() if _other_weapons else "Skills for other weapons", func() -> void:
		_other_weapons = not _other_weapons
		_rebuild.call_deferred())
	list.add_child(_back_button("Back", 200, func() -> void:
		_other_weapons = false
		_open(_page)))


## One row for each tier, with the supports that start to exist there.
## Tiers that are too good for this gem are not shown.
func _list_supports(list: VBoxContainer) -> void:
	var tier: int = Gems.bag[_cutting].level
	list.add_child(_text("Your gem is tier %d, so any of these becomes a T%d support." % [tier, tier], 17, GREY))
	if not Gems.socketed_skill(_cut_for).supports.has(""):
		list.add_child(_text("All its sockets are full, so the new support goes to your bag.", 17, Color(1.0, 0.75, 0.4)))
	for row_tier in range(7, tier - 1, -1):
		var ids: Array = Gems.SKILLS[_cut_for].supports.filter(func(id: String) -> bool:
			return Tuning.supports[id].from == row_tier)
		if ids.is_empty():
			continue
		var panel := PanelContainer.new()
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.14, 0.14, 0.17)
		box.border_color = Color(0.3, 0.29, 0.26)
		box.set_border_width_all(1)
		box.set_corner_radius_all(4)
		box.set_content_margin_all(8)
		panel.add_theme_stylebox_override("panel", box)
		list.add_child(panel)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		panel.add_child(row)
		row.add_child(_tier_badge(row_tier))
		var tiles := GridContainer.new()   # five next to each other, more would be behind the bag
		tiles.columns = 5
		tiles.add_theme_constant_override("h_separation", 8)
		tiles.add_theme_constant_override("v_separation", 8)
		row.add_child(tiles)
		for id: String in ids:
			tiles.add_child(_support_tile(id, tier))
	if Gems.SKILLS[_cut_for].supports.any(func(id: String) -> bool: return Tuning.supports[id].from < tier):
		list.add_child(_text("Better gems unlock more supports.", 16, GREY))
	if Gems.SKILLS[_cut_for].has("best"):
		list.add_child(_text("The star marks the most popular ones in Path of Exile 2.", 16, GREY))
	list.add_child(_back_button("Back", 200, func() -> void:
		_cut_for = ""
		_rebuild.call_deferred()))


func _tier_badge(tier: int) -> Label:
	var badge := _text("T%d" % tier, 18, Color(0.15, 0.12, 0.05))
	badge.custom_minimum_size = Vector2(42, 28)
	badge.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var gold := StyleBoxFlat.new()
	gold.bg_color = Color(0.72, 0.6, 0.32)
	gold.set_corner_radius_all(4)
	badge.add_theme_stylebox_override("normal", gold)
	return badge


## A round picture with the name below it. What it does is in the tooltip.
func _support_tile(id: String, tier: int) -> Button:
	var skill := Gems.socketed_skill(_cut_for)
	var place: int = skill.supports.find(id)
	var result := Gems.cut_result(id, tier, _cut_for)
	var full: bool = not skill.supports.has("")
	var tile := _square(104)
	tile.custom_minimum_size.x = 140
	var color: Color = Gems.SUPPORTS[id].color
	var popular: bool = Gems.SKILLS[_cut_for].supports.find(id) < Gems.SKILLS[_cut_for].get("best", 0)
	tile.draw.connect(func() -> void:
		_draw_support(tile, id, Vector2(70, 34), 25.0)
		if popular:
			var star := PackedVector2Array()
			for i in 10:
				star.append(Vector2(122, 18) + Vector2.UP.rotated(TAU * i / 10.0) * (9.0 if i % 2 == 0 else 4.0))
			tile.draw_colored_polygon(star, Color(1.0, 0.82, 0.35)))
	var note := ""
	var last := ["Click to make it. It goes to your bag." if full else "Click to make it.", GREY]
	match result:
		"upgrade":
			note = "T%d  >  T%d" % [skill.tiers[place], tier]
			last = ["Better than your T%d. It goes to your bag, right click it there to swap them." % skill.tiers[place] if full
					else "Click to upgrade yours from T%d to T%d." % [skill.tiers[place], tier], Color(0.35, 0.95, 0.4)]
		"have":
			note = "you have T%d" % skill.tiers[place]
			last = ["Yours is already T%d." % skill.tiers[place], GREY]
	for line: Array in [[Gems.SUPPORTS[id].name, 15, Color(0.9, 0.88, 0.8), 62.0],
			[note, 13, Color(0.35, 0.95, 0.4) if result == "upgrade" else GREY, 82.0]]:
		var label := _text(line[0], line[1], line[2])
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.position = Vector2(0, line[3])
		label.size = Vector2(140, 20)
		tile.add_child(label)
	if result == "have":
		tile.modulate.a = 0.45
	else:
		tile.pressed.connect(_cut.bind(Gems.cut_support.bind(_cutting, id, _cut_for)))
	tile.mouse_entered.connect(func() -> void: tooltip.show_for(tile, [
			[Gems.support_name(id, tier), color.lightened(0.35)], [Gems.support_text(id, tier), Color.WHITE], last], _left))
	tile.mouse_exited.connect(tooltip.hide_for)
	return tile


func _cut(action: Callable) -> void:
	action.call()
	_open.call_deferred("gems")


func _make_choice(text: String, color: Color, off: bool, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.disabled = off
	button.focus_mode = Control.FOCUS_NONE
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size.x = 560
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", color.lightened(0.35))
	button.pressed.connect(action)
	return button


# --- Right side: the bag ---

## The bag has three tabs. Gear has its fixed places. Gems and special things are sorted by themselves into groups.
func _fill_bag(list: VBoxContainer) -> void:
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	list.add_child(tabs)
	for id: String in TABS:
		var count := range(Gems.bag.size()).filter(func(i: int) -> bool: return not Gems.bag[i].is_empty() and _tab_at(i) == id).size()
		var tab := _tab_button("%s  %d" % [TABS[id], count], id == _tab, 128)
		tab.pressed.connect(_show_tab.bind(id))
		tab.mouse_entered.connect(func() -> void:   # carrying something over a tab opens it
			if get_viewport().gui_is_dragging():
				_show_tab(id))
		_can_drag(tab, "anywhere", id, {})
		if id != _tab and range(Gems.bag.size()).any(func(i: int) -> bool: return Gems.bag[i].has("new") and _tab_at(i) == id):
			tab.draw.connect(func() -> void: tab.draw_circle(Vector2(tab.size.x - 10, 10), 4.0, NEW, true, -1.0, true))
		tabs.add_child(tab)
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_child(space)
	if _page == "stash":
		_action(tabs, "Equipment (C)", _open.bind("gear"))
	else:
		_action(tabs, "Stash", _open.bind("stash"))
	match _tab:
		"gear": _fill_gear_tab(list)
		"gems": _fill_gem_tab(list)
		"special": _fill_special_tab(list)


func _tab_of(item: Dictionary) -> String:
	match item.kind:
		"gear": return "gear"
		"tool", "jewel", "orb": return "special"
	return "gems"


## Found gems lie between the gear until the player moves them.
func _tab_at(slot: int) -> String:
	return "gear" if slot < Gems.GEAR_SLOTS else _tab_of(Gems.bag[slot])


## What was new in this tab is not new any more.
func _leave_tab() -> void:
	var left := _tab
	Gems.seen(func(i: int) -> bool: return _tab_at(i) == left)


func _show_tab(id: String) -> void:
	if _tab == id:
		return
	_leave_tab()
	_tab = id
	_bag_scroll = 0
	_recycling = false
	_marked = {}
	_rebuild.call_deferred()


func _fill_gear_tab(list: VBoxContainer) -> void:
	var grid := _bag_grid(list)
	for i in Gems.GEAR_SLOTS:
		grid.add_child(_bag_cell(i))
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 6)
	list.add_child(tools)
	_fill_recycling(tools)
	if not _recycling and range(Gems.GEAR_SLOTS).any(func(i: int) -> bool: return Gems.is_gem(Gems.bag[i])):
		_action(tools, "Move all gems to their tab", Gems.put_all_away)
	_bag_hint(list, "Choose a quality, or click single items. Then press Recycle.\nWorn items and gems are safe." if _recycling
			else ("Right click, or drag it: put it into the stash.\nDrag it out of the windows to throw it away." if _page == "stash"
			else "Left click: options and crafting.   Right click: wear, or cut a gem.\nDrag items to move them. Drag them out to throw them away."))


## Like in Path of Exile 2: one group for each level, the best on top, with the uncut gems first.
func _fill_gem_tab(list: VBoxContainer) -> void:
	var filters := HBoxContainer.new()
	filters.add_theme_constant_override("separation", 6)
	list.add_child(filters)
	for id: String in GEM_FILTERS:
		var button := _tab_button(GEM_FILTERS[id], id == _gem_filter, 141)
		button.pressed.connect(func() -> void:
			_gem_filter = id
			_bag_scroll = 0
			_rebuild.call_deferred())
		filters.add_child(button)
	var groups := {}   # order -> [title, color, bag slots]
	for i in range(Gems.GEAR_SLOTS, Gems.bag.size()):
		var item: Dictionary = Gems.bag[i]
		if item.is_empty() or _tab_of(item) != "gems":
			continue
		var is_skill: bool = item.kind in ["skill", "raw_skill"]
		var raw: bool = item.kind.begins_with("raw")
		if (_gem_filter == "uncut" and not raw) or (_gem_filter == "skill" and (raw or not is_skill)) or (_gem_filter == "support" and (raw or is_skill)):
			continue
		# Skills have levels, the highest first. Supports have tiers, and there 1 is the best.
		var order: int = -item.level if is_skill else 1000 + item.level
		if not groups.has(order):
			groups[order] = ["Skill gems  -  level %d" % item.level if is_skill else "Supports  -  tier %d" % item.level,
					Color(0.62, 0.82, 0.95) if is_skill else Color(0.95, 0.80, 0.50), []]
		groups[order][2].append(i)
	var place := _bag_list(list)
	var orders := groups.keys()
	orders.sort()
	for order: int in orders:
		_bag_group(place, groups[order][0], groups[order][1], groups[order][2])
	if groups.is_empty():
		place.add_child(_text("No gems here." if _gem_filter != "all" else "No gems in the bag. Monsters, chests and bosses drop them.", 17, GREY))
	_bag_hint(list, "Right click: cut it, or socket it.   Left click: options.\nOr drag it on a skill." if _page != "stash" else "Right click, or drag it: put it into the stash.")


func _fill_special_tab(list: VBoxContainer) -> void:
	var tools: Array[int] = []
	var jewels := {}
	for i in range(Gems.GEAR_SLOTS, Gems.bag.size()):
		var item: Dictionary = Gems.bag[i]
		if item.is_empty() or _tab_of(item) != "special":
			continue
		if item.kind == "jewel":
			if not jewels.has(item.level):
				jewels[item.level] = []
			jewels[item.level].append(i)
		else:
			tools.append(i)
	var place := _bag_list(list)
	if not tools.is_empty():
		_bag_group(place, "Crafting", Color(1.0, 0.72, 0.42), tools)
	var tiers := jewels.keys()
	tiers.sort()
	for tier: int in tiers:
		_bag_group(place, "Void Jewels  -  tier %d" % tier, Relics.JEWEL_COLOR.lightened(0.25), jewels[tier])
	if tools.is_empty() and jewels.is_empty():
		var nothing := _text("Nothing here yet. The chests of the events in the maps have it:\n\nThe Rift:  Void Chisels and Void Jewels, for sockets in your gear\nBlood Circle:  Blood Drops, for better stats\nSpectral Cat:  Cat's Eyes, for higher skill gems\n\nJeweler's Orbs for your skill gems come here too.", 17, GREY)
		place.add_child(nothing)
	_bag_hint(list, "Right click: use it on something you wear.   Left click: options.\nOr drag it on an item. Hold it over the Gear tab to reach your bag." if _page != "stash" else "Right click, or drag it: put it into the stash.")


## Room for many groups, with a scroll bar.
func _bag_list(list: VBoxContainer) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(BAG_WIDTH, 520)
	list.add_child(scroll)
	_can_drag(scroll, "anywhere", "", {})
	var place := VBoxContainer.new()
	place.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	place.add_theme_constant_override("separation", 6)
	place.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.add_child(place)
	scroll.get_v_scroll_bar().value_changed.connect(func(value: float) -> void: _bag_scroll = int(value))
	_scroll_back.call_deferred(scroll, _bag_scroll)
	return place


## After something changed the list stays where it was.
func _scroll_back(scroll: ScrollContainer, to: int) -> void:
	await get_tree().process_frame
	if is_instance_valid(scroll):
		scroll.scroll_vertical = to


## A title bar, and below it the things, in rows that are filled up with empty places.
func _bag_group(place: VBoxContainer, title: String, color: Color, slots: Array) -> void:
	var bar := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.14, 0.14, 0.17)
	box.border_color = Color(0.30, 0.28, 0.24)
	box.set_border_width_all(1)
	box.set_corner_radius_all(3)
	box.content_margin_left = 10
	bar.add_theme_stylebox_override("panel", box)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(_text(title, 16, color))
	place.add_child(bar)
	# Uncut first, then by name.
	slots.sort_custom(func(a: int, b: int) -> bool:
		var one: Dictionary = Gems.bag[a]
		var two: Dictionary = Gems.bag[b]
		if one.kind.begins_with("raw") != two.kind.begins_with("raw"):
			return one.kind.begins_with("raw")
		return Gems.item_name(one) + str(a) < Gems.item_name(two) + str(b))
	var grid := _bag_grid(place)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for slot: int in slots:
		grid.add_child(_bag_cell(slot))
	for i in posmod(-slots.size(), COLUMNS):
		var empty := _square(CELL)
		_gem_slot_look(empty)
		empty.modulate.a = 0.45
		_can_drag(empty, "anywhere", "", {})
		grid.add_child(empty)


func _bag_cell(i: int) -> Button:
	var item: Dictionary = Gems.bag[i]
	var button := _square(CELL) if item.is_empty() else _item_button(item, CELL)
	_can_drag(button, "bag", i, item)
	if i >= Gems.GEAR_SLOTS:
		_gem_slot_look(button)
	if item.is_empty():
		return button
	if item.has("new"):
		button.draw.connect(_draw_new.bind(button))
	if item.kind == "gear" and Gear.is_better(item):
		button.draw.connect(_draw_better.bind(button))
	if item.count > 1:
		_add_count(button, item.count)
	button.mouse_entered.connect(_show_hover.bind(button, item, i))
	button.mouse_exited.connect(_unhover)
	if _recycling and item.kind != "gear":
		button.modulate.a = 0.35
		return button
	if _recycling:
		button.pressed.connect(_mark.bind(i))
		button.gui_input.connect(_on_right_click.bind(_mark.bind(i)))
		if _marked.has(i):
			button.draw.connect(_draw_mark.bind(button))
		return button
	button.gui_input.connect(_on_right_click.bind(_use_item.bind(i)))
	button.pressed.connect(_select.bind(i, button))
	if _selected is int and _selected == i:
		_gold_border(button)
	return button


## New since the last look at this tab: a soft golden glow from the edges, and a small dot.
func _draw_new(button: Button) -> void:
	for i in 5:
		button.draw_rect(Rect2(Vector2.ONE * (i + 0.5), button.size - Vector2.ONE * (2 * i + 1)), Color(NEW, 0.42 - i * 0.085), false, 1.0)
	button.draw_circle(Vector2(8, 8), 3.0, NEW, true, -1.0, true)


## A green arrow: this makes the hero stronger.
func _draw_better(button: Button) -> void:
	var at := Vector2(button.size.x - 11, button.size.y - 11)
	for one: Array in [[9.0, Color(0.02, 0.05, 0.02)], [6.5, BETTER]]:
		var r: float = one[0]
		button.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, r * 0.8), at + Vector2(-r, r * 0.8)]), one[1])


## The number of a stack, in the corner.
func _add_count(button: Button, count: int) -> void:
	var label := _text(str(count), 16)
	label.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04))
	label.add_theme_constant_override("outline_size", 7)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.offset_right = -4
	label.offset_bottom = 1
	button.add_child(label)


func _bag_hint(list: VBoxContainer, text: String) -> void:
	var hint := _text(text, 16, GREY)
	hint.custom_minimum_size.x = BAG_WIDTH
	list.add_child(hint)


func _tab_button(text: String, on: bool, wide: float) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(wide, 38)
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", Color(1.0, 0.90, 0.62) if on else Color(0.72, 0.70, 0.68))
	for state: String in ["normal", "hover", "pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.30, 0.23, 0.12) if on else (Color(0.20, 0.19, 0.21) if state == "hover" else Color(0.13, 0.13, 0.15))
		box.border_color = Color(0.85, 0.66, 0.32) if on else Color(0.33, 0.30, 0.26)
		box.set_border_width_all(1)
		box.set_corner_radius_all(4)
		button.add_theme_stylebox_override(state, box)
	return button


func _fill_stash(list: VBoxContainer) -> void:
	var grid := _bag_grid(list)
	for i in Stash.items.size():
		var item: Dictionary = Stash.items[i]
		if item.is_empty():
			var empty := _square(CELL)
			_can_drag(empty, "stash", i, {})
			grid.add_child(empty)
			continue
		var button := _item_button(item, CELL)
		if item.count > 1:
			_add_count(button, item.count)
		button.mouse_entered.connect(_show_hover.bind(button, item, "stash"))
		button.mouse_exited.connect(_unhover)
		_can_drag(button, "stash", i, item)
		var take := func() -> void:
			Stash.take(i)
			_rebuild()
		button.pressed.connect(func() -> void: take.call_deferred())
		button.gui_input.connect(_on_right_click.bind(take))
		grid.add_child(button)
	list.add_child(_text("Click an item here to take it. Right click an item in the bag to put it here.", 16, GREY))


func _bag_grid(list: VBoxContainer) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	list.add_child(grid)
	return grid


## Blue slots, so the place for gems stands out.
func _gem_slot_look(button: Button) -> void:
	for state: String in ["normal", "hover", "pressed"]:
		var box: StyleBoxFlat = button.get_theme_stylebox(state)
		box.bg_color = Color(0.12, 0.17, 0.25) if state == "normal" else Color(0.18, 0.25, 0.36)
		box.border_color = Color(0.30, 0.44, 0.60)


# --- Recycling many items at once ---

func _fill_recycling(row: HBoxContainer) -> void:
	if not _recycling:
		_action(row, "Recycle ...", func() -> void:
			_recycling = true
			_marked = {}
			_selected = null
			_craft_item = {}
			_craft_result = {}
			_rebuild())
		return
	_quality_button(row, "All", [0, 1, 2], Color(1.0, 0.75, 0.45))
	_quality_button(row, "White", [0], Gear.RARITY_COLORS[0])
	_quality_button(row, "Blue", [1], Gear.RARITY_COLORS[1])
	_quality_button(row, "Yellow", [2], Gear.RARITY_COLORS[2])
	var gain := 0
	for slot: int in _marked:
		gain += Tuning.break_shards[Gems.bag[slot].rarity]
	var text := "Recycle %d" % _marked.size()
	if gain > 0:
		text += "  (+%d shard%s)" % [gain, "" if gain == 1 else "s"]
	_action(row, text, func() -> void:
		var slots := _marked.keys()
		_recycling = false
		_marked = {}
		Gems.recycle_gear(slots)
		_rebuild())
	var confirm: Button = row.get_child(row.get_child_count() - 1)
	confirm.disabled = _marked.is_empty()
	confirm.add_theme_color_override("font_color", Color(1.0, 0.55, 0.45))
	_action(row, "Cancel", func() -> void:
		_recycling = false
		_marked = {}
		_rebuild())


## Marks all gear of a quality. Pressed again, it takes the marks away.
func _quality_button(row: HBoxContainer, text: String, qualities: Array, color: Color) -> void:
	var slots: Array[int] = []
	for i in Gems.bag.size():
		if Gems.bag[i].get("kind", "") == "gear" and Gems.bag[i].rarity in qualities:
			slots.append(i)
	var all_marked := not slots.is_empty() and slots.all(func(slot: int) -> bool: return _marked.has(slot))
	_action(row, text, func() -> void:
		for slot in slots:
			if all_marked:
				_marked.erase(slot)
			else:
				_marked[slot] = true
		_rebuild())
	var button: Button = row.get_child(row.get_child_count() - 1)
	button.add_theme_color_override("font_color", color)
	button.disabled = slots.is_empty()
	if all_marked:
		_gold_border(button)


func _mark(slot: int) -> void:
	if _marked.has(slot):
		_marked.erase(slot)
	else:
		_marked[slot] = true
	_rebuild.call_deferred()


## A red frame with a cross in the corner.
func _draw_mark(button: Button) -> void:
	var red := Color(1.0, 0.3, 0.22)
	button.draw_rect(Rect2(Vector2.ZERO, button.size), Color(red, 0.22))
	button.draw_rect(Rect2(Vector2.ONE, button.size - Vector2.ONE * 2.0), red, false, 3.0)
	var corner := Vector2(button.size.x - 10, 10)
	for way: Vector2 in [Vector2(5, 5), Vector2(5, -5)]:
		button.draw_line(corner - way, corner + way, Color(0.1, 0.02, 0.02), 6.0, true)
		button.draw_line(corner - way, corner + way, red, 3.0, true)


# --- Details of an item, in a window that floats next to the bag ---

func _show_hover(button: Control, item: Dictionary, slot: Variant) -> void:
	_unhover()
	if get_viewport().gui_is_dragging():
		return
	if _selected != null and is_same(_selected, slot):
		return   # its details are already open
	var hint := ""
	if _page == "stash" and not _recycling:
		hint = "Click: take it." if slot is String else "Right click: put it into the stash."
	elif not _recycling:
		if item.kind == "gear":
			hint = "Left click: options and crafting.   Right click: %s." % ("take off" if slot is String else "wear")
		else:
			hint = "Left click: options.   Right click: %s." % ("use" if item.kind in ["orb", "tool", "jewel"] else ("cut" if item.kind.begins_with("raw") else "socket"))
	_hover = _float()
	_fill_details(_hover.get_child(0), item)
	if hint != "":
		_hover.get_child(0).add_child(_text(hint, 14, GREY))
	_ignore_mouse(_hover)
	_place(_hover, button.get_global_rect(), slot is String)


func _unhover() -> void:
	if _hover:
		_hover.queue_free()
		_hover = null


func _ignore_mouse(part: Control) -> void:
	part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in part.get_children():
		if child is Control:
			_ignore_mouse(child)


## The selected item: details and buttons, or the crafting menu.
func _show_pin() -> void:
	_pin = _float()
	var list: VBoxContainer = _pin.get_child(0)
	if not _craft_item.is_empty():
		_fill_crafting(list)
	else:
		_fill_details(list, _selected_item())
		_add_actions(list)
	# A small cross to close it.
	var corner := Control.new()
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pin.add_child(corner)
	var close := _square(26)
	close.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	close.position = Vector2(-20, -6)
	close.draw.connect(func() -> void:
		for way: Vector2 in [Vector2(5, 5), Vector2(5, -5)]:
			close.draw_line(Vector2(13, 13) - way, Vector2(13, 13) + way, Color(1.0, 0.75, 0.7), 2.5, true))
	close.pressed.connect(func() -> void:
		_selected = null
		_craft_item = {}
		_craft_result = {}
		_rebuild.call_deferred())
	corner.add_child(close)
	_place(_pin, _pin_from, _selected is String and _craft_item.is_empty())


func _float() -> PanelContainer:
	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.055, 0.055, 0.085, 0.985)
	box.border_color = Color(0.75, 0.62, 0.34)
	box.set_border_width_all(2)
	box.set_corner_radius_all(6)
	box.set_content_margin_all(14)
	box.shadow_color = Color(0, 0, 0, 0.45)
	box.shadow_size = 10
	panel.add_theme_stylebox_override("panel", box)
	add_child(panel)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	panel.add_child(list)
	return panel


## Worn items show it to their right. Items in the bag to the left of the bag, so it covers no other items.
func _place(panel: PanelContainer, from: Rect2, to_the_right: bool) -> void:
	panel.reset_size()
	var spot := Vector2(from.end.x + 10, from.position.y - 20)
	if not to_the_right:
		spot.x = _right.position.x - panel.size.x - 10
	panel.position = spot.clamp(Vector2.ONE * 10, (size - panel.size - Vector2.ONE * 10).max(Vector2.ONE * 10))


func _fill_details(list: VBoxContainer, item: Dictionary) -> void:
	if item.kind != "gear":
		for line: Array in [[Gems.item_name(item), 20, Gems.item_color(item).lightened(0.35)], [Gems.item_text(item), 16, Color.WHITE]]:
			var label := _text(line[0], line[1], line[2])
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.custom_minimum_size.x = 400
			list.add_child(label)
		return
	var worn: Dictionary = Gear.worn.get(item.id, {})
	_fill_gear_details(list, item, {} if is_same(worn, item) else worn)
	_add_gain(list, item)


## What the hero gets from wearing it: "Damage +12%   Toughness -3%".
func _add_gain(list: VBoxContainer, item: Dictionary) -> void:
	var more := Gear.gain(item)
	if more.is_empty():
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	list.add_child(row)
	row.add_child(_text("If you wear it:", 16, GREY))
	if more.damage == null:
		row.add_child(_text("your skills need a %s" % Gear.type_name(Gear.worn.weapon).to_lower(), 17, Color(1.0, 0.62, 0.50)))
	for one: Array in [["Damage", more.damage], ["Toughness", more.life]]:
		if one[1] != null:
			row.add_child(_text("%s %+d%%" % one if one[1] != 0 else one[0] + " the same", 17, GREY if one[1] == 0 else (BETTER if one[1] > 0 else Color(1.0, 0.45, 0.40))))
	if item.get("rarity", 0) == 3:
		list.add_child(_text("What its power does is not counted here.", 14, GREY))


## One item, or two side by side. Always the same layout: names, base stats,
## 3 prefix lines and 3 suffix lines. The same stat is on the same line, with an arrow.
func _fill_gear_details(list: VBoxContainer, item: Dictionary, worn: Dictionary) -> void:
	var two := not worn.is_empty()
	var groups := VBoxContainer.new()
	groups.add_theme_constant_override("separation", 5)
	list.add_child(groups)
	var table := _add_group(groups, Color(0.4, 0.38, 0.34))
	var a := Gear.describe(item)
	var b := Gear.describe(worn) if two else []
	for i in 3:
		var arrow := 0
		if two and i == 1:
			# A smaller tier number is better.
			arrow = signi(Gear.best_tier(worn.level) - Gear.best_tier(item.level))
		var right: Variant = null
		if two:
			right = b[i][0] + (" (equipped)" if i == 0 else "")
		_add_line(table, "", a[i][0], a[i][1], arrow, right, b[i][1] if two else Color.WHITE)
	var plain := Color(0.92, 0.92, 0.92)
	# What every item of this type has. It is not a prefix or suffix, and crafting cannot change it.
	table = _add_group(groups, Color(0.4, 0.38, 0.34))
	var worn_base: Dictionary = worn.get("base", {})
	for stat: String in _union(item.base.keys(), worn_base.keys()):
		var mine: Variant = item.base.get(stat)
		var other: Variant = worn_base.get(stat)
		var right: Variant = null
		if two:
			right = "" if other == null else Gear.STAT_TEXT[stat] % other
		_add_line(table, "Base" if table.get_child_count() == 0 else "", "" if mine == null else Gear.STAT_TEXT[stat] % mine, plain,
				_arrow(mine, other), right, plain)
	for kind: String in ["prefix", "suffix"]:
		var color: Color = Gear.KIND_COLORS[kind]
		table = _add_group(groups, color.darkened(0.45))
		var pairs := _pair_up(_rolls_of(item, kind), _rolls_of(worn, kind) if two else {})
		for i in Gear.PLACES:
			var left: Dictionary = pairs[i][0]
			var other: Dictionary = pairs[i][1]
			var arrow := 0
			if not left.is_empty() and not other.is_empty() and left.id == other.id:
				arrow = _arrow(left.value, other.value)
			var title := "" if i > 0 else ("Prefixes" if kind == "prefix" else "Suffixes")
			var text := ""
			if not left.is_empty():
				# One item has room for the range of each stat too.
				text = Gear.short_line(left) if two else Gear.stat_line(left)
			var right: Variant = null
			if two:
				right = "" if other.is_empty() else Gear.short_line(other)
			_add_line(table, title, text, color, arrow, right, color)


	if item.has("jewel") or worn.has("jewel"):
		_add_texts(groups, "Socket", Relics.JEWEL_COLOR, [Relics.socket_text(item), Relics.socket_text(worn)] if two else [Relics.socket_text(item)])
	# The powers of legendary items, each below its own item.
	if item.has("power") or worn.has("power"):
		_add_texts(groups, "Power", Gems.LEGENDARY, [Gear.power_text(item), Gear.power_text(worn)] if two else [Gear.power_text(item)])


## Long texts side by side in one box.
func _add_texts(groups: VBoxContainer, title: String, color: Color, texts: Array) -> void:
	var table := _add_group(groups, color.darkened(0.3))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	table.add_child(row)
	var head := _text(title, 15, GREY)
	head.custom_minimum_size.x = 84   # the title and the arrow of the lines above
	head.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(head)
	for text: String in texts:
		row.add_child(_wrapped(text, color, (BAG_WIDTH - 110) / 2.0 if texts.size() == 2 else 350.0))


func _wrapped(text: String, color: Color, wide: float) -> Label:
	var label := _text(text, 15, color.lightened(0.3))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = wide
	label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return label


## Three lines of [mine, other]. Shared stats come first, the rest fills the free places.
func _pair_up(mine: Dictionary, other: Dictionary) -> Array:
	var pairs := []
	for id: String in mine:
		if other.has(id):
			pairs.append([mine[id], other[id]])
	while pairs.size() < Gear.PLACES:
		pairs.append([{}, {}])
	for side in 2:
		var own: Dictionary = [mine, other][side]
		var against: Dictionary = [other, mine][side]
		for id: String in own:
			if against.has(id):
				continue
			for pair: Array in pairs:
				if pair[side].is_empty():
					pair[side] = own[id]
					break
	return pairs


func _union(a: Array, b: Array) -> Array:
	return a + b.filter(func(id: String) -> bool: return not a.has(id))


func _rolls_of(item: Dictionary, kind: String) -> Dictionary:
	var rolls := {}
	for roll: Dictionary in item.stats:
		if Tuning.gear_stats[roll.id].kind == kind:
			rolls[roll.id] = roll
	return rolls


## 1 = better than what is worn, -1 = worse, 0 = the same or nothing to compare.
func _arrow(mine: Variant, other: Variant) -> int:
	return 0 if mine == null or other == null else signi(int(mine) - int(other))


## A bordered box for some lines of the comparison.
func _add_group(groups: VBoxContainer, color: Color) -> VBoxContainer:
	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.12, 0.12, 0.15)
	box.border_color = color
	box.set_border_width_all(1)
	box.set_corner_radius_all(3)
	box.content_margin_left = 6
	box.content_margin_right = 6
	box.content_margin_top = 1
	box.content_margin_bottom = 1
	panel.add_theme_stylebox_override("panel", box)
	groups.add_child(panel)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 0)
	panel.add_child(lines)
	return lines


## With right = null there is only one wide column.
func _add_line(lines: VBoxContainer, title: String, left: String, left_color: Color, arrow: int, right: Variant, right_color: Color) -> void:
	# A thin border above every line, except the first one of a group.
	var frame := PanelContainer.new()
	var thin := StyleBoxFlat.new()
	thin.bg_color = Color.TRANSPARENT
	thin.border_color = Color(0.26, 0.26, 0.3)
	thin.border_width_top = 1 if lines.get_child_count() > 0 else 0
	frame.add_theme_stylebox_override("panel", thin)
	lines.add_child(frame)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	frame.add_child(row)
	var head := _text(title, 15, GREY)
	head.custom_minimum_size = Vector2(62, 22)
	row.add_child(head)
	var sign := Control.new()
	sign.custom_minimum_size = Vector2(16, 22)
	if arrow != 0:
		sign.draw.connect(func() -> void:
			var up := PackedVector2Array([Vector2(2, 16), Vector2(8, 6), Vector2(14, 16)])
			var down := PackedVector2Array([Vector2(2, 7), Vector2(14, 7), Vector2(8, 17)])
			sign.draw_colored_polygon(up if arrow > 0 else down, Color(0.35, 0.95, 0.4) if arrow > 0 else Color(1.0, 0.35, 0.3)))
	row.add_child(sign)
	var sides := [[left, left_color]]
	if right != null:
		sides.append([right, right_color])
	for side: Array in sides:
		var label := _text(side[0], 15, side[1])
		label.custom_minimum_size = Vector2((BAG_WIDTH - 110) / 2.0 + 56.0 if sides.size() == 2 else 350.0, 22)
		label.clip_text = true
		row.add_child(label)


# --- Selecting (left click) and using (right click) ---

func _selected_item() -> Dictionary:
	if _selected is int:
		return Gems.bag[_selected]
	if _selected is String:
		return Gear.worn.get(_selected, {})
	return {}


func _select(slot: Variant, button: Control = null) -> void:
	if button:
		_pin_from = button.get_global_rect()
	if _selected != null and is_same(_selected, slot):
		_selected = null   # a second click closes it, also the crafting menu
		_craft_result = {}
		_rebuild.call_deferred()
		return
	_selected = slot
	var item := _selected_item()
	if slot is int and item.kind == "gear" and item.rarity < 3 and Input.is_key_pressed(KEY_CTRL):
		_break_selected()
		return
	if slot is int and Input.is_key_pressed(KEY_SHIFT):
		_drop_selected()
		return
	# With the crafting page open, selecting another item puts it there.
	if not _craft_item.is_empty() and item.kind == "gear":
		_choose_craft_item(item)
	_rebuild.call_deferred()


## Buttons for what can be done with the selected item.
func _add_actions(list: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 40
	row.add_theme_constant_override("separation", 8)
	list.add_child(row)
	var item := _selected_item()
	if item.is_empty():
		return
	if item.kind == "gear":
		if _selected is int:
			_action(row, "Wear", _use_item.bind(_selected))
		else:
			_action(row, "Take off", Gear.take_off.bind(_selected))
		_action(row, "Craft", _choose_craft_item.bind(item))
		if not item.get("jewel", {}).is_empty():
			_action(row, "Jewel out", Relics.take_out.bind(item))
		if _selected is int:
			_action(row, ["Destroy", "Destroy", "Break (1 shard)", "Break (%d shards)" % Tuning.break_shards[3]][item.rarity], _break_selected)
			_action(row, "Drop", _drop_selected)
	else:
		_action(row, "Use" if item.kind in ["orb", "tool", "jewel"] else ("Cut" if item.kind.begins_with("raw") else "Socket"), _use_item.bind(_selected))
		if item.kind in ["skill", "raw_skill"]:
			_action(row, "Recycle into a support gem (T%d)" % Gems.recycle_tier(item.level), Gems.recycle.bind(_selected))
		if item.kind == "jewel":
			_action(row, "Break (1 shard)", Gems.break_jewel.bind(_selected))
		if _selected is int and _selected < Gems.GEAR_SLOTS and Gems.is_gem(item):
			var slot: int = _selected
			_action(row, "Move to the Gems tab", func() -> void:
				_selected = null
				Gems.put_away(slot)
				_rebuild.call_deferred())
		_action(row, "Drop" if item.count == 1 else "Drop 1", _drop_selected)
		if item.count > 1:
			_action(row, "Drop all %d" % item.count, _drop_selected.bind(true))


func _action(row: Control, text: String, action: Callable) -> void:
	var button := _square(40)
	button.text = "  %s  " % text
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.pressed.connect(func() -> void: action.call_deferred())
	row.add_child(button)


## On the ground, where friends can take it.
func _drop_selected(all := false) -> void:
	if is_same(_selected_item(), _craft_item):
		_craft_item = {}
	var slot: int = _selected
	if all or Gems.bag[slot].count <= 1:
		_selected = null
	Gems.drop(slot, all)
	_rebuild.call_deferred()


func _break_selected() -> void:
	if is_same(_selected_item(), _craft_item):
		_craft_item = {}
	var slot: int = _selected
	_selected = null
	Gems.break_gear(slot)


## Right click: wears gear, cuts raw gems, sockets cut gems.
func _use_item(slot: int) -> void:
	var item: Dictionary = Gems.bag[slot]
	if item.is_empty():
		return
	_selected = null
	_craft_item = {}
	_cutting = -1
	if _page == "stash":
		Stash.put(slot)
		_rebuild.call_deferred()
		return
	if item.kind == "gear":
		_page = "gear"
		Gear.wear(slot)
	elif item.kind.begins_with("raw") or item.kind in ["orb", "tool", "jewel"]:
		if item.kind == "jewel" or item.get("id", "") in ["chisel", "blood"]:
			_page = "gear"
		_cutting = slot
		_cut_for = ""
	else:
		_page = "gems"
		Gems.socket_from_bag(slot)
	_rebuild.call_deferred()


# --- Dragging ---
# Every slot is a place: "bag", "stash" or "skill" with a number, "worn" with the name of the slot,
# "socket" with [skill, socket], "anywhere" = the bag finds a place. What is dropped outside of all windows falls on the ground.

func _can_drag(button: Control, place: String, where: Variant, item: Dictionary) -> void:
	button.set_drag_forwarding(_start_drag.bind(place, where, item), _can_drop.bind(place, where), _drop.bind(place, where))


func _start_drag(_at: Vector2, place: String, where: Variant, item: Dictionary) -> Variant:
	if item.is_empty() or _recycling:
		return null
	_unhover()
	tooltip.hide_for()
	var picture := Control.new()
	picture.z_index = 100
	var shown := _item_button(item, 56)
	shown.position = Vector2.ONE * -28.0
	picture.add_child(shown)
	_ignore_mouse(picture)
	set_drag_preview(picture)
	_dragged = {"place": place, "where": where, "item": item}
	return _dragged


func _can_drop(_at: Vector2, data: Variant, place: String, where: Variant) -> bool:
	if not (data is Dictionary and data.has("place")) or _recycling:
		return false
	var item: Dictionary = data.item
	match place:
		"anywhere": return data.place != "bag" or (Gems.is_gem(item) and data.where < Gems.GEAR_SLOTS and _tab != "gear")
		"bag":
			return data.place in ["skill", "socket"] or (Gems.belongs(item, where) and (data.place != "bag" or item.kind == "gear" or data.where < Gems.GEAR_SLOTS)) or (data.place == "bag" and _for_gear(item) and Gems.bag[where].get("kind", "") == "gear")
		"stash": return data.place in ["bag", "stash"]
		"worn": return data.place == "bag" and (item.kind == "gear" or (_for_gear(item) and Gear.worn.has(where)))
		"skill", "socket": return data.place == "bag" and item.kind != "gear"
	return false


## Jewels, chisels and blood are dragged on a piece of gear.
func _for_gear(item: Dictionary) -> bool:
	return item.kind == "jewel" or (item.kind == "tool" and item.id != "eye")


func _drop(_at: Vector2, data: Variant, place: String, where: Variant) -> void:
	_move.call_deferred(data, place, where)


func _move(data: Dictionary, place: String, where: Variant) -> void:
	if not _still_there(data):
		return   # changed while it was in the air
	_selected = null
	_craft_item = {}
	_craft_result = {}
	var from: Variant = data.where
	match [data.place, place]:
		["bag", "anywhere"]: Gems.put_away(from)
		["bag", "bag"] when from < Gems.GEAR_SLOTS and where >= Gems.GEAR_SLOTS: Gems.put_away(from)
		["bag", "bag"] when _for_gear(data.item) and where < Gems.GEAR_SLOTS: Relics.use_on(Gems.bag[where], from)
		["bag", "bag"]: Gems.move(from, where)
		["bag", "worn"] when _for_gear(data.item): Relics.use_on(Gear.worn[where], from)
		["bag", "stash"]: Stash.put(from, where)
		["bag", "worn"]: Gear.wear(from)
		["bag", "skill"], ["bag", "socket"]:
			var skill: int = where if place == "skill" else where[0]
			if data.item.kind == "tool" and not Gems.skill_slots[skill].is_empty():
				Relics.use_eye(Gems.skill_slots[skill].id, from)
				_rebuild()
				return
			if not Gems.skill_slots[skill].is_empty():
				Gems.choose(skill)
			_use_item(from)
		["stash", "anywhere"]: Stash.take(from)
		["worn", "anywhere"]: Gear.take_off(from)
		["stash", "stash"]: Stash.move(from, where)
		["stash", "bag"]: Stash.take(from, where)
		["worn", "bag"]:
			var there: Dictionary = Gems.bag[where]
			if there.get("id", "") == from:
				Gear.wear(where)   # the two change places
			else:
				Gear.take_off(from, where)
		["skill", "bag"], ["skill", "anywhere"]: Gems.unsocket_skill(from)
		["socket", "bag"], ["socket", "anywhere"]: Gems.unsocket_support(from[0], from[1])
	_rebuild()


func _still_there(data: Dictionary) -> bool:
	match data.place:
		"bag": return is_same(Gems.bag[data.where], data.item)
		"stash": return is_same(Stash.items[data.where], data.item)
		"worn": return is_same(Gear.worn.get(data.where), data.item)
		"skill": return Gems.skill_slots[data.where].get("id", "") == data.item.id
		"socket":
			var skill: Dictionary = Gems.skill_slots[data.where[0]]
			return not skill.is_empty() and data.where[1] < skill.supports.size() and skill.supports[data.where[1]] == data.item.id
	return false


func _notification(what: int) -> void:
	if what != NOTIFICATION_DRAG_END or _dragged.is_empty():
		return
	var data := _dragged   # the viewport has forgotten it already
	_dragged = {}
	# Escape also ends a drag, but then the mouse button is still down.
	if not is_open() or get_viewport().gui_is_drag_successful() or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return
	var mouse := get_global_mouse_position()
	for panel: Control in [_left, _right, _pin]:
		if panel and panel.get_global_rect().has_point(mouse):
			return
	_throw_out.call_deferred(data)


func _throw_out(data: Dictionary) -> void:
	if not _still_there(data) or hero.is_dead():
		return
	_selected = null
	_craft_item = {}
	_craft_result = {}
	match data.place:
		"bag": Gems.drop(data.where, true)
		"stash": Stash.throw_out(data.where)
		"worn":
			if data.where == "weapon":
				Gems.message.emit("You need a weapon. Wear another one to swap it")
			else:
				Gear.throw_worn(data.where)
		_: Gems.message.emit("Put it into the bag first")
	_rebuild()


# --- Building blocks ---

func _panel(spot: Vector2, title: String) -> PanelContainer:
	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.09, 0.09, 0.12, 0.96)
	box.border_color = Color(0.35, 0.32, 0.25)
	box.set_border_width_all(2)
	box.set_corner_radius_all(6)
	box.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", box)
	panel.position = spot
	add_child(panel)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	panel.add_child(list)
	list.add_child(_text(title, 28))
	return panel


func _text(text: String, font_size: int, color := Color.WHITE) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


## An empty square slot.
func _square(side: float) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(side, side)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	button.add_theme_font_size_override("font_size", 18)
	for state: String in ["normal", "hover", "pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.16, 0.16, 0.2) if state == "normal" else Color(0.26, 0.26, 0.32)
		box.border_color = Color(0.38, 0.36, 0.32)
		box.set_border_width_all(1)
		box.set_corner_radius_all(4)
		box.content_margin_right = 5
		button.add_theme_stylebox_override(state, box)
	return button


func _gold_border(button: Button) -> void:
	for state: String in ["normal", "hover", "pressed"]:
		var box: StyleBoxFlat = button.get_theme_stylebox(state)
		box.border_color = Color(0.95, 0.78, 0.3)
		box.set_border_width_all(2)


func _skill_button(id: String, side: float) -> Button:
	var button := _square(side)
	button.draw.connect(func() -> void: Icons.draw_skill(button, id, Vector2(side, side) / 2.0, side / 2.0 - 3.0))
	return button


func _support_button(id: String, side: float) -> Button:
	var button := _square(side)
	button.draw.connect(func() -> void: _draw_support(button, id, Vector2(side, side) / 2.0, side * 0.4))
	return button


func _item_button(item: Dictionary, side: float) -> Button:
	if item.kind == "skill":
		return _skill_button(item.id, side)
	if item.kind == "support":
		return _support_button(item.id, side)
	if item.kind == "orb":
		return _orb_button(item.id, side)
	if item.kind in ["tool", "jewel"]:
		return _relic_button(item, side)
	if item.kind != "gear":
		return _gem_button(Gems.item_color(item), side, item.kind.begins_with("raw"))
	var button := _square(side)
	button.draw.connect(func() -> void:
		_draw_gear(button, item.get("type", item.id), Gear.RARITY_COLORS[item.rarity], side)
		if item.has("jewel"):   # its socket, in the corner
			var spot := Vector2(side - 11, side - 11)
			button.draw_circle(spot, 6.5, Color(0.05, 0.03, 0.08), true, -1.0, true)
			if not item.jewel.is_empty():
				button.draw_circle(spot, 4.5, Relics.JEWEL_COLOR.lightened(0.2), true, -1.0, true)
			button.draw_arc(spot, 6.0, 0, TAU, 20, Relics.JEWEL_COLOR, 1.5, true))
	return button


func _relic_button(item: Dictionary, side: float) -> Button:
	var button := _square(side)
	button.draw.connect(_draw_relic.bind(button, item, side))
	return button


func _draw_relic(button: Button, item: Dictionary, side: float) -> void:
	var color := Relics.color_of(item)
	var c := Vector2(side, side) / 2.0
	var r := side * 0.34
	button.draw_circle(c, r * 1.25, Color(color, 0.16), true, -1.0, true)
	match item.id if item.kind == "tool" else "jewel":
		"chisel":
			button.draw_line(c + Vector2(0.75, -0.75) * r, c + Vector2(0.1, -0.1) * r, Color(0.55, 0.38, 0.25), side * 0.13, true)
			button.draw_colored_polygon(PackedVector2Array([c + Vector2(0.3, -0.05) * r, c + Vector2(0.05, -0.3) * r, c + Vector2(-0.65, 0.35) * r, c + Vector2(-0.85, 0.85) * r, c + Vector2(-0.35, 0.65) * r]), color)
		"blood":
			button.draw_circle(c + Vector2(0, 0.3) * r, r * 0.6, color, true, -1.0, true)
			button.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -0.95) * r, c + Vector2(0.54, 0.05) * r, c + Vector2(-0.54, 0.05) * r]), color)
			button.draw_circle(c + Vector2(-0.2, 0.3) * r, r * 0.15, Color(1, 1, 1, 0.7), true, -1.0, true)
		"eye":
			button.draw_circle(c, r * 0.92, color.darkened(0.15), true, -1.0, true)
			button.draw_arc(c, r * 0.92, 0, TAU, 32, color.lightened(0.5), 2.0, true)
			button.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -0.8) * r, c + Vector2(0.24, 0) * r, c + Vector2(0, 0.8) * r, c + Vector2(-0.24, 0) * r]), Color(0.03, 0.08, 0.07))
			button.draw_circle(c + Vector2(-0.35, -0.35) * r, r * 0.13, Color(1, 1, 1, 0.85), true, -1.0, true)
		"jewel":
			var ring := PackedVector2Array()
			var core := PackedVector2Array()
			for i in 6:
				ring.append(c + Vector2.UP.rotated(TAU * i / 6.0) * r)
				core.append(c + Vector2.UP.rotated(TAU * i / 6.0) * r * 0.55)
			button.draw_colored_polygon(ring, color.darkened(0.35))
			for i in 6:
				button.draw_line(ring[i], core[i], color.lightened(0.25), 1.5, true)
			button.draw_colored_polygon(core, color.lightened(0.15 + 0.5 * (7 - item.level) / 6.0))


## A golden ball with one bright stone for each socket it gives.
func _orb_button(id: String, side: float) -> Button:
	var button := _square(side)
	button.draw.connect(func() -> void:
		var c := Vector2(side, side) / 2.0
		var r := side * 0.36
		button.draw_circle(c, r * 1.2, Color(Gems.LEGENDARY, 0.22), true, -1.0, true)
		button.draw_circle(c, r, Color(0.32, 0.12, 0.02), true, -1.0, true)
		button.draw_circle(c, r * 0.88, Gems.LEGENDARY, true, -1.0, true)
		button.draw_circle(c - Vector2(r, r) * 0.22, r * 0.5, Color(1.0, 0.8, 0.4, 0.55), true, -1.0, true)
		var stones: int = Tuning.orbs[id].sockets
		for i in stones:
			var at := c + Vector2.UP.rotated(TAU * i / stones) * r * 0.52
			button.draw_circle(at, r * 0.2, Color(0.25, 0.08, 0.02), true, -1.0, true)
			button.draw_circle(at, r * 0.14, Color(1.0, 0.97, 0.85), true, -1.0, true))
	return button


## Raw gems are drawn rough, cut gems as a bright diamond.
func _gem_button(color: Color, side: float, raw := false) -> Button:
	var button := _square(side)
	button.draw.connect(func() -> void:
		var c := Vector2(side, side) / 2.0
		var r := side * 0.3
		var shape := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.8, 0), c + Vector2(0, r), c + Vector2(-r * 0.8, 0)])
		if raw:
			shape = PackedVector2Array([c + Vector2(-r * 0.5, -r * 0.8), c + Vector2(r * 0.6, -r * 0.6),
					c + Vector2(r * 0.8, r * 0.4), c + Vector2(0, r * 0.8), c + Vector2(-r * 0.8, r * 0.3)])
		button.draw_colored_polygon(shape, color.darkened(0.15))
		button.draw_line(shape[0], c, color.lightened(0.5), 2.0, true)
		button.draw_line(shape[1], c, color.lightened(0.3), 2.0, true)
		button.draw_line(shape[3], c, color.lightened(0.3), 2.0, true))
	return button


## A round picture for each support, in its color.
func _draw_support(on: Control, id: String, c: Vector2, r: float) -> void:
	var color: Color = Gems.SUPPORTS[id].color
	var ink := color.lightened(0.75)
	var wide := maxf(r * 0.13, 1.5)
	on.draw_circle(c, r, color.darkened(0.55), true, -1.0, true)
	on.draw_arc(c, r, 0.0, TAU, 40, color.lightened(0.15), wide, true)
	var line := func(points: Array) -> void:
		for i in points.size() - 1:
			on.draw_line(c + points[i] * r, c + points[i + 1] * r, ink, wide, true)
	var dot := func(x: float, y: float, big: float) -> void:
		on.draw_circle(c + Vector2(x, y) * r, big * r, ink, true, -1.0, true)
	var ring := func(x: float, y: float, big: float) -> void:
		on.draw_arc(c + Vector2(x, y) * r, big * r, 0.0, TAU, 24, ink, wide, true)
	match id:
		"heavy":   # a hammer
			line.call([Vector2(0, -0.2), Vector2(0, 0.65)])
			on.draw_rect(Rect2(c + Vector2(-0.5, -0.55) * r, Vector2(1.0, 0.42) * r), ink)
		"haste":   # fast forward
			for x: float in [-0.45, 0.05]:
				line.call([Vector2(x, -0.4), Vector2(x + 0.4, 0), Vector2(x, 0.4)])
		"blast":   # arrows to the outside
			for i in 4:
				var way := Vector2.UP.rotated(PI / 4.0 + i * PI / 2.0)
				var side := way.orthogonal() * 0.2
				line.call([way * 0.2, way * 0.68])
				line.call([way * 0.45 + side, way * 0.68, way * 0.45 - side])
		"focus":   # a target
			ring.call(0.0, 0.0, 0.58)
			dot.call(0.0, 0.0, 0.2)
		"echo":   # one after the other
			ring.call(-0.2, 0.0, 0.4)
			ring.call(0.25, 0.0, 0.4)
		"cascade":   # three blasts
			dot.call(0.0, 0.0, 0.26)
			ring.call(-0.52, 0.0, 0.2)
			ring.call(0.52, 0.0, 0.2)
		"multi":   # a fan
			for x: float in [-0.5, 0.0, 0.5]:
				line.call([Vector2(0, 0.6), Vector2(x, -0.4)])
				dot.call(x, -0.42, 0.15)
		"pierce":   # an arrow through a line
			line.call([Vector2(-0.65, 0), Vector2(0.62, 0)])
			line.call([Vector2(0.32, -0.28), Vector2(0.65, 0), Vector2(0.32, 0.28)])
			line.call([Vector2(-0.1, -0.5), Vector2(-0.1, 0.5)])
		"lasting":   # an hourglass
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.45, -0.6) * r, c + Vector2(0.45, -0.6) * r, c]), ink)
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.45, 0.6) * r, c + Vector2(0.45, 0.6) * r, c]), ink)
		"ready":   # an arrow around
			on.draw_arc(c, 0.5 * r, -PI * 0.3, PI * 1.35, 20, ink, wide, true)
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(0.05, -0.65) * r, c + Vector2(0.6, -0.55) * r, c + Vector2(0.28, -0.1) * r]), ink)
		"armament":   # three rising points
			for x: float in [-0.42, 0.0, 0.42]:
				line.call([Vector2(x, 0.5), Vector2(x, -0.3 - 0.3 * float(x == 0.0))])
				dot.call(x, -0.35 - 0.3 * float(x == 0.0), 0.16)
		"infuse_shock":   # a bolt in a ring
			ring.call(0.0, 0.0, 0.68)
			line.call([Vector2(0.15, -0.5), Vector2(-0.2, 0.05), Vector2(0.2, 0.0), Vector2(-0.12, 0.5)])
		"infuse_cold":   # a flake in a ring
			ring.call(0.0, 0.0, 0.68)
			for i in 3:
				var way := Vector2.UP.rotated(i * PI / 3.0) * 0.48
				line.call([way, -way])
		"expose_shock":   # an open shield and a bolt
			line.call([Vector2(-0.1, -0.6), Vector2(-0.55, -0.4), Vector2(-0.45, 0.25), Vector2(-0.1, 0.6)])
			line.call([Vector2(0.45, -0.55), Vector2(0.15, 0.0), Vector2(0.5, 0.0), Vector2(0.2, 0.55)])
		"comorbid":   # two drops
			for x: float in [-0.3, 0.3]:
				dot.call(x, 0.2, 0.25)
				on.draw_colored_polygon(PackedVector2Array([c + Vector2(x, -0.5) * r, c + Vector2(x + 0.23, 0.12) * r, c + Vector2(x - 0.23, 0.12) * r]), ink)
		"plague":   # a burst
			dot.call(0.0, 0.0, 0.26)
			for i in 6:
				var way := Vector2.UP.rotated(i * TAU / 6.0)
				line.call([way * 0.4, way * 0.58])
				dot.call(way.x * 0.64, way.y * 0.64, 0.1)
		"corrosion":   # a shield with a hole
			line.call([Vector2(0.0, -0.6), Vector2(0.5, -0.4), Vector2(0.4, 0.2), Vector2(0.0, 0.62), Vector2(-0.4, 0.2), Vector2(-0.5, -0.4), Vector2(0.0, -0.6)])
			dot.call(0.1, -0.05, 0.2)
		"glaciation":   # a cut ice stone
			line.call([Vector2(0.0, -0.65), Vector2(0.42, -0.15), Vector2(0.25, 0.6), Vector2(-0.25, 0.6), Vector2(-0.42, -0.15), Vector2(0.0, -0.65)])
			line.call([Vector2(-0.42, -0.15), Vector2(0.0, 0.05), Vector2(0.42, -0.15)])
			line.call([Vector2(0.0, 0.05), Vector2(0.0, 0.6)])
		"bitefrost":   # two rows of teeth
			for side: float in [-1.0, 1.0]:
				line.call([Vector2(-0.55, 0.5 * side), Vector2(-0.35, 0.05 * side), Vector2(-0.15, 0.5 * side), Vector2(0.0, 0.05 * side), Vector2(0.15, 0.5 * side), Vector2(0.35, 0.05 * side), Vector2(0.55, 0.5 * side)])
		"window":   # a clock
			ring.call(0.0, 0.0, 0.58)
			line.call([Vector2(0.0, -0.38), Vector2.ZERO, Vector2(0.28, 0.14)])
		"supercrit":   # a cross hair
			ring.call(0.0, 0.0, 0.38)
			for i in 4:
				var way := Vector2.UP.rotated(i * PI / 2.0)
				line.call([way * 0.2, way * 0.68])
		"close":   # two arrows that meet
			line.call([Vector2(-0.65, 0), Vector2(-0.12, 0)])
			line.call([Vector2(-0.34, -0.24), Vector2(-0.1, 0), Vector2(-0.34, 0.24)])
			line.call([Vector2(0.65, 0), Vector2(0.12, 0)])
			line.call([Vector2(0.34, -0.24), Vector2(0.1, 0), Vector2(0.34, 0.24)])
		"ambush":   # an eye
			on.draw_arc(c + Vector2(0, 0.35) * r, 0.68 * r, -PI * 0.83, -PI * 0.17, 20, ink, wide, true)
			on.draw_arc(c + Vector2(0, -0.35) * r, 0.68 * r, PI * 0.17, PI * 0.83, 20, ink, wide, true)
			dot.call(0.0, 0.0, 0.19)
		_ when SUPPORT_PICTURES.has(id):
			for part: String in SUPPORT_PICTURES[id].split(" "):
				var n := Array(part.substr(1).split_floats(","))
				match part[0]:
					"D": dot.call(n[0], n[1], n[2])
					"R": ring.call(n[0], n[1], n[2])
					_:
						var points := []
						for i in n.size() / 2:
							points.append(Vector2(n[i * 2], n[i * 2 + 1]))
						if part[0] == "L":
							line.call(points)
						else:
							on.draw_colored_polygon(PackedVector2Array(points.map(func(p: Vector2) -> Vector2: return c + p * r)), ink)
		"horde":   # three heads
			dot.call(0.0, -0.3, 0.26)
			dot.call(-0.38, 0.3, 0.22)
			dot.call(0.38, 0.3, 0.22)
		"chain":   # a bolt from one to the next
			line.call([Vector2(-0.55, 0.4), Vector2(-0.15, -0.35), Vector2(0.15, 0.3), Vector2(0.55, -0.4)])
			dot.call(-0.55, 0.4, 0.14)
			dot.call(0.55, -0.4, 0.14)


## Simple pictures. Shapes are given in a square from -1 to 1.
func _draw_gear(button: Button, slot: String, color: Color, side: float) -> void:
	var c := Vector2(side, side) / 2.0
	var r := side * 0.34
	var shape: Array = []
	match slot:
		"staff":
			button.draw_line(c + Vector2(-0.9, 0.9) * r, c + Vector2(0.45, -0.45) * r, color.darkened(0.3), side * 0.08, true)
			button.draw_circle(c + Vector2(0.6, -0.6) * r, r * 0.36, color)
		"bow":
			button.draw_arc(c + Vector2(-0.45, 0.45) * r, r * 1.25, -PI * 0.55, PI * 0.05, 20, color, side * 0.08, true)
			button.draw_line(c + Vector2(-0.65, -0.78) * r, c + Vector2(0.78, 0.65) * r, color.darkened(0.3), 2.0, true)
			button.draw_line(c + Vector2(-0.6, 0.6) * r, c + Vector2(0.9, -0.9) * r, color.darkened(0.15), side * 0.04, true)
		"crossbow":
			button.draw_line(c + Vector2(-0.8, 0.8) * r, c + Vector2(0.7, -0.7) * r, color.darkened(0.3), side * 0.09, true)
			button.draw_arc(c + Vector2(-0.1, 0.1) * r, r * 0.85, -PI * 0.62, PI * 0.12, 20, color, side * 0.08, true)
		"dagger":
			button.draw_line(c + Vector2(-0.1, 0.1) * r, c + Vector2(0.75, -0.75) * r, color, side * 0.1, true)
			button.draw_line(c + Vector2(-0.45, -0.25) * r, c + Vector2(0.25, 0.45) * r, color.darkened(0.3), side * 0.07, true)
			button.draw_line(c + Vector2(-0.7, 0.7) * r, c + Vector2(-0.2, 0.2) * r, color.darkened(0.3), side * 0.09, true)
		"sceptre":
			button.draw_line(c + Vector2(-0.85, 0.85) * r, c + Vector2(0.3, -0.3) * r, color.darkened(0.3), side * 0.08, true)
			button.draw_arc(c + Vector2(0.55, -0.55) * r, r * 0.42, 0, TAU, 20, color, side * 0.07, true)
			button.draw_circle(c + Vector2(0.55, -0.55) * r, r * 0.17, color)
		"mace":
			button.draw_line(c + Vector2(-0.9, 0.9) * r, c + Vector2(0.35, -0.35) * r, color.darkened(0.3), side * 0.08, true)
			button.draw_line(c + Vector2(0.05, -0.85) * r, c + Vector2(0.85, -0.05) * r, color, side * 0.2, true)
		"spear":
			button.draw_line(c + Vector2(-0.95, 0.95) * r, c + Vector2(0.5, -0.5) * r, color.darkened(0.3), side * 0.06, true)
			button.draw_colored_polygon(PackedVector2Array([c + Vector2(1.05, -1.05) * r, c + Vector2(0.75, -0.25) * r, c + Vector2(0.25, -0.75) * r]), color)
		"quarterstaff":
			button.draw_line(c + Vector2(-0.95, 0.95) * r, c + Vector2(0.95, -0.95) * r, color.darkened(0.2), side * 0.08, true)
			for end: float in [-0.85, 0.85]:
				button.draw_circle(c + Vector2(end, -end) * r, r * 0.2, color)
		"talisman":
			button.draw_arc(c, r * 0.78, 0, TAU, 28, color, side * 0.07, true)
			button.draw_circle(c, r * 0.3, color)
			for side_x: float in [-0.35, 0.35]:
				button.draw_line(c + Vector2(side_x, 0.75) * r, c + Vector2(side_x * 1.3, 1.2) * r, color.darkened(0.25), side * 0.05, true)
		"sword":
			button.draw_line(c + Vector2(-0.6, 0.6) * r, c + Vector2(0.95, -0.95) * r, color, side * 0.09, true)
			button.draw_line(c + Vector2(-0.75, 0.05) * r, c + Vector2(-0.05, 0.75) * r, color.darkened(0.3), side * 0.08, true)
			button.draw_line(c + Vector2(-0.95, 0.95) * r, c + Vector2(-0.4, 0.4) * r, color.darkened(0.3), side * 0.08, true)
		"helmet": shape = [[-0.8, 0.8], [-0.8, -0.2], [-0.4, -0.8], [0.4, -0.8], [0.8, -0.2], [0.8, 0.8], [0.3, 0.8], [0.3, 0.1], [-0.3, 0.1], [-0.3, 0.8]]
		"chest": shape = [[-1, -0.8], [-0.35, -0.8], [0, -0.5], [0.35, -0.8], [1, -0.8], [0.9, -0.1], [0.6, -0.1], [0.6, 0.9], [-0.6, 0.9], [-0.6, -0.1], [-0.9, -0.1]]
		"gloves": shape = [[-0.5, 0.9], [-0.5, 0.1], [-0.95, -0.2], [-0.7, -0.5], [-0.4, -0.3], [-0.4, -0.9], [0.6, -0.9], [0.6, 0.9]]
		"boots": shape = [[-0.5, -0.9], [0.15, -0.9], [0.15, 0.2], [0.9, 0.5], [0.9, 0.9], [-0.5, 0.9]]
		"belt":
			button.draw_rect(Rect2(c + Vector2(-1, -0.25) * r, Vector2(2, 0.5) * r), color.darkened(0.3))
			button.draw_rect(Rect2(c + Vector2(-0.35, -0.45) * r, Vector2(0.7, 0.9) * r), color, false, 3.0)
		"amulet":
			button.draw_arc(c + Vector2(0, -0.35) * r, r * 0.65, 0.0, TAU, 24, color.darkened(0.3), 2.0, true)
			button.draw_circle(c + Vector2(0, 0.55) * r, r * 0.38, color)
		"ring":
			button.draw_arc(c + Vector2(0, 0.2) * r, r * 0.65, 0.0, TAU, 24, color.darkened(0.2), side * 0.07, true)
			button.draw_circle(c + Vector2(0, -0.6) * r, r * 0.3, color)
	if not shape.is_empty():
		var points := PackedVector2Array()
		for point: Array in shape:
			points.append(c + Vector2(point[0], point[1]) * r)
		button.draw_colored_polygon(points, color.darkened(0.1))
