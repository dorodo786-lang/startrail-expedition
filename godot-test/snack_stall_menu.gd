extends RefCounted

const OPTIONS := [
	{"id": "pancake", "name": "달콤한 간식 시간", "description": "작은 간식들을 골라 나누며 달콤한 시간을 보내요.", "base_cost": 80, "extra_cost": 0, "stat": "max_health", "stat_label": "최대 HP", "amount": 1},
	{"id": "cookie", "name": "간식 선물 꾸리기", "description": "작은 간식을 꾸미고 포장해 마음을 전해요.", "base_cost": 160, "extra_cost": 0, "stat": "defense", "stat_label": "방어력", "amount": 2},
	{"id": "marshmallow", "name": "불가에서 구워 먹기", "description": "화로 곁에서 간식을 굽고 익는 시간을 함께 기다려요.", "base_cost": 240, "extra_cost": 0, "stat": "healing_power", "stat_label": "회복력", "amount": 3},
]

const CAPTIONS := [
	[
		"꿀 한 줄기", "첫 조각", "팬케이크 뒤집기",
		"꿀단지 열기", "네 접시에 나눠 담기", "버터가 녹는 동안",
		"가장 바삭한 가장자리", "격자무늬로 뿌린 꿀", "마지막 한 조각",
		"한입씩 맛보기", "비 오는 날의 팬케이크", "저녁의 꿀 팬케이크",
	],
	[
		"별 쿠키 찍기", "오븐에서 나온 별", "설탕 가루 눈",
		"가느다란 아이싱 선", "쿠키 반으로 나누기", "별 네 개 고르기",
		"작은 쿠키 봉투", "하나씩 맛보는 별", "작은 별과 큰 별",
		"부스러기 한 톨", "리본으로 묶은 상자", "창가에 식히는 쿠키",
	],
	[
		"숯불 곁 첫 꼬치", "꼬치에 하나씩 끼우기", "천천히 돌리기",
		"노릇하게 익은 면", "두 꼬치 나란히", "식혀서 한입",
		"비스킷 사이에 넣기", "달빛 아래 한 바퀴", "비를 피해 굽기",
		"구운 꼬치 건네기", "한 조각 더 굽기", "노점의 마지막 숯불",
	],
]


static func cost(index: int) -> int:
	return OPTIONS[index].base_cost


static func event_path(index: int, frame: int) -> String:
	return "res://assets/snack_stall/%s-%02d.webp" % [OPTIONS[index].id, frame + 1]
