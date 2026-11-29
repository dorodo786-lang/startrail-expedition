extends RefCounted

const OPTIONS := [
	{"id": "green", "name": "차 한잔의 여유", "description": "취향에 맞는 차와 다과를 골라 이야기를 나눠요.", "base_cost": 80, "extra_cost": 0, "stat": "healing_power", "stat_label": "회복력", "amount": 1, "thumbnail_focus": Vector2(0.52, 0.78)},
	{"id": "flower", "name": "나만의 차 찾기", "description": "찻잎과 꽃의 향을 비교하고 마음에 드는 조합을 찾아요.", "base_cost": 160, "extra_cost": 0, "stat": "max_health", "stat_label": "최대 HP", "amount": 2, "thumbnail_focus": Vector2(0.59, 0.77)},
	{"id": "ceremony", "name": "차를 대접하는 시간", "description": "다구를 준비하고 직접 우린 차를 서로에게 대접해요.", "base_cost": 240, "extra_cost": 0, "stat": "healing_power", "stat_label": "회복력", "amount": 3, "thumbnail_focus": Vector2(0.67, 0.79)},
]
const CAPTIONS := [
	[
		"첫물의 향", "잔을 데우며", "잎이 열리는 순간",
		"맑은 첫 잔", "비 오는 창가", "찻잎을 고르며",
		"창가의 초록빛", "주전자를 건네며", "아침의 다과",
		"차를 따르는 손", "나란히 놓인 찻잔", "첫물 녹차를 나누며",
	],
	[
		"캐모마일 꽃차", "장미 봉오리 차", "빛깔이 바뀌는 차",
		"금목서 꽃차", "히비스커스 한 모금", "라벤더를 덜어",
		"찻잔에 핀 국화", "비 오는 날의 재스민", "금잔화 꽃차",
		"제비꽃 향기", "꽃잎을 거르며", "꽃차를 비교하며",
	],
	[
		"다구를 펼치며", "찻잔을 닦으며", "찻잎 한 숟갈",
		"물의 온도를 살피며", "차선으로 차를 풀며", "작은 잔에 차를 따르며",
		"두 손으로 잔을 받으며", "첫 향을 맡으며", "예를 올리는 인사",
		"다구를 돌려보며", "한 잔씩 나누며", "다도를 마치며",
	],
]


static func cost(index: int) -> int:
	return OPTIONS[index].base_cost


static func event_path(course: int, frame: int) -> String:
	return "res://assets/tearoom/%s-%02d.webp" % [OPTIONS[course].id, frame + 1]
