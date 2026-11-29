extends RefCounted

const ENTRANCE_ART := "res://assets/fruit_stall/merchant.webp"
const OPTIONS := [
	{"id": "seasonal_cup", "name": "제철 과일 맛보기", "description": "그날 들어온 과일을 살펴보고 맛과 향을 비교해요.", "base_cost": 80, "extra_cost": 0, "stat": "max_health", "stat_label": "최대 HP", "amount": 1, "thumbnail_focus": Vector2(0.5, 0.77)},
	{"id": "watermelon", "name": "과일 소풍 꾸리기", "description": "함께 먹을 과일을 골라 바구니에 담고 나들이를 준비해요.", "base_cost": 160, "extra_cost": 0, "stat": "max_health", "stat_label": "최대 HP", "amount": 2, "thumbnail_focus": Vector2(0.5, 0.68)},
	{"id": "fruit_skewers", "name": "과일 간식 만들기", "description": "과일을 손질하고 조합해 나눠 먹을 간식을 만들어요.", "base_cost": 240, "extra_cost": 0, "stat": "healing_power", "stat_label": "회복력", "amount": 3, "thumbnail_focus": Vector2(0.5, 0.77)},
]
const CAPTIONS := [
	[
		"제철 과일컵을 받아 들고", "루메아가 맛본 첫 조각", "세린이 고른 달콤한 포도",
		"과일을 맛보는 시엘라", "로젤이 나눠 주는 과일컵", "과일컵을 들어 건배",
		"루메아와 세린이 맛본 두 가지 과일", "과일컵 속 색을 살펴보며", "로젤의 새콤한 한입",
		"그늘 아래 둘러앉아", "컵에 남은 마지막 조각", "과일컵을 들고 광장으로",
	],
	[
		"수박을 들어 올리는 루메아", "수박의 무게 재기", "수박의 소리 듣기",
		"두 손으로 옮기는 수박 반쪽", "네 접시에 나눈 수박", "네 조각으로 수박 건배",
		"루메아의 첫 한입", "세린이 건네는 시원한 한 조각", "그늘에서 나눠 먹는 한낮",
		"수박씨를 발견한 시엘라", "마지막 조각 양보하기", "수박 잔치의 여운",
	],
	[
		"꼬치에 딸기를 끼우며", "네 가지 과일을 골라", "포도와 멜론을 번갈아",
		"딸기와 귤로 만든 무늬", "도마 위 과일 나누기", "굴러간 딸기를 잡아라",
		"작은 별을 맨 끝에", "완성한 꼬치를 한 접시에", "종이 봉투에 담는 꼬치",
		"한입 맛보는 과일 꼬치", "햇살 아래 나란히 든 꼬치", "마지막 과일을 꽂으며",
	],
]


static func cost(index: int) -> int:
	return OPTIONS[index].base_cost


static func event_path(course: int, frame: int) -> String:
	return "res://assets/fruit_stall/%s_%02d.webp" % [OPTIONS[course].id, frame + 1]
