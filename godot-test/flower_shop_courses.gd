extends RefCounted

const OPTIONS := [
	{"id": "bouquet", "name": "꽃 선물 준비하기", "description": "받을 사람을 떠올리며 꽃을 고르고 포장해요.", "base_cost": 80, "extra_cost": 0, "stat": "max_health", "stat_label": "최대 HP", "amount": 1, "thumbnail_focus": Vector2(0.88, 0.47)},
	{"id": "flower-crown", "name": "꽃으로 꾸미는 하루", "description": "화관과 작은 꽃 장식을 만들고 서로에게 어울리게 꾸며요.", "base_cost": 160, "extra_cost": 0, "stat": "defense", "stat_label": "방어력", "amount": 2, "thumbnail_focus": Vector2(0.46, 0.31)},
	{"id": "pressed-bookmark", "name": "꽃으로 남기는 추억", "description": "꽃과 잎으로 책갈피와 작은 기념품을 만들어요.", "base_cost": 240, "extra_cost": 0, "stat": "healing_power", "stat_label": "회복력", "amount": 3, "thumbnail_focus": Vector2(0.58, 0.76)},
]
const CAPTIONS := [
	["햇살 아래 꽃 고르기", "분홍 장미의 향", "해바라기와 작은 데이지", "비 오는 날의 수국", "튤립 한 다발", "보랏빛 꽃다발", "꽃다발 색 맞추기", "작은 꽃을 더해서", "창가의 들꽃", "종이로 감싼 꽃다발", "마음에 드는 꽃다발", "마지막 리본 고르기"],
	["데이지 화관 씌워 주기", "덩굴로 고리 만들기", "꽃을 고리에 끼워 넣기", "시엘라의 별꽃 화관", "세린의 민트 리본", "작은 들꽃으로 채우기", "거울 앞에서 화관 써보기", "분홍과 흰 꽃 엮기", "화관 매듭 다듬기", "루메아의 들꽃 화관", "두 화관을 나란히", "넷이서 완성한 화관"],
	["제비꽃을 책갈피에 올리기", "나무 꽃 누름판 열기", "마른 꽃잎 고르기", "고사리 잎의 자리", "꽃잎을 붙이는 손", "두 꽃을 한 장에", "얇은 종이 아래 눌러 펴기", "책갈피 끈 묶기", "창가에서 말리는 책갈피", "오래된 책에 꽂기", "꽃과 잎이 남긴 무늬", "넷이 만든 책갈피"],
]


static func cost(index: int) -> int:
	return OPTIONS[index].base_cost


static func event_path(course: int, frame: int) -> String:
	return "res://assets/flower-shop/%s-%02d.webp" % [OPTIONS[course].id, frame + 1]
