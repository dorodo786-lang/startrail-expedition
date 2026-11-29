extends RefCounted

const OPTIONS := [
	{"id": "hammock", "name": "그늘에서 느긋하게", "description": "해먹과 벤치에 기대어 바람을 느끼고 편히 쉬어요.", "base_cost": 80, "extra_cost": 0, "stat": "max_health", "stat_label": "최대 HP", "amount": 1, "thumbnail_focus": Vector2(0.43, 0.56)},
	{"id": "walk", "name": "정원에서 발견하기", "description": "꽃길을 걸으며 작은 생명과 계절의 변화를 찾아요.", "base_cost": 160, "extra_cost": 0, "stat": "healing_power", "stat_label": "회복력", "amount": 2, "thumbnail_focus": Vector2(0.25, 0.62)},
	{"id": "stretch", "name": "가볍게 몸 풀기", "description": "잔디와 쉼터에서 몸을 늘리고 서로 균형을 도와줘요.", "base_cost": 240, "extra_cost": 0, "stat": "defense", "stat_label": "방어력", "amount": 3, "thumbnail_focus": Vector2(0.54, 0.52)},
]
const CAPTIONS := [
	[
		"느티나무 아래 해먹에 기대어", "해먹을 바꿔 타는 오후", "두 해먹 사이의 이야기",
		"잎 그림자와 책 한 권", "해먹 너머 구름 세기", "바람에 흔들리는 해먹",
		"빗소리 아래 해먹", "해먹 위 작은 꾸벅임", "꽃향기 속 담요",
		"한낮의 그늘", "노을빛 해먹", "달빛이 닿는 해먹",
	],
	[
		"파란 수국 앞에서", "라벤더 향을 따라", "흰 수국과 벌 한 마리",
		"빗방울을 머금은 꽃길", "돌담 사이의 작은 꽃", "나비가 머무는 꽃길",
		"꽃잎의 맥을 들여다보며", "오솔길의 흰 들꽃", "햇빛 속 그늘 식물",
		"씨앗이 맺힌 자리", "노을에 빛나는 꽃송이", "달빛 아래 밤꽃",
	],
	[
		"느티나무 아래 옆구리 풀기", "아침의 어깨 돌리기", "발목을 풀어 주는 시간",
		"돌담 앞 종아리 늘리기", "정원에서 천천히 기지개", "서로 균형 잡아 주기",
		"풀밭 위 앉은 나비 자세", "매트 위 허리 돌리기", "한쪽 무릎을 굽혀",
		"벤치에서 다리 늘리기", "가슴을 열고 숨 고르기", "저녁의 마지막 기지개",
	],
]


static func cost(index: int) -> int:
	return OPTIONS[index].base_cost


static func event_path(course: int, frame: int) -> String:
	return "res://assets/garden/%s-%02d.webp" % [OPTIONS[course].id, frame + 1]
