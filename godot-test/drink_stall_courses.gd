extends RefCounted

const ENTRANCE_ART := "res://assets/drink_stall/entrance.webp"
const OPTIONS := [
	{"id": "lemon-soda", "name": "시원한 한잔", "description": "목마를 때 취향에 맞는 시원한 음료를 골라 마셔요.", "base_cost": 80, "extra_cost": 0, "stat": "max_health", "stat_label": "최대 HP", "amount": 1, "thumbnail_focus": Vector2(0.48, 0.49)},
	{"id": "strawberry-milk", "name": "나만의 음료 만들기", "description": "과일과 우유, 탄산을 골라 직접 섞고 맛을 맞춰요.", "base_cost": 160, "extra_cost": 0, "stat": "max_health", "stat_label": "최대 HP", "amount": 2, "thumbnail_focus": Vector2(0.59, 0.60)},
	{"id": "iced-fruit-punch", "name": "그늘 아래 쉬어가기", "description": "음료를 곁에 두고 그늘에서 더위를 식히며 쉬어요.", "base_cost": 240, "extra_cost": 0, "stat": "healing_power", "stat_label": "회복력", "amount": 3, "thumbnail_focus": Vector2(0.65, 0.69)},
]
const CAPTIONS := [
	[
		"파란 차양 아래 첫 모금", "유리잔을 타고 오르는 기포", "레몬 조각을 올리고",
		"새콤해서 찡긋", "네 잔을 가볍게 맞대며", "돌담에 걸터앉아",
		"유리병에서 따라낸 소다", "차가운 잔의 물방울", "꽃 아치 옆 그늘 한 잔",
		"빗소리와 레몬 소다", "햇빛에 비춰 본 레몬빛", "얼음이 남은 마지막 모금",
	],
	[
		"딸기 우유 네 잔", "잔 위에 얹은 딸기", "유리병을 흔들어 섞고",
		"입가에 남은 분홍 거품", "우유에 딸기 퓌레를 섞는 중", "그늘진 벤치에서",
		"마지막 잔을 채우며", "천천히 맛보는 첫 모금", "돌아가며 건네는 우유",
		"비를 피해 한 모금", "잔에 비친 꽃 그림자", "빈 병을 돌려놓고",
	],
	[
		"얼음과 과일을 함께 떠서", "얼음 한 조각을 퐁당", "오렌지와 베리를 골라",
		"햇빛을 머금은 펀치 잔", "베리 한 알의 새콤함", "꽃 아치 옆에서 나눈 펀치",
		"서빙 볼을 가운데 두고", "두 손으로 받는 차가운 잔", "얼음이 부딪치는 건배",
		"빗방울이 떨어지는 차양", "녹아가는 얼음과 오후 햇살", "마지막 과일 한 조각",
	],
]


static func cost(index: int) -> int:
	return OPTIONS[index].base_cost


static func event_path(course: int, frame: int) -> String:
	return "res://assets/drink_stall/%s-%02d.webp" % [OPTIONS[course].id, frame + 1]
