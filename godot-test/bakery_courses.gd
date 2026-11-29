extends RefCounted

const OPTIONS := [
	{"id": "butter-bread", "name": "빵집 간식 시간", "description": "갓 구운 빵을 고르고 나누며 잠시 쉬어 가요.", "base_cost": 80, "extra_cost": 0, "stat": "max_health", "stat_label": "최대 HP", "amount": 1, "thumbnail_focus": Vector2(0.54, 0.77)},
	{"id": "apple-pie", "name": "빵 선물 꾸리기", "description": "받을 사람을 생각하며 빵을 고르고 포장해요.", "base_cost": 160, "extra_cost": 0, "stat": "max_health", "stat_label": "최대 HP", "amount": 2, "thumbnail_focus": Vector2(0.54, 0.75)},
	{"id": "dough", "name": "함께 빵 굽기", "description": "반죽부터 모양 내기까지 서로 도우며 빵을 만들어요.", "base_cost": 240, "extra_cost": 0, "stat": "attack", "stat_label": "공격력", "amount": 3, "thumbnail_focus": Vector2(0.56, 0.71)},
]
const CAPTIONS := [
	[
		"따뜻한 빵을 처음 가르며", "창가에서 버터 한 조각", "화덕에서 번진 고소한 향",
		"빵 바구니를 나누는 손", "햇살 아래 첫 입", "작은 빵의 바삭한 가장자리",
		"빗소리와 따뜻한 버터빵", "따뜻한 빵 반으로 나누기", "녹아드는 버터",
		"빵 봉투를 열어 맛보기", "서로 고른 한 조각", "해 질 녘 화덕 옆의 한 입",
	],
	[
		"격자 파이에 넣는 첫 칼집", "따뜻한 첫 조각", "창가에서 맛보는 사과 파이",
		"파이 조각을 나누며", "한입 식히는 사이", "바삭한 파이 가장자리",
		"비 오는 날의 파이", "서로 먼저 한입", "한 조각을 둘로",
		"사과 파이 한 접시씩", "화덕 옆에 모인 네 사람", "해 질 무렵의 파이 한입",
	],
	[
		"아침 밀가루 체치기", "반죽의 첫 저어주기", "두 손으로 밀어 접기",
		"창가에서 늘려 보는 반죽", "반죽을 네 덩이로 나누기", "손바닥으로 반죽 둥글리기",
		"길게 굴리는 빵 반죽", "세 가닥으로 땋은 빵", "장미 모양 빵 빚기",
		"밀가루 묻은 코끝", "천을 걷어 발효 확인", "화덕 앞에 놓인 반죽",
	],
]


static func cost(index: int) -> int:
	return OPTIONS[index].base_cost


static func event_path(course: int, frame: int) -> String:
	return "res://assets/bakery/%s-%02d.webp" % [OPTIONS[course].id, frame + 1]
