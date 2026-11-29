extends RefCounted

const HOST_ART := "res://assets/restaurant/host.webp"
const OPTIONS := [
	{"id": "pasta", "name": "든든한 한 끼", "description": "그날의 요리를 골라 허기를 채우고 기운을 되찾아요.", "base_cost": 80, "extra_cost": 0, "stat": "max_health", "stat_label": "최대 HP", "amount": 1, "thumbnail_focus": Vector2(0.30, 0.77)},
	{"id": "fish", "name": "서로 차려 주는 식탁", "description": "좋아하는 반찬을 골라 서로의 접시를 채워 줘요.", "base_cost": 160, "extra_cost": 0, "stat": "defense", "stat_label": "방어력", "amount": 2, "thumbnail_focus": Vector2(0.51, 0.68)},
	{"id": "stew", "name": "함께 만드는 한 냄비", "description": "재료를 준비하고 맛을 맞추어 따뜻한 음식을 함께 완성해요.", "base_cost": 240, "extra_cost": 0, "stat": "attack", "stat_label": "공격력", "amount": 3, "thumbnail_focus": Vector2(0.51, 0.73)},
]
const CAPTIONS := [
	["창가의 첫 포크질", "시엘라의 첫입", "로젤이 건넨 버섯", "빗소리와 크림 파스타", "치즈를 뿌리는 세린", "가장 길었던 파스타", "벽난로 곁 저녁 한 접시", "빵에 찍은 버섯 크림", "한 접시씩 나누는 파스타", "저녁 창가의 파스타", "숲버섯의 향", "마지막 한 포크"],
	["구운 송어의 첫 조각", "레몬을 짜는 순간", "접시를 돌려 건네며", "허브 향이 퍼지는 식탁", "생선을 한 점 맛보다", "바삭한 껍질 한 조각", "구운 생선에 곁들인 채소", "정식에 곁들일 소스", "따뜻한 빵 한 조각", "고소한 생선 한입", "한 접시씩 나눠 담으며", "따뜻한 식탁의 마지막 한 점"],
	["로젤이 떠 주는 스튜", "뚜껑을 여는 순간", "허브를 뿌린 스튜", "빵으로 맛본 첫 숟갈", "그릇을 건네는 루메아", "김을 식히는 한 숟갈", "따뜻한 그릇을 감싸며", "냄비를 옮기는 두 사람", "스튜에 곁들인 갓 구운 빵", "큰 냄비에서 한 그릇 더", "비 오는 날의 스튜", "냄비에 남은 마지막 한 국자"],
]


static func cost(index: int) -> int:
	return OPTIONS[index].base_cost


static func event_path(course: int, frame: int) -> String:
	return "res://assets/restaurant/%s-%02d.webp" % [OPTIONS[course].id, frame + 1]
