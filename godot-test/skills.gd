extends RefCounted

# Order matches the party: 루메아, 세린, 시엘라, 로젤. The fifth entry spends the ultimate gauge.
const NAMES := ["루메아", "세린", "시엘라", "로젤"]
const COLORS := [Color("#ffb36f"), Color("#7eecd9"), Color("#c8a7ff"), Color("#ff9fc4")]
const ULTIMATE := 4
const BASIC_ATTACK := 5
const BASIC_ATTACKS := [
	{"cast": 0.18, "cooldown": 0.82, "range": 1.75},
	{"cast": 0.23, "cooldown": 1.06, "range": 7.4},
	{"cast": 0.22, "cooldown": 0.92, "range": 8.4},
	{"cast": 0.24, "cooldown": 1.12, "range": 7.8},
]
const HEAL_REACH := 13.5
const SETS := [
	[
		{"name": "햇살 베기", "cast": 0.26, "cooldown": 0.96, "range": 1.75, "radius": 0.82},
		{"name": "방패 강타", "cast": 0.30, "cooldown": 3.1, "range": 1.95, "radius": 0.96},
		{"name": "수호 자세", "cast": 0.22, "cooldown": 5.2, "range": 0.0, "radius": 1.2},
		{"name": "회전 베기", "cast": 0.38, "cooldown": 4.0, "range": 1.80, "radius": 1.85},
		{"name": "새벽의 성벽", "cast": 0.52, "cooldown": 0.0, "range": 2.4, "radius": 2.85},
	],
	[
		{"name": "순풍", "cast": 0.34, "cooldown": 5.2, "range": 0.0, "radius": 2.6},
		{"name": "바람의 격려", "cast": 0.38, "cooldown": 6.0, "range": 0.0, "radius": 2.6},
		{"name": "바람 장막", "cast": 0.34, "cooldown": 6.6, "range": 0.0, "radius": 2.6},
		{"name": "질풍의 선율", "cast": 0.43, "cooldown": 7.2, "range": 0.0, "radius": 2.6},
		{"name": "창공의 찬가", "cast": 0.55, "cooldown": 0.0, "range": 0.0, "radius": 4.3},
	],
	[
		{"name": "별빛 화살", "cast": 0.33, "cooldown": 1.25, "range": 8.4, "radius": 1.0},
		{"name": "달빛 파동", "cast": 0.42, "cooldown": 3.5, "range": 8.4, "radius": 1.7},
		{"name": "연쇄 별불", "cast": 0.39, "cooldown": 4.4, "range": 8.4, "radius": 2.4},
		{"name": "유성 낙하", "cast": 0.50, "cooldown": 5.5, "range": 8.4, "radius": 2.15},
		{"name": "별자리 붕괴", "cast": 0.62, "cooldown": 0.0, "range": 9.0, "radius": 3.3},
	],
	[
		{"name": "꽃등불", "cast": 0.29, "cooldown": 2.0, "range": HEAL_REACH, "radius": 0.85},
		{"name": "꽃비", "cast": 0.40, "cooldown": 4.6, "range": HEAL_REACH, "radius": 2.9},
		{"name": "약초 향기", "cast": 0.35, "cooldown": 5.0, "range": HEAL_REACH, "radius": 1.15},
		{"name": "꽃잎 보호막", "cast": 0.32, "cooldown": 5.6, "range": HEAL_REACH, "radius": 1.05},
		{"name": "만개하는 정원", "cast": 0.55, "cooldown": 0.0, "range": 0.0, "radius": 4.5},
	],
]
