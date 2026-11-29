extends RefCounted
## Public journey: five maps and a boss in each of six regions.
const Balance := preload("res://campaign_balance.gd")

const COUNT := 156
const REGION_SIZE := 26
const BOSS_INDEX := 25
const REGIONS := [
	{"name":"숲","boss":"거대한 고목 정령","story":"forest_toll","warning":"고목 정령이 뿌리의 힘을 모으고 있어요!"},
	{"name":"바위협곡","boss":"협곡의 바위왕","story":"canyon_lazy","warning":"바위왕이 두 주먹을 치켜들어요!"},
	{"name":"수정동굴","boss":"거대한 수정게","story":"crystal_guard","warning":"수정게가 거대한 집게를 치켜들어요!"},
	{"name":"바람고원","boss":"폭풍날개 그리핀","story":"highland_passage","warning":"그리핀이 거센 돌풍을 모으고 있어요!"},
	{"name":"잿빛화산","boss":"별을 훔친 검은 용","story":"dragon_sale","warning":"검은 용이 뜨거운 숨결을 모으고 있어요!"},
	{"name":"당근왕국","boss":"왕당근","story":"carrot_trade","warning":"왕당근이 거대한 뿌리를 들어 올려요!"},
]
const MAPS := [
	{"name": "숲 입구", "art": "res://assets/stage/forest-ledge-loop.png"},
	{"name": "숲속 개울", "art": "res://assets/stage/forest-creek.png"},
	{"name": "버섯 숲", "art": "res://assets/stage/forest-mushrooms.png"},
	{"name": "오래된 숲", "art": "res://assets/stage/forest-oldgrowth.png"},
	{"name": "거목의 숲", "art": "res://assets/stage/forest-heart.png"},
	{"name": "바람목 초입", "art": "res://assets/stage/canyon/canyon-entry.png"},
	{"name": "층층 절벽길", "art": "res://assets/stage/canyon/canyon-terraces.png"},
	{"name": "돌기둥 고개", "art": "res://assets/stage/canyon/canyon-pillars.png"},
	{"name": "메아리 협곡", "art": "res://assets/stage/canyon/canyon-echo.png"},
	{"name": "바위왕의 둥지", "art": "res://assets/stage/canyon/canyon-crown.png"},
	{"name":"이슬동굴 입구","art":"res://assets/stage/crystal/cavern-entry.png"},
	{"name":"수정빛 회랑","art":"res://assets/stage/crystal/crystal-hall.png"},
	{"name":"거울물결 호수","art":"res://assets/stage/crystal/mirror-lake.png"},
	{"name":"자수정 갱도","art":"res://assets/stage/crystal/amethyst-tunnel.png"},
	{"name":"무지개 수정실","art":"res://assets/stage/crystal/prism-sanctum.png"},
	{"name":"바람고원 초입","art":"res://assets/stage/highland/highland-entry.png"},
	{"name":"은빛 억새길","art":"res://assets/stage/highland/silver-grass.png"},
	{"name":"구름다리 능선","art":"res://assets/stage/highland/cloud-bridge.png"},
	{"name":"오래된 풍차언덕","art":"res://assets/stage/highland/windmill-hill.png"},
	{"name":"하늘마루","art":"res://assets/stage/highland/sky-crown.png"},
	{"name":"화산기슭","art":"res://assets/stage/volcano/volcano-entry.png"},
	{"name":"흑요석 길","art":"res://assets/stage/volcano/obsidian-road.png"},
	{"name":"용암 계곡","art":"res://assets/stage/volcano/lava-valley.png"},
	{"name":"잿빛 유적","art":"res://assets/stage/volcano/ash-ruins.png"},
	{"name":"분화구 정상","art":"res://assets/stage/volcano/crater-crown.png"},
	{"name":"당근밭 입구","art":"res://assets/stage/carrot/carrot-fields.png"},
	{"name":"잎사귀 오솔길","art":"res://assets/stage/carrot/leaf-lane.png"},
	{"name":"주황빛 언덕","art":"res://assets/stage/carrot/orange-hills.png"},
	{"name":"당근 장터","art":"res://assets/stage/carrot/carrot-market.png"},
	{"name":"당근 왕성","art":"res://assets/stage/carrot/carrot-palace.png"},
]
const MONSTERS := {
	"slime": {"name": "숲 슬라임", "art": "res://assets/slime-soft.png", "animation": "res://assets/enemies/animated/slime.png", "height": 0.9, "move_fps": 6.0},
	"mushroom": {"name": "숲 버섯", "art": "res://assets/enemies/mushroom.png", "animation": "res://assets/enemies/animated/mushroom.png", "height": 1.65, "move_fps": 6.0},
	"boar": {"name": "숲 멧돼지", "art": "res://assets/enemies/boar.png", "animation": "res://assets/enemies/animated/boar.png", "height": 2.7, "move_fps": 7.0},
	"moth": {"name": "잎날개 나방", "art": "res://assets/enemies/moth.png", "animation": "res://assets/enemies/animated/moth.png", "height": 1.5, "move_fps": 9.0},
	"woodling": {"name": "나무 정령", "art": "res://assets/enemies/woodling.png", "animation": "res://assets/enemies/animated/woodling.png", "height": 3.0, "move_fps": 5.0},
	"elder_treant": {"name": "거대한 고목 정령", "art": "res://assets/enemies/elder-treant.png", "animation": "res://assets/enemies/animated/elder-treant.png", "height": 6.6, "move_fps": 3.0},
	"pebble": {"name":"꼬마 돌멩이","art":"res://assets/enemies/canyon/pebble.png","animation":"res://assets/enemies/canyon/pebble.png","height":1.2,"move_fps":6.0},
	"canyon_lizard": {"name":"협곡 도마뱀","art":"res://assets/enemies/canyon/canyon-lizard.png","animation":"res://assets/enemies/canyon/canyon-lizard.png","height":1.65,"move_fps":7.0},
	"cliff_ram": {"name":"절벽 뿔양","art":"res://assets/enemies/canyon/cliff-ram.png","animation":"res://assets/enemies/canyon/cliff-ram.png","height":2.8,"move_fps":7.0},
	"wind_hawk": {"name":"바람매","art":"res://assets/enemies/canyon/wind-hawk.png","animation":"res://assets/enemies/canyon/wind-hawk.png","height":2.0,"move_fps":9.0,"hover":0.75},
	"rock_tortoise": {"name":"바위등 거북","art":"res://assets/enemies/canyon/rock-tortoise.png","animation":"res://assets/enemies/canyon/rock-tortoise.png","height":2.6,"move_fps":4.0},
	"boulder_king": {"name":"협곡의 바위왕","art":"res://assets/enemies/canyon/boulder-king.png","animation":"res://assets/enemies/canyon/boulder-king.png","height":6.6,"move_fps":3.5},
	"crystal_mite":{"name":"수정돌벌레","art":"res://assets/enemies/crystal/crystal-mite.png","animation":"res://assets/enemies/crystal/crystal-mite.png","height":1.0,"move_fps":7.0},
	"cave_frog":{"name":"빛목 개구리","art":"res://assets/enemies/crystal/cave-frog.png","animation":"res://assets/enemies/crystal/cave-frog.png","height":1.6,"move_fps":5.0},
	"tunnel_mole":{"name":"땅굴 두더지","art":"res://assets/enemies/crystal/tunnel-mole.png","animation":"res://assets/enemies/crystal/tunnel-mole.png","height":2.5,"move_fps":7.0},
	"cave_bat":{"name":"자수정 박쥐","art":"res://assets/enemies/crystal/cave-bat.png","animation":"res://assets/enemies/crystal/cave-bat.png","height":1.8,"move_fps":9.0,"hover":.85},
	"crystal_beetle":{"name":"수정갑옷 딱정벌레","art":"res://assets/enemies/crystal/crystal-beetle.png","animation":"res://assets/enemies/crystal/crystal-beetle.png","height":2.4,"move_fps":5.0},
	"prism_crab":{"name":"거대한 수정게","art":"res://assets/enemies/crystal/prism-crab.png","animation":"res://assets/enemies/crystal/prism-crab.png","height":5.5,"move_fps":4.0},
	"gust_sprout":{"name":"바람씨앗","art":"res://assets/enemies/highland/gust-sprout.png","animation":"res://assets/enemies/highland/gust-sprout.png","height":1.05,"move_fps":7.0},
	"meadow_hare":{"name":"풀귀 토끼","art":"res://assets/enemies/highland/meadow-hare.png","animation":"res://assets/enemies/highland/meadow-hare.png","height":1.65,"move_fps":6.0},
	"ridge_wolf":{"name":"갈기늑대","art":"res://assets/enemies/highland/ridge-wolf.png","animation":"res://assets/enemies/highland/ridge-wolf.png","height":2.6,"move_fps":8.0},
	"sky_ray":{"name":"하늘가오리","art":"res://assets/enemies/highland/sky-ray.png","animation":"res://assets/enemies/highland/sky-ray.png","height":1.8,"move_fps":8.0,"hover":.85},
	"moss_bison":{"name":"이끼등 들소","art":"res://assets/enemies/highland/moss-bison.png","animation":"res://assets/enemies/highland/moss-bison.png","height":2.9,"move_fps":5.0},
	"gale_griffin":{"name":"폭풍날개 그리핀","art":"res://assets/enemies/highland/gale-griffin.png","animation":"res://assets/enemies/highland/gale-griffin.png","height":5.8,"move_fps":5.0,"wide_camera_height":17.4},
	"ember_blob":{"name":"불씨 덩이","art":"res://assets/enemies/volcano/ember-blob.png","animation":"res://assets/enemies/volcano/ember-blob.png","height":0.95,"move_fps":7.0},
	"ash_gecko":{"name":"재빛 도마뱀","art":"res://assets/enemies/volcano/ash-gecko.png","animation":"res://assets/enemies/volcano/ash-gecko.png","height":1.55,"move_fps":7.0},
	"basalt_jackal":{"name":"현무암 자칼","art":"res://assets/enemies/volcano/basalt-jackal.png","animation":"res://assets/enemies/volcano/basalt-jackal.png","height":2.55,"move_fps":8.0},
	"cinder_moth":{"name":"잿불 나방","art":"res://assets/enemies/volcano/cinder-moth.png","animation":"res://assets/enemies/volcano/cinder-moth.png","height":1.75,"move_fps":9.0,"hover":0.8},
	"obsidian_armadillo":{"name":"흑요석 아르마딜로","art":"res://assets/enemies/volcano/obsidian-armadillo.png","animation":"res://assets/enemies/volcano/obsidian-armadillo.png","height":2.7,"move_fps":5.0},
	"black_dragon":{"name":"별을 훔친 검은 용","art":"res://assets/enemies/volcano/black-dragon.png","animation":"res://assets/enemies/volcano/black-dragon.png","height":6.2,"move_fps":5.0,"wide_camera_height":18.5},
	"carrot_sprout":{"name":"꼬마당근","height":1,"move_fps":7.0,"art":"res://assets/enemies/carrot/carrot-sprout.png","animation":"res://assets/enemies/carrot/carrot-sprout.png"},
	"leaf_blade":{"name":"잎칼당근","height":1.75,"move_fps":7.0,"art":"res://assets/enemies/carrot/leaf-blade.png","animation":"res://assets/enemies/carrot/leaf-blade.png"},
	"carrot_charger":{"name":"돌진당근","height":2.5,"move_fps":8.0,"art":"res://assets/enemies/carrot/carrot-charger.png","animation":"res://assets/enemies/carrot/carrot-charger.png"},
	"winged_carrot":{"name":"날개당근","height":1.65,"hover":0.8,"move_fps":9.0,"art":"res://assets/enemies/carrot/winged-carrot.png","animation":"res://assets/enemies/carrot/winged-carrot.png"},
	"carrot_guard":{"name":"철갑당근","height":2.8,"move_fps":5.0,"art":"res://assets/enemies/carrot/carrot-guard.png","animation":"res://assets/enemies/carrot/carrot-guard.png"},
	"king_carrot":{"name":"왕당근","height":6.1,"wide_camera_height":17.4,"move_fps":4.0,"art":"res://assets/enemies/carrot/king-carrot.png","animation":"res://assets/enemies/carrot/king-carrot.png"},
}
# V2 archetypes select existing animated species.

static func entry(index: int) -> Dictionary:
	assert(index >= 0 and index < COUNT, "Unknown journey stage")
	var region := index / REGION_SIZE
	var local := index % REGION_SIZE
	var map_index := region * 5 + mini(local / 5,4)
	var boss := local == 25
	return {
		"id": "%d-%d" % [map_index + 1, 6 if boss else local % 5 + 1],
		"region":region+1,"region_name":REGIONS[region].name,
		"boss_name":REGIONS[region].boss,"boss_warning":REGIONS[region].warning,
		"story_key":REGIONS[region].story if boss else "",
		"map_index": map_index, "map_name": MAPS[map_index].name,
		"background": MAPS[map_index].art, "boss": boss,
		"enemies": Balance.lineup(index), "balance": Balance.entry(index),
	}

static func next_index(index: int) -> int:
	return index + 1 if index >= 0 and index < COUNT - 1 else -1

static func region_start(index: int) -> int:
	return (index / REGION_SIZE) * REGION_SIZE
