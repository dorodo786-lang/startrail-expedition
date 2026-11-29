extends RefCounted

const ART_DIR := "res://assets/yakitori_stall/"
const ENTRANCE_ART := ART_DIR + "host.webp"
const OPTIONS := [
	{
		"id": "salt", "name": "숯불 앞 간식 시간",
		"description": "숯불 향이 나는 꼬치를 골라 가볍게 허기를 달래요.",
		"base_cost": 80, "extra_cost": 0,
		"stat": "max_health", "stat_label": "최대 HP", "amount": 3,
		"thumbnail_focus": Vector2(0.5, 0.82),
	},
	{
		"id": "spicy", "name": "내 입맛 꼬치 찾기",
		"description": "양념과 곁들임을 비교하며 각자 좋아하는 맛을 찾아요.",
		"base_cost": 160, "extra_cost": 0,
		"stat": "attack", "stat_label": "공격력", "amount": 1,
		"thumbnail_focus": Vector2(0.43, 0.76),
	},
	{
		"id": "assorted", "name": "꼬치 한 상 나누기",
		"description": "여러 꼬치와 곁들임을 한 상에 놓고 함께 나눠요.",
		"base_cost": 240, "extra_cost": 0,
		"stat": "max_health", "stat_label": "최대 HP", "amount": 7,
		"thumbnail_focus": Vector2(0.51, 0.73),
	},
]
const CAPTIONS := [
	[
		"숯불 앞 첫입", "꼬치가 담긴 접시", "비를 피한 자리",
		"레몬을 곁들여", "나무 벤치에서 한 꼬치", "바람에 흩날리는 종이",
		"가장 노릇한 조각", "그늘 아래 점심", "따뜻할 때 한입",
		"작은 소금 그릇", "해 질 무렵 남은 한 꼬치", "등불 아래 마지막 한입",
	],
	[
		"양념 향이 올라오는 첫입", "물컵을 건네는 세린", "숯불 곁의 양념 붓",
		"매운맛에 활짝 웃는 루메아", "칠리 닭꼬치가 놓인 둥근 탁자", "은은한 숯 연기 너머",
		"시엘라의 조심스러운 한입", "바람이 드는 천막 아래", "로젤의 매운맛 도전",
		"그늘에서 나누는 꼬치", "마주 앉아 진정되는 매운맛", "마지막 꼬치를 양보하는 순간",
	],
	[
		"한 판 가득 나온 모둠 꼬치", "마음에 드는 꼬치 하나씩", "세린이 고른 닭고기와 대파",
		"로젤 쪽으로 돌아온 접시", "나무 그늘 아래 모둠 꼬치", "로젤이 맛본 버섯 꼬치",
		"루메아가 건네는 꼬치", "닭고기와 채소를 한입씩", "시엘라가 덜어 준 한 점",
		"벤치 끝자리까지 돌아온 접시", "화로 옆에서 고르는 꼬치", "하나씩 집어 든 마지막 꼬치",
	],
]


static func cost(index: int) -> int:
	return OPTIONS[index].base_cost


static func event_path(course: int, frame: int) -> String:
	return ART_DIR + "%s-%02d.webp" % [OPTIONS[course].id, frame + 1]
