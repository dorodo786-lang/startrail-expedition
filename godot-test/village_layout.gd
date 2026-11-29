extends RefCounted

enum District { WEST, PLAZA, EAST, SOUTH, NORTH }
const Art := preload("res://village_facade_art.gd")
const TOWN_BOUNDS := Rect2(-35.0, -10.0, 70.0, 24.0)
const NORTH_PATH := Rect2(-1.4, -12.5, 2.8, 3.5)
const EAST_PATH := Rect2(34.0, -0.4, 22.0, 5.8)
const CHAPEL_GROUNDS := Rect2(54.0, -7.0, 24.0, 22.0)
const NORTH_EXIT := Vector2(0.0, -11.4)
const BATTLE_RETURN := Vector2(0.0, -8.8)
const MAIN_STREET_Z := 2.5
const CHAPEL_POSITION := Vector2(66.0, -2.0)
const CHAPEL_ENTRANCE := Vector2(66.0, -0.5)
const CHAPEL_WIDTH := 8.0
const CHAPEL_FOOTPRINT := Rect2(62.0, -6.5, 8.0, 4.85)
const CREEK_X := 45.0
const CREEK_HALF_WIDTH := 2.7
const BRIDGE_WALK := Rect2(40.8, 0.7, 8.4, 3.6)

static func walk_height(point: Vector2) -> float:
	if not BRIDGE_WALK.grow(0.2).has_point(point):
		return 0.14
	var along := clampf((point.x-BRIDGE_WALK.position.x)/BRIDGE_WALK.size.x,0.0,1.0)
	return 0.14+sin(along*PI)*0.48

const NAMES := ["빵과 차 거리", "중앙 장터", "정원 거리", "동쪽 별빛길", "북쪽 숙소길"]
# World X/Z entrances, in the same order as STOPS. All districts share one scene.
const WORLD_STOPS := [
	Vector2(-27, -4), Vector2(-17, -4), Vector2(-6, -4), Vector2(-27, 8),
	Vector2(-16, 8), Vector2(-9.8, 8), Vector2(9.8, 8), Vector2(16, 8),
	Vector2(6, -4), Vector2(17, -4), Vector2(27, 8), Vector2(27, -4),
	NORTH_EXIT,
]
const STOPS := [
	{"district": District.WEST, "name": "빵집", "x": 0.153, "bakery": true},
	{"district": District.WEST, "name": "찻집", "x": 0.384, "tearoom": true},
	{"district": District.NORTH, "name": "여관", "x": 0.617, "inn": true},
	{"district": District.WEST, "name": "식당", "x": 0.892, "restaurant": true},
	{"district": District.PLAZA, "name": "닭꼬치 노점", "x": 0.175, "yakitori_stall": true},
	{"district": District.PLAZA, "name": "과일 노점", "x": 0.342, "fruit_stall": true},
	{"district": District.PLAZA, "name": "음료 노점", "x": 0.659, "drink_stall": true},
	{"district": District.PLAZA, "name": "간식 노점", "x": 0.821, "snack_stall": true},
	{"district": District.NORTH, "name": "별빛공작소", "x": 0.156, "detail": "일곱 색 별사탕을 하나씩 모아 무지개별빛을 만들어요.", "craft": true},
	{"district": District.EAST, "name": "꽃집", "x": 0.419, "flower_shop": true},
	{"district": District.EAST, "name": "정원 쉼터", "x": 0.643, "garden": true},
	{"district": District.EAST, "name": "목욕탕", "x": 0.848, "bathhouse": true},
	{"district": District.NORTH, "name": "북쪽 숲길", "x": 0.50, "detail": "자동 전투로 출정", "battle": true},
]

static func facade_position(index: int) -> Vector2:
	return WORLD_STOPS[index] - Vector2(0, 1.2)

static func footprint(index: int) -> Rect2:
	var at := facade_position(index)
	var width: float = Art.WIDTHS[index]
	return Rect2(at.x+Art.center_offset(index)-width*0.5+0.25, at.y-Art.DEPTH[index], width-0.5, Art.DEPTH[index]+0.35)
