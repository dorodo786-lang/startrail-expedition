extends RefCounted

const HOST_ART := "res://assets/inn/host.webp"
const OPTIONS := [
	{"id": "nap", "name": "객실에서 쉬어가기", "description": "짐을 내려놓고 책을 읽거나 잠들며 편히 쉬어요.", "base_cost": 80, "extra_cost": 0, "stat": "max_health", "stat_label": "최대 HP", "amount": 1, "thumbnail_focus": Vector2(0.82, 0.68)},
	{"id": "fireplace", "name": "불가에서 도란도란", "description": "벽난로 곁에서 몸을 녹이고 소소한 이야기를 나눠요.", "base_cost": 160, "extra_cost": 0, "stat": "healing_power", "stat_label": "회복력", "amount": 2, "thumbnail_focus": Vector2(0.86, 0.58)},
	{"id": "breakfast", "name": "하룻밤 머물기", "description": "저녁의 짐 정리부터 아침 식사와 출발 준비까지 함께해요.", "base_cost": 240, "extra_cost": 0, "stat": "max_health", "stat_label": "최대 HP", "amount": 3, "thumbnail_focus": Vector2(0.52, 0.76)},
]
const CAPTIONS := [
	["창가의 한낮", "빗소리와 담요", "다락방의 낮잠", "각자 고른 네 베개", "커튼 사이 햇살", "책을 안고 스르르", "포근한 이불 한 겹", "벤치에 기대어", "나뭇잎 그늘 아래", "눈 뜨고 가볍게 기지개", "문턱 너머 고요한 객실", "위에서 본 네 자리"],
	["불 가까이 손을 녹이며", "네 잔의 따뜻한 차", "무릎담요를 나누며", "불빛 아래 읽는 책", "젖은 장갑 말리기", "작은 장작 한 토막", "막 구운 밤 한 접시", "흔들의자의 졸음", "비가 그치기를 기다리며", "불 앞에서 나누는 이야기", "사그라드는 불씨", "파란 창과 붉은 불빛"],
	["숲이 보이는 아침 식탁", "갓 구운 빵을 나누며", "베리 잼을 바른 첫 조각", "따뜻한 사과죽 한 그릇", "달걀을 나누는 아침", "차를 따르는 창가 자리", "허니버터를 건네며", "과일 접시를 돌리며", "비 내리는 아침의 버섯 수프", "노천 발코니의 아침 식사", "우유 거품 수염", "빵 한 조각과 객실 열쇠"],
]


static func cost(index: int) -> int:
	return OPTIONS[index].base_cost


static func event_path(course: int, frame: int) -> String:
	return "res://assets/inn/%s-%02d.webp" % [OPTIONS[course].id, frame + 1]
