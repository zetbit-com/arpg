extends RefCounted
## Painted icons of the skills, for the gems, the G window and the ability bar.

const SkillList := preload("res://scripts/skill_list.gd")
const INK := Color(0.06, 0.05, 0.09)


## Pictures as text: letter:color:numbers. S = shape, B = bar, D = dot, O = arc (x, y, size, from, to, width), A = arrow, X = explosion.
const PICTURES := {
	"piercer": "B:#c8ccd8:-0.9,-0.45,0.5,-0.45,0.1 S:#ffffff:0.95,-0.45,0.45,-0.7,0.45,-0.2 B:#c8ccd8:-0.9,0.05,0.3,0.05,0.1 S:#ffffff:0.75,0.05,0.25,-0.2,0.25,0.3 B:#c8ccd8:-0.9,0.55,0.5,0.55,0.1 S:#ffffff:0.95,0.55,0.45,0.3,0.45,0.8",
	"rapid": "B:#ff8a3a:-0.9,-0.5,0.4,-0.5,0.09 B:#ffb060:-0.6,-0.17,0.7,-0.17,0.09 B:#ff8a3a:-0.95,0.17,0.3,0.17,0.09 B:#ffb060:-0.5,0.5,0.8,0.5,0.09 D:#fff0a0:0.5,-0.5,0.13 D:#fff0a0:0.8,-0.17,0.13 D:#fff0a0:0.4,0.17,0.13 D:#fff0a0:0.88,0.5,0.13",
	"galvanic": "B:#8a88ff:-0.9,0,0,0,0.12 D:#ffffff:0.1,0,0.2 S:#fff6a8:0.25,-0.1,0.9,-0.75,0.7,-0.3,0.95,-0.3,0.3,0.05 S:#fff6a8:0.25,0.1,0.75,0.35,0.6,0.5,0.95,0.85,0.3,0.45,0.5,0.35",
	"fragment": "S:#e0e8f4:-0.9,0,0.9,-0.7,0.5,-0.35 S:#c0ccdc:-0.9,0,0.95,-0.15,0.95,0.15 S:#e0e8f4:-0.9,0,0.9,0.7,0.5,0.35 D:#9ac8ff:-0.75,0,0.16",
	"shockburst": "S:#8a88ff:-0.9,0,0.7,-0.65,0.4,-0.3 S:#a8a4ff:-0.9,0,0.7,0.65,0.4,0.3 X:#fff6a8:0.5,0,0.45 D:#ffffff:0.5,0,0.15",
	"incendiary": "S:#ff5a1e:-0.9,0,0.9,-0.8,0.75,0,0.9,0.8 S:#ffb03a:-0.6,0,0.65,-0.45,0.5,0,0.65,0.45 S:#fff0a0:-0.3,0,0.35,-0.18,0.35,0.18",
	"explosive": "X:#ff7a1e:0.25,0,0.75 D:#fff0a0:0.25,0,0.25 B:#c8ccd8:-0.95,0,-0.15,0,0.12",
	"hailstorm": "B:#8fdcff:-0.6,-0.9,-0.75,-0.1,0.1 B:#c0f0ff:0,-0.95,-0.15,0.2,0.1 B:#8fdcff:0.6,-0.9,0.45,-0.1,0.1 X:#eaffff:-0.75,0.25,0.3 X:#eaffff:-0.15,0.6,0.36 X:#eaffff:0.5,0.25,0.3",
	"iceshards": "S:#8fdcff:-0.75,0.7,-0.5,-0.3,-0.25,0.7 S:#c0f0ff:-0.25,0.7,0,-0.8,0.3,0.7 S:#8fdcff:0.25,0.7,0.55,-0.25,0.8,0.7 B:#4a80b0:-0.9,0.75,0.9,0.75,0.1",
	"stormblast": "B:#8a6a4a:-0.5,0.8,-0.4,-0.1,0.12 D:#b8b4ff:-0.4,-0.25,0.19 B:#8a6a4a:0.35,0.8,0.5,0.1,0.12 D:#b8b4ff:0.52,-0.05,0.19 S:#fff6a8:-0.2,-0.3,0.1,-0.7,0.05,-0.35,0.35,-0.25,0,0.1,0.05,-0.2",
	"cascade": "B:#e8c878:-0.6,-0.9,-0.6,-0.1,0.1 S:#e8c878:-0.85,-0.2,-0.35,-0.2,-0.6,0.25 B:#e8c878:0,-0.95,0,0.1,0.1 S:#e8c878:-0.25,0,0.25,0,0,0.5 B:#e8c878:0.6,-0.9,0.6,-0.1,0.1 S:#e8c878:0.35,-0.2,0.85,-0.2,0.6,0.25 B:#ff9a3a:-0.85,0.75,0.85,0.75,0.12",
	"plasma": "D:#3a6af0:0.15,0,0.62 D:#8ac0ff:0.15,0,0.42 D:#ffffff:0.15,0,0.2 B:#8ac0ff:-0.95,-0.3,-0.5,-0.2,0.08 B:#8ac0ff:-0.95,0.05,-0.5,0.05,0.08 B:#8ac0ff:-0.95,0.4,-0.5,0.3,0.08",
	"cluster": "D:#3a3a44:0,0,0.35 D:#ffb03a:0,0,0.13 D:#ff7a1e:0,-0.72,0.15 D:#ff7a1e:0.62,-0.36,0.15 D:#ff7a1e:0.62,0.36,0.15 D:#ff7a1e:0,0.72,0.15 D:#ff7a1e:-0.62,0.36,0.15 D:#ff7a1e:-0.62,-0.36,0.15",
	"flash": "X:#ffffff:0,0,0.95 D:#fff6c0:0,0,0.4 D:#ffffff:0,0,0.22",
	"oilbomb": "D:#2a2436:0,-0.25,0.42 D:#7a70a8:-0.14,-0.38,0.11 S:#2a2436:-0.9,0.7,-0.5,0.4,0,0.52,0.5,0.4,0.9,0.7,0.4,0.9,-0.4,0.9",
	"voltgrenade": "D:#4a4a6a:0,0.1,0.5 S:#fff6a8:0.15,-0.35,-0.25,0.15,0.02,0.15,-0.15,0.6,0.28,0.02,0.02,0.02 B:#b8b4ff:-0.9,-0.5,-0.55,-0.2,0.08 B:#b8b4ff:0.9,-0.5,0.55,-0.2,0.08 B:#b8b4ff:0,-0.95,0,-0.55,0.08",
	"siege": "B:#8a5a34:-0.55,0.9,0,0.1,0.11 B:#8a5a34:0.55,0.9,0,0.1,0.11 O:#a0a4b0:0,0.15,0.75,200,340,0.11 B:#8a5a34:0,0.3,0,-0.55,0.13 S:#ff8a3a:-0.2,-0.5,0.2,-0.5,0,-0.98",
	"artillery": "B:#8a5a34:-0.55,0.9,0,0.3,0.11 B:#8a5a34:0.55,0.9,0,0.3,0.11 O:#a0a4b0:0,0.35,0.6,200,340,0.11 B:#e8c878:-0.5,-0.9,-0.5,-0.45,0.07 B:#e8c878:0,-0.95,0,-0.35,0.07 B:#e8c878:0.5,-0.9,0.5,-0.45,0.07",
	"mortar": "S:#6a6e7c:-0.5,0.5,-0.1,-0.55,0.45,-0.35,0.1,0.7 D:#3a3a44:0.5,-0.72,0.2 D:#ffb03a:0.62,-0.9,0.08 B:#8a5a34:-0.75,0.8,0.55,0.8,0.14",
	"emergency": "O:#ffe27a:0,0,0.72,-60,230,0.14 S:#ffe27a:-0.75,-0.5,-0.2,-0.55,-0.5,-0.05 B:#ffffff:0,-0.35,0,0.35,0.14 B:#ffffff:-0.2,-0.15,0,-0.38,0.1 B:#ffffff:0.2,-0.15,0,-0.38,0.1",
	"attrition": "D:#f0ead2:0,-0.15,0.48 S:#f0ead2:-0.25,0.2,0.25,0.2,0.2,0.6,-0.2,0.6 D:#3a1818:-0.18,-0.15,0.13 D:#3a1818:0.18,-0.15,0.13 B:#c02838:-0.8,0.85,0.8,0.85,0.12 B:#c02838:-0.8,-0.85,0.8,-0.85,0.12",
	"scavenger": "S:#8fdcff:-0.55,0.1,-0.35,-0.7,-0.1,0.1 S:#fff6a8:0.1,-0.05,0.4,-0.8,0.6,0 S:#ff8a3a:-0.3,0.85,0,0.15,0.3,0.85 O:#c8ccd8:0,0,0.9,20,160,0.08",
	"overwhelm": "D:#ff9a5a:0,-0.35,0.24 S:#ff9a5a:-0.35,0.7,-0.28,0,0.28,0,0.35,0.7 O:#ffc080:0,0.1,0.78,200,340,0.1 O:#ffc080:0,0.1,0.98,210,330,0.08",
	"thunder": "S:#fff6a8:0.25,-0.95,-0.4,0.1,-0.02,0.1,-0.25,0.95,0.45,-0.15,0.08,-0.15 O:#8a88ff:0,0,0.86,-60,60,0.09 O:#8a88ff:0,0,0.86,120,240,0.09",
	"warbanner": "B:#8a5a34:-0.5,0.95,-0.5,-0.9,0.1 S:#e04030:-0.45,-0.8,0.8,-0.8,0.5,-0.25,0.8,0.3,-0.45,0.3 D:#fff0d0:0.05,-0.25,0.2",
	"defybanner": "B:#8a5a34:-0.5,0.95,-0.5,-0.9,0.1 S:#4aa050:-0.45,-0.8,0.8,-0.8,0.5,-0.25,0.8,0.3,-0.45,0.3 D:#fff0d0:0.05,-0.25,0.2",
	"dreadbanner": "B:#8a5a34:-0.5,0.95,-0.5,-0.9,0.1 S:#5060e0:-0.45,-0.8,0.8,-0.8,0.5,-0.25,0.8,0.3,-0.45,0.3 D:#fff0d0:0.05,-0.25,0.2",
	"sniper": "D:#f0ead2:-0.1,-0.1,0.48 S:#f0ead2:-0.35,0.25,0.15,0.25,0.1,0.6,-0.3,0.6 D:#2a1838:-0.28,-0.1,0.13 D:#2a1838:0.08,-0.1,0.13 O:#8a5a34:0.35,0.1,0.62,-70,70,0.1 B:#c8b070:0.2,0.1,0.95,0.1,0.06",
	"frostmage": "D:#f0ead2:-0.1,-0.1,0.48 S:#f0ead2:-0.35,0.25,0.15,0.25,0.1,0.6,-0.3,0.6 D:#2a1838:-0.28,-0.1,0.13 D:#2a1838:0.08,-0.1,0.13 S:#6fc8ff:0.65,-0.9,0.9,-0.3,0.65,0.3,0.4,-0.3",
	"stormmage": "D:#f0ead2:-0.1,-0.1,0.48 S:#f0ead2:-0.35,0.25,0.15,0.25,0.1,0.6,-0.3,0.6 D:#2a1838:-0.28,-0.1,0.13 D:#2a1838:0.08,-0.1,0.13 S:#fff6a8:0.75,-0.9,0.4,-0.2,0.62,-0.2,0.45,0.45,0.95,-0.4,0.7,-0.4",
	"cleric": "D:#f0ead2:-0.1,-0.1,0.48 S:#f0ead2:-0.35,0.25,0.15,0.25,0.1,0.6,-0.3,0.6 D:#2a1838:-0.28,-0.1,0.13 D:#2a1838:0.08,-0.1,0.13 B:#ffe27a:0.65,-0.9,0.65,-0.2,0.14 B:#ffe27a:0.35,-0.6,0.95,-0.6,0.14",
	"brute": "D:#f0ead2:-0.1,-0.1,0.48 S:#f0ead2:-0.35,0.25,0.15,0.25,0.1,0.6,-0.3,0.6 D:#2a1838:-0.28,-0.1,0.13 D:#2a1838:0.08,-0.1,0.13 B:#6a4428:0.3,0.9,0.75,-0.3,0.16 D:#8a5a34:0.78,-0.5,0.26 S:#8a90a0:-0.6,-0.25,-0.5,-0.7,0.3,-0.7,0.4,-0.25",
	"reaver": "D:#f0ead2:-0.1,-0.1,0.48 S:#f0ead2:-0.35,0.25,0.15,0.25,0.1,0.6,-0.3,0.6 D:#2a1838:-0.28,-0.1,0.13 D:#2a1838:0.08,-0.1,0.13 S:#c8ccd8:0.5,-0.8,0.95,-0.6,0.85,-0.2,0.55,-0.35 B:#8a5a34:0.45,0.7,0.65,-0.6,0.09 B:#e02a20:-0.6,-0.4,0.4,-0.4,0.1",
	"zombie": "D:#7aa050:0,-0.25,0.48 D:#ffe060:-0.18,-0.3,0.1 D:#ffe060:0.18,-0.3,0.1 B:#7aa050:-0.5,0.4,-0.75,-0.15,0.16 B:#7aa050:0.5,0.4,0.75,-0.15,0.16 S:#4a382e:-0.5,0.3,0.5,0.3,0.4,0.95,-0.4,0.95",
	"spectre": "S:#8fe8ff:-0.55,0.9,-0.6,-0.1,-0.35,-0.7,0,-0.88,0.35,-0.7,0.6,-0.1,0.55,0.9,0.28,0.6,0,0.9,-0.28,0.6 D:#153a4a:-0.2,-0.3,0.12 D:#153a4a:0.2,-0.3,0.12",
	"unearth": "S:#f0ead2:-0.9,0.7,-0.7,-0.1,-0.45,0.7 S:#f0ead2:-0.4,0.7,-0.05,-0.75,0.25,0.7 S:#f0ead2:0.3,0.7,0.65,-0.4,0.9,0.7 B:#6a5038:-0.95,0.75,0.95,0.75,0.12",
	"detonate": "X:#ff7a1e:0,0,0.92 D:#f0ead2:0,0,0.34 D:#2a1838:-0.12,-0.02,0.09 D:#2a1838:0.12,-0.02,0.09",
	"ritual": "O:#b060f0:0,0,0.85,0,360,0.1 O:#d8a0ff:0,0,0.5,0,360,0.07 B:#e6c8ff:0,-0.7,0.42,0.55,0.05 B:#e6c8ff:0.42,0.55,-0.68,-0.2,0.05 B:#e6c8ff:-0.68,-0.2,0.68,-0.2,0.05 B:#e6c8ff:0.68,-0.2,-0.42,0.55,0.05 B:#e6c8ff:-0.42,0.55,0,-0.7,0.05",
	"souls": "S:#e0c8ff:-0.95,-0.7,0.1,-0.25,0.1,0.25,-0.95,0.7 D:#a060e0:0.45,0,0.38 D:#ffffff:0.35,-0.08,0.08 D:#ffffff:0.58,-0.08,0.08",
	"hexblast": "X:#d03aa0:0,0,0.9 O:#ffc0f0:0,0,0.42,0,360,0.1 S:#ffffff:0,-0.3,0.26,0.18,-0.26,0.18",
	"effigy": "B:#4a3450:0,0.95,0,-0.2,0.2 B:#4a3450:-0.65,0.1,0.65,0.1,0.14 D:#d8c8a8:0,-0.45,0.38 D:#b050ff:-0.14,-0.48,0.11 D:#b050ff:0.14,-0.48,0.11",
	"despair": "O:#b070f0:0,0,0.84,0,360,0.1 S:#d8b0ff:-0.55,0,0,-0.35,0.55,0,0,0.35 D:#3a1858:0,0,0.18 B:#b070f0:0,0.35,0,0.7,0.08",
	"vulnerability": "O:#f05a4a:0,0,0.84,0,360,0.1 S:#ffb0a0:-0.4,-0.5,0.4,-0.5,0.3,0.2,0,0.55,-0.3,0.2 B:#8a1a14:0.05,-0.5,-0.1,0,0.06 B:#8a1a14:-0.1,0,0.1,0.5,0.06",
	"enfeeble": "O:#8a98f0:0,0,0.84,0,360,0.1 B:#c0c8ff:0,-0.55,0,0.4,0.14 S:#c0c8ff:-0.35,0.15,0.35,0.15,0,0.62",
	"painoffer": "S:#f0ead2:-0.25,0.9,0,-0.9,0.25,0.9 X:#f04a5a:0,-0.3,0.45 B:#f04a5a:-0.8,0.6,-0.45,0.3,0.08 B:#f04a5a:0.8,0.6,0.45,0.3,0.08",
	"boneoffer": "S:#f0ead2:-0.25,0.9,0,-0.9,0.25,0.9 O:#9ac8ff:0,0,0.78,0,360,0.12",
	"souloffer": "S:#f0ead2:-0.25,0.9,0,-0.9,0.25,0.9 D:#8a80ff:0,-0.35,0.36 D:#ffffff:0,-0.35,0.16",
	"spirits": "S:#ff7a1e:-0.6,0.1,-0.45,-0.6,-0.1,-0.35,0.05,-0.95,0.4,-0.4,0.6,-0.6,0.6,0.15 D:#f0ead2:0,0.3,0.46 D:#ff5a10:-0.17,0.28,0.12 D:#ff5a10:0.17,0.28,0.12",
	"swarm": "D:#5a6a1e:-0.45,-0.4,0.2 D:#7a8a2e:0.3,-0.55,0.17 D:#5a6a1e:0.55,0.15,0.22 D:#7a8a2e:-0.1,0.1,0.24 D:#5a6a1e:-0.6,0.45,0.17 D:#7a8a2e:0.15,0.65,0.19 B:#c8d880:-0.3,-0.05,0.1,0.25,0.05",
	"presence": "D:#6a3a8a:0,0,0.3 O:#a060d0:0,0,0.52,0,360,0.08 O:#8040b0:0,0,0.72,20,340,0.07 O:#603090:0,0,0.92,40,320,0.06",
	"feast": "D:#f0ead2:-0.1,-0.1,0.48 S:#f0ead2:-0.35,0.25,0.15,0.25,0.1,0.6,-0.3,0.6 D:#2a1838:-0.28,-0.1,0.13 D:#2a1838:0.08,-0.1,0.13 S:#70f0a0:0.5,0.9,0.5,0,0.25,0,0.7,-0.55,0.98,0,0.8,0,0.8,0.9",
	"sacrifice": "D:#f0ead2:-0.1,-0.1,0.48 S:#f0ead2:-0.35,0.25,0.15,0.25,0.1,0.6,-0.3,0.6 D:#2a1838:-0.28,-0.1,0.13 D:#2a1838:0.08,-0.1,0.13 B:#c02838:0.35,0.95,0.9,-0.75,0.13 B:#c02838:0.45,-0.3,0.98,-0.05,0.1",
	"maul": "B:#8a5a34:-0.75,0.8,0.25,-0.2,0.14 S:#b8bcc8:-0.15,-0.55,0.5,-1,0.95,-0.35,0.3,0.1",
	"jab": "B:#8a5a34:-0.85,0.85,0.4,-0.4,0.1 S:#eef2fb:0.98,-0.98,0.72,-0.22,0.22,-0.72",
	"pole": "B:#a8703c:-0.8,0.8,0.8,-0.8,0.13 D:#f2c14e:-0.78,0.78,0.16 D:#f2c14e:0.78,-0.78,0.16",
	"seed": "D:#6fae3a:0.1,-0.05,0.42 S:#b6e06a:0.1,-0.85,0.35,-0.35,-0.15,-0.35 D:#e4ff9a:0,-0.15,0.13 S:#4d8a2a:-0.8,0.85,-0.3,0.15,-0.05,0.4",
	"perfectstrike": "X:#ff7a1e:0.15,-0.1,0.85 B:#5a3a24:-0.85,0.85,0.1,-0.1,0.13 S:#c8ccd8:-0.2,-0.4,0.35,-0.8,0.75,-0.25,0.2,0.1",
	"boneshatter": "O:#ffe9b0:0,0.1,0.85,0,360,0.1 X:#f4eed6:0,0.1,0.62 B:#8a5a34:-0.9,-0.9,-0.1,-0.1,0.14",
	"rollingslam": "O:#ffd9a0:-0.1,0.35,0.62,180,345,0.12 X:#c98a4a:-0.6,0.6,0.32 X:#ffb45a:0.5,0.5,0.48",
	"earthshatter": "S:#8a6a4a:-0.95,0.5,-0.3,0.35,0.1,0.55,-0.1,0.8,-0.9,0.8 S:#b08a62:0.05,0.85,0.25,-0.85,0.6,-0.9,0.85,0.85 B:#ff9a3a:-0.8,0.62,0,0.62,0.07",
	"infernalcry": "S:#ffcf6a:-0.85,-0.22,-0.45,-0.22,0.05,-0.65,0.05,0.65,-0.45,0.22,-0.85,0.22 S:#ff5a1e:0.3,0.6,0.25,-0.1,0.45,-0.75,0.65,-0.15,0.9,-0.4,0.9,0.6",
	"lightningspear": "B:#8a5a34:-0.9,0.9,0.35,-0.35,0.09 S:#c4c6ff:0.98,-0.98,0.68,-0.2,0.2,-0.68 S:#ffffff:0.3,0.1,0.55,0.15,0.5,0.4,0.9,0.5,0.45,0.62,0.45,0.35,0.2,0.3",
	"whirlingslash": "O:#bff5e0:0,0,0.88,0,200,0.14 O:#8fd8c0:0,0,0.6,160,380,0.13 O:#e8fff6:0,0,0.32,0,220,0.11",
	"twister": "S:#8fd8c8:-0.9,-0.85,0.9,-0.85,0.6,-0.45,-0.6,-0.45 S:#a8e6d8:-0.6,-0.4,0.65,-0.4,0.4,0,-0.4,0 S:#c4f5ea:-0.35,0.05,0.45,0.05,0.25,0.42,-0.2,0.42 S:#e0fff8:-0.12,0.48,0.25,0.48,0.02,0.95",
	"primalstrikes": "B:#8a5a34:-0.9,0.55,0.2,-0.05,0.09 S:#eef2fb:0.85,-0.4,0.35,0.15,0.15,-0.2 S:#fff6a8:0.2,-0.98,-0.3,-0.3,0,-0.3,-0.2,0.3,0.45,-0.45,0.15,-0.45",
	"tamebeast": "D:#6fae5a:0,0.3,0.45 D:#6fae5a:-0.6,-0.15,0.2 D:#6fae5a:-0.22,-0.6,0.2 D:#6fae5a:0.25,-0.6,0.2 D:#6fae5a:0.62,-0.12,0.2 D:#c8ffb0:0,0.3,0.2",
	"bell": "S:#d8a23a:-0.25,-0.75,0.25,-0.75,0.45,0,0.8,0.55,-0.8,0.55,-0.45,0 D:#f2c14e:0,0.72,0.16 B:#a87420:-0.55,0.3,0.55,0.3,0.08",
	"icestrike": "S:#8fdcff:-0.95,0.3,0.3,-0.3,0.35,-0.1 S:#c0f0ff:-0.9,0.55,0.55,-0.05,0.55,0.2 S:#eaffff:-0.75,0.9,0.95,0.2,0.85,0.5 X:#dff8ff:0.55,-0.5,0.38",
	"palm": "S:#f0c8a0:-0.4,0.85,-0.5,0,-0.3,0,-0.25,0.2,-0.2,-0.6,0,-0.6,0.02,0.05,0.08,-0.7,0.28,-0.7,0.28,0.1,0.38,-0.5,0.55,-0.5,0.5,0.85 S:#a8ecff:-0.95,-0.2,-0.6,-0.55,-0.65,-0.1 S:#a8ecff:0.95,-0.2,0.65,-0.6,0.65,-0.1 S:#a8ecff:0,-0.98,0.15,-0.75,-0.15,-0.75",
	"flicker": "D:#6a4aa8:-0.65,0.5,0.2 D:#9a78dc:-0.1,-0.35,0.24 D:#e6d4ff:0.55,0.3,0.34 B:#c8a8ff:-0.55,0.4,-0.2,-0.2,0.07 B:#c8a8ff:0.05,-0.25,0.35,0.1,0.07",
	"whirlassault": "O:#f0d890:0,0,0.85,20,160,0.13 O:#f0d890:0,0,0.85,200,340,0.13 B:#a8703c:-0.6,0.25,0.6,-0.25,0.14 D:#f2c14e:-0.6,0.25,0.13 D:#f2c14e:0.6,-0.25,0.13",
	"rampage": "D:#6a4428:-0.45,-0.5,0.2 D:#6a4428:0.45,-0.5,0.2 D:#8a5a34:0,0,0.62 D:#c89a6a:0,0.25,0.28 D:#2a1810:0,0.13,0.09 D:#ffb030:-0.24,-0.15,0.08 D:#ffb030:0.24,-0.15,0.08",
	"entangle": "O:#4d8a2a:-0.5,0.2,0.45,180,360,0.14 O:#6fae3a:0.3,0.2,0.45,0,180,0.14 S:#b6e06a:-0.5,-0.3,-0.3,-0.65,-0.35,-0.2 S:#b6e06a:0.3,0.65,0.5,0.95,0.15,0.75 S:#b6e06a:0.75,0.2,0.98,-0.1,0.65,-0.05 S:#b6e06a:-0.95,0.2,-0.98,-0.15,-0.8,0",
	"thunderstorm": "D:#5a6080:-0.4,-0.35,0.35 D:#5a6080:0.4,-0.35,0.38 D:#7a82a8:0,-0.5,0.42 S:#fff6a8:0.15,-0.1,-0.25,0.4,0,0.4,-0.15,0.95,0.35,0.25,0.1,0.25",
	"oil": "D:#2a2436:0.1,0.15,0.55 S:#2a2436:0.1,-0.8,0.45,-0.1,-0.25,-0.1 D:#7a70a8:-0.08,0.02,0.14 D:#2a2436:-0.7,0.6,0.17 D:#2a2436:0.8,0.7,0.14",
	"lunar": "D:#e8f0ff:0,0,0.72 D:#1c2a4a:0.32,-0.15,0.58 D:#ffffff:0.6,0.55,0.09 D:#ffffff:0.35,-0.65,0.07",
	"spark": "O:#8f93ff:0,0,0.55,0,120,0.1 O:#8f93ff:0,0,0.8,200,300,0.1 D:#dfe2ff:0,0,0.2 D:#b9beff:0.6,-0.55,0.12 D:#b9beff:-0.65,-0.4,0.12 D:#b9beff:-0.35,0.65,0.12 D:#b9beff:0.6,0.5,0.12 S:#ffffff:0.1,-0.5,-0.15,0.05,0.05,0.05,-0.1,0.5,0.2,-0.05,0,-0.05",
	"flamewall": "S:#f2541b:-0.95,0.8,-0.8,-0.2,-0.5,0.3,-0.3,-0.75,0,0.1,0.3,-0.85,0.5,0.2,0.8,-0.3,0.95,0.8 S:#ffb03a:-0.7,0.8,-0.55,0.35,-0.25,-0.05,0,0.45,0.3,-0.15,0.5,0.5,0.7,0.8",
	"drain": "D:#5a2a86:0.15,-0.1,0.55 D:#a860e0:0.15,-0.1,0.4 D:#e6c4ff:0.1,-0.15,0.16 S:#8a46c4:-0.95,0.9,-0.35,0.05,-0.05,0.4 D:#ff5a6a:-0.55,-0.6,0.13",
	"contagion": "D:#3e8a45:0,0,0.35 D:#8fe08a:0,0,0.2 D:#5fb35c:0.65,-0.45,0.17 D:#5fb35c:-0.6,-0.5,0.17 D:#5fb35c:-0.55,0.6,0.17 D:#5fb35c:0.6,0.55,0.17 B:#8fe08a:0.25,-0.2,0.5,-0.35,0.07 B:#8fe08a:-0.25,-0.2,-0.45,-0.38,0.07 B:#8fe08a:-0.22,0.22,-0.42,0.46,0.07 B:#8fe08a:0.22,0.22,0.46,0.42,0.07",
	"bonestorm": "S:#f4eed6:0.95,-0.95,0.2,-0.05,0.05,-0.2 S:#f4eed6:0.6,-0.95,-0.2,-0.05,-0.35,-0.2 S:#f4eed6:0.95,-0.5,0.2,0.4,0.05,0.25 S:#f4eed6:0.3,-0.6,-0.55,0.45,-0.7,0.3 S:#f4eed6:0.6,0,-0.15,0.85,-0.3,0.7",
	"bonecage": "S:#d8d0b4:-0.95,0.7,-0.8,-0.6,-0.6,0.75 S:#f4eed6:-0.55,0.85,-0.35,-0.85,-0.15,0.9 S:#f4eed6:0.15,0.9,0.35,-0.85,0.55,0.85 S:#d8d0b4:0.6,0.75,0.8,-0.6,0.95,0.7 D:#c94b4b:0,0.15,0.2",
	"arsonist": "D:#f4eed6:-0.2,-0.1,0.5 D:#2a1420:-0.4,-0.1,0.12 D:#2a1420:0,-0.1,0.12 S:#f4eed6:-0.45,0.3,0.05,0.3,0,0.65,-0.4,0.65 D:#34343c:0.6,0.4,0.3 X:#ff9a2a:0.72,-0.05,0.25",
	"canister": "D:#5fae2a:-0.4,0.35,0.34 D:#7fd03a:0.35,0.4,0.38 D:#3c5560:0,-0.1,0.42 S:#9fb4bd:-0.16,-0.75,0.16,-0.75,0.16,-0.45,-0.16,-0.45 D:#b6ff5a:0,-0.1,0.18",
	"permafrost": "S:#9fe4ff:-0.8,0.8,0.1,-0.95,0.3,-0.75 S:#c9f2ff:-0.75,0.85,0.7,-0.75,0.85,-0.5 S:#9fe4ff:-0.7,0.9,0.95,-0.1,0.95,0.15",
	"glacial": "S:#7fcdf5:-0.95,0.75,-0.75,-0.2,-0.45,0.75 S:#a9e6ff:-0.5,0.8,-0.1,-0.9,0.3,0.8 S:#7fcdf5:0.3,0.75,0.65,-0.45,0.95,0.75",
	"velocity": "O:#ffe9a0:-0.1,0,0.75,-40,40,0.08 O:#ffe9a0:0.1,0,0.75,-40,40,0.08 B:#ffd27a:-0.9,0,0.35,0,0.24 S:#eef2fb:0.3,-0.25,0.98,0,0.3,0.25",
	"cyclone": "O:#dfe8ff:0,0,0.85,-20,150,0.16 O:#b9c6ee:0,0,0.85,170,330,0.16 O:#ffffff:0,0,0.5,60,260,0.12 S:#eef2fb:-0.1,0.1,0.75,-0.75,0.15,0.2",
	"perforate": "S:#a89a90:-0.85,0.8,-0.6,0,-0.35,0.8 S:#c2b4a8:-0.35,0.8,0,-0.45,0.35,0.8 S:#dcd0c4:0.3,0.8,0.7,-0.95,0.95,0.8 S:#d23b3b:0.58,-0.35,0.7,-0.95,0.82,-0.35",
	"haemorrhage": "O:#ff5050:-0.2,0.3,0.9,-100,10,0.2 D:#d81e28:0.1,0.35,0.3 S:#d81e28:0.1,-0.25,0.36,0.25,-0.16,0.25 D:#d81e28:0.62,0.1,0.14 D:#d81e28:-0.45,0.6,0.12",
	"charged": "O:#aab4ff:-0.55,0,1.1,-50,50,0.26 O:#ffffff:-0.55,0,1.1,-40,40,0.1 B:#eef2fb:-0.85,0.55,-0.1,-0.1,0.16",
	"bloodied": "S:#eef2fb:-0.15,0.45,0.7,-0.95,0.95,-0.7,0.15,0.6 S:#c9141f:0.1,0.1,0.7,-0.95,0.95,-0.7,0.4,0.2 B:#f2c14e:-0.35,0.3,0.2,0.75,0.12 D:#d81e28:0.55,0.35,0.16 D:#d81e28:0.35,0.8,0.12",
}


## A cut skill gem: a colored tile with cut corners and a picture. half: half of its side.
static func draw_skill(on: CanvasItem, id: String, c: Vector2, half: float) -> void:
	var tint: Color = {"fireball": Color(0.62, 0.16, 0.05), "lightning": Color(0.24, 0.18, 0.62), "comet": Color(0.08, 0.30, 0.58),
			"nova": Color(0.05, 0.42, 0.56), "bolt": Color(0.34, 0.14, 0.52), "sword": Color(0.34, 0.33, 0.40)}.get(id, _tint(id))
	_tile(on, c, half, INK)
	_tile(on, c, half * 0.93, tint.lightened(0.45))
	_tile(on, c, half * 0.84, tint.darkened(0.45))
	# Lighter towards the middle, so the picture seems to shine.
	for i in 5:
		on.draw_circle(c, half * (0.8 - i * 0.13), Color(tint.lightened(0.1 * i), 0.35), true, -1.0, true)
	var r := half * 0.78
	match id:
		"fireball": _fireball(on, c, r)
		"comet": _comet(on, c, r)
		"nova": _frost(on, c, r)
		"bolt": _bolt(on, c, r)
		"sword": _sword(on, c, r)
		_: _picture(on, id, c, r)
	# A soft shine on the upper edge, like polished stone.
	var k := half * 0.84
	on.draw_colored_polygon(PackedVector2Array([c + Vector2(-k * 0.72, -k), c + Vector2(k * 0.72, -k), c + Vector2(k, -k * 0.72),
			c + Vector2(k * 0.25, -k * 0.5), c + Vector2(-k, -k * 0.2), c + Vector2(-k, -k * 0.72)]), Color(1, 1, 1, 0.10))


static func _tile(on: CanvasItem, c: Vector2, k: float, color: Color) -> void:
	var cut := k * 0.72
	on.draw_colored_polygon(PackedVector2Array([c + Vector2(-cut, -k), c + Vector2(cut, -k), c + Vector2(k, -cut), c + Vector2(k, cut),
			c + Vector2(cut, k), c + Vector2(-cut, k), c + Vector2(-k, cut), c + Vector2(-k, -cut)]), color)


static func _shape(on: CanvasItem, c: Vector2, r: float, points: Array, color: Color, outline := true) -> void:
	var shape := PackedVector2Array()
	for point: Array in points:
		shape.append(c + Vector2(point[0], point[1]) * r)
	if outline:
		var closed := shape.duplicate()
		closed.append(shape[0])
		on.draw_polyline(closed, INK, maxf(r * 0.16, 2.0), true)
	on.draw_colored_polygon(shape, color)


## A burning ball flying down to the left, with a long flame.
static func _fireball(on: CanvasItem, c: Vector2, r: float) -> void:
	_shape(on, c, r, [[-0.72, 0.05], [-0.35, -0.35], [0.0, -0.45], [0.35, -0.95], [0.35, -0.6], [0.92, -0.92], [0.62, -0.35], [0.95, -0.35],
			[0.45, 0.0], [0.35, 0.4], [-0.05, 0.72]], Color(0.95, 0.27, 0.06))
	_shape(on, c, r, [[-0.55, 0.05], [-0.2, -0.28], [0.12, -0.3], [0.52, -0.62], [0.38, -0.2], [0.6, -0.15], [0.25, 0.12], [0.1, 0.5]], Color(1.0, 0.6, 0.12), false)
	on.draw_circle(c + Vector2(-0.24, 0.24) * r, r * 0.52, INK, true, -1.0, true)
	on.draw_circle(c + Vector2(-0.24, 0.24) * r, r * 0.45, Color(1.0, 0.55, 0.1), true, -1.0, true)
	on.draw_circle(c + Vector2(-0.29, 0.29) * r, r * 0.33, Color(1.0, 0.82, 0.3), true, -1.0, true)
	on.draw_circle(c + Vector2(-0.34, 0.34) * r, r * 0.17, Color(1.0, 0.98, 0.8), true, -1.0, true)
	for spark: Vector2 in [Vector2(0.72, 0.2), Vector2(0.5, 0.62), Vector2(-0.55, -0.62)]:
		on.draw_circle(c + spark * r, r * 0.07, Color(1.0, 0.7, 0.25), true, -1.0, true)


## A crooked block of ice falling from the sky.
static func _comet(on: CanvasItem, c: Vector2, r: float) -> void:
	_shape(on, c, r, [[-0.6, 0.0], [0.72, -0.98], [0.5, -0.55], [0.98, -0.72], [0.62, -0.2], [0.9, -0.25], [0.1, 0.62]], Color(0.25, 0.55, 0.95), false)
	_shape(on, c, r, [[-0.35, 0.05], [0.6, -0.75], [0.4, -0.35], [0.7, -0.42], [0.05, 0.4]], Color(0.65, 0.88, 1.0), false)
	_shape(on, c, r, [[-0.75, 0.28], [-0.5, -0.15], [-0.05, -0.2], [0.24, 0.12], [0.18, 0.55], [-0.2, 0.82], [-0.62, 0.7]], Color(0.70, 0.90, 1.0))
	_shape(on, c, r, [[-0.5, -0.15], [-0.05, -0.2], [-0.2, 0.2], [-0.52, 0.22]], Color(0.95, 0.99, 1.0), false)
	_shape(on, c, r, [[-0.2, 0.2], [0.24, 0.12], [0.18, 0.55], [-0.2, 0.82]], Color(0.42, 0.68, 0.92), false)


## A snowflake in a ring of ice spikes.
static func _frost(on: CanvasItem, c: Vector2, r: float) -> void:
	for i in 12:
		var way := Vector2.UP.rotated(TAU * i / 12.0)
		var side := way.orthogonal() * 0.13
		var tall := 1.0 if i % 2 == 0 else 0.85
		on.draw_colored_polygon(PackedVector2Array([c + (way * 0.62 + side) * r, c + way * tall * r, c + (way * 0.62 - side) * r]), Color(0.55, 0.88, 1.0))
	on.draw_arc(c, r * 0.64, 0.0, TAU, 40, Color(0.80, 0.96, 1.0), r * 0.09, true)
	for i in 6:
		var way := Vector2.UP.rotated(TAU * i / 6.0)
		on.draw_line(c, c + way * r * 0.5, Color(0.97, 1.0, 1.0), r * 0.09, true)
		for turn: float in [-0.8, 0.8]:
			on.draw_line(c + way * r * 0.28, c + (way * 0.28 + way.rotated(turn) * 0.17) * r, Color(0.97, 1.0, 1.0), r * 0.07, true)


static func _bolt(on: CanvasItem, c: Vector2, r: float) -> void:
	_shape(on, c, r, [[-0.45, 0.0], [0.85, -0.85], [0.0, 0.45]], Color(0.55, 0.28, 0.9), false)
	on.draw_circle(c + Vector2(-0.2, 0.2) * r, r * 0.46, INK, true, -1.0, true)
	on.draw_circle(c + Vector2(-0.2, 0.2) * r, r * 0.39, Color(0.72, 0.45, 1.0), true, -1.0, true)
	on.draw_circle(c + Vector2(-0.26, 0.26) * r, r * 0.2, Color(0.97, 0.9, 1.0), true, -1.0, true)


static func _sword(on: CanvasItem, c: Vector2, r: float) -> void:
	on.draw_arc(c + Vector2(-0.2, 0.2) * r, r * 0.95, -PI * 0.55, PI * 0.05, 24, Color(0.9, 0.95, 1.0, 0.45), r * 0.2, true)
	_shape(on, c, r, [[-0.42, 0.22], [0.62, -0.88], [0.9, -0.9], [0.88, -0.62], [-0.22, 0.42]], Color(0.86, 0.91, 0.98))
	_shape(on, c, r, [[-0.62, 0.12], [-0.48, -0.02], [0.02, 0.48], [-0.12, 0.62]], Color(0.95, 0.74, 0.28))
	_shape(on, c, r, [[-0.5, 0.35], [-0.35, 0.5], [-0.72, 0.88], [-0.88, 0.72]], Color(0.45, 0.29, 0.18))


static func _tint(id: String) -> Color:
	var color: Color = SkillList.SKILLS[id].color if SkillList.SKILLS.has(id) else SkillList.BASIC_INFO[id][3]
	return Color.from_hsv(color.h, minf(color.s * 1.25, 0.85), 0.42)


## A straight thing from one place to the other, with an outline.
static func _bar(on: CanvasItem, c: Vector2, r: float, a: Vector2, b: Vector2, wide: float, color: Color) -> void:
	on.draw_line(c + a * r, c + b * r, INK, (wide + 0.13) * r, true)
	on.draw_line(c + a * r, c + b * r, color, wide * r, true)


static func _dot(on: CanvasItem, c: Vector2, r: float, at: Vector2, big: float, color: Color) -> void:
	on.draw_circle(c + at * r, (big + 0.07) * r, INK, true, -1.0, true)
	on.draw_circle(c + at * r, big * r, color, true, -1.0, true)


## An arrow or a bolt. way: where it flies.
static func _arrow(on: CanvasItem, c: Vector2, r: float, tip: Vector2, way: Vector2, long: float, wide: float, head: Color) -> void:
	var side := way.orthogonal()
	var end := tip - way * long
	_bar(on, c, r, end, tip - way * 0.2, wide, Color(0.66, 0.47, 0.28))
	_shape(on, c, r, [_xy(tip), _xy(tip - way * wide * 3.4 + side * wide * 1.8), _xy(tip - way * wide * 3.4 - side * wide * 1.8)], head)
	for turn: float in [-1.0, 1.0]:
		_bar(on, c, r, end + way * 0.06, end - way * 0.12 + side * 0.16 * turn, 0.05, Color(0.95, 0.92, 0.8))


static func _xy(at: Vector2) -> Array:
	return [at.x, at.y]


static func _boom(on: CanvasItem, c: Vector2, r: float, at: Vector2, big: float, outer: Color, inner: Color, points := 9) -> void:
	for layer: Array in [[1.0, outer], [0.6, inner]]:
		var star := []
		for i in points * 2:
			star.append(_xy(at + Vector2.UP.rotated(PI * i / points) * big * layer[0] * (1.0 if i % 2 == 0 else 0.55)))
		_shape(on, c, r, star, layer[1], layer[0] == 1.0)


## Lines behind something that moves.
static func _speed(on: CanvasItem, c: Vector2, r: float, color: Color) -> void:
	for y: float in [-0.35, 0.05, 0.45]:
		on.draw_line(c + Vector2(-0.95, y) * r, c + Vector2(-0.5 + absf(y) * 0.3, y) * r, color, r * 0.09, true)


static func _skull(on: CanvasItem, c: Vector2, r: float, at: Vector2, big: float, color: Color, eyes: Color) -> void:
	_dot(on, c, r, at, big, color)
	_shape(on, c, r, [_xy(at + Vector2(-0.5, 0.6) * big), _xy(at + Vector2(0.5, 0.6) * big), _xy(at + Vector2(0.42, 1.35) * big), _xy(at + Vector2(-0.42, 1.35) * big)], color)
	for x: float in [-0.42, 0.42]:
		on.draw_circle(c + (at + Vector2(x, 0.12) * big) * r, big * 0.27 * r, eyes, true, -1.0, true)


static func _picture(on: CanvasItem, id: String, c: Vector2, r: float) -> void:
	var up := Vector2(0.707, -0.707)
	var steel := Color(0.88, 0.92, 0.98)
	var gold := Color(0.97, 0.78, 0.32)
	var bone := Color(0.96, 0.93, 0.83)
	match id:
		_ when PICTURES.has(id):
			for part: String in PICTURES[id].split(" "):
				var bits := part.split(":")
				var color := Color(bits[1])
				var n := Array(bits[2].split_floats(","))
				match bits[0]:
					"D": _dot(on, c, r, Vector2(n[0], n[1]), n[2], color)
					"O": on.draw_arc(c + Vector2(n[0], n[1]) * r, r * n[2], deg_to_rad(n[3]), deg_to_rad(n[4]), 24, color, r * n[5], true)
					"B": _bar(on, c, r, Vector2(n[0], n[1]), Vector2(n[2], n[3]), n[4], color)
					"A": _arrow(on, c, r, Vector2(n[0], n[1]), Vector2(n[2], n[3]).normalized(), n[4], n[5], color)
					"X": _boom(on, c, r, Vector2(n[0], n[1]), n[2], color, color.lightened(0.6), 8)
					_:
						var points := []
						for i in n.size() / 2:
							points.append([n[i * 2], n[i * 2 + 1]])
						_shape(on, c, r, points, color)
		"surge":
			for i in 3:
				on.draw_arc(c, r * (0.92 - i * 0.24), i * 2.1, i * 2.1 + PI * 1.35, 24, Color(0.85, 0.6, 1.0).lightened(i * 0.25), r * 0.13, true)
			_boom(on, c, r, Vector2.ZERO, 0.3, Color(1, 0.9, 1), Color.WHITE, 4)
		"blink":
			_dot(on, c, r, Vector2(-0.55, 0.5), 0.2, Color(0.45, 0.42, 0.9))
			_dot(on, c, r, Vector2(0.5, -0.45), 0.36, Color(0.85, 0.85, 1.0))
			_shape(on, c, r, [[-0.4, 0.38], [0.0, 0.2], [-0.12, 0.02], [0.32, -0.3], [0.05, 0.1], [0.18, 0.28]], Color(1, 1, 0.85))
		"cry":
			_shape(on, c, r, [[-0.85, -0.22], [-0.45, -0.22], [0.1, -0.65], [0.1, 0.65], [-0.45, 0.22], [-0.85, 0.22]], gold)
			for i in 3:
				on.draw_arc(c + Vector2(0.05, 0) * r, r * (0.4 + i * 0.24), -0.75, 0.75, 14, Color(1.0, 0.6, 0.45), r * 0.1, true)
		"leap":
			on.draw_arc(c + Vector2(-0.05, 0.35) * r, r * 0.75, PI, TAU - 0.35, 24, Color(1.0, 0.85, 0.6), r * 0.13, true)
			_shape(on, c, r, [[0.4, 0.0], [0.95, -0.05], [0.68, 0.45]], Color(1.0, 0.85, 0.6))
			_boom(on, c, r, Vector2(0.55, 0.68), 0.34, Color(0.95, 0.55, 0.25), Color(1, 0.9, 0.7), 7)
		"arrow": _arrow(on, c, r, up * 1.05, up, 1.9, 0.09, steel)
		"quarrel": _arrow(on, c, r, up * 0.85, up, 1.35, 0.17, steel)
		"stab", "viper":
			if id == "viper":
				on.draw_circle(c, r * 0.75, Color(0.35, 0.75, 0.2, 0.35), true, -1.0, true)
			_shape(on, c, r, [[0.88, -0.9], [0.1, 0.18], [-0.18, -0.1]], steel if id == "stab" else Color(0.7, 1.0, 0.5))
			_bar(on, c, r, Vector2(-0.36, -0.26), Vector2(0.26, 0.36), 0.11, gold)
			_bar(on, c, r, Vector2(-0.1, 0.1), Vector2(-0.65, 0.65), 0.15, Color(0.4, 0.28, 0.3))
			if id == "viper":
				for at: Vector2 in [Vector2(0.55, 0.35), Vector2(0.7, -0.1), Vector2(0.35, 0.72)]:
					_dot(on, c, r, at, 0.1, Color(0.6, 1.0, 0.3))
		"wisp":
			_shape(on, c, r, [[-0.8, 0.8], [-0.25, -0.35], [0.2, -0.6], [0.6, -0.2], [0.35, 0.25]], Color(0.68, 0.45, 1.0))
			_dot(on, c, r, Vector2(0.2, -0.2), 0.42, Color(0.9, 0.78, 1.0))
			for x: float in [0.05, 0.36]:
				on.draw_circle(c + Vector2(x, -0.22) * r, r * 0.09, INK, true, -1.0, true)
		"snipe":
			_arrow(on, c, r, Vector2(0.98, 0), Vector2.RIGHT, 1.9, 0.12, Color(1.0, 1.0, 0.7))
			for x: float in [-0.35, 0.15]:
				on.draw_arc(c + Vector2(x, 0) * r, r * 0.42, -PI * 0.42, PI * 0.42, 14, Color(1, 1, 0.8, 0.85), r * 0.08, true)
		"rod":
			_bar(on, c, r, Vector2(0.05, 0.85), Vector2(-0.05, -0.55), 0.13, Color(0.50, 0.46, 0.60))
			for y: float in [-0.35, -0.1, 0.15]:
				_bar(on, c, r, Vector2(-0.2, y), Vector2(0.2, y), 0.08, gold)
			for side: float in [-1.0, 1.0]:
				_shape(on, c, r, [[0.1 * side, -0.72], [0.55 * side, -0.55], [0.42 * side, -0.25], [0.92 * side, 0.1], [0.3 * side, -0.12], [0.42 * side, -0.42]], Color(0.85, 0.82, 1.0))
			_dot(on, c, r, Vector2(-0.05, -0.68), 0.2, Color(0.95, 0.95, 1.0))
		"gas":
			for at: Array in [[Vector2(-0.45, 0.35), 0.38], [Vector2(0.4, 0.4), 0.42], [Vector2(0.0, 0.1), 0.45]]:
				_dot(on, c, r, at[0], at[1], Color(0.50, 0.80, 0.22))
			for at: Array in [[Vector2(-0.45, 0.35), 0.3], [Vector2(0.4, 0.4), 0.34], [Vector2(0.0, 0.1), 0.38]]:
				on.draw_circle(c + at[0] * r, at[1] * r, Color(0.66, 0.92, 0.32), true, -1.0, true)
			_arrow(on, c, r, Vector2(0.05, 0.15), Vector2(0.5, 0.866), 1.2, 0.09, Color(0.85, 1.0, 0.5))
		"ice":
			for turn: float in [-0.5, 0.0, 0.5]:
				var way := up.rotated(turn)
				var side := way.orthogonal() * 0.14
				_shape(on, c, r, [_xy(way * 1.15), _xy(way * 0.25 + side), _xy(way * 0.25 - side)], Color(0.72, 0.94, 1.0))
			_arrow(on, c, r, Vector2(0.12, -0.12), up, 1.25, 0.1, Color(0.95, 1.0, 1.0))
		"static":
			_arrow(on, c, r, up * 0.7, up, 1.5, 0.1, Color(0.8, 0.78, 1.0))
			_shape(on, c, r, [[0.35, -0.95], [0.98, -0.95], [0.7, -0.5], [0.95, -0.42], [0.35, 0.3], [0.52, -0.22], [0.3, -0.3]], Color(0.85, 0.82, 1.0))
		"wind":
			for i in 3:
				var y := -0.45 + i * 0.42
				on.draw_line(c + Vector2(-0.85, y) * r, c + Vector2(0.35 - i * 0.15, y) * r, Color(0.75, 1.0, 0.88), r * 0.13, true)
				on.draw_arc(c + Vector2(0.35 - i * 0.15, y - 0.2) * r, r * 0.2, -PI * 0.9, PI * 0.5, 16, Color(0.75, 1.0, 0.88), r * 0.13, true)
		"vault":
			_speed(on, c, r, Color(0.65, 0.92, 1.0))
			for turn: float in [-0.45, 0.0, 0.45]:
				_arrow(on, c, r, Vector2(-0.35, 0.1) + Vector2.RIGHT.rotated(turn) * 1.2, Vector2.RIGHT.rotated(turn), 0.9, 0.07, Color(0.75, 0.95, 1.0))
		"grenade":
			_dot(on, c, r, Vector2(-0.12, 0.2), 0.55, Color(0.34, 0.34, 0.4))
			on.draw_circle(c + Vector2(-0.3, 0.0) * r, r * 0.15, Color(0.6, 0.6, 0.68), true, -1.0, true)
			_bar(on, c, r, Vector2(0.2, -0.25), Vector2(0.45, -0.52), 0.13, Color(0.8, 0.68, 0.45))
			_boom(on, c, r, Vector2(0.6, -0.68), 0.32, Color(1.0, 0.55, 0.12), Color(1, 0.95, 0.6), 6)
		"rounds":
			for x: float in [-0.55, 0.0, 0.55]:
				_boom(on, c, r, Vector2(x, -0.5 + absf(x) * 0.3), 0.32, Color(1.0, 0.45, 0.1), Color(1, 0.9, 0.45), 6)
				_bar(on, c, r, Vector2(x, 0.0 + absf(x) * 0.2), Vector2(x, 0.8), 0.2, gold)
		"rocket":
			_shape(on, c, r, [[0.0, -0.98], [0.35, -0.45], [0.35, 0.15], [-0.35, 0.15], [-0.35, -0.45]], steel)
			_shape(on, c, r, [[-0.35, -0.1], [-0.7, 0.35], [-0.35, 0.25]], Color(0.85, 0.25, 0.2))
			_shape(on, c, r, [[0.35, -0.1], [0.7, 0.35], [0.35, 0.25]], Color(0.85, 0.25, 0.2))
			_shape(on, c, r, [[-0.28, 0.22], [0.28, 0.22], [0.15, 0.6], [0.0, 0.98], [-0.15, 0.6]], Color(1.0, 0.65, 0.15))
			on.draw_circle(c + Vector2(0, -0.35) * r, r * 0.14, Color(0.4, 0.7, 1.0), true, -1.0, true)
		"knives":
			for i in 6:
				var way := Vector2.UP.rotated(TAU * i / 6.0)
				var side := way.orthogonal() * 0.13
				_shape(on, c, r, [_xy(way * 0.98), _xy(way * 0.35 + side), _xy(way * 0.35 - side)], steel)
			_dot(on, c, r, Vector2.ZERO, 0.16, gold)
		"flask":
			_dot(on, c, r, Vector2(0, 0.28), 0.56, Color(0.45, 0.85, 0.2))
			_shape(on, c, r, [[-0.17, -0.7], [0.17, -0.7], [0.17, -0.15], [-0.17, -0.15]], Color(0.8, 0.92, 0.8))
			_bar(on, c, r, Vector2(-0.22, -0.78), Vector2(0.22, -0.78), 0.16, Color(0.62, 0.43, 0.26))
			for at: Vector2 in [Vector2(-0.2, 0.2), Vector2(0.15, 0.42), Vector2(0.2, 0.05)]:
				on.draw_circle(c + at * r, r * 0.09, Color(0.85, 1.0, 0.6), true, -1.0, true)
		"shade":
			on.draw_circle(c + Vector2(0.25, 0.0) * r, r * 0.6, Color(0.55, 0.45, 0.85, 0.5), true, -1.0, true)
			_shape(on, c, r, [[-0.1, -0.9], [0.35, -0.35], [0.4, 0.85], [-0.65, 0.85], [-0.6, -0.35]], Color(0.25, 0.2, 0.38))
			for x: float in [-0.3, 0.05]:
				on.draw_circle(c + Vector2(x, -0.2) * r, r * 0.1, Color(0.95, 0.85, 1.0), true, -1.0, true)
		"step":
			_speed(on, c, r, Color(0.75, 0.62, 1.0))
			_shape(on, c, r, [[-0.4, -0.55], [0.95, -0.05], [-0.4, 0.45], [-0.1, -0.05]], Color(0.75, 0.6, 1.0))
		"pact":
			for i in 5:
				var a := Vector2.UP.rotated(TAU * i / 5.0) * 0.85
				var b := Vector2.UP.rotated(TAU * (i + 2) / 5.0) * 0.85
				on.draw_line(c + a * r, c + b * r, Color(1.0, 0.45, 0.65), r * 0.1, true)
			on.draw_arc(c, r * 0.88, 0, TAU, 36, Color(1.0, 0.6, 0.75), r * 0.1, true)
			_dot(on, c, r, Vector2.ZERO, 0.17, Color(1.0, 0.85, 0.9))
		"grave":
			_shape(on, c, r, [[-0.5, 0.75], [-0.5, -0.4], [-0.25, -0.8], [0.25, -0.8], [0.5, -0.4], [0.5, 0.75]], Color(0.62, 0.68, 0.78))
			_bar(on, c, r, Vector2(0, -0.5), Vector2(0, 0.25), 0.1, Color(0.3, 0.34, 0.44))
			_bar(on, c, r, Vector2(-0.24, -0.22), Vector2(0.24, -0.22), 0.1, Color(0.3, 0.34, 0.44))
			_shape(on, c, r, [[-0.9, 0.7], [0.9, 0.7], [0.65, 0.95], [-0.65, 0.95]], Color(0.5, 0.8, 1.0))
