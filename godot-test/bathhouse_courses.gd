extends RefCounted

const OPTIONS := [
	{"id": "entry", "name": "온천에서 쉬어가기", "description": "온탕과 냉탕을 오가고 탕가에서 쉬며 피로를 풀어요.", "base_cost": 80, "extra_cost": 0, "stat": "max_health", "stat_label": "최대 HP", "amount": 1},
	{"id": "herbs", "name": "향긋한 탕 즐기기", "description": "기본 입장에 더해 약초와 꽃의 향을 느끼며 탕에서 쉬어요.", "base_cost": 160, "extra_cost": 0, "stat": "healing_power", "stat_label": "회복력", "amount": 2},
	{"id": "massage", "name": "몸을 풀어주는 시간", "description": "기본 입장 뒤 휴게실에서 어깨와 손, 발의 긴장을 풀어요.", "base_cost": 240, "extra_cost": 0, "stat": "defense", "stat_label": "방어력", "amount": 3},
]
const CAPTIONS := [
	["새벽 온탕", "온탕에서 냉탕으로", "빗속 온탕", "달빛 냉탕", "김이 오르는 돌탕", "눈 내리는 노천 온탕", "온탕의 나무 오리", "냉탕의 물보라", "대나무 숲 온탕", "모자이크 아래 냉탕", "온천 다리 아래", "한여름 냉탕"],
	["로즈메리 약초탕", "라벤더 약초탕", "귤껍질 약초탕", "달맞이꽃 약초탕", "장미 약초탕", "삼나무 약초탕", "민트 약초탕", "세이지 약초탕", "캐모마일 약초탕", "허브 주머니를 띄운 탕", "솔잎 약초탕", "약초탕에 비친 햇살"],
	["어깨 마사지", "온수 수건 마사지", "서로 어깨를 풀어주며", "발 마사지", "온돌 마사지", "손목 마사지", "목과 어깨 마사지", "정원 베란다 마사지", "손 마사지", "저녁 어깨 마사지", "종아리 마사지", "창가 의자 마사지"],
]


static func cost(index: int) -> int:
	return OPTIONS[index].base_cost + OPTIONS[index].extra_cost


static func event_path(course: int, frame: int) -> String:
	return "res://assets/bathhouse/%s-%02d.webp" % [OPTIONS[course].id, frame + 1]
